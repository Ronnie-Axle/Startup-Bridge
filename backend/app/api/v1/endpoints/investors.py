from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from sqlalchemy.orm import selectinload
from pydantic import BaseModel, Field
from typing import List, Optional
from datetime import datetime

from app.core.access import get_owned_startup
from app.core.database import get_db
from app.core.dependencies import get_current_user, get_current_verified_user
from app.models.compliance import InvestorProfile, InvestorMatch, InvestorWatchlist, ConnectionRequest
from app.models.startup import Startup
from app.models.user import User, UserRole
from app.services import audit

router = APIRouter(prefix="/investors", tags=["investors"])

_VALID_MATCH_STATUSES = {"suggested", "contacted", "declined"}


class InvestorProfileCreate(BaseModel):
    investment_focus: List[str] = Field(default_factory=list)
    preferred_stages: List[str] = Field(default_factory=list)
    ticket_size_min_usd: Optional[int] = Field(default=None, ge=0)
    ticket_size_max_usd: Optional[int] = Field(default=None, ge=0)
    bio: Optional[str] = Field(default=None, max_length=2000)


class InvestorProfileUpdate(BaseModel):
    investment_focus: Optional[List[str]] = None
    preferred_stages: Optional[List[str]] = None
    ticket_size_min_usd: Optional[int] = Field(default=None, ge=0)
    ticket_size_max_usd: Optional[int] = Field(default=None, ge=0)
    bio: Optional[str] = Field(default=None, max_length=2000)
    is_active: Optional[bool] = None


class InvestorProfileOut(BaseModel):
    id: str
    user_id: str
    investment_focus: List[str]
    preferred_stages: List[str]
    ticket_size_min_usd: Optional[int]
    ticket_size_max_usd: Optional[int]
    portfolio_count: int
    bio: Optional[str]
    is_active: bool
    created_at: datetime
    updated_at: datetime

    class Config:
        from_attributes = True


class InvestorMatchOut(BaseModel):
    id: str
    startup_id: str
    investor_id: str
    match_score: float
    rationale: Optional[str]
    status: str
    investor_name: Optional[str] = None
    investment_focus: List[str] = Field(default_factory=list)
    preferred_stages: List[str] = Field(default_factory=list)
    ticket_size_min_usd: Optional[int] = None
    ticket_size_max_usd: Optional[int] = None


class MatchStatusUpdate(BaseModel):
    status: str = Field(..., description="One of: suggested, contacted, declined")


class MatchRefreshResponse(BaseModel):
    startup_id: str
    status: str
    task_id: Optional[str] = None


async def _get_own_profile(db: AsyncSession, user: User) -> InvestorProfile | None:
    result = await db.execute(
        select(InvestorProfile).where(InvestorProfile.user_id == user.id)
    )
    return result.scalar_one_or_none()


@router.post("/profile", response_model=InvestorProfileOut, status_code=status.HTTP_201_CREATED)
async def create_investor_profile(
    payload: InvestorProfileCreate,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_verified_user),
):
    """Create the calling investor's profile. One profile per investor account."""
    if current_user.role != UserRole.INVESTOR:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Only investors may create an investor profile.",
        )
    if await _get_own_profile(db, current_user):
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Profile already exists.")

    profile = InvestorProfile(user_id=current_user.id, **payload.model_dump())
    db.add(profile)
    await db.flush()
    await audit.record(
        db,
        action="investor.profile_created",
        actor_id=current_user.id,
        resource_type="investor_profile",
        resource_id=profile.id,
    )
    return profile


@router.get("/profile/me", response_model=InvestorProfileOut)
async def get_my_investor_profile(
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    profile = await _get_own_profile(db, current_user)
    if not profile:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="No investor profile found.")
    return profile


@router.patch("/profile/me", response_model=InvestorProfileOut)
async def update_my_investor_profile(
    payload: InvestorProfileUpdate,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_verified_user),
):
    profile = await _get_own_profile(db, current_user)
    if not profile:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="No investor profile found.")

    changes = payload.model_dump(exclude_none=True)
    for field, value in changes.items():
        setattr(profile, field, value)
    await db.flush()
    await audit.record(
        db,
        action="investor.profile_updated",
        actor_id=current_user.id,
        resource_type="investor_profile",
        resource_id=profile.id,
        details={"fields": list(changes.keys())},
    )
    return profile


