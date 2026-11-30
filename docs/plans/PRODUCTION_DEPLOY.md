# Production / pilot deploy

## Constraint on current VPS (`<VPS_PUBLIC_IP>`)

Host already runs **nginx :80/:443** and **mosquitto :1883**.  
Do **not** use `docker-compose.prod.yml` as-is (it binds 80 + 1883).

## Pilot compose (recommended)

```bash
# on VPS
cd /opt/smartplug   # or your clone path
cp .env.example .env
# edit: SECRET_KEY, MQTT_PASSWORD (match host mosquitto), PLATFORM_ADMIN_PHONES,
#       SMS_PROVIDER=amootsms, AMOOTSMS_TOKEN=…
export PUBLIC_HOST=<VPS_PUBLIC_IP>
export NEXT_PUBLIC_API_URL=http://${PUBLIC_HOST}:9080/v1
export MQTT_BROKER_HOST=172.17.0.1   # docker bridge → host mosquitto
export ENVIRONMENT=production
export DEV_LOGIN_BYPASS_PHONES=      # empty in production

docker compose -f docker-compose.prod-pilot.yml up -d --build
docker compose -f docker-compose.prod-pilot.yml exec -T api alembic upgrade head
```

- Web/API: `http://<VPS_PUBLIC_IP>:9080` (health verified: db + mqtt connected)
- Login: `http://<VPS_PUBLIC_IP>:9080/fa/login`
- MQTT: existing host broker `:1883`

Note: pilot DB is empty — re-claim / admin-seed devices on this instance (local lab DB is separate).

## Mobile

```env
API_BASE_URL=http://<VPS_PUBLIC_IP>:9080/v1
```

Or HTTPS once you add a reverse-proxy location on the host nginx (e.g. `smartplug.example.com` → `127.0.0.1:9080`).

## SMS

```env
SMS_PROVIDER=amootsms
AMOOTSMS_TOKEN=<set-in-local-env>
```

See `SMS_OTP.md`.

## Buyer runbook (one page)

1. Admin seeds serial (+ optional pairing token) in `/admin/devices`
2. Flash firmware (`firmware/FLASH.md`)
3. Buyer: SoftAP wizard (serial online first) → home Wi‑Fi → cloud register → link household
4. Control: SoftAP → LAN → cloud
