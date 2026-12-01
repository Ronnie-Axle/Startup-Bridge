from celery import Celery

import httpx

from app.core.config import settings
from app.models.document import Document, DocumentStatus
from app.services import audit

celery_app = Celery(
    "startup_bridge",
    broker=settings.CELERY_BROKER_URL,
    backend=settings.CELERY_RESULT_BACKEND,
)

celery_app.conf.update(
    task_serializer="json",
    accept_content=["json"],
    result_serializer="json",
    timezone="Africa/Kampala",
    enable_utc=True,
    # Fail fast when the broker is unreachable so API requests that enqueue
    # work return 503 promptly instead of blocking on connection retries.
    broker_connection_retry_on_startup=True,
    broker_connection_retry=False,
    broker_connection_max_retries=1,
    broker_connection_timeout=5,
    task_publish_retry=False,
    task_routes={
        "app.workers.tasks.analyze_document_task": {"queue": "ai_analysis"},
        "app.workers.tasks.run_compliance_check": {"queue": "compliance"},
        "app.workers.tasks.match_investors": {"queue": "matching"},
    },
)


async def _analyze_document(document_id: str, db) -> dict:
    """Fetch the document, call the AI service for extraction, then persist the
    results back onto the Document row."""
    doc = await db.get(Document, document_id)
    if not doc:
        return {"document_id": document_id, "status": "not_found"}

    doc.status = DocumentStatus.ANALYZING
    await db.flush()

    try:
        async with httpx.AsyncClient(timeout=180.0) as client:
            response = await client.post(
                f"{settings.AI_AGENT_SERVICE_URL}/analyze/document",
                json={
                    "document_id": doc.id,
                    "s3_key": doc.s3_key,
                    "mime_type": doc.mime_type,
                    "startup_id": doc.startup_id,
                },
                headers={"X-API-Key": settings.AI_AGENT_API_KEY},
            )
            response.raise_for_status()
            result = response.json()
    except Exception:
        doc.status = DocumentStatus.FAILED
        await db.flush()
        raise

    doc.ai_summary = result.get("summary")
    doc.ai_flags = {k: v for k, v in result.items() if k != "summary"}
    doc.status = DocumentStatus.ANALYZED
    await audit.record(
        db,
        action="document.analyzed",
        startup_id=doc.startup_id,
        resource_type="document",
        resource_id=doc.id,
        details={"confidence": result.get("confidence")},
    )
    await db.flush()
    return {"document_id": document_id, "status": DocumentStatus.ANALYZED.value}


@celery_app.task(bind=True, max_retries=3, default_retry_delay=30)
def analyze_document_task(self, document_id: str):
    from app.workers.db import run_with_session

    try:
        return run_with_session(lambda db: _analyze_document(document_id, db))
    except Exception as exc:
        raise self.retry(exc=exc)


@celery_app.task(bind=True, max_retries=3, default_retry_delay=60)
def run_compliance_check(self, startup_id: str):
    """Full compliance sweep: extraction + desk routing + investor matching."""
    from app.services.compliance_service import compliance_service
    from app.workers.db import run_with_session

    try:
        return run_with_session(lambda db: compliance_service.run_analysis(startup_id, db))
    except Exception as exc:
        raise self.retry(exc=exc)


@celery_app.task(bind=True, max_retries=3, default_retry_delay=60)
def match_investors(self, startup_id: str):
    """Run investor matching alone after compliance analysis completes."""
    from app.services.compliance_service import compliance_service
    from app.workers.db import run_with_session

    try:
        return run_with_session(lambda db: compliance_service.run_matching_only(startup_id, db))
    except Exception as exc:
        raise self.retry(exc=exc)
