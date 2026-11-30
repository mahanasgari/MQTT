# Phone walkthrough — Hunt 2 (2026-11-15)

## Plan
1. Point app at reachable API (USB `adb reverse` + local `:8000`, or VPS)
2. Login lab accounts
3. Verify list / filter / toggle / share permissions
4. SoftAP wrong-password + Change Wi‑Fi online wait (needs physical plug)
5. Record pass/fail

## Environment this run
- Local API: `http://localhost:8000` (uvicorn) — health + MQTT OK  
- Phone: Samsung `RFCX81AG3YA` — **disconnected mid-run** after brief UI open  
- Mobile `.env` restored to VPS: `http://<VPS_PUBLIC_IP>:9080/v1`  
- For local phone retest: `API_BASE_URL=http://127.0.0.1:8000/v1` + `adb reverse tcp:8000 tcp:8000`

## Results

| Check | Result | Evidence |
|-------|--------|----------|
| API health / MQTT | **PASS** | `GET /health` → ok, mqtt connected |
| Owner sees 2 devices | **PASS** | Lab Plug + Shop Plug |
| Household filter | **PASS** | `?household_id=Lab Home` → Lab Plug only |
| Cloud toggle (Shop Plug) | **PASS** | PATCH control off→on → `accepted`; state online/on |
| Shared admin rename | **PASS** | `09xxxxxxxxx` PATCH name → 200 |
| Control share cannot remove/rename | **PASS** | `09xxxxxxxxx` role=control → DELETE/PATCH **403**; power **200** |
| App install + open home (FA) | **PARTIAL** | Opened empty-home once after `pm clear` (API/session race); Telegram kept stealing focus; phone then unplugged |
| Wrong Wi‑Fi → Failed (H1-03) | **BLOCKED** | Needs plug + phone SoftAP |
| Change Wi‑Fi waits online | **BLOCKED** | Needs plug |
| Fast dual toggle UI | **BLOCKED** | Needs phone UI |
| UI hides admin actions for control | **BLOCKED** | API enforces; UI gate in code — confirm on device |

## Next when phone is back
```bash
adb reverse tcp:8000 tcp:8000
# optional local API:
# set mobile/.env API_BASE_URL=http://127.0.0.1:8000/v1 && rebuild
adb install -r mobile/build/app/outputs/flutter-apk/app-debug.apk
# Login 09xxxxxxxxx (OTP) or 09xxxxxxxxx (bypass on local)
# Then SoftAP wrong-password test on Lab Plug
```

APK also copied earlier to `/home/mahan/builds/app-debug.apk` (may be local-API build — rebuild after `.env` restore before pilot).
