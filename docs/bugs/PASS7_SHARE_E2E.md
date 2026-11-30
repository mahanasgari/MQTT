# Pass 7 — Share E2E (backend, curl)

**Date:** 2026-11-12 (lab)  
**Base URL:** `http://localhost:8000`  
**DB:** Postgres on host `localhost:5434`  
**Auth:** dev OTP — `POST /v1/auth/send-otp` then `GET /v1/dev/otp/{phone}` (60s retry between sends)

## Result: **PASS** (all checks green)

| Step | Expectation | Actual |
|------|-------------|--------|
| Health | `ok`, db+mqtt connected | 200 ✓ |
| Owner login | `09xxxxxxxxx` | JWT ✓ |
| Device | Lab Plug `<DEVICE_SERIAL_1>` | `ba11c514-daa2-42b3-b2a0-8baa8ebfa63f` ✓ |
| Share → `09xxxxxxxxx` | `permission=control`, 201 pending | ✓ |
| Grantee incoming | pending share visible | ✓ |
| Accept | `PATCH … status=accepted` | 200 ✓ |
| Grantee `GET /v1/devices` | Lab Plug, `role=control` | ✓ |
| Grantee control | `PATCH …/control` | 200 `{"status":"accepted"}` ✓ |
| View share → `09xxxxxxxxx` | `permission=view`, 201 | ✓ |
| View grantee accept + list | `role=view` | ✓ |
| View grantee control | forbidden | **403** `Requires 'control' permission, user has 'view'` ✓ |

## Phones used

| Role | Phone |
|------|-------|
| Owner (lab) | `09xxxxxxxxx` |
| Control sharee | `09xxxxxxxxx` |
| View sharee | `09xxxxxxxxx` |

Users for sharees were created automatically on first `verify-otp`.

## Share IDs (this run)

- Control share: `6dc02bc1-9a3b-460c-b609-2a027fed6aa3`
- View share: `1d9ee182-ba2f-4f6a-80e5-6ef7356a0642`

## Repro (curl outline)

```bash
BASE=http://localhost:8000
# OTP: POST $BASE/v1/auth/send-otp -d '{"phone":"+98912..."}'
# CODE: curl -s $BASE/v1/dev/otp/+98912...
# TOKEN: POST $BASE/v1/auth/verify-otp -d '{"phone":"...","code":"..."}' → access_token

# Owner: list devices → note device UUID for <DEVICE_SERIAL_1>
curl -s $BASE/v1/devices -H "Authorization: Bearer [REDACTED]

# Create share
curl -s -X POST $BASE/v1/shares -H "Authorization: Bearer [REDACTED] \
  -H 'Content-Type: application/json' \
  -d '{"target_phone":"09xxxxxxxxx","scope":"device","scope_id":"<DEVICE_UUID>","permission":"control"}'

# Grantee: incoming → accept
curl -s $BASE/v1/shares/incoming -H "Authorization: Bearer [REDACTED]
curl -s -X PATCH $BASE/v1/shares/<SHARE_ID> -H "Authorization: Bearer [REDACTED] \
  -H 'Content-Type: application/json' -d '{"status":"accepted"}'

# Confirm role + control
curl -s $BASE/v1/devices -H "Authorization: Bearer [REDACTED]
curl -s -X PATCH $BASE/v1/devices/<DEVICE_UUID>/control -H "Authorization: Bearer [REDACTED] \
  -H 'Content-Type: application/json' -d '{"command":"power","value":"on"}'
```

Repeat with `permission":"view"` and a third phone; control should return **403**.

## Notes / gotchas

1. **OTP rate limit:** `OTP_RETRY_AFTER_SECONDS=60`. Stagger `send-otp` across phones or reuse an unused code via `GET /v1/dev/otp/{phone}` before sending again.
2. **Empty share PATCH + curl:** patching with an empty share id yields HTTP 307; use a valid UUID (Python/`urllib` avoids this).
3. **Owner `role`:** null on owned household devices (by design); sharees get `role` from effective permission.
4. **ShareUpdate:** only `status` (accept/decline) — no PATCH to change permission; create a new share with `view` for view-only tests.

## Raw artifact

Full JSON captured at `/tmp/pass7_results.json` on the lab host during this pass.
