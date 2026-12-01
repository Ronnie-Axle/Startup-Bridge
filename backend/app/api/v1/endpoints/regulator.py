from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy import String, cast, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_db
from app.core.dependencies import require_role
from app.models.compliance import ComplianceCheck
from app.models.document import Document
from app.models.startup import ComplianceStatus, Startup
from app.models.user import User, UserRole
from app.schemas.regulator import (
    CheckUpdateRequest,
    ComplianceCheckOut,
    RegulatorStartupOut,
    StartupDecisionRequest,
)
from app.services import audit, notifications
from app.services.compliance_service import compliance_service

router = APIRouter(prefix="/regulator", tags=["regulator"])

_REVIEW_STATUSES = (ComplianceStatus.IN_REVIEW, ComplianceStatus.ACTION_REQUIRED)


def _caller_desk(user: User) -> str | None:
    """A regulator is scoped to their own desk; admins are unscoped."""
    if user.role == UserRole.REGULATOR and user.regulatory_desk:
        return user.regulatory_desk
    return None


def _ensure_desk_access(user: User, desks: list[str]) -> None:
    desk = _caller_desk(user)
    if desk and desk not in (desks or []):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail=f"This startup is not assigned to your desk ({desk}).",
        )


async def _load_startup(startup_id: str, db: AsyncSession) -> Startup:
    startup = await db.get(Startup, startup_id)
    if not startup:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Startup not found")
    return startup


@router.get("/startups", response_model=list[RegulatorStartupOut])
async def list_review_queue(
    compliance_status: ComplianceStatus | None = None,
    skip: int = Query(0, ge=0),
    limit: int = Query(20, ge=1, le=100),
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(require_role(UserRole.REGULATOR, UserRole.ADMIN)),
):
    """Startups awaiting regulatory review, optionally filtered by status.

    Regulators only see startups routed to their own desk.
    """
    query = select(Startup)
    if compliance_status:
        query = query.where(Startup.compliance_status == compliance_status)
    else:
        query = query.where(Startup.compliance_status.in_(_REVIEW_STATUSES))

    desk = _caller_desk(current_user)
    if desk:
        query = query.where(cast(Startup.assigned_desks, String).like(f'%"{desk}"%'))

    query = query.order_by(Startup.updated_at.desc()).offset(skip).limit(limit)
    result = await db.execute(query)
    return result.scalars().all()


@router.get("/startups/{startup_id}")
async def get_startup_for_review(
    startup_id: str,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(require_role(UserRole.REGULATOR, UserRole.ADMIN)),
):
    """Full review view of a startup: profile, documents and desk checks."""
    startup = await _load_startup(startup_id, db)
    _ensure_desk_access(current_user, startup.assigned_desks)

    checks_result = await db.execute(
        select(ComplianceCheck)
        .where(ComplianceCheck.startup_id == startup_id)
        .order_by(ComplianceCheck.regulatory_desk)
    )
    docs_result = await db.execute(
        select(Document)
        .where(Document.startup_id == startup_id)
        .order_by(Document.created_at.desc())
    )

    await audit.record(
        db,
        action="regulator.startup_viewed",
        actor_id=current_user.id,
        startup_id=startup_id,
        resource_type="startup",
        resource_id=startup_id,
    )

    return {
        "startup": RegulatorStartupOut.model_validate(startup),
        "checks": [ComplianceCheckOut.model_validate(c) for c in checks_result.scalars().all()],
        "documents": [
            {
                "id": doc.id,
                "doc_type": doc.doc_type.value,
                "file_name": doc.file_name,
                "status": doc.status.value,
                "is_verified": doc.is_verified,
            }
            for doc in docs_result.scalars().all()
        ],
    }


@router.get("/startups/{startup_id}/checks", response_model=list[ComplianceCheckOut])
async def list_startup_checks(
    startup_id: str,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(require_role(UserRole.REGULATOR, UserRole.ADMIN)),
):
    startup = await _load_startup(startup_id, db)
    _ensure_desk_access(current_user, startup.assigned_desks)

    query = select(ComplianceCheck).where(ComplianceCheck.startup_id == startup_id)
    desk = _caller_desk(current_user)
    if desk:
        query = query.where(ComplianceCheck.regulatory_desk == desk)
    query = query.order_by(ComplianceCheck.regulatory_desk)

    result = await db.execute(query)
    return result.scalars().all()


@router.patch("/checks/{check_id}", response_model=ComplianceCheckOut)
async def update_check(
    check_id: str,
    payload: CheckUpdateRequest,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(require_role(UserRole.REGULATOR, UserRole.ADMIN)),
):
    """Record a desk-level compliance finding (pass / fail / warning)."""
    check = await db.get(ComplianceCheck, check_id)
    if not check:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Check not found")

    desk = _caller_desk(current_user)
    if desk and check.regulatory_desk != desk:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail=f"This check belongs to desk '{check.regulatory_desk}', not yours.",
        )

    check.result = payload.result
    check.reviewed_by = current_user.id
    if payload.recommendations is not None:
        check.recommendations = payload.recommendations
    if payload.notes:
        note = f"[{current_user.full_name}] {payload.notes}"
        check.details = f"{check.details}\n{note}".strip() if check.details else note

    await db.flush()
    await audit.record(
        db,
        action="regulator.check_updated",
        actor_id=current_user.id,
        startup_id=check.startup_id,
        resource_type="compliance_check",
        resource_id=check.id,
        details={"result": payload.result.value, "desk": check.regulatory_desk},
    )
    return check


@router.post("/startups/{startup_id}/decision")
async def decide_startup(
    startup_id: str,
    payload: StartupDecisionRequest,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(require_role(UserRole.REGULATOR, UserRole.ADMIN)),
):
    """Apply a final regulatory decision to a startup and notify its founder."""
    startup = await _load_startup(startup_id, db)
    _ensure_desk_access(current_user, startup.assigned_desks)

    if payload.decision == "approve":
        await compliance_service.mark_compliant(startup_id, db)
        new_status = ComplianceStatus.COMPLIANT
    elif payload.decision == "reject":
        await compliance_service.mark_non_compliant(startup_id, db)
        new_status = ComplianceStatus.NON_COMPLIANT
    else:  # request_action
        await compliance_service.request_action(startup_id, db)
        new_status = ComplianceStatus.ACTION_REQUIRED

    await audit.record(
        db,
        action="regulator.decision_recorded",
        actor_id=current_user.id,
        startup_id=startup_id,
        resource_type="startup",
        resource_id=startup_id,
        details={"decision": payload.decision, "status": new_status.value},
    )

    founder = await db.get(User, startup.founder_id)
    if founder:
        await notifications.send_compliance_status_email(
            founder.email,
            startup.name,
            new_status.value,
            payload.notes or f"Decision recorded by {current_user.organisation or current_user.full_name}.",
        )

    return {
        "startup_id": startup_id,
        "decision": payload.decision,
        "compliance_status": new_status,
    }
