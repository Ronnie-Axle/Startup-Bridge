import logging

import httpx
from sqlalchemy import select, update
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import settings
from app.models.compliance import CheckResult, ComplianceCheck, InvestorMatch, InvestorProfile
from app.models.document import Document, DocumentStatus
from app.models.startup import ComplianceStatus, Startup
from app.models.user import User
from app.services import audit, notifications

logger = logging.getLogger(__name__)


class ComplianceService:
    """
    Manages the compliance state machine for each startup.

    Transitions:
        PENDING          → IN_REVIEW        (documents submitted)
        IN_REVIEW        → COMPLIANT        (AI + regulator pass)
        IN_REVIEW        → ACTION_REQUIRED  (gaps found by AI or regulator)
        ACTION_REQUIRED  → IN_REVIEW        (founder re-submits)
        *                → NON_COMPLIANT    (hard failure by regulator)
    """

    async def _build_ai_payload(self, startup: Startup, db: AsyncSession) -> dict:
        """Assemble the complete analysis request from the startup's own data,
        its documents and the pool of active investors."""
        docs_result = await db.execute(
            select(Document).where(
                Document.startup_id == startup.id,
                Document.status != DocumentStatus.FAILED,
            )
        )
        documents = [
            {
                "document_id": doc.id,
                "mime_type": doc.mime_type,
                "doc_type": doc.doc_type.value,
            }
            for doc in docs_result.scalars().all()
        ]

        investors_result = await db.execute(
            select(InvestorProfile).where(InvestorProfile.is_active.is_(True))
        )
        investor_profiles = [
            {
                "id": p.id,
                "investment_focus": p.investment_focus or [],
                "preferred_stages": p.preferred_stages or [],
                "ticket_size_min_usd": p.ticket_size_min_usd,
                "ticket_size_max_usd": p.ticket_size_max_usd,
                "bio": p.bio,
            }
            for p in investors_result.scalars().all()
        ]

        return {
            "startup_id": startup.id,
            "startup_description": startup.description or startup.name,
            "sector": startup.sector,
            "stage": startup.stage.value,
            "raise_amount_usd": startup.raise_amount_usd,
            "document_s3_keys": documents,
            "investor_profiles": investor_profiles,
        }

    async def run_analysis(self, startup_id: str, db: AsyncSession) -> dict:
        """Fetch the startup, call the AI agent service, persist the results and
        return the raw analysis payload."""
        startup = await db.get(Startup, startup_id)
        if not startup:
            raise ValueError(f"Startup {startup_id} not found")

        payload = await self._build_ai_payload(startup, db)

        async with httpx.AsyncClient(timeout=180.0) as client:
            response = await client.post(
                f"{settings.AI_AGENT_SERVICE_URL}/analyze",
                json=payload,
                headers={"X-API-Key": settings.AI_AGENT_API_KEY},
            )
            response.raise_for_status()
            result = response.json()

        await self.apply_analysis_result(startup_id, result, db)
        return result

    async def run_matching_only(self, startup_id: str, db: AsyncSession) -> dict:
        """Run investor matching alone (without document extraction) and persist
        the resulting matches."""
        startup = await db.get(Startup, startup_id)
        if not startup:
            raise ValueError(f"Startup {startup_id} not found")

        payload = await self._build_ai_payload(startup, db)
        async with httpx.AsyncClient(timeout=120.0) as client:
            response = await client.post(
                f"{settings.AI_AGENT_SERVICE_URL}/match/investors",
                json=payload,
                headers={"X-API-Key": settings.AI_AGENT_API_KEY},
            )
            response.raise_for_status()
            result = response.json()

        await self._persist_investor_matches(startup_id, result, db)
        await db.flush()
        return result

    async def apply_analysis_result(
        self, startup_id: str, result: dict, db: AsyncSession
    ) -> Startup:
        desks = result.get("recommended_desks", [])
        gaps = result.get("compliance_gaps", [])
        routing = result.get("routing", {}) or {}
        desk_details = {
            d.get("desk_code"): d for d in routing.get("recommended_desks", []) if isinstance(d, dict)
        }

        next_status = ComplianceStatus.ACTION_REQUIRED if gaps else ComplianceStatus.IN_REVIEW

        await db.execute(
            update(Startup)
            .where(Startup.id == startup_id)
            .values(
                assigned_desks=desks,
                ai_analysis_result=result,
                compliance_status=next_status,
            )
        )

        # Replace prior AI screening checks so re-analysis does not duplicate rows.
        existing = await db.execute(
            select(ComplianceCheck).where(
                ComplianceCheck.startup_id == startup_id,
                ComplianceCheck.checked_by_agent == "compliance_router_v1",
            )
        )
        for check in existing.scalars().all():
            await db.delete(check)

        for desk_code in desks:
            desk = desk_details.get(desk_code, {})
            db.add(
                ComplianceCheck(
                    startup_id=startup_id,
                    regulatory_desk=desk_code,
                    check_name=f"Initial AI screening – {desk_code}",
                    result=CheckResult.PENDING,
                    details=desk.get("reason") or result.get("summary", ""),
                    recommendations=desk.get("required_documents") or gaps,
                    checked_by_agent="compliance_router_v1",
                )
            )

        await self._persist_investor_matches(startup_id, result.get("investor_matching", {}), db)

        await audit.record(
            db,
            action="startup.analysis_completed",
            startup_id=startup_id,
            resource_type="startup",
            resource_id=startup_id,
            details={"desks": desks, "gap_count": len(gaps), "status": next_status.value},
        )
        await db.flush()

        startup = await db.get(Startup, startup_id)
        await self._notify_founder(startup, db)
        return startup

    async def _persist_investor_matches(
        self, startup_id: str, matching: dict, db: AsyncSession
    ) -> None:
        matches = matching.get("matches", []) if isinstance(matching, dict) else []
        if not matches:
            return

        existing = await db.execute(
            select(InvestorMatch).where(InvestorMatch.startup_id == startup_id)
        )
        by_investor = {m.investor_id: m for m in existing.scalars().all()}

        for match in matches:
            investor_id = match.get("investor_id")
            if not investor_id:
                continue
            score = float(match.get("score", 0.0))
            rationale = match.get("rationale")
            row = by_investor.get(investor_id)
            if row:
                row.match_score = score
                row.rationale = rationale
            else:
                db.add(
                    InvestorMatch(
                        startup_id=startup_id,
                        investor_id=investor_id,
                        match_score=score,
                        rationale=rationale,
                        status="suggested",
                    )
                )

    async def _notify_founder(self, startup: Startup, db: AsyncSession) -> None:
        founder = await db.get(User, startup.founder_id)
        if not founder:
            return
        summary = (startup.ai_analysis_result or {}).get("summary", "")
        await notifications.send_compliance_status_email(
            founder.email, startup.name, startup.compliance_status.value, summary
        )

    # ── State transitions (used by the regulator portal / founder resubmission) ──

    async def _set_status(self, startup_id: str, new_status: ComplianceStatus, db: AsyncSession) -> None:
        await db.execute(
            update(Startup).where(Startup.id == startup_id).values(compliance_status=new_status)
        )

    async def mark_compliant(self, startup_id: str, db: AsyncSession) -> None:
        await self._set_status(startup_id, ComplianceStatus.COMPLIANT, db)

    async def mark_non_compliant(self, startup_id: str, db: AsyncSession) -> None:
        await self._set_status(startup_id, ComplianceStatus.NON_COMPLIANT, db)

    async def request_action(self, startup_id: str, db: AsyncSession) -> None:
        await self._set_status(startup_id, ComplianceStatus.ACTION_REQUIRED, db)

    async def get_desk_checks(
        self, startup_id: str, desk: str, db: AsyncSession
    ) -> list[ComplianceCheck]:
        result = await db.execute(
            select(ComplianceCheck).where(
                ComplianceCheck.startup_id == startup_id,
                ComplianceCheck.regulatory_desk == desk,
            )
        )
        return list(result.scalars().all())


compliance_service = ComplianceService()
