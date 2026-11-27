from celery import Celery
from app.core.config import settings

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
    task_routes={
        "app.workers.tasks.analyze_document_task": {"queue": "ai_analysis"},
        "app.workers.tasks.run_compliance_check": {"queue": "compliance"},
        "app.workers.tasks.match_investors": {"queue": "matching"},
    },
)


@celery_app.task(bind=True, max_retries=3, default_retry_delay=30)
def analyze_document_task(self, document_id: str):
    """
    Fetches the document from S3, calls the AI Agent Service for extraction
    and desk routing, then writes results back to the database.
    """
    import httpx
    import asyncio
    from sqlalchemy.ext.asyncio import AsyncSession

    try:
        response = httpx.post(
            f"{settings.AI_AGENT_SERVICE_URL}/analyze/document",
            json={"document_id": document_id},
            headers={"X-API-Key": settings.AI_AGENT_API_KEY},
            timeout=120,
        )
        response.raise_for_status()
        return response.json()
    except Exception as exc:
        raise self.retry(exc=exc)


@celery_app.task(bind=True, max_retries=3, default_retry_delay=60)
def run_compliance_check(self, startup_id: str):
    """Full compliance sweep after all required documents are present."""
    import httpx

    try:
        response = httpx.post(
            f"{settings.AI_AGENT_SERVICE_URL}/analyze",
            json={"startup_id": startup_id},
            headers={"X-API-Key": settings.AI_AGENT_API_KEY},
            timeout=180,
        )
        response.raise_for_status()
        return response.json()
    except Exception as exc:
        raise self.retry(exc=exc)


@celery_app.task
def match_investors(startup_id: str):
    """Run investor matching pipeline after compliance analysis completes."""
    import httpx

    response = httpx.post(
        f"{settings.AI_AGENT_SERVICE_URL}/match/investors",
        json={"startup_id": startup_id},
        headers={"X-API-Key": settings.AI_AGENT_API_KEY},
        timeout=120,
    )
    response.raise_for_status()
    return response.json()
