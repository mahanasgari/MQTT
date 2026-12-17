"""Mark silent devices offline.

Plugs publish state every 60 s. The broker's last-will normally reports a
dead plug, but a will can be lost (broker restart, backend reconnecting at the
wrong moment), leaving a plug "online" forever. This sweep is the safety net.
"""
import asyncio
import logging
from datetime import datetime, timedelta, timezone

from sqlalchemy import select

from app.database import async_session_factory
from app.models.device_state import DeviceState
from app.services.device_service import create_device_event

logger = logging.getLogger(__name__)

STALE_AFTER = timedelta(seconds=180)  # 3 missed heartbeats
SWEEP_EVERY = 60


async def sweep_stale_devices(realtime=None) -> int:
    cutoff = datetime.now(timezone.utc) - STALE_AFTER
    async with async_session_factory() as db:
        rows = (
            await db.execute(
                select(DeviceState).where(
                    DeviceState.connectivity == "online",
                    DeviceState.last_seen_at < cutoff,
                )
            )
        ).scalars().all()
        for st in rows:
            st.connectivity = "offline"
            st.offline_reason = "timeout"
            await create_device_event(
                db,
                st.device_id,
                "device_offline",
                initiator="system",
                payload={"source": "presence_timeout",
                         "last_seen_at": st.last_seen_at.isoformat()},
            )
        if rows:
            await db.commit()
    for st in rows:
        logger.info("Device %s silent since %s -> offline", st.device_id, st.last_seen_at)
        try:
            from app.services.notification_service import device_went_offline

            device_went_offline(st.device_id, "timeout")
        except Exception:
            logger.warning("Offline alert for %s failed", st.device_id)
        if realtime is not None:
            try:
                await realtime.broadcast(st.device_id, "connectivity_change",
                                         {"connectivity": "offline",
                                          "offline_reason": "timeout"})
            except Exception:
                logger.warning("Broadcast offline for %s failed", st.device_id)
    return len(rows)


async def presence_loop(stop: asyncio.Event, realtime=None) -> None:
    while not stop.is_set():
        try:
            await sweep_stale_devices(realtime)
        except Exception:
            logger.exception("Presence sweep failed")
        try:
            await asyncio.wait_for(stop.wait(), timeout=SWEEP_EVERY)
        except asyncio.TimeoutError:
            pass
