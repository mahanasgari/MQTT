"""Notifications: per-user settings, the alert feed, and the phones that
receive alerts over the live stream (no Google/Firebase involved)."""
import uuid
from datetime import datetime, timezone

from sqlalchemy import BigInteger, Boolean, DateTime, ForeignKey, String, Text
from sqlalchemy.dialects.postgresql import JSONB, UUID as PG_UUID
from sqlalchemy.orm import Mapped, mapped_column

from app.models.base import Base, UUIDMixin


def _now() -> datetime:
    return datetime.now(timezone.utc)


class NotificationPrefs(Base):
    """Where and what a user wants to be told. One row per user."""

    __tablename__ = "notification_prefs"

    user_id: Mapped[uuid.UUID] = mapped_column(
        PG_UUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), primary_key=True
    )
    # Where
    via_app: Mapped[bool] = mapped_column(Boolean, default=True, nullable=False)
    via_bale: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    via_sms: Mapped[bool] = mapped_column(Boolean, default=True, nullable=False)  # faults, owner only
    # What
    ev_fault: Mapped[bool] = mapped_column(Boolean, default=True, nullable=False)
    ev_recovered: Mapped[bool] = mapped_column(Boolean, default=True, nullable=False)
    ev_offline: Mapped[bool] = mapped_column(Boolean, default=True, nullable=False)
    ev_power: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    muted_devices: Mapped[list] = mapped_column(JSONB, default=list, nullable=False)
    lang: Mapped[str] = mapped_column(String(5), default="fa", nullable=False)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=_now, onupdate=_now, nullable=False
    )


class Notification(Base):
    """One alert for one user. The id only grows, so phones ask 'after id N'."""

    __tablename__ = "notifications"

    id: Mapped[int] = mapped_column(BigInteger, primary_key=True, autoincrement=True)
    user_id: Mapped[uuid.UUID] = mapped_column(
        PG_UUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True
    )
    device_id: Mapped[uuid.UUID | None] = mapped_column(
        PG_UUID(as_uuid=True), ForeignKey("devices.id", ondelete="CASCADE"), nullable=True
    )
    kind: Mapped[str] = mapped_column(String(20), nullable=False)
    title: Mapped[str] = mapped_column(String(200), nullable=False)
    body: Mapped[str] = mapped_column(Text, nullable=False, default="")
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=_now, nullable=False, index=True
    )


class PushClient(UUIDMixin, Base):
    """A phone that receives alerts. It holds a long random token that only
    allows reading this user's alerts; logging out revokes it."""

    __tablename__ = "push_clients"

    user_id: Mapped[uuid.UUID] = mapped_column(
        PG_UUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True
    )
    token_hash: Mapped[str] = mapped_column(String(64), unique=True, nullable=False)
    label: Mapped[str | None] = mapped_column(String(100), nullable=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=_now, nullable=False)
    last_seen_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    revoked_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
