from fastapi import APIRouter, Depends, File, HTTPException, Query, UploadFile, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select

from app.core.access import get_owned_startup
from app.core.config import settings
from app.core.database import get_db
from app.core.dependencies import get_current_user, get_current_verified_user
from app.models.compliance import ComplianceCheck, ConnectionRequest, InvestorMatch, CheckResult
from app.models.document import Document, DocumentStatus
from app.models.startup import Startup
from app.models.user import User, UserRole
from app.schemas.startup import (
    AnalysisStatusResponse,
    AnalysisTriggerResponse,
    StartupCreate,
    StartupUpdate,
    StartupOut,
)
from app.services import audit
from app.services.media import media_service
from typing import List

router = APIRouter(prefix="/startups", tags=["startups"])

_MAX_IMAGE_BYTES = settings.MAX_IMAGE_SIZE_MB * 1024 * 1024


async def _get_my_startup(db: AsyncSession, user: User) -> Startup:
    """Return the founder's most recent startup, or 404 if none exists."""
    result = await db.execute(
        select(Startup)
        .where(Startup.founder_id == user.id)
        .order_by(Startup.created_at.desc())
        .limit(1)
    )
    startup = result.scalars().first()
    if not startup:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="You have not created a startup yet.",
        )
    return startup


@router.post("/", response_model=StartupOut, status_code=status.HTTP_201_CREATED)
async def create_startup(
    payload: StartupCreate,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_verified_user),
):
    startup = Startup(**payload.model_dump(), founder_id=current_user.id)
    db.add(startup)
    await db.flush()
    await audit.record(
        db,
        action="startup.created",
        actor_id=current_user.id,
        startup_id=startup.id,
        resource_type="startup",
        resource_id=startup.id,
        details={"name": startup.name, "sector": startup.sector},
    )
    return startup


