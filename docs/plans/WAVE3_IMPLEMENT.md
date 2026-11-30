# Wave 3 — Pilot-first platform completion

## Done this wave

| Item | Status |
|------|--------|
| SMS OTP provider (`log` / `amootsms`) | Done — AmootSMS `SendQuickOTP`, docs `SMS_OTP.md` |
| Preferred control path (Auto/SoftAP/LAN/Cloud) | Done — mobile SecureStorage + device detail picker |
| Dead `events.py` stub removed | Done — live route remains `GET /devices/{id}/events` |
| Lab Home shared → `09xxxxxxxxx` (admin) | Done — Lab Plug visible + cloud control 200 |
| SoftAP smoke checklist | `PHASE0_SOFTAP_SMOKE.md` |
| Production deploy runbook | `PRODUCTION_DEPLOY.md` + live `:9080` |
| QR claim deep link | `smartplug://claim` + QR on claim screen |
| Share expiry | Migration `0003` + `expires_in_hours` on create |
| Release APK | `/home/mahan/builds/app-release.apk` (52MB) |

## Phase 0 (you)

Follow `PHASE0_SOFTAP_SMOKE.md` on phone + plug.

## Env highlights

```bash
SMS_PROVIDER=log|kavenegar
DEV_LOGIN_BYPASS_PHONES=09xxxxxxxxx,09xxxxxxxxx,09xxxxxxxxx
DEV_LOGIN_BYPASS_CODE=000000
```
