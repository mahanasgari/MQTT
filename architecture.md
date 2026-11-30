# Architecture — Commercial SmartPlug (no customer MQTT)

## 1. Hard constraint

Customers must **not** install or run a local MQTT broker. Only the seller hosts cloud infrastructure (API, Postgres, MQTT). Local and direct control talk **HTTP straight to the device**.

## 2. System context

```
┌──────────────┐      ┌─────────────────┐      ┌──────────────────┐
│ Flutter app  │      │ Next.js web     │      │ ESP8266 plug     │
└──────┬───────┘      └────────┬────────┘      └────────┬─────────┘
       │ HTTPS/WSS             │ HTTPS/WSS              │
       ▼                       ▼                        │
┌──────────────────────────────────────────┐            │
│ Seller cloud                             │            │
│  FastAPI · Postgres · MQTT (Mosquitto)   │◄── MQTT ───┘
└──────────────────────────────────────────┘   (WAN only)

Local paths (no broker):
  App ──HTTP──► SoftAP 192.168.4.1
  App ──HTTP──► Device LAN IP (same Wi‑Fi)
```

## 3. Three control modes

| Mode | When | Path |
|------|------|------|
| **SoftAP** | Phone on device Wi‑Fi / no router | App → `http://192.168.4.1/v1/power` |
| **LAN** | Phone + device on same home Wi‑Fi | App → `http://{lan_ip}/v1/power` |
| **Cloud** | Internet; app anywhere | App → REST → seller MQTT → device |

Web dashboard uses **cloud only** (browsers cannot SoftAP/LAN-control reliably).

## 4. App path picker (ON/OFF)

```
1. Probe SoftAP (192.168.4.1 /v1/info) — short timeout; serial must match
2. Else probe LAN IP from API/cache — short timeout
3. Else cloud PATCH /devices/{id}/control
```

Optimistic UI; show which path succeeded. If all fail, revert and guide user to home Wi‑Fi or device SoftAP.

The app may briefly **prefer the last successful path** for that serial, then fall through the same SoftAP → LAN → Cloud order.

### Multi-device + offline
- One user owns many devices via households (sections).
- `GET /devices` merges household membership + accepted device/household shares + unlinked devices the user provisioned.
- Mobile caches the last device list (+ LAN IPs) so SoftAP/LAN control still works when the API is unreachable.
- Sharing: phone + permission (`view`/`control`/`admin`) on a device or whole household; sharee accepts under Incoming shares.

## 5. Device firmware roles

- Relay + persisted power state
- SoftAP for setup + direct control
- STA on customer Wi‑Fi
- HTTP `/v1/*` on SoftAP and LAN
- MQTT **client** to seller broker only (`tele/` + `cmnd/`)
- Never runs a broker

## 6. Provisioning

```
AP mode → phone joins SoftAP → POST /v1/setup (WiFi + pairing + seller MQTT host)
→ device joins STA → MQTT connect → cloud register/claim → link household
```

## 7. MQTT topics (seller broker only)

```
tele/{serial}/state
tele/{serial}/online
tele/{serial}/event
cmnd/{serial}/power
```

## 8. Device HTTP (SoftAP + LAN)

```
GET  /v1/info
GET  /v1/state
POST /v1/power    { "power": "on"|"off" }
POST /v1/setup    { "ssid", "password", "serial", "pairing_token", "mqtt_host", "mqtt_port" }
```

Header after pairing: `X-Device-Token: <local_token>` (optional in early firmware; required before volume sales).

## 9. What seller hosts vs customer

| Seller | Customer |
|--------|----------|
| API, DB, MQTT, OTP SMS, domain | App + plug + home Wi‑Fi |
| Factory serial/secrets | Nothing to install locally |