@router.get("/", response_model=List[StartupOut])
async def list_startups(
    sector: str | None = None,
    stage: str | None = None,
    q: str | None = None,
    skip: int = Query(0, ge=0),
    limit: int = Query(20, ge=1, le=100),
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    query = select(Startup)
    # Founders only see their own startups; investors/admins browse the marketplace.
    if current_user.role == UserRole.FOUNDER:
        query = query.where(Startup.founder_id == current_user.id)
    if sector:
        query = query.where(Startup.sector == sector)
    if stage:
        query = query.where(Startup.stage == stage)
    if q:
        query = query.where(Startup.name.ilike(f"%{q}%"))
    query = query.order_by(Startup.created_at.desc()).offset(skip).limit(limit)

    result = await db.execute(query)
    return result.scalars().all()


@router.get("/me", response_model=StartupOut)
async def get_my_startup(
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """Return the calling founder's primary startup (used by the profile screen)."""
    return await _get_my_startup(db, current_user)


@router.get("/me/dashboard")
async def get_my_dashboard(
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """Aggregated founder dashboard: compliance, documents, investors, activity."""
    startup = await _get_my_startup(db, current_user)

    checks = (
        await db.execute(
            select(ComplianceCheck).where(ComplianceCheck.startup_id == startup.id)
        )
    ).scalars().all()
    checks_total = len(checks)
    checks_passed = sum(1 for c in checks if c.result == CheckResult.PASS)
    checks_failed = sum(1 for c in checks if c.result == CheckResult.FAIL)

    documents = (
        await db.execute(
            select(Document)
            .where(Document.startup_id == startup.id)
            .order_by(Document.created_at.desc())
        )
    ).scalars().all()

    match_count = len(
        (
            await db.execute(
                select(InvestorMatch.id).where(InvestorMatch.startup_id == startup.id)
            )
        ).all()
    )
    open_requests = len(
        (
            await db.execute(
                select(ConnectionRequest.id).where(
                    ConnectionRequest.startup_id == startup.id,
                    ConnectionRequest.status == "sent",
                )
            )
        ).all()
    )

    if checks_total:
        readiness = round(checks_passed / checks_total, 2)
    elif documents:
        analyzed = sum(1 for d in documents if d.status == DocumentStatus.ANALYZED)
        readiness = round(analyzed / len(documents), 2)
    else:
        readiness = 0.0

    activity = [
        {
            "kind": "document",
            "title": f"{d.doc_type.value.replace('_', ' ').title()} "
            + ("analyzed" if d.status == DocumentStatus.ANALYZED else "uploaded"),
            "subtitle": d.file_name,
            "at": d.updated_at.isoformat() if d.updated_at else None,
        }
        for d in documents[:5]
    ]

    return {
        "startup": StartupOut.model_validate(startup).model_dump(mode="json"),
        "compliance": {
            "status": startup.compliance_status.value,
            "assigned_desks": startup.assigned_desks or [],
            "readiness": readiness,
            "checks_total": checks_total,
            "checks_passed": checks_passed,
            "checks_failed": checks_failed,
            "active_filings": len(startup.assigned_desks or []),
            "actions_needed": checks_failed,
        },
        "documents": {
            "total": len(documents),
            "analyzed": sum(1 for d in documents if d.status == DocumentStatus.ANALYZED),
            "pending": sum(
                1
                for d in documents
                if d.status in (DocumentStatus.UPLOADED, DocumentStatus.QUEUED, DocumentStatus.ANALYZING)
            ),
            "failed": sum(1 for d in documents if d.status == DocumentStatus.FAILED),
            "recent": [
                {
                    "id": d.id,
                    "doc_type": d.doc_type.value,
                    "file_name": d.file_name,
                    "status": d.status.value,
                    "created_at": d.created_at.isoformat() if d.created_at else None,
                }
                for d in documents[:5]
            ],
        },
        "investors": {"matched": match_count, "open_requests": open_requests},
        "activity": activity,
    }


@router.post("/{startup_id}/logo", response_model=StartupOut)
async def upload_logo(
    startup_id: str,
    file: UploadFile = File(...),
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_verified_user),
):
    """Upload / replace the startup's profile photo (logo)."""
    startup = await get_owned_startup(startup_id, current_user, db, for_write=True)

    extension = media_service.image_extension(file.content_type)
    if not extension:
        raise HTTPException(
            status_code=status.HTTP_415_UNSUPPORTED_MEDIA_TYPE,
            detail="Unsupported image type. Please upload a PNG, JPEG, WEBP or GIF.",
        )

    content = await file.read()
    if not content:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
            detail="The uploaded file is empty.",
        )
    if len(content) > _MAX_IMAGE_BYTES:
        raise HTTPException(
            status_code=status.HTTP_413_REQUEST_ENTITY_TOO_LARGE,
            detail=f"Image exceeds the {settings.MAX_IMAGE_SIZE_MB} MB limit.",
        )

    logo_url = media_service.save_bytes(content, f"startups/{startup_id}/logo", extension)
    startup.logo_url = logo_url
    await db.flush()
    await audit.record(
        db,
        action="startup.logo_updated",
        actor_id=current_user.id,
        startup_id=startup_id,
        resource_type="startup",
        resource_id=startup_id,
        details={"logo_url": logo_url},
    )
    return startup


@router.get("/{startup_id}/checks")
async def list_compliance_checks(
    startup_id: str,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """Founder-facing list of individual compliance checks for a startup."""
    await get_owned_startup(startup_id, current_user, db)
    checks = (
        await db.execute(
            select(ComplianceCheck)
            .where(ComplianceCheck.startup_id == startup_id)
            .order_by(ComplianceCheck.created_at.desc())
        )
    ).scalars().all()
    return [
        {
            "id": c.id,
            "regulatory_desk": c.regulatory_desk,
            "check_name": c.check_name,
            "result": c.result.value,
            "details": c.details,
            "recommendations": c.recommendations or [],
            "created_at": c.created_at.isoformat() if c.created_at else None,
        }
        for c in checks
    ]


@router.get("/{startup_id}/connection-requests")
async def list_connection_requests(
    startup_id: str,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """Investor-initiated connection requests received by a startup (founder view)."""
    await get_owned_startup(startup_id, current_user, db)
    requests = (
        await db.execute(
            select(ConnectionRequest)
            .where(ConnectionRequest.startup_id == startup_id)
            .order_by(ConnectionRequest.created_at.desc())
        )
    ).scalars().all()
    return [
        {
            "id": r.id,
            "startup_id": r.startup_id,
            "investor_id": r.investor_id,
            "interest_type": r.interest_type,
            "message": r.message,
            "status": r.status,
            "created_at": r.created_at.isoformat() if r.created_at else None,
        }
        for r in requests
    ]


@router.get("/{startup_id}", response_model=StartupOut)
async def get_startup(
    startup_id: str,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    startup = await db.get(Startup, startup_id)
    if not startup:
        raise HTTPException(status_code=404, detail="Startup not found")
    return startup


@router.patch("/{startup_id}", response_model=StartupOut)
async def update_startup(
    startup_id: str,
    payload: StartupUpdate,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_verified_user),
):
    startup = await get_owned_startup(startup_id, current_user, db, for_write=True)
    for field, value in payload.model_dump(exclude_none=True).items():
        setattr(startup, field, value)
    await db.flush()
    await audit.record(
        db,
        action="startup.updated",
        actor_id=current_user.id,
        startup_id=startup_id,
        resource_type="startup",
        resource_id=startup_id,
        details={"fields": list(payload.model_dump(exclude_none=True).keys())},
    )
    return startup


@router.post(
    "/{startup_id}/analyze",
    response_model=AnalysisTriggerResponse,
    status_code=status.HTTP_202_ACCEPTED,
)
async def trigger_analysis(
    startup_id: str,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_verified_user),
):
    """Enqueue a full compliance + investor-matching analysis.

    The work runs asynchronously; poll ``GET /startups/{id}/analysis`` for the result.
    """
    await get_owned_startup(startup_id, current_user, db, for_write=True)

    from app.workers.tasks import run_compliance_check

    try:
        task = run_compliance_check.delay(startup_id)
    except Exception as exc:  # broker unavailable
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Analysis queue is unavailable. Please try again shortly.",
        ) from exc

    await audit.record(
        db,
        action="startup.analysis_requested",
        actor_id=current_user.id,
        startup_id=startup_id,
        resource_type="startup",
        resource_id=startup_id,
    )
    return AnalysisTriggerResponse(startup_id=startup_id, status="queued", task_id=task.id)


@router.get("/{startup_id}/analysis", response_model=AnalysisStatusResponse)
async def get_analysis_status(
    startup_id: str,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    startup = await get_owned_startup(startup_id, current_user, db)
    return AnalysisStatusResponse(
        startup_id=startup_id,
        compliance_status=startup.compliance_status,
        assigned_desks=startup.assigned_desks or [],
        analysis=startup.ai_analysis_result,
    )


@router.get("/{startup_id}/compliance")
async def get_compliance_status(
    startup_id: str,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    startup = await get_owned_startup(startup_id, current_user, db)
    return {
        "startup_id": startup_id,
        "compliance_status": startup.compliance_status,
        "assigned_desks": startup.assigned_desks or [],
        "ai_analysis_result": startup.ai_analysis_result,
    }
