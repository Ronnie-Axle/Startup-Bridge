import uuid
from datetime import datetime, timezone
from sqlalchemy import String, Text, DateTime, Enum as SAEnum, ForeignKey, JSON
from sqlalchemy.orm import Mapped, mapped_column, relationship
from app.core.database import Base
import enum


class CheckResult(str, enum.Enum):
    PASS = "pass"
    FAIL = "fail"
    WARNING = "warning"
    PENDING = "pending"


class ComplianceCheck(Base):
    __tablename__ = "compliance_checks"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=lambda: str(uuid.uuid4()))
    startup_id: Mapped[str] = mapped_column(String(36), ForeignKey("startups.id"), nullable=False)
    regulatory_desk: Mapped[str] = mapped_column(String(50), nullable=False)  # e.g. "URA"
    check_name: Mapped[str] = mapped_column(String(255), nullable=False)
    result: Mapped[CheckResult] = mapped_column(SAEnum(CheckResult), default=CheckResult.PENDING)
    details: Mapped[str | None] = mapped_column(Text)
    recommendations: Mapped[list] = mapped_column(JSON, default=list)
    checked_by_agent: Mapped[str | None] = mapped_column(String(100))
    reviewed_by: Mapped[str | None] = mapped_column(String(36), ForeignKey("users.id"))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc))
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        default=lambda: datetime.now(timezone.utc),
        onupdate=lambda: datetime.now(timezone.utc),
    )

    startup = relationship("Startup", back_populates="compliance_checks")


class InvestorProfile(Base):
    __tablename__ = "investor_profiles"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=lambda: str(uuid.uuid4()))
    user_id: Mapped[str] = mapped_column(String(36), ForeignKey("users.id"), unique=True, nullable=False)
    investment_focus: Mapped[list] = mapped_column(JSON, default=list)   # sectors
    preferred_stages: Mapped[list] = mapped_column(JSON, default=list)   # startup stages
    ticket_size_min_usd: Mapped[int | None]
    ticket_size_max_usd: Mapped[int | None]
    portfolio_count: Mapped[int] = mapped_column(default=0)
    bio: Mapped[str | None] = mapped_column(Text)
    is_active: Mapped[bool] = mapped_column(default=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc))

    user = relationship("User", back_populates="investor_profile")
    matches = relationship("InvestorMatch", back_populates="investor", cascade="all, delete-orphan")


class InvestorMatch(Base):
    __tablename__ = "investor_matches"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=lambda: str(uuid.uuid4()))
    startup_id: Mapped[str] = mapped_column(String(36), ForeignKey("startups.id"), nullable=False)
    investor_id: Mapped[str] = mapped_column(String(36), ForeignKey("investor_profiles.id"), nullable=False)
    match_score: Mapped[float] = mapped_column(default=0.0)   # 0.0 – 1.0
    rationale: Mapped[str | None] = mapped_column(Text)
    status: Mapped[str] = mapped_column(String(50), default="suggested")  # suggested|contacted|declined
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc))

    startup = relationship("Startup", back_populates="investor_matches")
    investor = relationship("InvestorProfile", back_populates="matches")
