import asyncio
import logging
from contextlib import asynccontextmanager
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy import text
from app.config import settings
from app.database import engine
from app.logging_conf import configure_logging
from app.exceptions import register_exception_handlers
from app.services.mqtt_service import MQTTService
from app.services.realtime_service import RealtimeService
from app.services.bale_service import poll_updates_loop
from app.services.presence_service import presence_loop
from app.routers import health, auth, households, devices, shares, ws, dev, admin, notify
from app.services import notification_service

logger = logging.getLogger(__name__)


@asynccontextmanager
async def lifespan(app: FastAPI):
    configure_logging()
    try:
        async with engine.connect() as conn:
            await conn.execute(text("SELECT 1"))
        logger.info("Database connection OK")
    except Exception as e:
        logger.warning("Database not reachable at startup: %s", e)

    mqtt = MQTTService()
    realtime = RealtimeService()

    async def on_mqtt_state_change(device_id, suffix, data, retained=False):
        from app.services.device_service import (
            availability_status,
            normalize_network_telemetry,
        )

        if suffix == "state":
            payload = dict(data)
            net = normalize_network_telemetry(data)
            if net.get("ip"):
                payload["lan_ip"] = net["ip"]
            if net.get("wifi_ssid"):
                payload["wifi_ssid"] = net["wifi_ssid"]
            await realtime.broadcast(device_id, "state_update", payload)
        elif suffix == "event":
            await realtime.broadcast(device_id, "device_event", data)
        elif suffix == "online":
            connectivity = availability_status(data)
            payload: dict = {"connectivity": connectivity}
            if connectivity == "offline":
                payload["offline_reason"] = data.get("reason") or "lost"
            elif data.get("reset_reason"):
                payload["reset_reason"] = data["reset_reason"]
            net = normalize_network_telemetry(data)
            if net.get("ip"):
                payload["lan_ip"] = net["ip"]
            if net.get("wifi_ssid"):
                payload["wifi_ssid"] = net["wifi_ssid"]
            await realtime.broadcast(device_id, "connectivity_change", payload)

    async def on_mqtt_alert(device_id, suffix, data, retained=False):
        notification_service.on_mqtt(device_id, suffix, data, retained)

    mqtt.on_state_change(on_mqtt_state_change)
    mqtt.on_state_change(on_mqtt_alert)

    try:
        await mqtt.start()
        logger.info("MQTT service started")
    except Exception as e:
        logger.warning("MQTT broker not reachable at startup: %s", e)

    app.state.mqtt = mqtt
    app.state.realtime = realtime

    bale_stop = asyncio.Event()
    bale_task = asyncio.create_task(poll_updates_loop(bale_stop))
    app.state.bale_stop = bale_stop
    app.state.bale_task = bale_task
    presence_task = asyncio.create_task(presence_loop(bale_stop, realtime))
    cleanup_task = asyncio.create_task(notification_service.cleanup_loop(bale_stop))

    yield

    bale_stop.set()
    bale_task.cancel()
    presence_task.cancel()
    cleanup_task.cancel()
    try:
        await bale_task
    except asyncio.CancelledError:
        pass

    await mqtt.stop()
    await engine.dispose()
    logger.info("Shutdown complete")


app = FastAPI(
    title="SmartPlug API",
    version=settings.APP_VERSION,
    lifespan=lifespan,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.CORS_ORIGINS.split(","),
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

register_exception_handlers(app)

app.include_router(health.router, tags=["health"])
app.include_router(auth.router, prefix="/v1/auth", tags=["auth"])
app.include_router(households.router, prefix="/v1/households", tags=["households"])
app.include_router(devices.router, prefix="/v1/devices", tags=["devices"])
app.include_router(shares.router, prefix="/v1/shares", tags=["shares"])
app.include_router(ws.router, prefix="/v1", tags=["ws"])
app.include_router(dev.router, prefix="/v1", tags=["dev"])
app.include_router(admin.router, prefix="/v1/admin", tags=["admin"])
app.include_router(notify.router, prefix="/v1/notify", tags=["notify"])
