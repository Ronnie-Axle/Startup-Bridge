from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from sqlalchemy.orm import selectinload
from app.core.database import get_db
from app.core.dependencies import get_current_user
from app.models.compliance import InvestorProfile, InvestorMatch
from app.models.user import User
from pydantic import BaseModel, Field
from typing import List, Optional

router = APIRouter(prefix="/investors", tags=["investors"])


class InvestorProfileCreate(BaseModel):
    investment_focus: List[str]
    preferred_stages: List[str]
    ticket_size_min_usd: Optional[int] = None
    ticket_size_max_usd: Optional[int] = None
    bio: Optional[str] = None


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

    class Config:
        from_attributes = True


@router.post("/profile", status_code=status.HTTP_201_CREATED)
async def create_investor_profile(
    payload: InvestorProfileCreate,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    profile = InvestorProfile(
        user_id=current_user.id,
        **payload.model_dump(),
    )
    db.add(profile)
    await db.flush()
    return {"id": profile.id}


@router.get("/matches/{startup_id}", response_model=List[InvestorMatchOut])
async def get_matches_for_startup(
    startup_id: str,
    db: AsyncSession = Depends(get_db),
):
    result = await db.execute(
        select(InvestorMatch)
        .options(
            selectinload(InvestorMatch.investor).selectinload(InvestorProfile.user)
        )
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
            "investor_name": match.investor.user.full_name,
            "investment_focus": match.investor.investment_focus,
            "preferred_stages": match.investor.preferred_stages,
            "ticket_size_min_usd": match.investor.ticket_size_min_usd,
            "ticket_size_max_usd": match.investor.ticket_size_max_usd,
        }
        for match in matches
    ]


@router.patch("/matches/{match_id}/status")
async def update_match_status(
    match_id: str,
    new_status: str,
    db: AsyncSession = Depends(get_db),
):
    match = await db.get(InvestorMatch, match_id)
    if not match:
        raise HTTPException(status_code=404, detail="Match not found")
    if new_status not in ("contacted", "declined", "suggested"):
        raise HTTPException(status_code=400, detail="Invalid status")
    match.status = new_status
    await db.flush()
    return {"match_id": match_id, "status": new_status}
