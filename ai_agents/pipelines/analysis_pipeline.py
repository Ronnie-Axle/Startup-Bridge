"""
Full analysis pipeline orchestrating:
  1. Document extraction (per document)
  2. Compliance routing (desk assignment)
  3. Investor matching
"""
import asyncio
from ai_agents.agents.document_extractor import DocumentExtractorAgent, ExtractedDocumentData
from ai_agents.agents.compliance_router import ComplianceRouterAgent, ComplianceRoutingResult
from ai_agents.agents.investor_matcher import InvestorMatcherAgent, InvestorMatchResult
from pydantic import BaseModel
from typing import List, Optional


class PipelineInput(BaseModel):
    startup_id: str
    startup_description: str
    sector: str
    stage: str
    raise_amount_usd: Optional[int] = None
    documents: List[dict]  # [{file_bytes, mime_type, doc_type}]
    investor_profiles: List[dict] = []


class PipelineOutput(BaseModel):
    startup_id: str
    extracted_docs: List[ExtractedDocumentData]
    routing: ComplianceRoutingResult
    investor_matching: InvestorMatchResult
    recommended_desks: List[str]
    compliance_gaps: List[str]
    summary: str
    confidence: float


class AnalysisPipeline:
    def __init__(self):
        self.extractor = DocumentExtractorAgent()
        self.router = ComplianceRouterAgent()
        self.matcher = InvestorMatcherAgent()

    async def run(self, input_data: PipelineInput) -> PipelineOutput:
        # Step 1: Extract all documents concurrently
        extract_tasks = [
            self.extractor.analyze(
                file_bytes=doc["file_bytes"],
                mime_type=doc["mime_type"],
            )
            for doc in input_data.documents
        ]
        extracted_docs: List[ExtractedDocumentData] = await asyncio.gather(*extract_tasks)

        # Merge extractions into a single combined view for the router
        combined = ExtractedDocumentData(
            company_name=next((e.company_name for e in extracted_docs if e.company_name), None),
            registration_number=next((e.registration_number for e in extracted_docs if e.registration_number), None),
            tin_number=next((e.tin_number for e in extracted_docs if e.tin_number), None),
            sector=input_data.sector,
            business_activities=list({a for e in extracted_docs for a in e.business_activities}),
            environmental_mentions=any(e.environmental_mentions for e in extracted_docs),
            financial_service_flag=any(e.financial_service_flag for e in extracted_docs),
            telecom_flag=any(e.telecom_flag for e in extracted_docs),
            procurement_flag=any(e.procurement_flag for e in extracted_docs),
            summary=" ".join(e.summary for e in extracted_docs),
            confidence=sum(e.confidence for e in extracted_docs) / max(len(extracted_docs), 1),
        )

        # Step 2 & 3: Route + Match concurrently
        routing_task = self.router.route(combined, input_data.sector, input_data.stage)
        matching_task = self.matcher.match(
            startup_id=input_data.startup_id,
            startup_description=input_data.startup_description,
            startup_sector=input_data.sector,
            startup_stage=input_data.stage,
            raise_amount_usd=input_data.raise_amount_usd,
            investor_profiles=input_data.investor_profiles,
        )

        routing, matching = await asyncio.gather(routing_task, matching_task)

        return PipelineOutput(
            startup_id=input_data.startup_id,
            extracted_docs=extracted_docs,
            routing=routing,
            investor_matching=matching,
            recommended_desks=[d.desk_code for d in routing.recommended_desks],
            compliance_gaps=routing.compliance_gaps,
            summary=routing.summary,
            confidence=combined.confidence,
        )
