"""Notification settings, phone registration and the live alert stream.

Phones authenticate the stream with a long random client token (header
X-Client-Token) instead of the short-lived login token, so a background
service can stay connected for days without refreshing logins.
"""
import asyncio
import hashlib
import secrets
import uuid
from datetime import datetime, timedelta, timezone

from fastapi import APIRouter, Depends, Header, HTTPException, Query, Request
from fastapi.responses import StreamingResponse
from pydantic import BaseModel, Field
from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.database import async_session_factory
from app.dependencies import get_current_user, get_db
from app.models.household import HouseholdMember
from app.models.notification import Notification, NotificationPrefs, PushClient
from app.models.user import User
from app.services import bale_service
from app.services import notification_service as ns

router = APIRouter()

HEARTBEAT_S = 25
CATCH_UP = timedelta(days=3)


class PrefsBody(BaseModel):
    via_app: bool | None = None
    via_bale: bool | None = None
    via_sms: bool | None = None
    ev_fault: bool | None = None
    ev_recovered: bool | None = None
    ev_offline: bool | None = None
    ev_power: bool | None = None
    muted_devices: list[str] | None = None
    lang: str | None = Field(default=None, max_length=5)


class ClientBody(BaseModel):
    label: str | None = Field(default=None, max_length=100)
    lang: str | None = Field(default=None, max_length=5)


def _hash(token: str) -> str:
    return hashlib.sha256(token.encode()).hexdigest()


async def _prefs_out(db: AsyncSession, user: User, p: NotificationPrefs) -> dict:
    owner = await db.scalar(
        select(func.count()).select_from(HouseholdMember).where(
            HouseholdMember.user_id == user.id, HouseholdMember.role == "admin"
        )
    )
    bale_linked = False
    if bale_service.enabled():
        bale_linked = await bale_service.get_chat_id_for_phone(db, user.phone) is not None
    return {
        "via_app": p.via_app,
        "via_bale": p.via_bale,
        "via_sms": p.via_sms,
        "ev_fault": p.ev_fault,
        "ev_recovered": p.ev_recovered,
        "ev_offline": p.ev_offline,
        "ev_power": p.ev_power,
        "muted_devices": list(p.muted_devices or []),
        "lang": p.lang,
        "is_owner": bool(owner),
        "bale_available": bale_service.enabled(),
        "bale_linked": bale_linked,
        "bale_bot": bale_service._bot_username() if bale_service.enabled() else None,
    }


@router.get("/prefs")
async def get_prefs(db: AsyncSession = Depends(get_db), user: User = Depends(get_current_user)):
    return await _prefs_out(db, user, await ns.get_prefs(db, user.id))


@router.put("/prefs")
@router.patch("/prefs")
async def put_prefs(
    body: PrefsBody,
    db: AsyncSession = Depends(get_db),
    user: User = Depends(get_current_user),
):
    p = await db.get(NotificationPrefs, user.id)
    if p is None:
        p = NotificationPrefs(user_id=user.id, **ns.DEFAULT_PREFS)
        db.add(p)
    for k, v in body.model_dump(exclude_none=True).items():
        if k == "muted_devices":
            v = sorted({str(uuid.UUID(x)) for x in v})
        if k == "lang":
            v = "en" if v == "en" else "fa"
        setattr(p, k, v)
    await db.commit()
    return await _prefs_out(db, user, p)


@router.post("/clients")
async def register_client(
    body: ClientBody,
    db: AsyncSession = Depends(get_db),
    user: User = Depends(get_current_user),
):
    """A phone asks for its alert token. Returns the newest alert id so the
    phone does not replay old alerts."""
    token = secrets.token_urlsafe(32)
    db.add(PushClient(user_id=user.id, token_hash=_hash(token), label=body.label))
    if body.lang in ("fa", "en"):
        p = await db.get(NotificationPrefs, user.id)
        if p is None:
            db.add(NotificationPrefs(user_id=user.id, **{**ns.DEFAULT_PREFS, "lang": body.lang}))
        else:
            p.lang = body.lang
    last = await db.scalar(select(func.max(Notification.id)).where(Notification.user_id == user.id))
    await db.commit()
    return {"token": token, "last_id": last or 0}


