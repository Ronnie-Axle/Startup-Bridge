from pydantic import BaseModel, Field, HttpUrl
from typing import Optional, List
from datetime import datetime
from app.models.startup import StartupStage, ComplianceStatus


class StartupCreate(BaseModel):
    name: str = Field(..., min_length=2, max_length=255)
    sector: str = Field(..., min_length=2, max_length=100)
    stage: StartupStage = StartupStage.IDEA
    description: Optional[str] = None
    website: Optional[str] = None
    district: str = "Kampala"
    registration_number: Optional[str] = None


class StartupUpdate(BaseModel):
    name: Optional[str] = None
    sector: Optional[str] = None
    stage: Optional[StartupStage] = None
    description: Optional[str] = None
    website: Optional[str] = None
    district: Optional[str] = None


class StartupOut(BaseModel):
    id: str
    name: str
    sector: str
    stage: StartupStage
    description: Optional[str]
    website: Optional[str]
    district: str
    country: str
    founder_id: str
    compliance_status: ComplianceStatus
    assigned_desks: List[str]
    created_at: datetime
    updated_at: datetime

    class Config:
        from_attributes = True


class StartupAnalysisRequest(BaseModel):
    startup_id: str
    force_reanalysis: bool = False


class StartupAnalysisResult(BaseModel):
    startup_id: str
    recommended_desks: List[str]
    compliance_gaps: List[str]
    investor_match_scores: dict
    summary: str
    confidence: float
