# Lab account (dev overnight)

Created for morning smoke (ENVIRONMENT=development).

- Phone: `09xxxxxxxxx`
- OTP: `GET http://localhost:8000/v1/dev/otp/09xxxxxxxxx` (after send-otp) or web `?dev=1`

### Login without code (dev only)
- Phones: `09xxxxxxxxx`, `09xxxxxxxxx`
- On mobile: enter the number → Continue → logs in immediately (no OTP screen)
- Or any client: `POST /v1/auth/verify-otp` with `"code":"000000"`
- Requires `ENVIRONMENT=development` + `DEV_LOGIN_BYPASS_*` in `backend/.env`
- Household: **Lab Home**
- Device: **Lab Plug** / serial `<DEVICE_SERIAL_1>` (linked)
- Verified overnight: MQTT state → online; cloud `PATCH .../control` → `accepted`; power reported **on**
- LAN IP: `<DEVICE_LAN_IP>` / SSID `YOUR_HOME_WIFI`
- Also: **Shop Plug** (`LOCAL-…`) in a Shop household (PASS10) — owner sees **2** devices
- Pulse ~04:53: Lab Plug **online** with lan_ip; Shop Plug online

APK: `/home/mahan/builds/app-debug.apk`

DB note: Postgres is on host port **5434** (`smartplug-db`).
