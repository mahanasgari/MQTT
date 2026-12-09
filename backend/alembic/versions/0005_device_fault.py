"""device fault input (1 = OK, 0 = fault) reported by the plug

Revision ID: 0005_device_fault
Revises: 0004_bale_links
Create Date: 2026-12-07
"""

from typing import Sequence, Union

import sqlalchemy as sa
from alembic import op

revision: str = "0005_device_fault"
down_revision: Union[str, None] = "0004_bale_links"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.add_column("device_states", sa.Column("fault", sa.String(length=10), nullable=True))


def downgrade() -> None:
    op.drop_column("device_states", "fault")
