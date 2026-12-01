from pydantic import BaseModel, Field
from typing import Optional, List, Dict, Any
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
    raise_amount_usd: Optional[int] = Field(default=None, ge=0)


class StartupUpdate(BaseModel):
    name: Optional[str] = None
    sector: Optional[str] = None
    stage: Optional[StartupStage] = None
    description: Optional[str] = None
    website: Optional[str] = None
    district: Optional[str] = None
    registration_number: Optional[str] = None
    raise_amount_usd: Optional[int] = Field(default=None, ge=0)
    # Profile / charter fields
    tagline: Optional[str] = Field(default=None, max_length=255)
    legal_status: Optional[str] = Field(default=None, max_length=50)
    tin_number: Optional[str] = Field(default=None, max_length=50)
    logo_url: Optional[str] = Field(default=None, max_length=512)
    status_label: Optional[str] = Field(default=None, max_length=100)
    status_note: Optional[str] = Field(default=None, max_length=255)
    founded_year: Optional[int] = Field(default=None, ge=1900, le=2100)
    team_size: Optional[int] = Field(default=None, ge=0)
    use_of_funds: Optional[str] = None
    kpi_targets: Optional[List[Dict[str, Any]]] = None
    goals: Optional[List[Dict[str, Any]]] = None
    stakeholders: Optional[List[Dict[str, Any]]] = None


class StartupOut(BaseModel):
    id: str
    name: str
    sector: str
    stage: StartupStage
    description: Optional[str] = None
    website: Optional[str] = None
    district: str
    country: str
    registration_number: Optional[str] = None
    raise_amount_usd: Optional[int] = None
    founder_id: str
    compliance_status: ComplianceStatus
    assigned_desks: List[str] = []
    # Profile / charter fields
    tagline: Optional[str] = None
    legal_status: Optional[str] = None
    tin_number: Optional[str] = None
    logo_url: Optional[str] = None
    status_label: Optional[str] = None
    status_note: Optional[str] = None
    founded_year: Optional[int] = None
    team_size: Optional[int] = None
    use_of_funds: Optional[str] = None
    kpi_targets: List[Dict[str, Any]] = []
    goals: List[Dict[str, Any]] = []
    stakeholders: List[Dict[str, Any]] = []
    created_at: datetime
    updated_at: datetime

    class Config:
        from_attributes = True


class AnalysisTriggerResponse(BaseModel):
    startup_id: str
    status: str
    task_id: Optional[str] = None


class AnalysisStatusResponse(BaseModel):
    startup_id: str
    compliance_status: ComplianceStatus
    assigned_desks: List[str]
    analysis: Optional[Dict[str, Any]] = None
