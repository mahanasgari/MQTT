import logging
from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession
from app.dependencies import get_db
from app.schemas.auth import (
    SendOtpRequest,
    SendOtpResponse,
    VerifyOtpRequest,
    TokenResponse,
    RefreshTokenRequest,
    AdminPasswordLoginRequest,
)
from app.services.auth_service import (
    create_otp,
    verify_otp,
    recent_otp_exists,
    issue_tokens,
    refresh_tokens,
)
from app.services.bale_service import BaleNotLinkedError
from app.services.sms_service import send_otp_sms
from app.utils.phone import normalize_to_e164, validate_phone
from app.models.user import User
from app.config import settings

logger = logging.getLogger(__name__)
router = APIRouter()


def _resolve_phone(raw: str) -> str:
    normalized = normalize_to_e164(raw) or raw.strip()
    if not validate_phone(normalized):
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
            detail="Invalid phone number (use 09xxxxxxxxx or +98…)",
        )
    return normalized


@router.post("/send-otp", response_model=SendOtpResponse)
async def send_otp(body: SendOtpRequest, db: AsyncSession = Depends(get_db)):
    phone = _resolve_phone(body.phone)
    channel = body.channel if body.channel in ("bale", "sms") else "sms"

    if await recent_otp_exists(db, phone):
        raise HTTPException(
            status_code=status.HTTP_429_TOO_MANY_REQUESTS,
            detail="Please wait before requesting another code",
        )

    otp = await create_otp(db, phone)
    logger.info(
        "OTP for %s via %s: %s (expires in %ss)",
        phone,
        channel,
        otp.code,
        300,
    )
    try:
        await send_otp_sms(phone, otp.code, channel=channel)
    except BaleNotLinkedError as exc:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=str(exc),
        ) from exc

    return SendOtpResponse(
        expires_in_seconds=300,
        retry_after_seconds=60,
        channel=channel,  # type: ignore[arg-type]
    )


@router.post("/verify-otp", response_model=TokenResponse)
async def verify_otp_endpoint(
    body: VerifyOtpRequest, db: AsyncSession = Depends(get_db)
):
    phone = _resolve_phone(body.phone)

    user = await verify_otp(db, phone, body.code)
    if user is None:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid or expired verification code",
        )

    tokens = issue_tokens(str(user.id), user.phone)
    return TokenResponse(**tokens)


@router.post("/refresh", response_model=TokenResponse)
async def refresh_token_endpoint(body: RefreshTokenRequest):
    tokens = refresh_tokens(body.refresh_token)
    if tokens is None:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid or expired refresh token",
        )
    return TokenResponse(**tokens)


@router.post("/admin-login", response_model=TokenResponse)
async def admin_password_login(
    body: AdminPasswordLoginRequest, db: AsyncSession = Depends(get_db)
):
    """Username/password login for the admin panel (env ADMIN_USERNAME/PASSWORD)."""
    expected_user = (settings.ADMIN_USERNAME or "").strip()
    expected_pass = settings.ADMIN_PASSWORD or ""
    if not expected_user or not expected_pass:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Admin password login is not configured",
        )
    if body.username.strip() != expected_user or body.password != expected_pass:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid username or password",
        )

    admin_phone = (settings.ADMIN_PHONE or "+989000000000").strip()
    if not validate_phone(admin_phone):
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="ADMIN_PHONE is not a valid E.164 number",
        )

    result = await db.execute(select(User).where(User.phone == admin_phone))
    user = result.scalar_one_or_none()
    if user is None:
        user = User(
            phone=admin_phone,
            display_name=expected_user,
            is_platform_admin=True,
        )
        db.add(user)
    else:
        user.is_platform_admin = True
        if not user.display_name:
            user.display_name = expected_user
    await db.commit()
    await db.refresh(user)

    tokens = issue_tokens(str(user.id), user.phone)
    return TokenResponse(**tokens)
