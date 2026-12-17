"""OTP delivery (SMS / Bale).

Development: logs the code (console print).
Providers:
  - log
  - bale: Bale bot OTP after user shares phone (https://docs.bale.ai/)
  - amootsms: AMOOTSMS_TOKEN + SendQuickOTP
  - melipayamak: Melipayamak REST / console OTP
"""
from __future__ import annotations

import logging

import httpx

from app.config import settings
from app.services.bale_service import BaleNotLinkedError, send_otp_via_bale

logger = logging.getLogger(__name__)

AMOOT_SEND_QUICK_OTP = "https://portal.amootsms.com/rest/SendQuickOTP"
MELI_REST_BASE = "https://rest.payamak-panel.com/api/SendSMS"
MELI_CONSOLE_OTP = "https://console.melipayamak.com/api/send/otp/{api_key}"


class SmsProvider:
    async def send_otp(self, phone: str, code: str) -> None:
        raise NotImplementedError


class LogSmsProvider(SmsProvider):
    async def send_otp(self, phone: str, code: str) -> None:
        logger.info("OTP SMS (log provider) to %s: %s", phone, code)
        print(f"[dev-otp] {phone} → {code}", flush=True)


def to_iran_mobile(phone: str) -> str:
    """Iranian mobiles like 0912… (not +98…)."""
    p = phone.strip().replace(" ", "")
    if p.startswith("+98"):
        return "0" + p[3:]
    if p.startswith("98") and len(p) >= 12:
        return "0" + p[2:]
    if p.startswith("09"):
        return p
    return p


class AmootSmsProvider(SmsProvider):
    """AmootSMS SendQuickOTP — requires an approved OTP pattern with ``code`` var."""

    def __init__(self, token: str, code_length: int = 6):
        self._token = token.strip()
        self._code_length = max(4, min(8, int(code_length)))

    async def send_otp(self, phone: str, code: str) -> None:
        mobile = to_iran_mobile(phone)
        async with httpx.AsyncClient(timeout=20.0) as client:
            resp = await client.post(
                AMOOT_SEND_QUICK_OTP,
                headers={"Authorization": self._token},
                data={
                    "Mobile": mobile,
                    "CodeLength": str(self._code_length),
                    "OptionalCode": code,
                },
            )
            body = resp.text[:800]
            if resp.status_code >= 400:
                logger.error(
                    "AmootSMS OTP HTTP %s body=%s", resp.status_code, body
                )
                resp.raise_for_status()
            try:
                payload = resp.json()
            except Exception:
                logger.error("AmootSMS non-JSON response: %s", body)
                raise RuntimeError("AmootSMS returned non-JSON response") from None

            status = str(
                payload.get("Status")
                or (payload.get("Data") or {}).get("Status")
                or ""
            ).lower()
            if status and status not in ("success", "ok"):
                logger.error("AmootSMS OTP rejected: %s", payload)
                raise RuntimeError(
                    f"AmootSMS OTP failed: {payload.get('MessageText') or status}"
                )

            logger.info("AmootSMS OTP sent to %s", mobile)


