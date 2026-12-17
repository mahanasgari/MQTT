"""Async MQTT client service using gmqtt.

Connects to the cloud MQTT broker, subscribes to device telemetry topics,
publishes commands, and persists state/events to the database.
"""
import asyncio
import uuid
import json
import logging
import socket
from collections.abc import Callable, Awaitable
from gmqtt import Client as MQTTClient
from app.config import settings
from app.database import async_session_factory
from app.services.device_service import (
    handle_state_message,
    handle_event_message,
    handle_availability_message,
    availability_status,
)

logger = logging.getLogger(__name__)

TOPIC_STATE = "tele/+/state"
TOPIC_EVENT = "tele/+/event"
TOPIC_AVAILABILITY = "tele/+/online"

StateChangeCallback = Callable[[uuid.UUID, str, dict], Awaitable[None]]


def _unique_client_id() -> str:
    """Avoid broker kicks when lab + VPS APIs share the same configured id."""
    base = (settings.MQTT_CLIENT_ID or "smartplug-backend").strip() or "smartplug-backend"
    host = socket.gethostname().split(".")[0][:24] or "host"
    return f"{base}-{host}-{uuid.uuid4().hex[:8]}"


class PowerCommandPending(Exception):
    pass


class MQTTService:
    """Manages the async MQTT connection and message routing."""

    def __init__(self):
        self._client_id = _unique_client_id()
        self._client = MQTTClient(self._client_id)
        self._client.on_connect = self._on_connect
        self._client.on_message = self._on_message
        self._client.on_disconnect = self._on_disconnect
        self._disconnected = False
        self._state_change_callbacks: list[StateChangeCallback] = []
        self._connected = False
        self._pending_power: dict[str, tuple[str, asyncio.Future[None]]] = {}
        self._reconnect_task: asyncio.Task | None = None

    @property
    def is_connected(self) -> bool:
        return self._connected and not self._disconnected

    async def start(self):
        logger.info(
            "Connecting to MQTT broker at %s:%s as %s",
            settings.MQTT_BROKER_HOST,
            settings.MQTT_BROKER_PORT,
            self._client_id,
        )
        if settings.MQTT_USERNAME:
            self._client.set_auth_credentials(
                settings.MQTT_USERNAME, settings.MQTT_PASSWORD or ""
            )
        await self._client.connect(
            settings.MQTT_BROKER_HOST,
            settings.MQTT_BROKER_PORT,
            version=4,
        )

    async def stop(self):
        self._disconnected = True
        if self._reconnect_task and not self._reconnect_task.done():
            self._reconnect_task.cancel()
        await self._client.disconnect()
        logger.info("MQTT client disconnected")

    def _on_connect(self, client, flags, rc, properties):
        self._connected = True
        logger.info("MQTT connected (rc=%s) client_id=%s", rc, self._client_id)
        client.subscribe(TOPIC_STATE, qos=1)
        client.subscribe(TOPIC_EVENT, qos=1)
        client.subscribe(TOPIC_AVAILABILITY, qos=1)
        logger.info(
            "Subscribed to %s, %s, %s", TOPIC_STATE, TOPIC_EVENT, TOPIC_AVAILABILITY
        )

    def _on_disconnect(self, client, packet, exc=None):
        self._connected = False
        if not self._disconnected:
            logger.warning("MQTT disconnected unexpectedly: %s — scheduling reconnect", exc)
            try:
                loop = asyncio.get_running_loop()
                if self._reconnect_task is None or self._reconnect_task.done():
                    self._reconnect_task = loop.create_task(self._reconnect_loop())
            except RuntimeError:
                logger.warning("No running loop to schedule MQTT reconnect")

    async def _reconnect_loop(self):
        delay = max(1, int(settings.MQTT_RECONNECT_DELAY_MIN or 1))
        max_delay = max(delay, int(settings.MQTT_RECONNECT_DELAY_MAX or 60))
        while not self._disconnected and not self._connected:
            try:
                logger.info("MQTT reconnect in %ss…", delay)
                await asyncio.sleep(delay)
                if self._disconnected:
                    return
                # Fresh client id so a stale session cannot block us
                self._client_id = _unique_client_id()
                self._client = MQTTClient(self._client_id)
                self._client.on_connect = self._on_connect
                self._client.on_message = self._on_message
                self._client.on_disconnect = self._on_disconnect
                if settings.MQTT_USERNAME:
                    self._client.set_auth_credentials(
                        settings.MQTT_USERNAME, settings.MQTT_PASSWORD or ""
                    )
                await self._client.connect(
                    settings.MQTT_BROKER_HOST,
                    settings.MQTT_BROKER_PORT,
                    version=4,
                )
                return
            except Exception as e:
                logger.warning("MQTT reconnect failed: %s", e)
                delay = min(max_delay, delay * 2)

    async def _on_message(self, client, topic, payload, qos, properties):
        try:
            raw = payload.decode("utf-8")
            data = json.loads(raw)
        except (UnicodeDecodeError, json.JSONDecodeError) as e:
            logger.warning("Invalid MQTT payload on %s: %s", topic, e)
            return

        parts = topic.split("/")
        if len(parts) < 3:
            logger.warning("Unrecognized topic format: %s", topic)
            return

        serial = parts[1]
        suffix = parts[2]

        # A retained message is the broker replaying old news (e.g. after we
        # reconnect). It must not make a dead plug look alive.
        retained = bool((properties or {}).get("retain"))
        if retained and suffix == "event":
            return
        if retained and suffix == "online" and availability_status(data) == "online":
            return
        if retained and suffix == "state":
            data = {k: v for k, v in data.items() if k != "connectivity"}

        logger.debug("MQTT message topic=%s serial=%s suffix=%s", topic, serial, suffix)

        async with async_session_factory() as session:
            try:
                device_id: uuid.UUID | None = None
                if suffix == "state":
                    device_id = await handle_state_message(session, serial, data, fresh=not retained)
                elif suffix == "event":
                    device_id = await handle_event_message(session, serial, data)
                elif suffix == "online":
                    device_id = await handle_availability_message(session, serial, data, fresh=not retained)
                else:
                    logger.debug("Ignored topic suffix: %s", suffix)
                    return

                await session.commit()

                if device_id is not None:
                    pending = self._pending_power.get(serial)
                    # Firmware publishes tele/.../state retained; confirm on
                    # matching src/power regardless of the retain flag.
                    if (
                        pending
                        and suffix == "state"
                        and data.get("src") == "mqtt"
                    ):
                        expected, confirmation = pending
                        if data.get("power") == expected and not confirmation.done():
                            confirmation.set_result(None)
                    await self._notify_state_change(device_id, suffix, data, retained)

                logger.info("Processed %s from %s (%s)", suffix, serial, data.get("type", ""))
            except Exception as e:
                await session.rollback()
                logger.error("Failed to process MQTT message on %s: %s", topic, e)

    def on_state_change(self, callback: StateChangeCallback):
        self._state_change_callbacks.append(callback)

    def _get_suffix_map(self, suffix: str):
        return suffix

    async def _notify_state_change(
        self, device_id: uuid.UUID, suffix: str, data: dict, retained: bool = False
    ):
        """Invoke all registered state-change callbacks."""
        for cb in self._state_change_callbacks:
            try:
                await cb(device_id, suffix, data, retained)
            except Exception as e:
                logger.error("State change callback error: %s", e)

    async def confirm_power(self, serial: str, power: str) -> None:
        if serial in self._pending_power:
            raise PowerCommandPending()
        confirmation = asyncio.get_running_loop().create_future()
        self._pending_power[serial] = (power, confirmation)
        try:
            await self.publish_command(serial, "power", power)
            await asyncio.wait_for(confirmation, timeout=6)
        finally:
            self._pending_power.pop(serial, None)

    async def publish_command(
        self, serial: str, command: str, value: str
    ) -> None:
        """Publish a control command to a device.

        Publishes to ``cmnd/{serial}/{command}`` with *value* as payload.
        Example: ``cmnd/SP123456789/power`` → ``on``
        """
        if not self.is_connected:
            raise ConnectionError("MQTT disconnected")
        topic = f"cmnd/{serial}/{command}"
        logger.info("Publishing %s → %s", topic, value)
        self._client.publish(topic, value, qos=1)

    def publish_json(self, topic: str, payload: dict) -> None:
        """Publish a JSON payload. No-op when the broker is disconnected."""
        if not self.is_connected:
            return
        raw = json.dumps(payload)
        logger.info("Publishing %s → %s", topic, raw)
        self._client.publish(topic, raw, qos=1)

    def publish_device_telemetry(
        self, serial: str, *, power: str | None = None, connectivity: str | None = None
    ) -> None:
        if power in ("on", "off") or connectivity in ("online", "offline"):
            state: dict = {}
            if power in ("on", "off"):
                state["power"] = power
            if connectivity in ("online", "offline"):
                state["connectivity"] = connectivity
            self.publish_json(f"tele/{serial}/state", state)
        if connectivity in ("online", "offline"):
            self.publish_json(f"tele/{serial}/online", {"status": connectivity})
