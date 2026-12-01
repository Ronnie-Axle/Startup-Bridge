"""phase 2: hardening, audit trail, indexes and constraints

Revision ID: d1f2a3b4c5d6
Revises: c55b24e0adcc
Create Date: 2026-11-30 00:00:00.000000

"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa


# revision identifiers, used by Alembic.
revision: str = 'd1f2a3b4c5d6'
down_revision: Union[str, None] = 'c55b24e0adcc'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    # ── users: refresh-token versioning ──────────────────────────────────────
    op.add_column(
        "users",
        sa.Column("token_version", sa.Integer(), nullable=False, server_default="0"),
    )

    # ── startups: fundraising target + founder index ─────────────────────────
    op.add_column("startups", sa.Column("raise_amount_usd", sa.Integer(), nullable=True))
    op.create_index("ix_startups_founder_id", "startups", ["founder_id"], unique=False)

    # ── documents: structured flags + startup index ──────────────────────────
    op.alter_column(
        "documents",
        "ai_flags",
        existing_type=sa.Text(),
        type_=sa.JSON(),
        postgresql_using="ai_flags::json",
        existing_nullable=True,
    )
    op.create_index("ix_documents_startup_id", "documents", ["startup_id"], unique=False)

    # ── compliance_checks: startup index ─────────────────────────────────────
    op.create_index(
        "ix_compliance_checks_startup_id", "compliance_checks", ["startup_id"], unique=False
    )

    # ── investor_profiles: updated_at ────────────────────────────────────────
    op.add_column(
        "investor_profiles",
        sa.Column(
            "updated_at",
            sa.DateTime(timezone=True),
            nullable=False,
            server_default=sa.func.now(),
        ),
    )

    # ── investor_matches: updated_at, indexes, uniqueness ────────────────────
    op.add_column(
        "investor_matches",
        sa.Column(
            "updated_at",
            sa.DateTime(timezone=True),
            nullable=False,
            server_default=sa.func.now(),
        ),
    )
    op.create_index(
        "ix_investor_matches_startup_id", "investor_matches", ["startup_id"], unique=False
    )
    op.create_index(
        "ix_investor_matches_investor_id", "investor_matches", ["investor_id"], unique=False
    )
    op.create_unique_constraint(
        "uq_investor_match_startup_investor",
        "investor_matches",
        ["startup_id", "investor_id"],
    )

    # ── audit_logs ───────────────────────────────────────────────────────────
    op.create_table(
        "audit_logs",
        sa.Column("id", sa.String(length=36), nullable=False),
        sa.Column("actor_id", sa.String(length=36), nullable=True),
        sa.Column("startup_id", sa.String(length=36), nullable=True),
        sa.Column("action", sa.String(length=100), nullable=False),
        sa.Column("resource_type", sa.String(length=100), nullable=True),
        sa.Column("resource_id", sa.String(length=64), nullable=True),
        sa.Column("details", sa.JSON(), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.ForeignKeyConstraint(["actor_id"], ["users.id"]),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index("ix_audit_logs_actor_id", "audit_logs", ["actor_id"], unique=False)
    op.create_index("ix_audit_logs_startup_id", "audit_logs", ["startup_id"], unique=False)
    op.create_index("ix_audit_logs_action", "audit_logs", ["action"], unique=False)
    op.create_index("ix_audit_logs_created_at", "audit_logs", ["created_at"], unique=False)


def downgrade() -> None:
    op.drop_index("ix_audit_logs_created_at", table_name="audit_logs")
    op.drop_index("ix_audit_logs_action", table_name="audit_logs")
    op.drop_index("ix_audit_logs_startup_id", table_name="audit_logs")
    op.drop_index("ix_audit_logs_actor_id", table_name="audit_logs")
    op.drop_table("audit_logs")

    op.drop_constraint(
        "uq_investor_match_startup_investor", "investor_matches", type_="unique"
    )
    op.drop_index("ix_investor_matches_investor_id", table_name="investor_matches")
    op.drop_index("ix_investor_matches_startup_id", table_name="investor_matches")
    op.drop_column("investor_matches", "updated_at")

    op.drop_column("investor_profiles", "updated_at")

    op.drop_index("ix_compliance_checks_startup_id", table_name="compliance_checks")

    op.drop_index("ix_documents_startup_id", table_name="documents")
    op.alter_column(
        "documents",
        "ai_flags",
        existing_type=sa.JSON(),
        type_=sa.Text(),
        postgresql_using="ai_flags::text",
        existing_nullable=True,
    )

    op.drop_index("ix_startups_founder_id", table_name="startups")
    op.drop_column("startups", "raise_amount_usd")

    op.drop_column("users", "token_version")
