from datetime import datetime

from sqlalchemy import BigInteger, DateTime, String, UniqueConstraint, func
from sqlalchemy.orm import Mapped, mapped_column

from app.models.base import Base, UUIDMixin


class BaleChatLink(UUIDMixin, Base):
    """Maps an E.164 phone to a Bale chat_id for OTP delivery via @bot."""

    __tablename__ = "bale_chat_links"
    __table_args__ = (
        UniqueConstraint("phone", name="uq_bale_chat_links_phone"),
        UniqueConstraint("chat_id", name="uq_bale_chat_links_chat_id"),
    )

    phone: Mapped[str] = mapped_column(String(20), nullable=False, index=True)
    chat_id: Mapped[int] = mapped_column(BigInteger, nullable=False, index=True)
    bale_username: Mapped[str | None] = mapped_column(String(100), nullable=True)
    linked_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        server_default=func.now(),
        nullable=False,
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        server_default=func.now(),
        onupdate=func.now(),
        nullable=False,
    )