@router.get("/matches/{startup_id}", response_model=List[InvestorMatchOut])
async def get_matches_for_startup(
    startup_id: str,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """List investor matches for a startup. Visible to the owning founder and admins."""
    await get_owned_startup(startup_id, current_user, db)

    result = await db.execute(
        select(InvestorMatch)
        .options(selectinload(InvestorMatch.investor).selectinload(InvestorProfile.user))
        .where(InvestorMatch.startup_id == startup_id)
        .order_by(InvestorMatch.match_score.desc())
    )
    matches = result.scalars().all()
    return [
        {
            "id": match.id,
            "startup_id": match.startup_id,
            "investor_id": match.investor_id,
            "match_score": match.match_score,
            "rationale": match.rationale,
            "status": match.status,
            "investor_name": match.investor.user.full_name if match.investor.user else None,
            "investment_focus": match.investor.investment_focus or [],
            "preferred_stages": match.investor.preferred_stages or [],
            "ticket_size_min_usd": match.investor.ticket_size_min_usd,
            "ticket_size_max_usd": match.investor.ticket_size_max_usd,
        }
        for match in matches
    ]


@router.post(
    "/matches/{startup_id}/refresh",
    response_model=MatchRefreshResponse,
    status_code=status.HTTP_202_ACCEPTED,
)
async def refresh_matches(
    startup_id: str,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_verified_user),
):
    """Re-run investor matching for a startup (asynchronously)."""
    await get_owned_startup(startup_id, current_user, db, for_write=True)

    from app.workers.tasks import match_investors

    try:
        task = match_investors.delay(startup_id)
    except Exception as exc:  # broker unavailable
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Matching queue is unavailable. Please try again shortly.",
        ) from exc

    await audit.record(
        db,
        action="investor.matching_requested",
        actor_id=current_user.id,
        startup_id=startup_id,
        resource_type="startup",
        resource_id=startup_id,
    )
    return MatchRefreshResponse(startup_id=startup_id, status="queued", task_id=task.id)


@router.patch("/matches/{match_id}")
async def update_match_status(
    match_id: str,
    payload: MatchStatusUpdate,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """Update the pipeline status of a match.

    Permitted for the startup's founder, the matched investor, or an admin.
    """
    if payload.status not in _VALID_MATCH_STATUSES:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
            detail=f"Invalid status. Expected one of: {', '.join(sorted(_VALID_MATCH_STATUSES))}.",
        )

    match = await db.get(InvestorMatch, match_id)
    if not match:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Match not found")

    profile = await db.get(InvestorProfile, match.investor_id)
    is_investor = profile is not None and profile.user_id == current_user.id
    if current_user.role != UserRole.ADMIN and not is_investor:
        await get_owned_startup(match.startup_id, current_user, db, for_write=True)

    match.status = payload.status
    await db.flush()
    await audit.record(
        db,
        action="investor.match_status_updated",
        actor_id=current_user.id,
        startup_id=match.startup_id,
        resource_type="investor_match",
        resource_id=match.id,
        details={"status": payload.status},
    )
    return {"match_id": match_id, "status": payload.status}


# ── Watchlist ────────────────────────────────────────────────────────────────


def _startup_summary(startup: Startup) -> dict:
    return {
        "id": startup.id,
        "name": startup.name,
        "tagline": startup.tagline,
        "sector": startup.sector,
        "stage": startup.stage.value,
        "compliance_status": startup.compliance_status.value,
        "logo_url": startup.logo_url,
        "raise_amount_usd": startup.raise_amount_usd,
        "district": startup.district,
    }


