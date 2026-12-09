"""Business logic for device state and event persistence.
Called by MQTT callbacks and API routes.
"""
import uuid
import logging
from datetime import datetime, timezone
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession
from app.models.device import Device
from app.models.device_state import DeviceState
from app.models.device_event import DeviceEvent
from app.models.device_network_config import DeviceNetworkConfig

logger = logging.getLogger(__name__)

_SKIP_IPS = frozenset({"", "0.0.0.0", "0:0:0:0:0:0:0:0"})


def normalize_network_telemetry(data: dict) -> dict:
    """Map MQTT / state field aliases to ``device_network_config`` keys."""
    out: dict = {}
    ip = data.get("ip") or data.get("lan_ip") or data.get("ip_address")
    if ip is not None:
        ip_str = str(ip).strip()
        if ip_str.lower() not in _SKIP_IPS:
            out["ip"] = ip_str
    mac = data.get("mac") or data.get("mac_address")
    if mac is not None:
        mac_str = str(mac).strip()
        if mac_str:
            out["mac"] = mac_str
    ssid = data.get("wifi_ssid") or data.get("ssid")
    if ssid is not None:
        ssid_str = str(ssid).strip()
        if ssid_str:
            out["wifi_ssid"] = ssid_str
    rssi = data.get("rssi")
    if rssi is None:
        rssi = data.get("wifi_rssi")
    if rssi is not None:
        try:
            out["rssi"] = int(rssi)
        except (TypeError, ValueError):
            pass
    fw = data.get("firmware_version") or data.get("fw")
    if fw is not None:
        fw_str = str(fw).strip()
        if fw_str:
            out["firmware_version"] = fw_str
    return out


def availability_status(data: dict) -> str:
    raw = data.get("status")
    if raw is None:
        raw = data.get("connectivity")
    if raw in ("online", "offline"):
        return raw
    return "online"


async def get_device_by_serial(db: AsyncSession, serial: str) -> Device | None:
    result = await db.execute(select(Device).where(Device.serial == serial))
    return result.scalar_one_or_none()


async def update_device_state(
    db: AsyncSession, device_id: uuid.UUID, data: dict, fresh: bool = True
) -> DeviceState:
    state = await db.get(DeviceState, device_id)
    if state is None:
        state = DeviceState(device_id=device_id)
        db.add(state)

    if "power" in data and data["power"] in ("on", "off"):
        if state.power != data["power"]:
            state.power = data["power"]
            state.last_changed_at = datetime.now(timezone.utc)

    if "connectivity" in data and data["connectivity"] in ("online", "offline"):
        if state.connectivity != data["connectivity"]:
            state.connectivity = data["connectivity"]
            state.last_changed_at = datetime.now(timezone.utc)

    if data.get("connectivity") == "online":
        state.offline_reason = None
    elif data.get("connectivity") == "offline" and "offline_reason" in data:
        state.offline_reason = str(data["offline_reason"])[:20]

    if data.get("fault") in ("ok", "error", "recovering"):
        state.fault = data["fault"]

    if "voltage" in data:
        state.voltage = float(data["voltage"])
    if "current" in data:
        state.current = float(data["current"])
    if "power_consumption" in data:
        state.power_consumption = float(data["power_consumption"])

    if fresh:
        state.last_seen_at = datetime.now(timezone.utc)
    return state


async def create_device_event(
    db: AsyncSession,
    device_id: uuid.UUID,
    event_type: str,
    initiator: str = "device",
    initiator_id: uuid.UUID | None = None,
    payload: dict | None = None,
    occurred_at: datetime | None = None,
) -> DeviceEvent:
    event = DeviceEvent(
        device_id=device_id,
        type=event_type,
        initiator=initiator,
        initiator_id=initiator_id,
        payload=payload,
        occurred_at=occurred_at or datetime.now(timezone.utc),
    )
    db.add(event)
    return event


async def upsert_device_network(
    db: AsyncSession, device_id: uuid.UUID, data: dict
) -> DeviceNetworkConfig | None:
    fields = normalize_network_telemetry(data)
    if not fields:
        return None

    result = await db.execute(
        select(DeviceNetworkConfig).where(DeviceNetworkConfig.device_id == device_id)
    )
    config = result.scalar_one_or_none()
    if config is None:
        config = DeviceNetworkConfig(device_id=device_id)
        db.add(config)

    if "ip" in fields:
        config.ip_address = fields["ip"]
    if "mac" in fields:
        config.mac_address = fields["mac"]
    if "wifi_ssid" in fields:
        config.wifi_ssid = fields["wifi_ssid"]
    if "rssi" in fields:
        config.wifi_rssi = fields["rssi"]
    if "firmware_version" in fields:
        config.firmware_version = fields["firmware_version"]

    config.last_seen_at = datetime.now(timezone.utc)
    return config


