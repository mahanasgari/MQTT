"""Tell people what their plugs did.

Channels (each user picks in the app):
  - app:  stored in `notifications`, streamed live to the user's phones
          (GET /v1/notify/stream) and fetched again by phones that missed it.
  - bale: a message from the Bale bot, if the user linked Bale.
  - sms:  faults only, plug owners only (household admins), rate-limited.

Kinds: fault, recovered, offline, online, power.
"""
from __future__ import annotations

import asyncio
import json
import logging
import time
import uuid
from datetime import datetime, timedelta, timezone

from sqlalchemy import and_, delete, or_, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.database import async_session_factory
from app.models.device import Device
from app.models.device_event import DeviceEvent
from app.models.device_state import DeviceState
from app.models.household import HouseholdMember
from app.models.notification import Notification, NotificationPrefs
from app.models.share_permission import SharePermission
from app.models.user import User

logger = logging.getLogger(__name__)

OFFLINE_GRACE_S = 60          # short Wi-Fi blips are not worth an alert
SMS_EVERY_S = 30 * 60         # at most one fault SMS per plug per owner
REPEAT_GAP_S = 30             # same alert for the same plug: once per 30 s
ACTOR_WINDOW_S = 20           # who pressed the app button, to skip telling them
KEEP_DAYS = 14

KIND_FLAG = {
    "fault": "ev_fault",
    "recovered": "ev_recovered",
    "offline": "ev_offline",
    "online": "ev_offline",
    "power": "ev_power",
}


# ------------------------------------------------------------------ texts
def _texts(kind: str, lang: str, name: str, ctx: dict) -> tuple[str, str]:
    fa = lang != "en"
    if kind == "fault":
        return (
            f"⚠️ {name}: خطا – سوکت خاموش شد" if fa else f"⚠️ {name}: problem – plug turned off",
            "سوکت مشکلی پیدا کرد و برای ایمنی خودش را خاموش کرد. تا رفع مشکل خاموش می‌ماند."
            if fa else
            "The plug found a problem and turned itself off for safety. It stays off until the problem is gone.",
        )
    if kind == "recovered":
        back_on = ctx.get("resume_power") == "on"
        return (
            f"✅ {name}: خطا برطرف شد" if fa else f"✅ {name}: problem cleared",
            ("سوکت دوباره روشن شد." if back_on else "سوکت به حالت قبل برگشت.")
            if fa else
            ("The plug is on again." if back_on else "The plug is back to how it was."),
        )
    if kind == "offline":
        reason = ctx.get("reason") or "lost"
        body_fa = {
            "wifi": "سوکت به وای‌فای وصل نمی‌شود.",
            "reset": "سوکت ریست شد.",
        }.get(reason, "برق یا وای‌فای سوکت قطع شده است.")
        body_en = {
            "wifi": "The plug can't reach your Wi‑Fi.",
            "reset": "The plug was reset.",
        }.get(reason, "The plug lost power or Wi‑Fi.")
        return (f"{name} آفلاین شد" if fa else f"{name} is offline", body_fa if fa else body_en)
    if kind == "online":
        power_back = ctx.get("reset_reason") == "power_on"
        return (
            f"{name} دوباره آنلاین شد" if fa else f"{name} is back online",
            ("برق سوکت وصل شد." if power_back else "") if fa
            else ("Power came back." if power_back else ""),
        )
    if kind == "power":
        on = ctx.get("power") == "on"
        src = ctx.get("src") or ""
        how_fa = {"button": "با دکمه روی سوکت", "mqtt": "از برنامه",
                  "http_lan": "از برنامه (وای‌فای خانه)", "http_ap": "از برنامه (وای‌فای سوکت)"}
        how_en = {"button": "With the button on the plug", "mqtt": "From the app",
                  "http_lan": "From the app (home Wi‑Fi)", "http_ap": "From the app (plug's Wi‑Fi)"}
        return (
            (f"{name} روشن شد" if on else f"{name} خاموش شد") if fa
            else (f"{name} turned on" if on else f"{name} turned off"),
            (how_fa if fa else how_en).get(src, ""),
        )
    return name, ""


def _sms_text(name: str, lang: str) -> str:
    if lang == "en":
        return f"AALE: {name} found a problem and turned itself off for safety. It stays off until the problem is gone."
    return f"آله: سوکت «{name}» خطا پیدا کرد و برای ایمنی خاموش شد. تا رفع مشکل خاموش می‌ماند."


