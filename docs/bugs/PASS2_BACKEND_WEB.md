# Pass 2 — Backend + Web bug-fix wave

## Fixed this pass

### Backend

1. **`get_effective_permission` — provisioned-unlinked device access (BUG FIX)**
   - **Problem:** `list_accessible_device_ids` correctly includes unlinked devices provisioned
     by the user, but `get_effective_permission` had no provisioning check. Individual
     `GET /devices/{id}`, control, rename, event-list, and share endpoints all call
     `require_device_permission` → `get_effective_permission`, which returned `None` for
     unlinked owned devices → HTTP 403 even though the device appeared in the list.
   - **Fix:** After all other checks, if the device has no `household_id` and `best < view`,
     query `device_events` for a `provisioned` event with `initiator_id = user.id`. If found,
     grant `"admin"` — the provisioner owns the unlinked device.
   - **File:** `backend/app/services/access_control.py` → `get_effective_permission`

2. **Idempotent share create (BEHAVIOUR FIX)**
   - **Problem:** Re-sending the same invite (same grantee phone + scope + scope_id) when the
     existing share is still `pending` raised HTTP 409, forcing the caller to revoke first.
   - **Fix:** If the existing share is `pending` → return it (HTTP 201 body unchanged, status
     code will be 201 again which is acceptable for idempotent creates). Only raise 409 when
     the existing share is `accepted` or `declined`.
   - **File:** `backend/app/routers/shares.py` → `create_share`

### Verified correct (no changes needed)

| Item | Status |
|------|--------|
| `get_device_shares` AND-paired scopes | ✅ already fixed in PASS1 |
| `list_accessible_device_ids` includes household shares + provisioned unlinked | ✅ correct |
| Control endpoint (`require_device_permission("control")`) rejects `view` | ✅ correct via `_sufficient` |
| Households router (list / create / rename / delete) | ✅ no crashes |
| Shares router (create / list / incoming / accept / decline / revoke) | ✅ no crashes |

---

### Frontend

3. **Missing incoming-shares page (BUG FIX)**
   - **Problem:** `Navbar` links `"Incoming"` to `/shares/incoming` and `MySharesPage` has an
     "Incoming Shares" button, but the route had no `page.tsx` → Next.js 404.
   - **Fix:** Created `frontend/src/app/[locale]/(auth)/shares/incoming/page.tsx` — lists all
     incoming shares, shows accept / decline buttons for `pending` shares, and a "Go to device"
     / "Dashboard" shortcut after accepting.
   - **i18n:** All strings use existing `shares.*` keys (`accept`, `decline`, `actionFailed`,
     `statusPending`, `statusAccepted`, `statusDeclined`, `scopeDevice`, `scopeHousehold`,
     `permView`, `permControl`, `permAdmin`, `emptyIncoming`, `emptyIncomingHint`) — already
     present in both `en.json` and `fa.json`. No new keys added.

### Verified correct (no changes needed)

| Item | Status |
|------|--------|
| Navbar has "Incoming" + "Households" links | ✅ |
| Households page: create / rename / delete (with confirm) | ✅ |
| Shares page: outgoing list + household-share form | ✅ |
| Device detail: toggle hidden when `device.role === "view"` | ✅ in `devices/[id]/page.tsx` |
| Dashboard card: toggle hidden when `d.role === "view"` (`viewOnly` prop) | ✅ in `dashboard/page.tsx` |
| Guide explains SoftAP / LAN / cloud; web = cloud-only note | ✅ `addDevice.controlModesTitle` section |
| `DeviceResponse.role` typed as `"view" \| "control" \| "admin" \| null` | ✅ in `types/index.ts` |
| `en.json` + `fa.json` complete for all new pages | ✅ all keys present |

---

## Still open / verify

- [ ] **Idempotent share — 201 vs 200**: returning existing pending share with 201 is
  technically correct for the "created-or-found" semantics, but callers should handle
  duplicate POSTs gracefully regardless.
- [ ] **`share_permission.grantee_user_id` back-fill**: shares created before the grantee
  registered have `grantee_user_id = NULL`. `list_accessible_device_ids` filters on
  `grantee_user_id`, so those shares only activate after the grantee accepts (which sets the
  id). This is acceptable UX (must accept to gain access) but worth documenting.
- [ ] Flutter mobile install on physical device (ADB disconnect from PASS1 still open).
- [ ] ControlPathResolver: prefer last-successful cached path (backlog idea).
- [ ] `graphify update .` after bulk edits (graphify not found in PATH on this machine).

## Manual smoke checklist

```bash
# 1. Start stack
docker compose up -d
docker compose exec api alembic upgrade head

# 2. OTP login → GET /v1/devices  (expect 200 [])
# 3. POST /v1/devices/local-test  → device listed AND individually fetchable (tests fix #1)
# 4. POST /v1/shares (same payload twice) → 2nd returns same body, not 409 (tests fix #2)
# 5. Navigate to /en/shares/incoming → page renders, no 404 (tests fix #3)
# 6. Share device → accept on second account → GET /v1/devices shows device with role
# 7. view-only: toggle hidden on dashboard + device detail
```
