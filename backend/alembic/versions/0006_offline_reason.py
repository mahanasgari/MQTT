"""why a device went offline (lost / reset / wifi / timeout)

Revision ID: 0006_offline_reason
Revises: 0005_device_fault
Create Date: 2026-12-07
"""

from typing import Sequence, Union

import sqlalchemy as sa
from alembic import op

revision: str = "0006_offline_reason"
down_revision: Union[str, None] = "0005_device_fault"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.add_column("device_states", sa.Column("offline_reason", sa.String(length=20), nullable=True))


def downgrade() -> None:
    op.drop_column("device_states", "offline_reason")
