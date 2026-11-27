from fastapi import APIRouter, Depends, HTTPException, BackgroundTasks, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from app.core.database import get_db
from app.core.dependencies import get_current_user
from app.models.startup import Startup
from app.models.user import User
from app.schemas.startup import StartupCreate, StartupUpdate, StartupOut, StartupAnalysisResult
from app.services.compliance_service import compliance_service
from typing import List

router = APIRouter(prefix="/startups", tags=["startups"])


@router.post("/", response_model=StartupOut, status_code=status.HTTP_201_CREATED)
async def create_startup(
    payload: StartupCreate,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    startup = Startup(**payload.model_dump(), founder_id=current_user.id)
    db.add(startup)
    await db.flush()
    return startup


@router.get("/", response_model=List[StartupOut])
async def list_startups(
    sector: str | None = None,
    stage: str | None = None,
    db: AsyncSession = Depends(get_db),
):
    q = select(Startup)
    if sector:
        q = q.where(Startup.sector == sector)
    if stage:
        q = q.where(Startup.stage == stage)
    result = await db.execute(q)
    return result.scalars().all()


@router.get("/{startup_id}", response_model=StartupOut)
async def get_startup(startup_id: str, db: AsyncSession = Depends(get_db)):
    startup = await db.get(Startup, startup_id)
    if not startup:
        raise HTTPException(status_code=404, detail="Startup not found")
    return startup


@router.patch("/{startup_id}", response_model=StartupOut)
async def update_startup(
    startup_id: str,
    payload: StartupUpdate,
    db: AsyncSession = Depends(get_db),
):
    startup = await db.get(Startup, startup_id)
    if not startup:
        raise HTTPException(status_code=404, detail="Startup not found")
    for field, value in payload.model_dump(exclude_none=True).items():
        setattr(startup, field, value)
    await db.flush()
    return startup


@router.post("/{startup_id}/analyze", response_model=StartupAnalysisResult)
async def trigger_analysis(
    startup_id: str,
    background_tasks: BackgroundTasks,
    db: AsyncSession = Depends(get_db),
):
    """Trigger AI analysis and desk routing for a startup. Returns immediately; result via webhook/polling."""
    startup = await db.get(Startup, startup_id)
    if not startup:
        raise HTTPException(status_code=404, detail="Startup not found")

    result = await compliance_service.trigger_analysis(startup_id, db)
    updated = await compliance_service.apply_analysis_result(startup_id, result, db)
    return result


@router.get("/{startup_id}/compliance")
async def get_compliance_status(startup_id: str, db: AsyncSession = Depends(get_db)):
    startup = await db.get(Startup, startup_id)
    if not startup:
        raise HTTPException(status_code=404, detail="Startup not found")
    return {
        "startup_id": startup_id,
        "compliance_status": startup.compliance_status,
        "assigned_desks": startup.assigned_desks,
        "ai_analysis_result": startup.ai_analysis_result,
    }
