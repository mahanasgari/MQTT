# Morning checklist

Short steps after overnight work. No commit was made unless you asked for one.

## 1. Install mobile APK (phone on USB / wireless adb)

APK was built on home disk to spare `/mnt/d` space:

```bash
adb devices
adb install -r /home/mahan/builds/app-debug.apk
```

Alternate path if the symlink/copy differs:

```bash
adb install -r /home/mahan/builds/smartplug-mobile/build/app/outputs/flutter-apk/app-debug.apk
```

## 2. Start stack (if not running)

```bash
cd /mnt/d/Project/MQTT-Mobile-WEB
docker compose up -d
docker compose exec api alembic upgrade head
```

- Web: http://localhost:3000/en/login (`?dev=1` for OTP panel)
- API: http://localhost:8000/docs
- Health: `curl -s http://localhost:8000/health`

## 3. Mobile smoke (10 min)

1. Fresh install → onboarding (includes households/sharing page) → OTP login  
2. Menu → Manage households → create **Home**  
3. Add device → **AP setup**: enter serial **while still online** (token fetched) → join SoftAP → home Wi‑Fi → leave SoftAP → wait for cloud register → link → toggle ON/OFF  
4. Second user on web: share household by phone → mobile **Incoming shares** → Accept  
5. Airplane mode off Wi‑Fi: offline banner → LAN toggle if on same Wi‑Fi  
6. Path chip: SoftAP / LAN / Cloud as you switch networks  

## 4. Web smoke (5 min)

1. `/en/households` — create/rename, **Share** opens `/shares?household_id=…`  
2. `/en/shares/incoming` — accept/decline pending invites  
3. `/en/shares` — outgoing list shows localized permission labels  
4. `/en/guide` — SoftAP / LAN / cloud table  
5. Shared device with `view` role — toggle hidden on dashboard + device page  

## 5. Backend quick check (sharee role)

```bash
# After Bob accepts a device share, Bob's GET should include role:
curl -s -H "Authorization: Bearer $BOB_TOKEN" \
  http://localhost:8000/v1/devices/$DEVICE_ID | jq .role
```

Full scripted flow: `docs/plans/BACKEND_SMOKE.md`

## 6. Read overnight output

| Doc | Purpose |
|-----|---------|
| `docs/plans/STATUS.md` | What shipped overnight |
| `docs/plans/LAB_ACCOUNT.md` | Lab phone `09xxxxxxxxx` + plug `<DEVICE_SERIAL_1>` |
| `docs/bugs/PASS7_SHARE_E2E.md` | Device share + view 403 verified |
| `docs/bugs/PASS8_HOUSEHOLD_SHARE.md` | Household share verified |
| `docs/bugs/PASS0`–`PASS9` | Bug / polish waves |
| `docs/plans/USER_MULTI_DEVICE_GUIDE.md` | Multi-plug + sharing user guide |

## 7. Disk note

If `/mnt/d` is full, build Flutter APK from `~/builds/smartplug-mobile` (clone or bind-mount source) — do not leave large `build/` trees on `D:`.

## 8. When happy

Tell the agent to **commit** (or run your own `git add` / `git commit`). Overnight changes are intentionally uncommitted.
