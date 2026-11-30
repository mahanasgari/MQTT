"""share_permissions.expires_at

Revision ID: 0003_share_expires
Revises: 0002_platform_admin
Create Date: 2026-11-12
"""
from alembic import op
import sqlalchemy as sa

revision = "0003_share_expires"
down_revision = "0002"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.add_column(
        "share_permissions",
        sa.Column("expires_at", sa.DateTime(timezone=True), nullable=True),
    )


def downgrade() -> None:
    op.drop_column("share_permissions", "expires_at")