async def handle_state_message(
    db: AsyncSession, serial: str, data: dict, fresh: bool = True
) -> uuid.UUID | None:
    device = await get_device_by_serial(db, serial)
    if device is None:
        logger.warning("State from unknown device serial=%s", serial)
        return None

    existing = await db.get(DeviceState, device.id)
    prev_power = existing.power if existing else None

    state = await update_device_state(db, device.id, data, fresh=fresh)
    await upsert_device_network(db, device.id, data)

    fw = data.get("fw") or data.get("firmware_version")
    if (
        isinstance(fw, str)
        and fw.strip()
        and (device.firmware_version or "").lower() != "virtual"
        and device.firmware_version != fw.strip()[:20]
    ):
        device.firmware_version = fw.strip()[:20]

    # Firmware 2.x sends its own tele/.../event for every switch (it carries
    # "src"); only derive an event here for older firmware that does not.
    if prev_power is not None and state.power != prev_power and "src" not in data:
        await create_device_event(
            db,
            device_id=device.id,
            event_type=f"power_{state.power}",
            initiator="device",
            payload={"previous": prev_power},
        )

    return device.id


def initiator_from_src(src) -> str:
    """Who switched the plug, from the firmware's "src" field."""
    if src in ("mqtt", "http_lan", "http_ap", "app"):
        return "user"      # from the app (cloud, home Wi-Fi or plug hotspot)
    return "device"        # physical button, boot restore, unknown


async def handle_event_message(db: AsyncSession, serial: str, data: dict) -> uuid.UUID | None:
    device = await get_device_by_serial(db, serial)
    if device is None:
        logger.warning("Event from unknown device serial=%s", serial)
        return None

    event_type = data.get("type", "unknown")
    occurred_at_str = data.get("occurred_at")

    occurred_at = None
    if occurred_at_str:
        try:
            occurred_at = datetime.fromisoformat(occurred_at_str)
        except ValueError:
            occurred_at = datetime.now(timezone.utc)

    await create_device_event(
        db,
        device_id=device.id,
        event_type=event_type,
        initiator=initiator_from_src(data.get("src")),
        payload={k: v for k, v in data.items() if k not in ("type", "occurred_at")},
        occurred_at=occurred_at,
    )

    if event_type in ("power_on", "power_off"):
        power_val = event_type.split("_")[1]
        await update_device_state(db, device.id, {"power": power_val})
    elif event_type == "device_online":
        await update_device_state(db, device.id, {"connectivity": "online"})
        await upsert_device_network(db, device.id, data)
    elif event_type == "device_offline":
        await update_device_state(
            db, device.id,
            {"connectivity": "offline", "offline_reason": str(data.get("reason") or "lost")},
        )
    elif event_type in ("fault", "fault_recovering", "fault_cleared"):
        fault = {"fault": "error", "fault_recovering": "recovering"}.get(event_type, "ok")
        await update_device_state(db, device.id, {"fault": fault})

    return device.id


async def handle_availability_message(
    db: AsyncSession, serial: str, data: dict, fresh: bool = True
) -> uuid.UUID | None:
    device = await get_device_by_serial(db, serial)
    if device is None:
        logger.warning("Availability from unknown device serial=%s", serial)
        return None

    status = availability_status(data)
    existing = await db.get(DeviceState, device.id)
    if not fresh and existing is not None and existing.connectivity == status:
        return device.id  # replayed news we already know: no duplicate event
    payload = {k: v for k, v in data.items() if k not in ("status", "connectivity")}
    update: dict = {"connectivity": status}
    if status == "offline":
        # Firmware 2.1.1+: "lost" from the broker's last-will (power or Wi-Fi
        # cut), "reset"/"wifi" said by the plug itself. Older firmware: none.
        update["offline_reason"] = str(data.get("reason") or "lost")
        payload.setdefault("reason", update["offline_reason"])
    elif existing is not None and existing.offline_reason:
        payload["was_offline_because"] = existing.offline_reason
    await update_device_state(db, device.id, update, fresh=fresh)
    await upsert_device_network(db, device.id, data)

    await create_device_event(
        db,
        device_id=device.id,
        event_type=f"device_{status}",
        initiator="device",
        payload=payload,
    )

    return device.id


async def apply_local_telemetry(
    db: AsyncSession,
    device: Device,
    *,
    power: str | None = None,
    connectivity: str | None = None,
    initiator: str = "user",
    initiator_id: uuid.UUID | None = None,
) -> dict:
    """Apply power/connectivity as if the device published MQTT telemetry."""
    data: dict = {}
    if power in ("on", "off"):
        data["power"] = power
    if connectivity in ("online", "offline"):
        data["connectivity"] = connectivity
    if not data:
        return data

    existing = await db.get(DeviceState, device.id)
    if existing is None:
        existing = DeviceState(device_id=device.id)
        db.add(existing)
        await db.flush()

    prev_power = existing.power
    prev_conn = existing.connectivity
    await update_device_state(db, device.id, data)

    if power in ("on", "off") and prev_power != power:
        await create_device_event(
            db,
            device.id,
            f"power_{power}",
            initiator=initiator,
            initiator_id=initiator_id,
            payload={"previous": prev_power, "source": "local_simulate"},
        )
    if connectivity in ("online", "offline") and prev_conn != connectivity:
        await create_device_event(
            db,
            device.id,
            f"device_{connectivity}",
            initiator=initiator,
            initiator_id=initiator_id,
            payload={"source": "local_simulate"},
        )
    return data

