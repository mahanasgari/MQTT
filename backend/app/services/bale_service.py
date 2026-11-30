"""Bale bot OTP + phone linking (Telegram-compatible API).

Docs: https://docs.bale.ai/
Base: https://tapi.bale.ai/bot<TOKEN>/<METHOD>
"""
from __future__ import annotations

import asyncio
import logging
from typing import Any

import httpx
from sqlalchemy import delete, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.config import settings
from app.database import async_session_factory
from app.models.bale_chat_link import BaleChatLink
from app.utils.phone import normalize_to_e164, validate_phone

logger = logging.getLogger(__name__)

BALE_API = "https://tapi.bale.ai"


class BaleNotLinkedError(RuntimeError):
    """Raised when OTP is requested but the phone has not linked the bot yet."""


def _token() -> str:
    return (settings.BALE_BOT_TOKEN or "").strip()


def _bot_username() -> str:
    return (settings.BALE_BOT_USERNAME or "aalebot").strip().lstrip("@")


def enabled() -> bool:
    return bool(_token())


async def _api(method: str, payload: dict[str, Any] | None = None) -> dict[str, Any]:
    token = _token()
    if not token:
        raise RuntimeError("BALE_BOT_TOKEN is not set")
    url = f"{BALE_API}/bot{token}/{method}"
    async with httpx.AsyncClient(timeout=25.0) as client:
        resp = await client.post(url, json=payload or {})
        data = resp.json()
        if resp.status_code >= 400 or not data.get("ok"):
            logger.error("Bale %s failed: HTTP %s %s", method, resp.status_code, data)
            raise RuntimeError(
                data.get("description") or f"Bale {method} failed ({resp.status_code})"
            )
        return data


async def send_message(chat_id: int, text: str, reply_markup: dict | None = None) -> None:
    body: dict[str, Any] = {"chat_id": chat_id, "text": text}
    if reply_markup is not None:
        body["reply_markup"] = reply_markup
    await _api("sendMessage", body)


async def get_chat_id_for_phone(db: AsyncSession, phone: str) -> int | None:
    row = await db.scalar(select(BaleChatLink).where(BaleChatLink.phone == phone))
    return int(row.chat_id) if row else None


async def upsert_link(
    db: AsyncSession,
    phone: str,
    chat_id: int,
    bale_username: str | None = None,
) -> BaleChatLink:
    # One chat_id / one phone — clear conflicts first.
    await db.execute(delete(BaleChatLink).where(BaleChatLink.chat_id == chat_id))
    existing = await db.scalar(select(BaleChatLink).where(BaleChatLink.phone == phone))
    if existing:
        existing.chat_id = chat_id
        existing.bale_username = bale_username
        link = existing
    else:
        link = BaleChatLink(
            phone=phone,
            chat_id=chat_id,
            bale_username=bale_username,
        )
        db.add(link)
    await db.commit()
    await db.refresh(link)
    return link


def _share_contact_keyboard() -> dict:
    return {
        "keyboard": [
            [
                {
                    "text": "اشتراک‌گذاری شماره موبایل",
                    "request_contact": True,
                }
            ]
        ],
        "resize_keyboard": True,
        "one_time_keyboard": True,
    }


async def send_otp_via_bale(phone: str, code: str) -> None:
    if not enabled():
        raise RuntimeError("Bale bot token not configured")
    async with async_session_factory() as db:
        chat_id = await get_chat_id_for_phone(db, phone)
    if chat_id is None:
        raise BaleNotLinkedError(
            f"ابتدا در بله به @{_bot_username()} پیام دهید و شماره را اشتراک بگذارید"
        )
    text = (
        f"کد ورود آله / SmartPlug:\n"
        f"** {code} **\n"
        f"اعتبار: {settings.OTP_EXPIRE_SECONDS // 60} دقیقه"
    )
    await send_message(chat_id, text)


async def _handle_update(update: dict[str, Any]) -> None:
    message = update.get("message") or update.get("edited_message")
    if not message:
        return
    chat = message.get("chat") or {}
    chat_id = chat.get("id")
    if chat_id is None:
        return
    chat_id = int(chat_id)
    from_user = message.get("from") or {}
    username = from_user.get("username")
    text = (message.get("text") or "").strip()
    contact = message.get("contact")

    if text.startswith("/start"):
        await send_message(
            chat_id,
            "سلام 👋\n"
            "برای ورود به پنل و اپ آله، شماره موبایل خود را اشتراک بگذارید.\n"
            "بعد از آن کد یکبارمصرف همین‌جا برایتان ارسال می‌شود.",
            reply_markup=_share_contact_keyboard(),
        )
        return

    phone_raw: str | None = None
    if contact and contact.get("phone_number"):
        # Prefer contact from the same user (anti-spoof).
        if contact.get("user_id") and from_user.get("id"):
            if int(contact["user_id"]) != int(from_user["id"]):
                await send_message(chat_id, "لطفاً شماره خودتان را اشتراک بگذارید.")
                return
        phone_raw = str(contact["phone_number"])
    elif text and (
        text[0].isdigit() or (text.startswith("+") and len(text) >= 10)
    ):
        phone_raw = text

    if not phone_raw:
        await send_message(
            chat_id,
            "برای دریافت کد ورود، دکمه اشتراک‌گذاری شماره را بزنید یا شماره را بنویسید.",
            reply_markup=_share_contact_keyboard(),
        )
        return

    phone = normalize_to_e164(phone_raw)
    if not phone or not validate_phone(phone):
        await send_message(
            chat_id,
            "شماره معتبر نیست. مثال: 09121234567",
            reply_markup=_share_contact_keyboard(),
        )
        return

    async with async_session_factory() as db:
        await upsert_link(db, phone, chat_id, username)
    await send_message(
        chat_id,
        f"شماره {phone} ثبت شد ✅\n"
        "حالا در وب/اپ روی «ارسال کد» بزنید؛ کد این‌جا می‌آید.",
        reply_markup={"remove_keyboard": True},
    )


async def poll_updates_loop(stop: asyncio.Event) -> None:
    """Long-poll getUpdates while the API process is alive."""
    if not enabled():
        logger.info("Bale poller skipped (no BALE_BOT_TOKEN)")
        return
    offset = 0
    logger.info("Bale poller started (@%s)", _bot_username())
    while not stop.is_set():
        try:
            data = await _api(
                "getUpdates",
                {"offset": offset, "timeout": 25, "limit": 50},
            )
            for upd in data.get("result") or []:
                offset = max(offset, int(upd.get("update_id", 0)) + 1)
                try:
                    await _handle_update(upd)
                except Exception:
                    logger.exception("Bale update handler failed: %s", upd.get("update_id"))
        except asyncio.CancelledError:
            raise
        except Exception:
            logger.exception("Bale getUpdates error; retrying")
            try:
                await asyncio.wait_for(stop.wait(), timeout=3.0)
            except asyncio.TimeoutError:
                pass
    logger.info("Bale poller stopped")