# ------------------------------------------------------------------ live hub
class LiveHub:
    """Open notification streams per user (one queue per connected phone)."""

    def __init__(self) -> None:
        self._queues: dict[uuid.UUID, set[asyncio.Queue]] = {}

    def add(self, user_id: uuid.UUID) -> asyncio.Queue:
        q: asyncio.Queue = asyncio.Queue(maxsize=200)
        self._queues.setdefault(user_id, set()).add(q)
        return q

    def remove(self, user_id: uuid.UUID, q: asyncio.Queue) -> None:
        qs = self._queues.get(user_id)
        if qs:
            qs.discard(q)
            if not qs:
                self._queues.pop(user_id, None)

    def publish(self, user_id: uuid.UUID, item: dict) -> None:
        for q in list(self._queues.get(user_id, ())):
            try:
                q.put_nowait(item)
            except asyncio.QueueFull:
                pass  # phone will fetch it on reconnect


hub = LiveHub()


def to_item(n: Notification) -> dict:
    return {
        "id": n.id,
        "kind": n.kind,
        "device_id": str(n.device_id) if n.device_id else None,
        "title": n.title,
        "body": n.body,
        "created_at": n.created_at.isoformat() if n.created_at else None,
    }


# ------------------------------------------------------------------ settings
DEFAULT_PREFS = dict(
    via_app=True, via_bale=False, via_sms=True,
    ev_fault=True, ev_recovered=True, ev_offline=True, ev_power=False,
    muted_devices=[], lang="fa",
)


async def get_prefs(db: AsyncSession, user_id: uuid.UUID) -> NotificationPrefs:
    p = await db.get(NotificationPrefs, user_id)
    if p is None:
        p = NotificationPrefs(user_id=user_id, **DEFAULT_PREFS)
    return p


# ------------------------------------------------------------------ audience
async def device_audience(db: AsyncSession, device: Device) -> dict[uuid.UUID, bool]:
    """Everyone who can see the plug -> True if they own it (household admin,
    or the person who added an unlinked plug)."""
    people: dict[uuid.UUID, bool] = {}
    if device.household_id is not None:
        rows = await db.execute(
            select(HouseholdMember.user_id, HouseholdMember.role).where(
                HouseholdMember.household_id == device.household_id
            )
        )
        for uid, role in rows.all():
            people[uid] = people.get(uid, False) or role == "admin"
    else:
        prov = await db.scalar(
            select(DeviceEvent.initiator_id).where(
                DeviceEvent.device_id == device.id,
                DeviceEvent.type == "provisioned",
                DeviceEvent.initiator_id.is_not(None),
            ).limit(1)
        )
        if prov is not None:
            people[prov] = True

    scopes = [and_(SharePermission.scope == "device", SharePermission.scope_id == device.id)]
    if device.household_id is not None:
        scopes.append(and_(SharePermission.scope == "household",
                           SharePermission.scope_id == device.household_id))
    now = datetime.now(timezone.utc)
    shared = await db.execute(
        select(SharePermission.grantee_user_id).where(
            SharePermission.grantee_user_id.is_not(None),
            SharePermission.deleted_at.is_(None),
            SharePermission.status == "accepted",
            or_(SharePermission.expires_at.is_(None), SharePermission.expires_at > now),
            or_(*scopes),
        )
    )
    for (uid,) in shared.all():
        people.setdefault(uid, False)
    return people


# ------------------------------------------------------------------ sending
_last_sent: dict[tuple, float] = {}     # (user, device, kind) -> monotonic time
_last_sms: dict[tuple, float] = {}      # (user, device) -> monotonic time
_actor: dict[uuid.UUID, tuple[uuid.UUID, float]] = {}


def note_actor(device_id: uuid.UUID, user_id: uuid.UUID) -> None:
    """The app switched the plug for this user: don't tell them they did it."""
    _actor[device_id] = (user_id, time.monotonic())


def _recent(store: dict, key: tuple, gap: float) -> bool:
    now = time.monotonic()
    if now - store.get(key, -1e9) < gap:
        return True
    store[key] = now
    return False


async def _send_bale(phone: str, text: str) -> None:
    from app.services import bale_service

    if not bale_service.enabled():
        return
    try:
        async with async_session_factory() as db:
            chat_id = await bale_service.get_chat_id_for_phone(db, phone)
        if chat_id:
            await bale_service.send_message(chat_id, text)
    except Exception:
        logger.exception("Bale alert to %s failed", phone)


async def _send_sms(phone: str, text: str) -> None:
    from app.services.sms_service import send_text_sms

    try:
        await send_text_sms(phone, text)
    except Exception:
        logger.exception("Fault SMS to %s failed", phone)