class MeliPayamakSmsProvider(SmsProvider):
    """Melipayamak (ملی پیامک).

    Preferred: console OTP key → ``POST /api/send/otp/{apiKey}``.
    Fallback: classic REST ``SendOTP`` / pattern ``BaseServiceNumber`` with
    username + API password.
    """

    def __init__(
        self,
        api_key: str,
        username: str = "",
        sender: str = "",
        body_id: int | None = None,
        use_console: bool = True,
    ):
        self._api_key = api_key.strip()
        self._username = username.strip()
        self._sender = sender.strip()
        self._body_id = body_id
        self._use_console = use_console

    async def send_otp(self, phone: str, code: str) -> None:
        mobile = to_iran_mobile(phone)
        # Prefer classic REST when panel username is set (most reliable).
        if self._username and self._api_key:
            if self._body_id:
                await self._send_pattern(mobile, code)
            else:
                await self._send_rest_otp(mobile, code)
            return
        if self._use_console and self._api_key:
            await self._send_console_otp(mobile, code)
            return
        raise RuntimeError(
            "Melipayamak needs MELIPAYAMAK_USERNAME + MELIPAYAMAK_API_KEY "
            "(or a valid console API key)"
        )

    async def _send_console_otp(self, mobile: str, code: str) -> None:
        url = MELI_CONSOLE_OTP.format(api_key=self._api_key)
        async with httpx.AsyncClient(timeout=20.0) as client:
            resp = await client.post(
                url,
                json={"to": mobile, "code": code},
                headers={"Content-Type": "application/json"},
            )
            body = resp.text[:800]
            try:
                payload = resp.json()
            except Exception:
                logger.error("Melipayamak console non-JSON: %s", body)
                raise RuntimeError("Melipayamak console returned non-JSON") from None

            # Invalid console key → fall back to classic REST if username set.
            status = str(payload.get("status") or "")
            if "معتبر نیست" in status:
                if self._username:
                    logger.warning(
                        "Melipayamak console key rejected (%s); trying REST",
                        status,
                    )
                    if self._body_id:
                        await self._send_pattern(mobile, code)
                    else:
                        await self._send_rest_otp(mobile, code)
                    return
                raise RuntimeError(f"Melipayamak console key rejected: {status}")

            if resp.status_code >= 400:
                logger.error("Melipayamak console HTTP %s: %s", resp.status_code, payload)
                resp.raise_for_status()

            logger.info("Melipayamak console OTP sent to %s", mobile)

    async def _send_rest_otp(self, mobile: str, code: str) -> None:
        if not self._sender:
            raise RuntimeError(
                "Melipayamak REST SendOTP requires MELIPAYAMAK_FROM (line number)"
            )
        data = {
            "username": self._username,
            "password": self._api_key,
            "to": mobile,
            "from": self._sender,
            "code": code,
        }
        async with httpx.AsyncClient(timeout=20.0) as client:
            resp = await client.post(f"{MELI_REST_BASE}/SendOTP", data=data)
            await self._raise_if_rest_failed(resp, "SendOTP")
            logger.info("Melipayamak REST OTP sent to %s", mobile)

    async def _send_pattern(self, mobile: str, code: str) -> None:
        # Pattern vars are semicolon-separated in `text` for BaseServiceNumber.
        data = {
            "username": self._username,
            "password": self._api_key,
            "to": mobile,
            "bodyId": str(self._body_id),
            "text": code,
        }
        async with httpx.AsyncClient(timeout=20.0) as client:
            resp = await client.post(
                f"{MELI_REST_BASE}/BaseServiceNumber", data=data
            )
            await self._raise_if_rest_failed(resp, "BaseServiceNumber")
            logger.info(
                "Melipayamak pattern OTP (bodyId=%s) sent to %s",
                self._body_id,
                mobile,
            )

    async def _raise_if_rest_failed(self, resp: httpx.Response, label: str) -> None:
        body = resp.text[:800]
        if resp.status_code >= 400:
            logger.error("Melipayamak %s HTTP %s: %s", label, resp.status_code, body)
            resp.raise_for_status()
        try:
            payload = resp.json()
        except Exception:
            logger.error("Melipayamak %s non-JSON: %s", label, body)
            raise RuntimeError(f"Melipayamak {label} returned non-JSON") from None

        ret = payload.get("RetStatus")
        # Success is typically RetStatus == 1
        if ret is not None and int(ret) != 1:
            logger.error("Melipayamak %s rejected: %s", label, payload)
            raise RuntimeError(
                f"Melipayamak {label} failed: "
                f"{payload.get('StrRetStatus') or payload.get('Value') or ret}"
            )


