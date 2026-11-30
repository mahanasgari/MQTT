# Pass 6

## Fixed
1. Local Mosquitto entrypoint: recreate `passwd` + chown before start (was exiting 13: unable to open pwfile).
2. Lab: <DEVICE_SERIAL_1> registered to Lab Home; cloud control accepted; device online/power on.

## Also fixed overnight
3. `DATABASE_URL` pointed at `:5433` but `smartplug-db` maps to **`:5434`** (5433 used by leadhub). Updated `.env` + `backend/.env`.
4. API restarted with correct DB; health `db`+`mqtt` connected.

## Open
1. Confirm `lan_ip` populates after next `tele/.../online` with `ip` field (firmware does publish IP).
2. `/mnt/d` still nearly full — keep APK builds on `/home/mahan/builds/`.
