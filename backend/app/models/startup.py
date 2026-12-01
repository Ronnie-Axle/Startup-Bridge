import uuid
from datetime import datetime, timezone
from sqlalchemy import String, Text, DateTime, Enum as SAEnum, ForeignKey, JSON
from sqlalchemy.orm import Mapped, mapped_column, relationship
from app.core.database import Base
import enum


class StartupStage(str, enum.Enum):
    IDEA = "idea"
    MVP = "mvp"
    EARLY = "early"
    GROWTH = "growth"
    SCALE = "scale"


class ComplianceStatus(str, enum.Enum):
    PENDING = "pending"
    IN_REVIEW = "in_review"
    COMPLIANT = "compliant"
    NON_COMPLIANT = "non_compliant"
    ACTION_REQUIRED = "action_required"


class Startup(Base):
    __tablename__ = "startups"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=lambda: str(uuid.uuid4()))
    name: Mapped[str] = mapped_column(String(255), nullable=False, index=True)
    registration_number: Mapped[str | None] = mapped_column(String(100), unique=True)
    sector: Mapped[str] = mapped_column(String(100), nullable=False)
    stage: Mapped[StartupStage] = mapped_column(SAEnum(StartupStage), default=StartupStage.IDEA)
    description: Mapped[str | None] = mapped_column(Text)
    website: Mapped[str | None] = mapped_column(String(255))
    district: Mapped[str] = mapped_column(String(100), default="Kampala")
    country: Mapped[str] = mapped_column(String(10), default="UG")
    raise_amount_usd: Mapped[int | None]
    founder_id: Mapped[str] = mapped_column(String(36), ForeignKey("users.id"), nullable=False, index=True)
    compliance_status: Mapped[ComplianceStatus] = mapped_column(
        SAEnum(ComplianceStatus), default=ComplianceStatus.PENDING
    )
    ai_analysis_result: Mapped[dict | None] = mapped_column(JSON)
    assigned_desks: Mapped[list] = mapped_column(JSON, default=list)

    # ── Profile / charter fields (founder-editable on the profile screen) ─────
    tagline: Mapped[str | None] = mapped_column(String(255))
    legal_status: Mapped[str | None] = mapped_column(String(50))
    tin_number: Mapped[str | None] = mapped_column(String(50))
    logo_url: Mapped[str | None] = mapped_column(String(512))
    status_label: Mapped[str | None] = mapped_column(String(100))
    status_note: Mapped[str | None] = mapped_column(String(255))
    founded_year: Mapped[int | None]
    team_size: Mapped[int | None]
    use_of_funds: Mapped[str | None] = mapped_column(Text)
    kpi_targets: Mapped[list] = mapped_column(JSON, default=list)
    goals: Mapped[list] = mapped_column(JSON, default=list)
    stakeholders: Mapped[list] = mapped_column(JSON, default=list)

    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc))
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        default=lambda: datetime.now(timezone.utc),
        onupdate=lambda: datetime.now(timezone.utc),
    )

    # relationships
    founder = relationship("User", back_populates="startups")
    documents = relationship("Document", back_populates="startup", cascade="all, delete-orphan")
    compliance_checks = relationship("ComplianceCheck", back_populates="startup", cascade="all, delete-orphan")
    investor_matches = relationship("InvestorMatch", back_populates="startup", cascade="all, delete-orphan")
