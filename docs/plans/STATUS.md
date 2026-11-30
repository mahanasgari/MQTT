# Overnight status — morning brief

Work ran while you slept: plans → multi-agent implement → bug passes → polish → lab smoke.

## Your concerns (answered)

**Many devices + online/offline**  
One OTP account, many plugs in **households** (sections). Control is always SoftAP → LAN → Cloud. Offline: cached device list + SoftAP/LAN still work. Guides: `docs/plans/USER_MULTI_DEVICE_GUIDE.md` and `docs/fa/USER_MULTI_DEVICE_GUIDE.md`.

**Sharing / adding people to a section**  
Share a device **or** a whole household by phone (`view` / `control` / `admin`). Sharee: Incoming shares → Accept. Mobile + web.

## Start here
1. `docs/plans/MORNING_CHECKLIST.md`
2. Install APK: `adb install -r /home/mahan/builds/app-debug.apk`
3. Lab login: `docs/plans/LAB_ACCOUNT.md` (`09xxxxxxxxx`)

## What shipped
| Area | Highlights |
|------|------------|
| Mobile | Offline cache+banner, households CRUD, household share, incoming entry, search, quick toggle, view-only, last-path preference, cleartext SoftAP/LAN, onboarding for multi-device/share; SoftAP token-before-AP; live `lan_ip` cache |
| Backend | Share scope AND fix, provisioned-unlinked list+permission, `role` for sharees, idempotent pending shares, Mosquitto passwd race fix; MQTT upserts `lan_ip` |
| Web | Households, incoming shares, nav, view-only via `role`, SoftAP/LAN/cloud guide |
| Lab | `<DEVICE_SERIAL_1>` claimed; cloud control OK; LAN IP seeded `<DEVICE_LAN_IP>`; + Shop Plug local-test (2 devices, household filter PASS10) |

## Morning follow-up (same day)
- SoftAP wizard: serial+pairing token **while online** → SoftAP Wi‑Fi send only → cloud register after leaving SoftAP
- Rebuild APK: `/home/mahan/builds/app-debug.apk` (source mirror `/home/mahan/builds/smartplug-mobile`)
- Next P0: phone SoftAP→LAN→cloud smoke on lab plug

## Wave 3 (pilot)
- SMS: **AmootSMS** (`SMS_PROVIDER=amootsms` + `AMOOTSMS_TOKEN`) — see `SMS_OTP.md`
- Preferred path picker on device detail
- Share expiry (`expires_in_hours` / `expires_at`)
- QR claim deep link `smartplug://claim?serial=&token=`
- VPS pilot: `http://<VPS_PUBLIC_IP>:9080` (`docker-compose.prod-pilot.yml`)
- APKs: `/home/mahan/builds/app-debug.apk`, `app-release.apk`

## Ops
- Health: `curl http://localhost:8000/health` → expect db+mqtt connected
- Postgres host port: **5434** (not 5433)
- Local MQTT: `docker compose --profile local-mqtt up -d mosquitto`
- `/mnt/d` nearly full — rebuild APK on `/home` only

## Docs index
`docs/plans/00`–`06`, WAVE1/2, STATUS, USER guides, BACKEND_SMOKE, LAB_ACCOUNT, MORNING_CHECKLIST  
`docs/bugs/PASS0`–`PASS10`, REMAINING

## Multi-device API (Pass 10)

**PASS** — owner `09xxxxxxxxx`: `POST /v1/devices/local-test` added **Shop Plug** (`LOCAL-36B6F04E`). `GET /v1/devices` → **2** devices; `?household_id=` splits Lab Home (Lab Plug) vs Shop household (Shop Plug). Detail: `docs/bugs/PASS10_MULTI_DEVICE.md`.

## Household share E2E (Pass 8)

**PASS** — curl `localhost:8000`: owner `09xxxxxxxxx` shared **Lab Home** (`scope=household`) with `09xxxxxxxxx` (`control`). Accept → `GET /v1/devices` shows Lab Plug `<DEVICE_SERIAL_1>` with `role=control`; cloud control **200**. Optional **Shop** household created. Detail: `docs/bugs/PASS8_HOUSEHOLD_SHARE.md`.

## Share E2E (Pass 7)

**PASS** — backend curl against `localhost:8000`: owner `09xxxxxxxxx` shared Lab Plug `<DEVICE_SERIAL_1>` with `09xxxxxxxxx` (`control`) and `09xxxxxxxxx` (`view`). Accept → list devices shows correct `role`; control allowed for control sharee, **403** for view-only. Detail: `docs/bugs/PASS7_SHARE_E2E.md`.

## Share E2E
- Device share + view 403: `docs/bugs/PASS7_SHARE_E2E.md`
- Household share → devices + control: `docs/bugs/PASS8_HOUSEHOLD_SHARE.md`

## Not auto-committed
Say when you want a git commit.
