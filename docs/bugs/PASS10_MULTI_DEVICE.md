# Pass 10 — Multi-device via API (local-test)

**Date:** 2026-11-12 (lab)  
**Base URL:** `http://localhost:8000`  
**DB:** Postgres on host `localhost:5434`  
**Auth:** dev OTP — `POST /v1/auth/send-otp` then `GET /v1/dev/otp/{phone}` (≥60s between sends; **429** if rushed)

## Result: **PASS** (multi-device + household filter)

| Step | Expectation | Actual |
|------|-------------|--------|
| Health | `ok`, db+mqtt connected | 200 ✓ |
| Owner login | `09xxxxxxxxx` | JWT ✓ |
| Second device | `POST /v1/devices/local-test` → **Shop Plug** | 201 ✓ |
| `GET /v1/devices` (owner) | ≥2 devices | **2** (Lab Plug + Shop Plug) ✓ |
| `?household_id=` Lab Home | only Lab devices | 1 × Lab Plug ✓ |
| `?household_id=` Shop (plug’s household) | only Shop Plug | 1 × Shop Plug ✓ |

## Phones used

| Role | Phone |
|------|-------|
| Owner (lab) | `09xxxxxxxxx` |

## Devices after pass

| Name | Serial | Household | Device UUID |
|------|--------|-----------|-------------|
| Lab Plug | `<DEVICE_SERIAL_1>` | Lab Home | `ba11c514-daa2-42b3-b2a0-8baa8ebfa63f` |
| Shop Plug | `LOCAL-36B6F04E` | Shop (see below) | `75e93360-d293-4d1e-a7b3-8c3a4e8aac85` |

## Household IDs

| Name | UUID | `device_count` (after pass) |
|------|------|-----------------------------|
| Lab Home | `3d05f8df-44e3-41c6-a0ff-e642953aad0d` | 1 |
| Shop (Pass 8) | `778c22fc-9ebd-4adb-96a3-531a69c96edb` | 0 |
| Shop (created during Pass 10 automation) | `2ec850c0-8ace-4224-9f3e-67b93df3311e` | 1 |

**Shop Plug** lives in the **second** Shop row (`2ec850c0…`) because the automation script treated `GET /v1/households` as a bare array instead of `{"households":[…]}` and created a duplicate **Shop** before `local-test`. Filtering behavior is correct: each `household_id` returns only devices in that household.

## Repro (curl outline)

```bash
BASE=http://localhost:8000
LAB_HOME=3d05f8df-44e3-41c6-a0ff-e642953aad0d
SHOP_HH=2ec850c0-8ace-4224-9f3e-67b93df3311e   # where Shop Plug was linked this run

# OTP login (wait ≥60s between send-otp calls)
# POST $BASE/v1/auth/send-otp -d '{"phone":"09xxxxxxxxx"}'
# curl -s $BASE/v1/dev/otp/09xxxxxxxxx
# POST $BASE/v1/auth/verify-otp → access_token

curl -s $BASE/v1/households -H "Authorization: Bearer $TOKEN" | jq '.households[] | {id,name,device_count}'

curl -s -X POST $BASE/v1/devices/local-test \
  -H "Authorization: Bearer $TOKEN" -H 'Content-Type: application/json' \
  -d "{\"name\":\"Shop Plug\",\"household_id\":\"$SHOP_HH\"}"

curl -s $BASE/v1/devices -H "Authorization: Bearer $TOKEN" | jq '.devices | length'
curl -s "$BASE/v1/devices?household_id=$LAB_HOME" -H "Authorization: Bearer $TOKEN" | jq '.devices[].name'
curl -s "$BASE/v1/devices?household_id=$SHOP_HH" -H "Authorization: Bearer $TOKEN" | jq '.devices[].name'
```

Prefer **Python urllib** (or jq) for list responses: `GET /v1/devices` and `GET /v1/households` wrap payloads in `devices` / `households` keys.

## Notes / gotchas

1. **OTP rate limit:** back-to-back `send-otp` → **429**; wait ≥60s before retry.
2. **Local-test device:** serial prefix `LOCAL-`; virtual firmware; MQTT telemetry published when broker connected.
3. **Duplicate Shop household:** safe to `DELETE /v1/households/{id}` only when empty; move Shop Plug to Pass 8 Shop UUID requires re-provision or manual DB fix (no `PATCH` household move for linked devices).
4. **Raw artifact:** `/tmp/pass10_results.json` on lab host.