@router.get("/watchlist")
async def list_watchlist(
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """List the startups the calling investor has saved."""
    rows = (
        await db.execute(
            select(InvestorWatchlist, Startup)
            .join(Startup, Startup.id == InvestorWatchlist.startup_id)
            .where(InvestorWatchlist.investor_id == current_user.id)
            .order_by(InvestorWatchlist.created_at.desc())
        )
    ).all()
    return [
        {
            **_startup_summary(startup),
            "saved_at": entry.created_at.isoformat() if entry.created_at else None,
        }
        for entry, startup in rows
    ]


@router.post("/watchlist/{startup_id}", status_code=status.HTTP_201_CREATED)
async def add_to_watchlist(
    startup_id: str,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    startup = await db.get(Startup, startup_id)
    if not startup:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Startup not found")

    existing = (
        await db.execute(
            select(InvestorWatchlist).where(
                InvestorWatchlist.investor_id == current_user.id,
                InvestorWatchlist.startup_id == startup_id,
            )
        )
    ).scalar_one_or_none()
    if existing:
        return {"startup_id": startup_id, "saved": True}

    entry = InvestorWatchlist(investor_id=current_user.id, startup_id=startup_id)
    db.add(entry)
    await db.flush()
    await audit.record(
        db,
        action="investor.watchlist_added",
        actor_id=current_user.id,
        startup_id=startup_id,
        resource_type="watchlist",
        resource_id=entry.id,
    )
    return {"startup_id": startup_id, "saved": True}


@router.delete("/watchlist/{startup_id}", status_code=status.HTTP_204_NO_CONTENT)
async def remove_from_watchlist(
    startup_id: str,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    entry = (
        await db.execute(
            select(InvestorWatchlist).where(
                InvestorWatchlist.investor_id == current_user.id,
                InvestorWatchlist.startup_id == startup_id,
            )
        )
    ).scalar_one_or_none()
    if entry:
        await db.delete(entry)
        await db.flush()
        await audit.record(
            db,
            action="investor.watchlist_removed",
            actor_id=current_user.id,
            startup_id=startup_id,
            resource_type="watchlist",
            resource_id=entry.id,
        )
    return None


# ── Connection requests ──────────────────────────────────────────────────────


class ConnectionRequestCreate(BaseModel):
    startup_id: str
    interest_type: str = Field(default="invest", max_length=50)
    message: Optional[str] = Field(default=None, max_length=2000)


def _connection_out(conn: ConnectionRequest, startup: Startup | None) -> dict:
    return {
        "id": conn.id,
        "startup_id": conn.startup_id,
        "startup_name": startup.name if startup else None,
        "startup_sector": startup.sector if startup else None,
        "interest_type": conn.interest_type,
        "message": conn.message,
        "status": conn.status,
        "created_at": conn.created_at.isoformat() if conn.created_at else None,
    }


@router.get("/connections")
async def list_connections(
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """List connection requests the calling investor has sent."""
    rows = (
        await db.execute(
            select(ConnectionRequest, Startup)
            .join(Startup, Startup.id == ConnectionRequest.startup_id)
            .where(ConnectionRequest.investor_id == current_user.id)
            .order_by(ConnectionRequest.created_at.desc())
        )
    ).all()
    return [_connection_out(conn, startup) for conn, startup in rows]


@router.post("/connections", status_code=status.HTTP_201_CREATED)
async def create_connection(
    payload: ConnectionRequestCreate,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_verified_user),
):
    """Send a connection request from the calling investor to a startup."""
    startup = await db.get(Startup, payload.startup_id)
    if not startup:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Startup not found")

    existing = (
        await db.execute(
            select(ConnectionRequest).where(
                ConnectionRequest.investor_id == current_user.id,
                ConnectionRequest.startup_id == payload.startup_id,
                ConnectionRequest.status != "declined",
            )
        )
    ).scalar_one_or_none()
    if existing:
        # Idempotent: a pending/accepted request already exists.
        return _connection_out(existing, startup)

    conn = ConnectionRequest(
        startup_id=payload.startup_id,
        investor_id=current_user.id,
        interest_type=payload.interest_type,
        message=payload.message,
    )
    db.add(conn)
    await db.flush()
    await audit.record(
        db,
        action="investor.connection_requested",
        actor_id=current_user.id,
        startup_id=payload.startup_id,
        resource_type="connection_request",
        resource_id=conn.id,
        details={"interest_type": payload.interest_type},
    )
    return _connection_out(conn, startup)
