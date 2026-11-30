# Remaining after Wave 3

## Done
- SoftAP token-before-AP; preferred path picker; SMS provider abstraction
- Lab Home shared with `09xxxxxxxxx`; cloud control verified
- Event history via `GET /devices/{id}/events` (stub removed)
- See `docs/plans/WAVE3_IMPLEMENT.md`

## You still do on phone
1. SoftAP → LAN → cloud physical smoke (`docs/plans/PHASE0_SOFTAP_SMOKE.md`)
2. Install latest APK from `/home/mahan/builds/`

## After pilot green
- Point mobile `API_BASE_URL` at production HTTPS
- Set `SMS_PROVIDER=kavenegar` + API key; clear bypass phones
- Play Store listing (optional)
