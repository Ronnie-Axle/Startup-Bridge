from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from app.core.database import get_db
from app.models.compliance import InvestorProfile, InvestorMatch
from pydantic import BaseModel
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

    class Config:
        from_attributes = True


@router.post("/profile", status_code=status.HTTP_201_CREATED)
async def create_investor_profile(
    payload: InvestorProfileCreate,
    db: AsyncSession = Depends(get_db),
):
    profile = InvestorProfile(
        user_id="__from_jwt__",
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
        .where(InvestorMatch.startup_id == startup_id)
        .order_by(InvestorMatch.match_score.desc())
    )
    return result.scalars().all()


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