async def notify(device_id: uuid.UUID, kind: str, ctx: dict | None = None) -> int:
    """Send one alert about a plug to everyone who wants it. Returns how many
    people were told in the app."""
    ctx = ctx or {}
    skip_user = None
    if kind == "power" and ctx.get("src") == "mqtt":
        who = _actor.get(device_id)
        if who and time.monotonic() - who[1] < ACTOR_WINDOW_S:
            skip_user = who[0]

    created: list[Notification] = []
    later: list = []
    async with async_session_factory() as db:
        device = await db.get(Device, device_id)
        if device is None or device.deleted_at is not None:
            return 0
        name = device.name or device.serial
        audience = await device_audience(db, device)
        for uid, owner in audience.items():
            if uid == skip_user:
                continue
            prefs = await get_prefs(db, uid)
            if not getattr(prefs, KIND_FLAG.get(kind, "ev_power")):
                continue
            if str(device_id) in (prefs.muted_devices or []):
                continue
            if _recent(_last_sent, (uid, device_id, kind), REPEAT_GAP_S):
                continue
            user = await db.get(User, uid)
            if user is None or user.deleted_at is not None:
                continue
            title, body = _texts(kind, prefs.lang, name, ctx)
            if prefs.via_app:
                n = Notification(user_id=uid, device_id=device_id, kind=kind,
                                 title=title, body=body)
                db.add(n)
                created.append(n)
            if prefs.via_bale:
                later.append(_send_bale(user.phone, f"{title}\n{body}".strip()))
            if (kind == "fault" and owner and prefs.via_sms
                    and not _recent(_last_sms, (uid, device_id), SMS_EVERY_S)):
                later.append(_send_sms(user.phone, _sms_text(name, prefs.lang)))
        await db.commit()
        for n in created:
            await db.refresh(n)
            hub.publish(n.user_id, to_item(n))
    for job in later:
        asyncio.create_task(job)
    if created or later:
        logger.info("Alert %s for %s: %d in app, %d other", kind, device_id, len(created), len(later))
    return len(created)


# ------------------------------------------------------------------ MQTT hook
_offline_wait: dict[uuid.UUID, asyncio.Task] = {}
_offline_told: set[uuid.UUID] = set()


def _spawn(coro) -> None:
    task = asyncio.create_task(coro)
    task.add_done_callback(
        lambda t: t.exception() and logger.error("Alert task failed: %s", t.exception())
        if not t.cancelled() else None
    )


async def _offline_after_grace(device_id: uuid.UUID, reason: str) -> None:
    try:
        await asyncio.sleep(OFFLINE_GRACE_S)
        async with async_session_factory() as db:
            st = await db.get(DeviceState, device_id)
            still_off = st is not None and st.connectivity == "offline"
        if still_off:
            _offline_told.add(device_id)
            await notify(device_id, "offline", {"reason": reason})
    finally:
        _offline_wait.pop(device_id, None)


def device_went_offline(device_id: uuid.UUID, reason: str | None) -> None:
    if device_id in _offline_wait or device_id in _offline_told:
        return
    _offline_wait[device_id] = asyncio.create_task(
        _offline_after_grace(device_id, reason or "lost"))


def device_came_online(device_id: uuid.UUID, reset_reason: str | None) -> None:
    task = _offline_wait.pop(device_id, None)
    if task is not None:
        task.cancel()          # back within the grace time: say nothing
    if device_id in _offline_told:
        _offline_told.discard(device_id)
        _spawn(notify(device_id, "online", {"reset_reason": reset_reason}))


def on_mqtt(device_id: uuid.UUID, suffix: str, data: dict, retained: bool) -> None:
    """Called after every processed plug message."""
    if retained:
        return  # the broker replaying old news, not something that just happened
    if suffix == "event":
        t = data.get("type")
        if t == "fault":
            _spawn(notify(device_id, "fault", data))
        elif t == "fault_cleared":
            _spawn(notify(device_id, "recovered", data))
        elif t in ("power_on", "power_off"):
            src = data.get("src") or ""
            if src not in ("fault", "fault_recovered"):  # covered by fault alerts
                _spawn(notify(device_id, "power",
                              {"power": t.split("_")[1], "src": src}))
    elif suffix == "state":
        # A fresh state message proves the plug is alive (it may have been
        # marked offline by the silence check without an MQTT goodbye).
        if device_id in _offline_wait or device_id in _offline_told:
            device_came_online(device_id, None)
    elif suffix == "online":
        from app.services.device_service import availability_status

        status = availability_status(data)
        if status == "offline":
            device_went_offline(device_id, data.get("reason"))
        elif status == "online":
            device_came_online(device_id, data.get("reset_reason"))


# ------------------------------------------------------------------ upkeep
async def cleanup_loop(stop: asyncio.Event) -> None:
    while not stop.is_set():
        try:
            async with async_session_factory() as db:
                cutoff = datetime.now(timezone.utc) - timedelta(days=KEEP_DAYS)
                await db.execute(delete(Notification).where(Notification.created_at < cutoff))
                await db.commit()
        except Exception:
            logger.exception("Notification cleanup failed")
        try:
            await asyncio.wait_for(stop.wait(), timeout=3600)
        except asyncio.TimeoutError:
            pass


def dumps(item: dict) -> str:
    return json.dumps(item, ensure_ascii=False)
