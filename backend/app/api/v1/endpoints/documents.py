from fastapi import APIRouter, Depends, HTTPException, UploadFile, File, Form, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from app.core.database import get_db
from app.core.dependencies import get_current_user
from app.models.document import Document, DocumentType, DocumentStatus
from app.models.user import User
from app.services.storage import storage_service
from app.workers.tasks import analyze_document_task
from app.schemas.document import DocumentUploadResponse, DocumentOut
from typing import List
import json

router = APIRouter(prefix="/documents", tags=["documents"])


@router.get("/", response_model=List[DocumentOut])
async def list_documents(
    startup_id: str,
    db: AsyncSession = Depends(get_db),
):
    result = await db.execute(
        select(Document)
        .where(Document.startup_id == startup_id)
        .order_by(Document.created_at.desc())
    )
    return result.scalars().all()


@router.post("/request-upload-url")
async def request_upload_url(
    startup_id: str = Form(...),
    doc_type: DocumentType = Form(...),
    file_name: str = Form(...),
    mime_type: str = Form(...),
    file_size_bytes: int = Form(...),
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """
    Mobile client calls this first. Returns a presigned S3 PUT URL.
    The client uploads the file directly to S3, then calls /confirm-upload.
    This avoids routing large files through the API server.
    """
    s3_key = storage_service.generate_key(startup_id, file_name, doc_type.value)
    presigned_url = storage_service.presigned_upload_url(s3_key, mime_type)

    doc = Document(
        startup_id=startup_id,
        uploaded_by=current_user.id,
        doc_type=doc_type,
        file_name=file_name,
        s3_key=s3_key,
        file_size_bytes=file_size_bytes,
        mime_type=mime_type,
        status=DocumentStatus.UPLOADED,
    )
    db.add(doc)
    await db.flush()

    return {"document_id": doc.id, "presigned_url": presigned_url, "s3_key": s3_key}


@router.post("/{document_id}/confirm-upload")
async def confirm_upload(document_id: str, db: AsyncSession = Depends(get_db)):
    """Called after the client successfully PUTs the file to S3. Enqueues AI analysis."""
    doc = await db.get(Document, document_id)
    if not doc:
        raise HTTPException(status_code=404, detail="Document not found")

    doc.status = DocumentStatus.QUEUED
    await db.flush()

    # Enqueue background analysis task
    analyze_document_task.delay(document_id)

    return {"document_id": document_id, "status": doc.status}


@router.get("/{document_id}", response_model=DocumentOut)
async def get_document(document_id: str, db: AsyncSession = Depends(get_db)):
    doc = await db.get(Document, document_id)
    if not doc:
        raise HTTPException(status_code=404, detail="Document not found")
    return doc


@router.get("/{document_id}/download-url")
async def get_download_url(document_id: str, db: AsyncSession = Depends(get_db)):
    doc = await db.get(Document, document_id)
    if not doc:
        raise HTTPException(status_code=404, detail="Document not found")
    url = storage_service.presigned_download_url(doc.s3_key)
    return {"url": url}
