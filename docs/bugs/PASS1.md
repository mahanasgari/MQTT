# Pass 1 — bug hunt (after Wave 1 impl)

## Fixed this pass
1. `get_device_shares` flat OR → AND-paired scopes (security/correctness).
2. Unlinked provisioned devices missing from `GET /devices` → include `provisioned` events by user.
3. Android cleartext + INTERNET for SoftAP/LAN.
4. Device list `role` would mark **owned** devices as shared → only set `role` for share-based access.
5. Household provider duplicate `rename` after parallel agents → cleaned.
6. Missing l10n keys for household screen + `sharedWithYou`.
7. Offline cache + home banner + incoming shares entry + households route.
8. Household-level share screen + route.

## Still open / verify
- [ ] Prefer last successful control path briefly (idea)
- [ ] Web nav parity (agent in progress)
- [ ] Flutter install on phone (ADB device was disconnected; APK builds)
- [ ] Hide power toggle when `role == view`
- [ ] Idempotent share create
- [ ] ControlPathResolver: prefer cached last path
- [ ] graphify update after bulk edits

## Manual smoke
1. OTP login → create 2 households → add/link 2 devices
2. Toggle SoftAP / LAN / cloud; see path chip
3. Airplane + Wi‑Fi: cached list + LAN toggle
4. Share device + household → accept on second phone
5. Revoke → access gone
