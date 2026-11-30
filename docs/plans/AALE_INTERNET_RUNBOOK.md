# AALE internet runbook (socket.aale.ir)

Public SmartPlug stack on the AALE VM (`<VM_LAN_IP>` LAN). ERP stays on other `:80/:443` hosts; this stack is published as **https://socket.aale.ir**.

**Production only** — `ENVIRONMENT=production`. No local-test devices, simulate, OTP `000000` bypass, or `?dev=1` autofill.

## Endpoints

| What | Where |
|------|--------|
| PWA / web | https://socket.aale.ir |
| API health | https://socket.aale.ir/health |
| API v1 | https://socket.aale.ir/v1/… |
| Admin login | https://socket.aale.ir/fa/admin/login |
| User OTP login | https://socket.aale.ir/fa/login |
| MQTT (devices + API) | `socket.aale.ir:1883` |

## Compose

On the VM (`/home/mqtt/smartplug`):

```bash
docker compose -f docker-compose.aale.yml --env-file .env up -d
docker compose -f docker-compose.aale.yml exec api alembic upgrade head
```

Nginx listens on host **9080** (and 80). TLS terminates on the edge → `socket.aale.ir` → VM `:9080`.

## `.env` essentials

```bash
ENVIRONMENT=production
DEV_LOGIN_BYPASS_PHONES=
<set-in-local-env>
MQTT_USERNAME=smartplug-backend
MQTT_PASSWORD=<broker-pass>
MQTT_DEVICE_PASSWORD=<device-pass>
BALE_BOT_TOKEN=<set-in-local-env>
BALE_BOT_USERNAME=aalebot
MELIPAYAMAK_API_KEY=<set-in-local-env>
MELIPAYAMAK_USERNAME=<set-in-local-env>
MELIPAYAMAK_FROM=…
ADMIN_USERNAME=<set-in-local-env>
ADMIN_PASSWORD=<strong>
ADMIN_PHONE=09xxxxxxxxx
```

Web image must be built with `NEXT_PUBLIC_API_URL=https://socket.aale.ir/v1`.

## OTP (user chooses channel)

- **Bale** (`channel=bale`): message `@aalebot` first and share phone — see [BALE_BOT.md](BALE_BOT.md).
- **SMS** (`channel=sms`): Melipayamak.
- Login accepts `09xxxxxxxxx` (normalized to `+98…`).

## Admin panel

1. Open https://socket.aale.ir/fa/admin/login
2. Username / password (`ADMIN_*` on VM `.env` only).
3. Overview: users, households, devices, online/linked, shares / pending.
4. Pages: Users (incl. household count), Devices (seed / pairing token / rename / unlink / delete), Households (expand → members + serials), Shares (revoke), Events.

## Devices (production)

Flashed plugs: **<DEVICE_SERIAL_1>** (USB) and **<DEVICE_SERIAL_2>** (wall). MQTT host `socket.aale.ir`, MQTT user = serial, password = `MQTT_DEVICE_PASSWORD`.

Mosquitto users on VM: `smartplug-backend`, `<DEVICE_SERIAL_1>`, `<DEVICE_SERIAL_2>`.

### Phone SoftAP claim (do **not** join SoftAP from the PC)

1. Install release APK (`API_BASE_URL=https://socket.aale.ir/v1`).
2. Login with your real `09…` number (Bale or SMS).
3. Power-cycle the plug if you do not see `SmartPlug-C873` / `SmartPlug-587E`.
4. In the app: SoftAP provision → home Wi‑Fi **YOUR_HOME_WIFI** → MQTT `socket.aale.ir` → register/claim.
5. Repeat for the second plug.
6. Toggle on/off on cellular; confirm both devices on https://socket.aale.ir dashboard for the same account.
7. Admin → Users / Devices / Events should show your account and both serials.

## Mobile APK

```bash
# mobile/.env
API_BASE_URL=https://socket.aale.ir/v1
MQTT_BROKER_HOST=socket.aale.ir
```

```bash
cd mobile && flutter build apk --release
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

## Smoke

```bash
curl -fsS https://socket.aale.ir/health
curl -fsS -X POST https://socket.aale.ir/v1/auth/send-otp \
  -H 'Content-Type: application/json' \
  -d '{"phone":"0912xxxxxxx","channel":"bale"}'
```

After claim: `tele/<serial>/online` and cloud `cmnd/<serial>/power`.
