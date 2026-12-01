"""
Compliance Router Agent
Takes extracted document data + startup profile and decides:
1. Which Ugandan regulatory desks the startup must engage
2. What compliance gaps exist
3. Urgency per desk
"""
from langchain_google_genai import ChatGoogleGenerativeAI
from langchain.prompts import ChatPromptTemplate
from langchain.output_parsers import PydanticOutputParser
from pydantic import BaseModel, Field
from typing import List, Dict
from agents.document_extractor import ExtractedDocumentData
import os

_GOOGLE_API_KEY = os.environ.get("GOOGLE_API_KEY") or os.environ.get("GEMINI_API_KEY")
# Google retires / rate-limits model versions, so allow overriding the default.
_MODEL = os.environ.get("GEMINI_MODEL") or "gemini-3.6-flash"


DESK_DESCRIPTIONS = {
    "URSB":  "Uganda Registration Services Bureau — mandatory business incorporation",
    "URA":   "Uganda Revenue Authority — tax registration and TIN compliance",
    "NEMA":  "National Environment Management Authority — required for businesses with environmental impact",
    "FIA":   "Financial Intelligence Authority — AML/CFT compliance for financial services",
    "BOU":   "Bank of Uganda — licensing for deposit-taking, lending, mobile money",
    "UCC":   "Uganda Communications Commission — telecoms, internet service providers",
    "PPDA":  "Public Procurement & Disposal of Public Assets — government supplier registration",
    "UNBS":  "Uganda National Bureau of Standards — product certification for manufacturers",
}


class DeskAssignment(BaseModel):
    desk_code: str = Field(..., description="Regulatory desk code e.g. URA")
    priority: str = Field(..., description="high | medium | low")
    reason: str = Field(..., description="Why this desk is required")
    required_documents: List[str] = Field(default_factory=list)


class ComplianceRoutingResult(BaseModel):
    recommended_desks: List[DeskAssignment]
    compliance_gaps: List[str] = Field(description="Missing items or actions the startup needs to address")
    summary: str = Field(description="Plain-language routing summary for the founder")
    overall_risk: str = Field(description="low | medium | high compliance risk rating")
    confidence: float = Field(ge=0.0, le=1.0)


class ComplianceRouterAgent:
    def __init__(self, model: str = _MODEL):
        self.llm = ChatGoogleGenerativeAI(model=model, temperature=0, google_api_key=_GOOGLE_API_KEY)
        self.parser = PydanticOutputParser(pydantic_object=ComplianceRoutingResult)
        self.prompt = ChatPromptTemplate.from_messages([
            (
                "system",
                "You are a Ugandan regulatory compliance expert. "
                "Given a startup's extracted document data, determine which regulatory bodies must be engaged "
                "and what compliance gaps exist. The available regulatory desks are:\n\n"
                "{desk_descriptions}\n\n"
                "IMPORTANT: Every startup in Uganda MUST register with URSB and obtain a TIN from URA. "
                "Only assign additional desks when the startup's activities clearly require them.\n\n"
                "{format_instructions}",
            ),
            (
                "human",
                "Startup sector: {sector}\n"
                "Startup stage: {stage}\n"
                "Extracted document data:\n{doc_data}\n\n"
                "Determine the required regulatory desks and compliance gaps.",
            ),
        ])

    async def route(
        self,
        extracted: ExtractedDocumentData,
        sector: str,
        stage: str,
    ) -> ComplianceRoutingResult:
        chain = self.prompt | self.llm | self.parser
        result = await chain.ainvoke({
            "desk_descriptions": "\n".join(f"- {k}: {v}" for k, v in DESK_DESCRIPTIONS.items()),
            "sector": sector,
            "stage": stage,
            "doc_data": extracted.model_dump_json(indent=2),
            "format_instructions": self.parser.get_format_instructions(),
        })
        return result
