# Pass 8 — Household-scope share E2E (backend, curl)

**Date:** 2026-11-12 (lab)  
**Base URL:** `http://localhost:8000`  
**DB:** Postgres on host `localhost:5434`  
**Auth:** dev OTP — `POST /v1/auth/send-otp` then `GET /v1/dev/otp/{phone}` (60s between sends)

## Result: **PASS** (all checks green)

| Step | Expectation | Actual |
|------|-------------|--------|
| Health | `ok`, db+mqtt connected | 200 ✓ |
| Owner login | `09xxxxxxxxx` | JWT ✓ |
| Household | Lab Home UUID | `3d05f8df-44e3-41c6-a0ff-e642953aad0d` ✓ |
| Share household → `09xxxxxxxxx` | `scope=household`, `permission=control`, 201 pending | ✓ |
| Grantee incoming | pending household share | ✓ |
| Accept | `PATCH … status=accepted` | 200 ✓ |
| Grantee `GET /v1/devices` | Lab Plug `<DEVICE_SERIAL_1>`, `role=control` | ✓ |
| Grantee control | `PATCH …/control` | 200 `{"status":"accepted"}` ✓ |
| Optional | Create household **Shop** | 201 ✓ |

## Phones used

| Role | Phone |
|------|-------|
| Owner (lab) | `09xxxxxxxxx` |
| Household sharee (control) | `09xxxxxxxxx` |

Grantee user was created on first `verify-otp` (no pre-seeding).

## IDs (this run)

| Entity | UUID |
|--------|------|
| Lab Home | `3d05f8df-44e3-41c6-a0ff-e642953aad0d` |
| Lab Plug | `ba11c514-daa2-42b3-b2a0-8baa8ebfa63f` |
| Household share | `e1a420aa-be06-4c88-ad16-5cc458703186` |
| Shop (optional) | `778c22fc-9ebd-4adb-96a3-531a69c96edb` |

## Repro (curl outline)

```bash
BASE=http://localhost:8000
LAB_HOME=3d05f8df-44e3-41c6-a0ff-e642953aad0d
DEVICE=ba11c514-daa2-42b3-b2a0-8baa8ebfa63f

# OTP login (stagger phones ≥60s apart)
# POST $BASE/v1/auth/send-otp → GET $BASE/v1/dev/otp/{phone} → POST verify-otp

# Owner: household share (all devices in household, including Lab Plug)
curl -s -X POST $BASE/v1/shares -H "Authorization: Bearer [REDACTED] \
  -H 'Content-Type: application/json' \
  -d "{\"target_phone\":\"09xxxxxxxxx\",\"scope\":\"household\",\"scope_id\":\"$LAB_HOME\",\"permission\":\"control\"}"

# Grantee: incoming → accept
curl -s $BASE/v1/shares/incoming -H "Authorization: Bearer [REDACTED]
curl -s -X PATCH $BASE/v1/shares/<SHARE_ID> -H "Authorization: Bearer [REDACTED] \
  -H 'Content-Type: application/json' -d '{"status":"accepted"}'

# Confirm device list includes household devices with role
curl -s $BASE/v1/devices -H "Authorization: Bearer [REDACTED]
curl -s -X PATCH $BASE/v1/devices/$DEVICE/control -H "Authorization: Bearer [REDACTED] \
  -H 'Content-Type: application/json' -d '{"command":"power","value":"on"}'
```

Prefer **urllib** (Python) for `PATCH /v1/shares/{id}` — empty id with curl can yield HTTP 307.

## vs Pass 7 (device scope)

Pass 7 shared a single **device** by `scope_id=device_uuid`. Pass 8 shares the whole **household** by `scope_id=household_uuid`; after accept, grantee sees every device in that household (here: Lab Plug only) with `role` from the share permission.

## Notes / gotchas

1. **OTP rate limit:** wait ≥60s between `send-otp` for different phones in the same script.
2. **Reuse codes:** `GET /v1/dev/otp/{phone}` only works while the code is unused; consumed codes require a new `send-otp`.
3. **Shop household:** created as optional sanity check for `POST /v1/households`; not required for share pass.

## Raw artifact

Full step log: `/tmp/pass8_results.json` on the lab host.
