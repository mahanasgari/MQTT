import asyncio
import json
import unittest
from unittest.mock import AsyncMock, patch
from uuid import uuid4

from app.services.mqtt_service import MQTTService, PowerCommandPending


class PowerConfirmationTest(unittest.IsolatedAsyncioTestCase):
    async def test_only_matching_live_command_telemetry_confirms_power(self):
        mqtt = MQTTService()
        mqtt.publish_command = AsyncMock()
        task = asyncio.create_task(mqtt.confirm_power("SP123", "on"))
        await asyncio.sleep(0)
        with self.assertRaises(PowerCommandPending):
            await mqtt.confirm_power("SP123", "off")

        with (
            patch("app.services.mqtt_service.async_session_factory") as session_factory,
            patch("app.services.mqtt_service.handle_state_message", return_value=uuid4()),
        ):
            session_factory.return_value.__aenter__.return_value = AsyncMock()
            for power, source, retained in [
                ("on", "boot", False),
                ("off", "mqtt", False),
                ("on", "mqtt", True),
            ]:
                payload = json.dumps({"power": power, "src": source}).encode()
                await mqtt._on_message(None, "tele/SP123/state", payload, 1, {"retain": retained})
                self.assertFalse(task.done())
            await mqtt._on_message(
                None, "tele/SP123/state", b'{"power":"on","src":"mqtt"}', 1, {}
            )

        await task
        self.assertEqual(mqtt._pending_power, {})

    async def test_failed_publish_releases_pending_command(self):
        mqtt = MQTTService()
        with self.assertRaises(ConnectionError):
            await mqtt.confirm_power("SP123", "on")
        self.assertEqual(mqtt._pending_power, {})

    async def test_no_telemetry_times_out_and_releases_pending_command(self):
        mqtt = MQTTService()
        mqtt.publish_command = AsyncMock()
        with patch("app.services.mqtt_service.asyncio.wait_for", side_effect=TimeoutError):
            with self.assertRaises(TimeoutError):
                await mqtt.confirm_power("SP123", "on")
        self.assertEqual(mqtt._pending_power, {})
