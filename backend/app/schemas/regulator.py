from pydantic import BaseModel, Field
from typing import List, Optional, Literal
from datetime import datetime

from app.models.compliance import CheckResult
from app.models.startup import ComplianceStatus, StartupStage


class ComplianceCheckOut(BaseModel):
    id: str
    startup_id: str
    regulatory_desk: str
    check_name: str
    result: CheckResult
    details: Optional[str]
    recommendations: List[str] = Field(default_factory=list)
    checked_by_agent: Optional[str]
    reviewed_by: Optional[str]
    created_at: datetime
    updated_at: datetime

    class Config:
        from_attributes = True


class CheckUpdateRequest(BaseModel):
    result: CheckResult
    recommendations: Optional[List[str]] = None
    notes: Optional[str] = Field(default=None, max_length=2000)


class StartupDecisionRequest(BaseModel):
    decision: Literal["approve", "reject", "request_action"]
    notes: Optional[str] = Field(default=None, max_length=2000)


class RegulatorStartupOut(BaseModel):
    id: str
    name: str
    sector: str
    stage: StartupStage
    district: str
    country: str
    compliance_status: ComplianceStatus
    assigned_desks: List[str]
    founder_id: str
    created_at: datetime
    updated_at: datetime

    class Config:
        from_attributes = True
