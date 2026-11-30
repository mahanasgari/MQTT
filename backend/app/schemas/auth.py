from typing import Literal

from pydantic import BaseModel, Field


class SendOtpRequest(BaseModel):
    phone: str
    # bale = @aalebot chat; sms = Melipayamak
    channel: Literal["bale", "sms"] = "sms"


class SendOtpResponse(BaseModel):
    expires_in_seconds: int
    retry_after_seconds: int
    channel: Literal["bale", "sms"] = "sms"


class VerifyOtpRequest(BaseModel):
    phone: str
    code: str


class TokenResponse(BaseModel):
    access_token: str
    refresh_token: str
    expires_in: int


class RefreshTokenRequest(BaseModel):
    refresh_token: str


class AdminPasswordLoginRequest(BaseModel):
    username: str = Field(min_length=1, max_length=64)
    password: str = Field(min_length=1, max_length=128)
