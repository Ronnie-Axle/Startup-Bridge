from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, update
from app.models.compliance import ComplianceCheck, CheckResult
from app.models.startup import Startup, ComplianceStatus
from app.core.config import settings
import httpx


class ComplianceService:
    """
    Manages compliance state machine for each startup.
    Transitions:
        PENDING → IN_REVIEW (documents submitted)
        IN_REVIEW → COMPLIANT | NON_COMPLIANT | ACTION_REQUIRED (after AI + regulator review)
        ACTION_REQUIRED → IN_REVIEW (after founder re-submits)
    """

    async def trigger_analysis(self, startup_id: str, db: AsyncSession) -> dict:
        """Call the AI Agent Service to run compliance analysis and desk routing."""
        async with httpx.AsyncClient(timeout=60.0) as client:
            response = await client.post(
                f"{settings.AI_AGENT_SERVICE_URL}/analyze",
                json={"startup_id": startup_id},
                headers={"X-API-Key": settings.AI_AGENT_API_KEY},
            )
            response.raise_for_status()
            return response.json()

    async def apply_analysis_result(
        self, startup_id: str, result: dict, db: AsyncSession
    ) -> Startup:
        # Update assigned regulatory desks
        await db.execute(
            update(Startup)
            .where(Startup.id == startup_id)
            .values(
                assigned_desks=result.get("recommended_desks", []),
                ai_analysis_result=result,
                compliance_status=ComplianceStatus.IN_REVIEW,
            )
        )

        # Persist individual compliance checks per desk
        for desk in result.get("recommended_desks", []):
            check = ComplianceCheck(
                startup_id=startup_id,
                regulatory_desk=desk,
                check_name=f"Initial AI screening – {desk}",
                result=CheckResult.PENDING,
                details=result.get("summary", ""),
                recommendations=result.get("compliance_gaps", []),
                checked_by_agent="compliance_router_v1",
            )
            db.add(check)

        await db.flush()
        startup = await db.get(Startup, startup_id)
        return startup

    async def mark_compliant(self, startup_id: str, db: AsyncSession) -> None:
        await db.execute(
            update(Startup)
            .where(Startup.id == startup_id)
            .values(compliance_status=ComplianceStatus.COMPLIANT)
        )

    async def request_action(self, startup_id: str, db: AsyncSession) -> None:
        await db.execute(
            update(Startup)
            .where(Startup.id == startup_id)
            .values(compliance_status=ComplianceStatus.ACTION_REQUIRED)
        )

    async def get_desk_checks(
        self, startup_id: str, desk: str, db: AsyncSession
    ) -> list[ComplianceCheck]:
        result = await db.execute(
            select(ComplianceCheck).where(
                ComplianceCheck.startup_id == startup_id,
                ComplianceCheck.regulatory_desk == desk,
            )
        )
        return result.scalars().all()


compliance_service = ComplianceService()
