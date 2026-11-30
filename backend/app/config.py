from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", env_file_encoding="utf-8")

    DATABASE_URL: str = "postgresql+asyncpg://smartplug:smartplug@localhost:5433/smartplug"
    SECRET_KEY: str = "change-me"
    ACCESS_TOKEN_EXPIRE_MINUTES: int = 60
    ENVIRONMENT: str = "development"
    CORS_ORIGINS: str = "*"
    LOG_LEVEL: str = "INFO"
    APP_VERSION: str = "0.1.0"

    MQTT_BROKER_HOST: str = "localhost"
    MQTT_BROKER_PORT: int = 1883
    # Must be unique per API instance (duplicate IDs kick each other off the broker).
    MQTT_CLIENT_ID: str = "smartplug-backend"
    MQTT_USERNAME: str = ""
    MQTT_PASSWORD: str = ""
    MQTT_RECONNECT_DELAY_MIN: int = 1
    MQTT_RECONNECT_DELAY_MAX: int = 60

    OTP_LENGTH: int = 6
    OTP_EXPIRE_SECONDS: int = 300
    OTP_RETRY_AFTER_SECONDS: int = 60
    # Development only: comma-separated E.164 phones that can verify with
    # DEV_LOGIN_BYPASS_CODE (default 000000) without a real SMS OTP.
    DEV_LOGIN_BYPASS_PHONES: str = ""
    DEV_LOGIN_BYPASS_CODE: str = "000000"

    # OTP delivery: log | bale | amootsms | melipayamak
    SMS_PROVIDER: str = "log"
    AMOOTSMS_TOKEN: str = ""
    # Melipayamak (ملی پیامک) — console API key and/or panel username+API password
    MELIPAYAMAK_API_KEY: str = ""
    MELIPAYAMAK_USERNAME: str = ""
    MELIPAYAMAK_FROM: str = ""  # sender line for classic SendOTP
    MELIPAYAMAK_BODY_ID: str = ""  # optional approved pattern id
    MELIPAYAMAK_USE_CONSOLE: bool = True
    # Bale bot (https://docs.bale.ai/) — OTP via @bot after user shares phone
    BALE_BOT_TOKEN: str = ""
    BALE_BOT_USERNAME: str = "aalebot"
    # Legacy keys ignored (kept so old .env files still load)
    KAVENEGAR_API_KEY: str = ""
    KAVENEGAR_SENDER: str = ""
    KAVENEGAR_OTP_TEMPLATE: str = ""

    REQUIRE_PREREGISTERED_SERIAL: bool = False
    PAIRING_TOKEN_PROVISION_TTL_HOURS: int = 24

    PLATFORM_ADMIN_PHONES: str = ""

    # Separate admin panel login (username/password). Not committed — set on VM.
    ADMIN_USERNAME: str = ""
    ADMIN_PASSWORD: str = ""
    # Synthetic E.164 identity for the password-admin user row
    ADMIN_PHONE: str = "+989000000000"

    @property
    def is_development(self) -> bool:
        return self.ENVIRONMENT.lower() in ("development", "dev", "local")

    def is_dev_login_bypass_phone(self, phone: str) -> bool:
        if not self.is_development:
            return False
        phones = {
            p.strip()
            for p in self.DEV_LOGIN_BYPASS_PHONES.split(",")
            if p.strip()
        }
        return phone.strip() in phones


settings = Settings()
