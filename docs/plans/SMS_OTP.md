# SMS OTP

## Providers

| `SMS_PROVIDER` | Behavior |
|----------------|----------|
| `log` (default) | Prints `[dev-otp] +98… → 123456` to API stdout |
| `melipayamak` | Melipayamak (ملی پیامک) console OTP and/or classic REST |
| `amootsms` | AmootSMS `SendQuickOTP` |

Code: [`backend/app/services/sms_service.py`](../../backend/app/services/sms_service.py)

## Melipayamak (ملی پیامک)

1. In [Melipayamak console](https://console.melipayamak.com/), create/copy a **console API key**, **or** use panel username + API password from settings.
2. Env:

```bash
SMS_PROVIDER=melipayamak
MELIPAYAMAK_API_KEY=your-console-or-api-key
# If console key is rejected, also set:
MELIPAYAMAK_USERNAME=your_panel_username
MELIPAYAMAK_FROM=5000xxxxxxx   # required for classic SendOTP
# Optional approved pattern:
# MELIPAYAMAK_BODY_ID=12345
MELIPAYAMAK_USE_CONSOLE=true
```

- Console OTP: `POST https://console.melipayamak.com/api/send/otp/{apiKey}` JSON `{to, code}`
- Classic: `POST https://rest.payamak-panel.com/api/SendSMS/SendOTP` (or `BaseServiceNumber` when `BODY_ID` set)

Phones are normalized from E.164 (`+98912…`) → `0912…`.

## AmootSMS

```bash
SMS_PROVIDER=amootsms
AMOOTSMS_TOKEN=your_token_here
```

API: `POST https://portal.amootsms.com/rest/SendQuickOTP`

## Free test login (no SMS cost)

When `ENVIRONMENT=development`:

```bash
DEV_LOGIN_BYPASS_PHONES=09xxxxxxxxx,09xxxxxxxxx,09xxxxxxxxx,09xxxxxxxxx
DEV_LOGIN_BYPASS_CODE=000000
```

On mobile/web: enter a bypass phone → continues with code `000000` (no SMS).

## Production checklist

1. `ENVIRONMENT=production`
2. `SMS_PROVIDER=melipayamak` (or `amootsms`) + valid credentials
3. Clear `DEV_LOGIN_BYPASS_PHONES`
4. `pip install -r requirements.txt` (needs `httpx`)
