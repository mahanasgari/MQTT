# Multi-device + offline / online control

## User story
Ali buys 3 plugs. He links them to household “Home”. At home with Wi‑Fi he uses LAN or Cloud. If ISP dies, he still toggles via LAN. If he needs factory reset / no router, SoftAP. Traveling, Cloud only.

## Rules
1. One account (phone) owns many devices via households.
2. Control order: **SoftAP → LAN → Cloud**. Never customer MQTT.
3. When API unreachable: show cached device cards; disable share/claim; allow SoftAP/LAN toggle if IP/token known.
4. Persist per serial: `lan_ip`, `local_token`, last known `name`, `power`, `household_id`.

## Mobile tasks
- [ ] `OfflineDeviceCache` in secure/local storage (JSON map by serial)
- [ ] On successful `GET /devices`, refresh cache
- [ ] Home: if fetch fails, load cache + banner “Offline — LAN/SoftAP only”
- [ ] Device detail: path chip (SoftAP / LAN / Cloud) + tip when cloud fails
- [ ] Quick toggle from home card (optional P1)
- [ ] Empty state CTA for 2nd+ device same as first

## Backend tasks
- [ ] Ensure `GET /devices` returns all owned + accepted shared devices
- [ ] Ensure `lan_ip` / `wifi_ssid` on device detail for LAN path
- [ ] No change to MQTT for multi-device (wildcard already)

## Acceptance
- Two devices listed; toggle each with distinct paths when available
- Airplane mode (Wi‑Fi on): SoftAP or LAN still works if phone on those nets
- Airplane + no Wi‑Fi: clear error, no crash
