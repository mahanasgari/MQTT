# Bale bot OTP (@aalebot)

OTP can be delivered in **Bale** or by **SMS** (Melipayamak). The client chooses via `POST /v1/auth/send-otp` field `channel`: `bale` | `sms`.

## Setup (VM / production)

1. Create a bot with Bale BotFather → copy token.
2. Set on the API host:
   ```bash
   BALE_BOT_TOKEN=<token>
   BALE_BOT_USERNAME=aalebot
   ```
3. Restart API. Backend long-polls Bale updates and stores `phone → chat_id` in `bale_chat_links`.

## User flow

1. Open Bale → message `@aalebot` → tap **share phone**.
2. In the PWA / app: enter `09xxxxxxxxx`, select **Bale**, tap Send code.
3. Enter the code from the bot chat.

If the phone is not linked: API returns `400` with a Persian hint to share contact first.

## API

See `api_contract.md` → `POST /auth/send-otp`.

## Code review paths

| Path | Role |
|------|------|
| `backend/app/services/bale_service.py` | Bot API, phone link, OTP send, update poll |
| `backend/app/services/sms_service.py` | `BaleOtpProvider` + per-request `channel` dispatch |
| `backend/app/models/bale_chat_link.py` | `phone → chat_id` ORM |
| `backend/alembic/versions/0004_bale_chat_links.py` | Migration |
| `backend/app/main.py` | Starts Bale poll loop when token set |
| `backend/app/routers/auth.py` | `channel=bale\|sms` on `POST /auth/send-otp` |

## Docs

- Bale API: https://docs.bale.ai/
- Endpoint base: `https://tapi.bale.ai/bot<TOKEN>/`
- Runbook: [AALE_INTERNET_RUNBOOK.md](AALE_INTERNET_RUNBOOK.md)