async def _client(token: str | None) -> PushClient:
    if not token:
        raise HTTPException(status_code=401, detail="Missing client token")
    async with async_session_factory() as db:
        c = await db.scalar(select(PushClient).where(PushClient.token_hash == _hash(token)))
        if c is None or c.revoked_at is not None:
            raise HTTPException(status_code=401, detail="Unknown client token")
        c.last_seen_at = datetime.now(timezone.utc)
        await db.commit()
        db.expunge(c)
        return c


@router.delete("/clients")
async def revoke_client(x_client_token: str | None = Header(default=None)):
    """Logout: this phone stops receiving alerts."""
    try:
        c = await _client(x_client_token)
    except HTTPException:
        return {"ok": True}
    async with async_session_factory() as db:
        row = await db.get(PushClient, c.id)
        if row is not None:
            row.revoked_at = datetime.now(timezone.utc)
            await db.commit()
    return {"ok": True}


async def _after(user_id: uuid.UUID, after: int, limit: int = 50) -> list[dict]:
    since = datetime.now(timezone.utc) - CATCH_UP
    async with async_session_factory() as db:
        rows = (await db.execute(
            select(Notification)
            .where(Notification.user_id == user_id, Notification.id > after,
                   Notification.created_at > since)
            .order_by(Notification.id)
            .limit(limit)
        )).scalars().all()
        return [ns.to_item(n) for n in rows]


@router.get("/pending")
async def pending(after: int = Query(0, ge=0), x_client_token: str | None = Header(default=None)):
    """Alerts this phone has not seen yet (background catch-up)."""
    c = await _client(x_client_token)
    return {"items": await _after(c.user_id, after)}


@router.get("/stream")
async def stream(
    request: Request,
    after: int = Query(0, ge=0),
    x_client_token: str | None = Header(default=None),
):
    """Server-sent events: missed alerts first, then live ones, with a
    heartbeat comment every 25 s so proxies and the phone know it is alive."""
    c = await _client(x_client_token)
    user_id = c.user_id
    queue = ns.hub.add(user_id)

    async def events():
        try:
            yield ": hello\n\n"
            last = after
            for item in await _after(user_id, after, limit=100):
                last = max(last, item["id"])
                yield f"id: {item['id']}\ndata: {ns.dumps(item)}\n\n"
            while True:
                if await request.is_disconnected():
                    break
                try:
                    item = await asyncio.wait_for(queue.get(), timeout=HEARTBEAT_S)
                except asyncio.TimeoutError:
                    yield ": ping\n\n"
                    continue
                if item["id"] <= last:
                    continue
                last = item["id"]
                yield f"id: {item['id']}\ndata: {ns.dumps(item)}\n\n"
        finally:
            ns.hub.remove(user_id, queue)

    return StreamingResponse(
        events(),
        media_type="text/event-stream",
        headers={"Cache-Control": "no-cache", "X-Accel-Buffering": "no"},
    )


@router.get("")
async def list_notifications(
    limit: int = Query(50, ge=1, le=200),
    db: AsyncSession = Depends(get_db),
    user: User = Depends(get_current_user),
):
    """Recent alerts for the in-app list."""
    rows = (await db.execute(
        select(Notification).where(Notification.user_id == user.id)
        .order_by(Notification.id.desc()).limit(limit)
    )).scalars().all()
    return {"items": [ns.to_item(n) for n in rows]}


@router.post("/test")
async def send_test(db: AsyncSession = Depends(get_db), user: User = Depends(get_current_user)):
    """'Send me a test' button in settings: app and Bale only, never SMS."""
    p = await ns.get_prefs(db, user.id)
    fa = p.lang != "en"
    title = "اعلان آزمایشی آله" if fa else "AALE test notification"
    body = "اعلان‌ها درست کار می‌کنند." if fa else "Notifications are working."
    sent = []
    if p.via_app:
        n = Notification(user_id=user.id, kind="test", title=title, body=body)
        db.add(n)
        await db.commit()
        await db.refresh(n)
        ns.hub.publish(user.id, ns.to_item(n))
        sent.append("app")
    if p.via_bale and bale_service.enabled():
        chat_id = await bale_service.get_chat_id_for_phone(db, user.phone)
        if chat_id:
            await bale_service.send_message(chat_id, f"{title}\n{body}")
            sent.append("bale")
    return {"sent": sent}
