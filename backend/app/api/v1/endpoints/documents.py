from fastapi import APIRouter, Depends, Form, Header, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select

from app.core.access import get_owned_document, get_owned_startup
from app.core.config import settings
from app.core.database import get_db
from app.core.dependencies import (
    get_current_user,
    get_current_verified_user,
    get_optional_current_user,
)
from app.models.document import Document, DocumentType, DocumentStatus
from app.models.user import User
from app.schemas.document import DocumentOut
from app.services import audit
from app.services.storage import storage_service
from app.workers.tasks import analyze_document_task
from typing import List

router = APIRouter(prefix="/documents", tags=["documents"])

_MAX_UPLOAD_BYTES = settings.MAX_UPLOAD_SIZE_MB * 1024 * 1024


def _validate_upload(mime_type: str, file_size_bytes: int) -> None:
    """Reject unsupported file types and oversized payloads before signing a URL."""
    if mime_type not in settings.ALLOWED_MIME_TYPES:
        raise HTTPException(
            status_code=status.HTTP_415_UNSUPPORTED_MEDIA_TYPE,
            detail=f"Unsupported file type '{mime_type}'.",
        )
    if file_size_bytes <= 0:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
            detail="file_size_bytes must be greater than zero.",
        )
    if file_size_bytes > _MAX_UPLOAD_BYTES:
        raise HTTPException(
            status_code=status.HTTP_413_REQUEST_ENTITY_TOO_LARGE,
            detail=f"File exceeds the {settings.MAX_UPLOAD_SIZE_MB} MB limit.",
        )


@router.get("/", response_model=List[DocumentOut])
async def list_documents(
    startup_id: str,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    await get_owned_startup(startup_id, current_user, db)
    result = await db.execute(
        select(Document)
        .where(Document.startup_id == startup_id)
        .order_by(Document.created_at.desc())
    )
    return result.scalars().all()


@router.post("/request-upload-url", status_code=status.HTTP_201_CREATED)
async def request_upload_url(
    startup_id: str = Form(...),
    doc_type: DocumentType = Form(...),
    file_name: str = Form(...),
    mime_type: str = Form(...),
    file_size_bytes: int = Form(...),
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_verified_user),
):
    """
    Mobile client calls this first. Returns a presigned S3 PUT URL.
    The client uploads the file directly to S3, then calls /confirm-upload.
    This avoids routing large files through the API server.
    """
    await get_owned_startup(startup_id, current_user, db, for_write=True)
    _validate_upload(mime_type, file_size_bytes)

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
    await audit.record(
        db,
        action="document.upload_requested",
        actor_id=current_user.id,
        startup_id=startup_id,
        resource_type="document",
        resource_id=doc.id,
        details={"doc_type": doc_type.value, "file_name": file_name},
    )

    return {"document_id": doc.id, "presigned_url": presigned_url, "s3_key": s3_key}


@router.post("/{document_id}/confirm-upload")
async def confirm_upload(
    document_id: str,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_verified_user),
):
    """Called after the client successfully PUTs the file to S3. Enqueues AI analysis."""
    doc = await get_owned_document(document_id, current_user, db)

    if doc.status != DocumentStatus.UPLOADED:
        return {"document_id": document_id, "status": doc.status}

    doc.status = DocumentStatus.QUEUED
    await db.flush()

    try:
        analyze_document_task.delay(document_id)
    except Exception as exc:  # broker unavailable
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Analysis queue is unavailable. Please try again shortly.",
        ) from exc

    await audit.record(
        db,
        action="document.upload_confirmed",
        actor_id=current_user.id,
        startup_id=doc.startup_id,
        resource_type="document",
        resource_id=document_id,
    )
    return {"document_id": document_id, "status": doc.status}


@router.get("/{document_id}", response_model=DocumentOut)
async def get_document(
    document_id: str,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    return await get_owned_document(document_id, current_user, db)


@router.get("/{document_id}/download-url")
async def get_download_url(
    document_id: str,
    x_internal_key: str | None = Header(default=None),
    db: AsyncSession = Depends(get_db),
    current_user: User | None = Depends(get_optional_current_user),
):
    """Return a short-lived presigned download URL.

    Accessible either to the internal AI service (via the shared
    ``X-Internal-Key``) or to the document's owning founder / an admin.
    """
    is_internal = bool(settings.AI_AGENT_API_KEY) and x_internal_key == settings.AI_AGENT_API_KEY
    if not is_internal and current_user is None:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Authentication required.",
            headers={"WWW-Authenticate": "Bearer"},
        )

    doc = await db.get(Document, document_id)
    if not doc:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Document not found")

    if not is_internal:
        await get_owned_document(document_id, current_user, db)

    url = storage_service.presigned_download_url(doc.s3_key)
    return {"url": url}
