# Backend hardening

## Must verify
1. `GET /devices` includes owned + accepted device shares + devices under accepted household shares
2. `get_effective_permission` honors view/control/admin for control endpoint
3. Household CRUD + role checks
4. Share create/accept/decline/revoke
5. Device `lan_ip` from `device_network_config` / tele online
6. MQTT wildcard handles N devices

## Likely fixes
- [ ] Device list merge for household-scoped shares
- [ ] Control endpoint rejects `view`
- [ ] Auto-accept or clear pending UX if grantee already registered
- [ ] Idempotent share create (same phone+scope)

## Tests (manual / smoke)
```bash
# OTP, create 2 households, claim 2 devices, share one, accept, control
curl -s http://localhost:8000/v1/health
```
