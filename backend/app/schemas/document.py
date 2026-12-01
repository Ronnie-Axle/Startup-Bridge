from pydantic import BaseModel, Field
from typing import Optional, List, Dict, Any
from datetime import datetime
from app.models.document import DocumentType, DocumentStatus


class DocumentUploadResponse(BaseModel):
    id: str
    startup_id: str
    doc_type: DocumentType
    file_name: str
    file_size_bytes: int
    mime_type: str
    status: DocumentStatus
    presigned_url: Optional[str] = None
    created_at: datetime

    class Config:
        from_attributes = True


class DocumentOut(BaseModel):
    id: str
    startup_id: str
    doc_type: DocumentType
    file_name: str
    file_size_bytes: int
    status: DocumentStatus
    ai_summary: Optional[str]
    ai_flags: Optional[Dict[str, Any]]
    is_verified: bool
    created_at: datetime
    updated_at: datetime

    class Config:
        from_attributes = True


class DocumentAnalysisResult(BaseModel):
    document_id: str
    summary: str
    flags: list[str]
    recommended_desk: Optional[str]
    confidence: float
    raw_extraction: Optional[dict] = None
