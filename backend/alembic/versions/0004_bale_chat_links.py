"""bale chat links for OTP via Bale bot

Revision ID: 0004_bale_links
Revises: 0003_share_expires
Create Date: 2026-11-19
"""

from typing import Sequence, Union

import sqlalchemy as sa
from alembic import op

revision: str = "0004_bale_links"
down_revision: Union[str, None] = "0003_share_expires"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.create_table(
        "bale_chat_links",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("phone", sa.String(length=20), nullable=False),
        sa.Column("chat_id", sa.BigInteger(), nullable=False),
        sa.Column("bale_username", sa.String(length=100), nullable=True),
        sa.Column(
            "linked_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.Column(
            "updated_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("phone", name="uq_bale_chat_links_phone"),
        sa.UniqueConstraint("chat_id", name="uq_bale_chat_links_chat_id"),
    )
    op.create_index("ix_bale_chat_links_phone", "bale_chat_links", ["phone"])
    op.create_index("ix_bale_chat_links_chat_id", "bale_chat_links", ["chat_id"])


def downgrade() -> None:
    op.drop_index("ix_bale_chat_links_chat_id", table_name="bale_chat_links")
    op.drop_index("ix_bale_chat_links_phone", table_name="bale_chat_links")
    op.drop_table("bale_chat_links")
