"""
AI Agent Service — FastAPI micro-service
Runs separately from the main backend on port 8001.
Called by the backend via internal HTTP.
"""
from fastapi import FastAPI, HTTPException, Header, Depends
from pydantic import BaseModel
from typing import Optional, List
from pipelines.analysis_pipeline import AnalysisPipeline, PipelineInput
from agents.document_extractor import DocumentExtractorAgent
import os
import httpx

API_KEY = os.environ.get("AI_AGENT_API_KEY", "")

app = FastAPI(title="Startup-Bridge AI Agent Service", version="1.0.0")
pipeline = AnalysisPipeline()
extractor = DocumentExtractorAgent()


def verify_api_key(x_api_key: str = Header(...)):
    if x_api_key != API_KEY:
        raise HTTPException(status_code=403, detail="Invalid API key")


class DocumentAnalysisRequest(BaseModel):
    document_id: str
    # Backend provides the S3 key so the agent can fetch the file
    s3_key: str
    mime_type: str
    startup_id: str


class StartupAnalysisRequest(BaseModel):
    startup_id: str
    startup_description: str = ""
    sector: str = "general"
    stage: str = "idea"
    raise_amount_usd: Optional[int] = None
    document_s3_keys: List[dict] = []  # [{s3_key, mime_type}]
    investor_profiles: List[dict] = []


@app.post("/analyze/document", dependencies=[Depends(verify_api_key)])
async def analyze_document(req: DocumentAnalysisRequest):
    """Extract structured data from a single document."""
    # Fetch from internal backend S3 proxy endpoint
    async with httpx.AsyncClient() as client:
        backend_url = os.environ.get("BACKEND_URL", "http://backend:8000")
        resp = await client.get(
            f"{backend_url}/api/v1/documents/{req.document_id}/download-url",
            headers={"X-Internal-Key": os.environ.get("AI_AGENT_API_KEY", "")},
        )
        resp.raise_for_status()
        download_url = resp.json()["url"]
        file_resp = await client.get(download_url)
        file_bytes = file_resp.content

    result = await extractor.analyze(file_bytes, req.mime_type)
    return result.model_dump()


@app.post("/analyze", dependencies=[Depends(verify_api_key)])
async def run_full_analysis(req: StartupAnalysisRequest):
    """Full startup analysis: extraction + compliance routing + investor matching."""
    # Fetch document bytes
    documents = []
    async with httpx.AsyncClient() as client:
        backend_url = os.environ.get("BACKEND_URL", "http://backend:8000")
        for doc_ref in req.document_s3_keys:
            resp = await client.get(
                f"{backend_url}/api/v1/documents/{doc_ref['document_id']}/download-url",
                headers={"X-Internal-Key": os.environ.get("AI_AGENT_API_KEY", "")},
            )
            resp.raise_for_status()
            url = resp.json()["url"]
            file_resp = await client.get(url)
            documents.append({
                "file_bytes": file_resp.content,
                "mime_type": doc_ref["mime_type"],
                "doc_type": doc_ref.get("doc_type", "other"),
            })

    input_data = PipelineInput(
        startup_id=req.startup_id,
        startup_description=req.startup_description,
        sector=req.sector,
        stage=req.stage,
        raise_amount_usd=req.raise_amount_usd,
        documents=documents,
        investor_profiles=req.investor_profiles,
    )

    result = await pipeline.run(input_data)
    return result.model_dump()


@app.post("/match/investors", dependencies=[Depends(verify_api_key)])
async def match_investors(req: StartupAnalysisRequest):
    """Run investor matching only (no document extraction)."""
    from agents.investor_matcher import InvestorMatcherAgent
    matcher = InvestorMatcherAgent()
    result = await matcher.match(
        startup_id=req.startup_id,
        startup_description=req.startup_description,
        startup_sector=req.sector,
        startup_stage=req.stage,
        raise_amount_usd=req.raise_amount_usd,
        investor_profiles=req.investor_profiles,
    )
    return result.model_dump()


@app.get("/health")
def health():
    return {"status": "ok"}
