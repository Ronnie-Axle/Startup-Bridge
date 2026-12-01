"""
Investor Matcher Agent
Takes a startup profile + compliance result and ranks investor profiles
using semantic similarity + rule-based filtering.
"""
from langchain_google_genai import ChatGoogleGenerativeAI, GoogleGenerativeAIEmbeddings
from langchain.prompts import ChatPromptTemplate
from pydantic import BaseModel, Field
from typing import List, Optional
import numpy as np
import os

_GOOGLE_API_KEY = os.environ.get("GOOGLE_API_KEY") or os.environ.get("GEMINI_API_KEY")
# Google retires / rate-limits model versions, so allow overriding the default.
_MODEL = os.environ.get("GEMINI_MODEL") or "gemini-3.6-flash"


class InvestorMatchScore(BaseModel):
    investor_id: str
    score: float = Field(ge=0.0, le=1.0)
    rationale: str
    stage_match: bool
    sector_match: bool
    ticket_fit: bool


class InvestorMatchResult(BaseModel):
    startup_id: str
    matches: List[InvestorMatchScore]
    top_investor_id: Optional[str]
    summary: str


class InvestorMatcherAgent:
    def __init__(self, model: str = _MODEL):
        self.llm = ChatGoogleGenerativeAI(model=model, temperature=0.2, google_api_key=_GOOGLE_API_KEY)
        self.embeddings = GoogleGenerativeAIEmbeddings(model="models/gemini-embedding-001", google_api_key=_GOOGLE_API_KEY)
        self.rationale_prompt = ChatPromptTemplate.from_messages([
            (
                "system",
                "You are an expert investment analyst specializing in East African startup ecosystems. "
                "Explain in 2 sentences why this investor is or is not a good match for this startup.",
            ),
            (
                "human",
                "Startup: {startup_description}\n"
                "Investor focus: {investor_focus}\n"
                "Match score: {score:.2f}",
            ),
        ])

    def _cosine_similarity(self, a: list[float], b: list[float]) -> float:
        a_arr, b_arr = np.array(a), np.array(b)
        return float(np.dot(a_arr, b_arr) / (np.linalg.norm(a_arr) * np.linalg.norm(b_arr) + 1e-8))

    def _stage_matches(self, startup_stage: str, preferred_stages: list[str]) -> bool:
        return not preferred_stages or startup_stage in preferred_stages

    def _ticket_fits(
        self, raise_amount: Optional[int], min_ticket: Optional[int], max_ticket: Optional[int]
    ) -> bool:
        if raise_amount is None or (min_ticket is None and max_ticket is None):
            return True
        if min_ticket and raise_amount < min_ticket:
            return False
        if max_ticket and raise_amount > max_ticket:
            return False
        return True

    async def match(
        self,
        startup_id: str,
        startup_description: str,
        startup_sector: str,
        startup_stage: str,
        raise_amount_usd: Optional[int],
        investor_profiles: list[dict],
    ) -> InvestorMatchResult:
        if not investor_profiles:
            return InvestorMatchResult(
                startup_id=startup_id,
                matches=[],
                top_investor_id=None,
                summary="No active investor profiles found.",
            )

        # Embed startup description once
        startup_embedding = await self.embeddings.aembed_query(startup_description)

        # Batch-embed all investors in a single call (avoids N+1 requests)
        investor_texts = [
            " ".join(profile.get("investment_focus", [])) + " " + (profile.get("bio") or "")
            for profile in investor_profiles
        ]
        investor_embeddings = await self.embeddings.aembed_documents(investor_texts)

        matches = []
        for profile, investor_embedding in zip(investor_profiles, investor_embeddings):
            semantic_score = self._cosine_similarity(startup_embedding, investor_embedding)
            stage_ok = self._stage_matches(startup_stage, profile.get("preferred_stages", []))
            sector_ok = startup_sector.lower() in [s.lower() for s in profile.get("investment_focus", [])]
            ticket_ok = self._ticket_fits(
                raise_amount_usd,
                profile.get("ticket_size_min_usd"),
                profile.get("ticket_size_max_usd"),
            )

            # Composite score: semantic (60%) + rule bonuses (40%)
            bonus = (0.15 if stage_ok else 0) + (0.15 if sector_ok else 0) + (0.10 if ticket_ok else 0)
            final_score = min(1.0, semantic_score * 0.60 + bonus)

            # Generate rationale
            rationale_response = await (self.rationale_prompt | self.llm).ainvoke({
                "startup_description": startup_description[:500],
                "investor_focus": ", ".join(profile.get("investment_focus", [])),
                "score": final_score,
            })

            matches.append(InvestorMatchScore(
                investor_id=profile["id"],
                score=round(final_score, 4),
                rationale=rationale_response.content,
                stage_match=stage_ok,
                sector_match=sector_ok,
                ticket_fit=ticket_ok,
            ))

        matches.sort(key=lambda m: m.score, reverse=True)
        top = matches[0].investor_id if matches else None

        return InvestorMatchResult(
            startup_id=startup_id,
            matches=matches[:10],  # top 10
            top_investor_id=top,
            summary=f"Found {len(matches)} potential investors; top match score {matches[0].score:.0%}." if matches else "No matches.",
        )