def get_sms_provider() -> SmsProvider:
    provider = (settings.SMS_PROVIDER or "log").strip().lower()
    if provider in ("amootsms", "amoot"):
        token = (settings.AMOOTSMS_TOKEN or "").strip()
        if not token:
            logger.warning(
                "SMS_PROVIDER=amootsms but AMOOTSMS_TOKEN empty — falling back to log"
            )
            return LogSmsProvider()
        return AmootSmsProvider(
            token=token,
            code_length=settings.OTP_LENGTH,
        )
    if provider in ("melipayamak", "melli", "meli", "payamak"):
        api_key = (settings.MELIPAYAMAK_API_KEY or "").strip()
        if not api_key:
            logger.warning(
                "SMS_PROVIDER=melipayamak but MELIPAYAMAK_API_KEY empty — log fallback"
            )
            return LogSmsProvider()
        body_raw = (settings.MELIPAYAMAK_BODY_ID or "").strip()
        body_id = int(body_raw) if body_raw.isdigit() else None
        return MeliPayamakSmsProvider(
            api_key=api_key,
            username=settings.MELIPAYAMAK_USERNAME,
            sender=settings.MELIPAYAMAK_FROM,
            body_id=body_id,
            use_console=settings.MELIPAYAMAK_USE_CONSOLE,
        )
    if provider in ("bale", "balebot", "bale_bot"):
        token = (settings.BALE_BOT_TOKEN or "").strip()
        if not token:
            logger.warning(
                "SMS_PROVIDER=bale but BALE_BOT_TOKEN empty — falling back to log"
            )
            return LogSmsProvider()
        return BaleOtpProvider()
    if provider == "kavenegar":
        logger.warning(
            "SMS_PROVIDER=kavenegar is deprecated; use melipayamak, bale, or amootsms. "
            "Falling back to log."
        )
        return LogSmsProvider()
    return LogSmsProvider()


class BaleOtpProvider(SmsProvider):
    async def send_otp(self, phone: str, code: str) -> None:
        await send_otp_via_bale(phone, code)


def get_provider_for_channel(channel: str) -> SmsProvider:
    """Per-request channel: bale | sms (Melipayamak). Falls back to log if misconfigured."""
    ch = (channel or "sms").strip().lower()
    if ch == "bale":
        token = (settings.BALE_BOT_TOKEN or "").strip()
        if not token:
            logger.warning("OTP channel=bale but BALE_BOT_TOKEN empty — log fallback")
            return LogSmsProvider()
        return BaleOtpProvider()
    if ch in ("sms", "melipayamak", "melli", "meli"):
        api_key = (settings.MELIPAYAMAK_API_KEY or "").strip()
        if not api_key:
            logger.warning(
                "OTP channel=sms but MELIPAYAMAK_API_KEY empty — log fallback"
            )
            return LogSmsProvider()
        body_raw = (settings.MELIPAYAMAK_BODY_ID or "").strip()
        body_id = int(body_raw) if body_raw.isdigit() else None
        return MeliPayamakSmsProvider(
            api_key=api_key,
            username=settings.MELIPAYAMAK_USERNAME,
            sender=settings.MELIPAYAMAK_FROM,
            body_id=body_id,
            use_console=settings.MELIPAYAMAK_USE_CONSOLE,
        )
    logger.warning("Unknown OTP channel %r — log fallback", channel)
    return LogSmsProvider()


async def send_otp_sms(phone: str, code: str, channel: str = "sms") -> None:
    provider = get_provider_for_channel(channel)
    try:
        await provider.send_otp(phone, code)
    except BaleNotLinkedError:
        raise
    except Exception:
        logger.exception("Failed to send OTP (%s) to %s", channel, phone)
        if settings.is_development:
            logger.warning("Dev mode: continuing after OTP failure for %s", phone)
            return
        raise


async def send_text_sms(phone: str, text: str) -> None:
    """Plain text SMS (alerts, not OTP) from the Melipayamak sender line.
    Without SMS settings it only logs, like OTP in development."""
    username = (settings.MELIPAYAMAK_USERNAME or "").strip()
    password = (settings.MELIPAYAMAK_API_KEY or "").strip()
    sender = (settings.MELIPAYAMAK_FROM or "").strip()
    mobile = to_iran_mobile(phone)
    if not (username and password and sender):
        logger.info("Alert SMS (log only) to %s: %s", mobile, text)
        return
    data = {
        "username": username,
        "password": password,
        "to": mobile,
        "from": sender,
        "text": text,
        "isflash": "false",
    }
    async with httpx.AsyncClient(timeout=20.0) as client:
        resp = await client.post(f"{MELI_REST_BASE}/SendSMS", data=data)
        await MeliPayamakSmsProvider(api_key=password)._raise_if_rest_failed(resp, "SendSMS")
    logger.info("Alert SMS sent to %s", mobile)
