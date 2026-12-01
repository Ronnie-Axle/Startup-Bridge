"""profile / charter fields + investor watchlist & connection requests

Revision ID: e2a3b4c5d6e7
Revises: d1f2a3b4c5d6
Create Date: 2026-11-30 00:00:00.000000

"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa


# revision identifiers, used by Alembic.
revision: str = 'e2a3b4c5d6e7'
down_revision: Union[str, None] = 'd1f2a3b4c5d6'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


_STARTUP_PROFILE_COLUMNS = [
    sa.Column("tagline", sa.String(length=255), nullable=True),
    sa.Column("legal_status", sa.String(length=50), nullable=True),
    sa.Column("tin_number", sa.String(length=50), nullable=True),
    sa.Column("logo_url", sa.String(length=512), nullable=True),
    sa.Column("status_label", sa.String(length=100), nullable=True),
    sa.Column("status_note", sa.String(length=255), nullable=True),
    sa.Column("founded_year", sa.Integer(), nullable=True),
    sa.Column("team_size", sa.Integer(), nullable=True),
    sa.Column("use_of_funds", sa.Text(), nullable=True),
    sa.Column("kpi_targets", sa.JSON(), nullable=False, server_default=sa.text("'[]'::json")),
    sa.Column("goals", sa.JSON(), nullable=False, server_default=sa.text("'[]'::json")),
    sa.Column("stakeholders", sa.JSON(), nullable=False, server_default=sa.text("'[]'::json")),
]


def upgrade() -> None:
    # ── startups: founder-editable profile / charter fields ──────────────────
    for column in _STARTUP_PROFILE_COLUMNS:
        op.add_column("startups", column)

    # ── investor_watchlist ───────────────────────────────────────────────────
    op.create_table(
        "investor_watchlist",
        sa.Column("id", sa.String(length=36), nullable=False),
        sa.Column("investor_id", sa.String(length=36), nullable=False),
        sa.Column("startup_id", sa.String(length=36), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.ForeignKeyConstraint(["investor_id"], ["users.id"]),
        sa.ForeignKeyConstraint(["startup_id"], ["startups.id"]),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("investor_id", "startup_id", name="uq_watchlist_investor_startup"),
    )
    op.create_index("ix_investor_watchlist_investor_id", "investor_watchlist", ["investor_id"], unique=False)
    op.create_index("ix_investor_watchlist_startup_id", "investor_watchlist", ["startup_id"], unique=False)

    # ── connection_requests ──────────────────────────────────────────────────
    op.create_table(
        "connection_requests",
        sa.Column("id", sa.String(length=36), nullable=False),
        sa.Column("startup_id", sa.String(length=36), nullable=False),
        sa.Column("investor_id", sa.String(length=36), nullable=False),
        sa.Column("interest_type", sa.String(length=50), nullable=False, server_default="invest"),
        sa.Column("message", sa.Text(), nullable=True),
        sa.Column("status", sa.String(length=50), nullable=False, server_default="sent"),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
        sa.ForeignKeyConstraint(["startup_id"], ["startups.id"]),
        sa.ForeignKeyConstraint(["investor_id"], ["users.id"]),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index("ix_connection_requests_startup_id", "connection_requests", ["startup_id"], unique=False)
    op.create_index("ix_connection_requests_investor_id", "connection_requests", ["investor_id"], unique=False)


def downgrade() -> None:
    op.drop_index("ix_connection_requests_investor_id", table_name="connection_requests")
    op.drop_index("ix_connection_requests_startup_id", table_name="connection_requests")
    op.drop_table("connection_requests")

    op.drop_index("ix_investor_watchlist_startup_id", table_name="investor_watchlist")
    op.drop_index("ix_investor_watchlist_investor_id", table_name="investor_watchlist")
    op.drop_table("investor_watchlist")

    for column in reversed(_STARTUP_PROFILE_COLUMNS):
        op.drop_column("startups", column.name)
