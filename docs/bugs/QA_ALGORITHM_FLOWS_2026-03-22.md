# QA Report — Algorithm Flows, Bugs & Missing Logic

**Date:** 2026-03-22 (Asia/Tehran session)  
**App under test:** Mobile `1.0.8+9` (`com.example.smartplug`) on Samsung S24 (SM-S928B, Android 17)  
**Web:** `https://socket.aale.ir` (EN/FA)  
**Algorithm reference:** Canvas `smartplug-system-algorithm` + provision/auth/control/share/firmware/admin algorithms  
**Unit tests:** `flutter test` → **26/26 passed**

---

## 1. Honest coverage: did we test the whole algorithm?

**No — not every algorithm was fully end-to-end executed.**

| Algorithm (from algorithm map) | What was tested | How | Full E2E? |
|---|---|---|---|
| **System context** | Stack presence, routing, empty-home UX | Code + live UI | Partial |
| **Auth (OTP)** | Code paths for send/verify/refresh/logout; login UI not re-driven this pass (session already logged in as `+989127284755`) | Static + prior known SMS path | **No** (OTP send/verify not re-run live this session) |
| **SoftAP provision** | Wizard screens: Prepare → Find hotspot; scan UX `noPlug` | Live ADB + PC Wi‑Fi scan | **No** — blocked: no `SmartPlug-*` SSID on air (USB ESP `EF4F` flashes but does not SoftAP) |
| **Claim / pairing code** | Claim screen reachable (serial/token UI, Get Token button) | Live ADB | **No** — did not submit real serial/token against API |
| **Power control** | Path resolver + MQTT confirm code review | Static | **No** — account has zero linked devices |
| **Realtime (MQTT→WS)** | WS reconnect unit test; MQTT retain/confirm static | Unit + static | **No** live WS with online device |
| **Sharing** | Incoming empty state + menu entry; create/accept code review | Live + static | **No** create/accept/revoke E2E |
| **Firmware boot loop** | Flash + LED status firmware; SoftAP absent | Flash + scan | Partial (LED flashed; SoftAP RF fail on this module) |
| **Admin platform** | `/en/admin` HTTP 200 shell; admin gate is client-side | HTTP smoke | **No** admin login/stats CRUD |

### Live UI walk that *did* pass (mobile 1.0.8 FA)

1. Home empty state (“هنوز دستگاهی ندارید…”)  
2. Help sections 1–7  
3. Incoming shares empty state  
4. Menu: phone, households, shares, help, locale, logout  
5. Add device → SoftAP path + Claim path entry  
6. SoftAP prepare step + Find hotspot → correct `noPlug` copy when SSID missing  
7. Deep-link scheme `smartplug://claim` registered in package

### Blockers preventing full E2E

1. **Hardware:** USB ESP8266 `f4:cf:a2:77:ef:4f` (`SmartPlug-EF4F`) accepts flash/verify but never broadcasts SoftAP / yields no app UART after reset.  
2. **Account state:** Logged-in user has **no devices** → cannot exercise control, events, device shares, WS live state.  
3. **OTP:** Already authenticated; did not re-test SMS/Bale OTP this session.

---

## 2. Severity legend

| Sev | Meaning |
|---|---|
| **P0** | Data loss / security breach / complete product stop |
| **P1** | Core flow broken for common users or silent security hole in core path |
| **P2** | Real bug or missing logic; workaround or rarer path |
| **P3** | Polish / inconsistency / deferred |

---

## 3. P1 bugs (confirmed)

### P1-01 — Session expiry clears storage but not `authProvider` (user trapped)

| Field | Detail |
|---|---|
| **Surfaces** | Mobile |
| **Algorithm** | Auth |
| **Where** | `mobile/lib/core/network/api_client.dart` (~L49–64); `mobile/lib/presentation/providers/auth_provider.dart` |
| **What** | On failed refresh, `SecureStorage.clear()` runs and throws `ApiError(401)`, but `authProvider` stays `authenticated`. Router only refreshes when auth state changes → **no redirect to `/login`**. |
| **User impact** | After refresh token dies, API calls fail forever while UI still looks logged in. |
| **Repro** | Log in → wait until refresh invalid (or invalidate refresh server-side) → use any API screen. |
| **Missing logic** | No `onSessionExpired` → `authProvider.logout()` bridge. |
| **Fix** | Wire `ApiClient` session-expired callback to `authProvider.notifier.logout()` (and stop WS). |

---

### P1-02 — Pairing token picks first household, not admin household

| Field | Detail |
|---|---|
| **Surfaces** | Mobile |
| **Algorithm** | SoftAP / Claim |
| **Where** | `mobile/lib/presentation/providers/provisioning_provider.dart` `_preferredHouseholdId()` ~L80–83; used ~L96, ~L435 |
| **What** | Returns `list.first.id` including households where user is only view/control sharee. Backend pairing-token creation needs **admin**. UI SoftAP picker filters admin, but headless `fetchPairingToken` / start paths do not. |
| **User impact** | “Get Token” / auto token can **403**; claim appears broken. |
| **Repro** | User with shared (non-admin) household first in list → Claim → Get Token. |
| **Missing logic** | Prefer `role == admin` (or null owner) household only. |
| **Fix** | `list.firstWhere((h) => h.role == 'admin' \|\| h.role == 'owner', orElse: …)` or null if none. |

---

### P1-03 — Cloud power confirmation rejects retained MQTT state (firmware always retains)

| Field | Detail |
|---|---|
| **Surfaces** | Backend + Firmware (+ Web/Mobile cloud control) |
| **Algorithm** | Power control / Realtime |
| **Where** | `backend/app/services/mqtt_service.py` ~L168–175 (`not properties.get("retain")`); `firmware/.../smartplug_esp8266.ino` `publishState` ~L457 `mqtt.publish(..., true)` |
| **What** | After `cmnd/{serial}/power`, backend waits for `tele/.../state` with `src==mqtt` and **retain=false**. Firmware publishes state **retained**. Confirmation never completes → API **504** while relay may already have toggled. |
| **User impact** | Web/app cloud toggle times out / errors though plug switched. |
| **Repro** | Online MQTT plug → `PATCH /devices/{id}/control` power on/off. |
| **Missing logic** | Confirm on matching `src`/`power` regardless of retain, or publish non-retained ack; or confirm via `/event`. |
| **Fix** | Drop retain check **or** publish command-ack with retain=false; keep retained snapshot separate. |

---

### P1-04 — Dev OTP gate is brittle (`ENVIRONMENT == "production"` only)

| Field | Detail |
|---|---|
| **Surfaces** | Backend |
| **Algorithm** | Auth / Admin ops |
| **Where** | `backend/app/routers/dev.py` ~L23–24 |
| **What** | `GET /v1/dev/otp/{phone}` disabled only when string equals `"production"`. Values like `prod`, `staging`, empty, or typo leave endpoint open. |
| **User impact** | Unauthenticated OTP disclosure on mis-set deploy envs. |
| **Repro** | Set `ENVIRONMENT=staging` → call `/v1/dev/otp/+98…`. |
| **Missing logic** | Allowlist `development` / `is_development` only. |
| **Fix** | `if not settings.is_development: raise 404`. |

---

## 4. P2 bugs (confirmed)

### P2-01 — JWTs stored in plaintext SharedPreferences

| Field | Detail |
|---|---|
| **Where** | `mobile/lib/core/storage/secure_storage.dart` (class uses `SharedPreferences`) |
| **Algorithm** | Auth |
| **Impact** | Tokens readable on rooted devices / backup extracts. |
| **Fix** | `flutter_secure_storage` for access/refresh/phone. |

---

### P2-02 — `sendOtp` never sets `AuthStatus.loading`

| Field | Detail |
|---|---|
| **Where** | `mobile/lib/presentation/providers/auth_provider.dart` ~L68–83 |
| **Algorithm** | Auth |
| **Impact** | Double-tap sends multiple OTPs; rate-limit confusion. |
| **Fix** | Set loading at start; clear on success/error (same as `verifyOtp`). |

---

### P2-03 — Cloud control errors skip LAN/SoftAP fallback

| Field | Detail |
|---|---|
| **Where** | `mobile/lib/core/network/control_path_resolver.dart` ~L82–86 |
| **Algorithm** | Power control |
| **What** | On cloud path, any `ApiError` except 502/0 is **rethrown**; LAN/SoftAP never tried. |
| **Impact** | Transient 503/5xx or misclassified errors kill local control that would work. |
| **Fix** | Rethrow only hard authz (401/403); else continue loop. |

---

### P2-04 — `saveDeviceLocalToken` never called

| Field | Detail |
|---|---|
| **Where** | Defined `secure_storage.dart` ~L91; read in `control_path_resolver.dart` ~L26; **no writers** in app |
| **Algorithm** | SoftAP setup → later LAN/SoftAP control |
| **Impact** | `X-Device-Token` never sent. Works only while firmware SoftAP subnet bypass / open LAN; breaks when LAN token enforced. |
| **Fix** | After setup, persist `local_token` (pairing or dedicated) per serial. |

---

### P2-05 — Successful LAN/SoftAP control does not set connectivity online in UI

| Field | Detail |
|---|---|
| **Where** | `mobile/lib/presentation/providers/device_control_provider.dart` `_applyConfirmedUpdate` |
| **Algorithm** | Power control |
| **Impact** | Power icon updates; badge stays Offline when MQTT down but local HTTP worked. |
| **Fix** | Patch `connectivity: online` on local success. |

---

### P2-06 — WebSocket reconnect after session clear can idle-spin

| Field | Detail |
|---|---|
| **Where** | `mobile/lib/core/network/websocket_client.dart` |
| **Algorithm** | Realtime |
| **Impact** | After token null, reconnect scheduling behavior can keep waking without user-visible logout (pairs with P1-01). |
| **Fix** | On null token → intentional close + notify auth. |

---

### P2-07 — Share / household mutations swallow errors (`bool` only)

| Field | Detail |
|---|---|
| **Where** | `share_provider.dart`, `household_provider.dart` create/delete/rename |
| **Algorithm** | Sharing / Households |
| **Impact** | 422/403/409 look like generic failure; user sees no reason. |
| **Fix** | Surface `ApiError.detail` to UI state. |

---

### P2-08 — `pollForUnlinkedDevice` ignores cancel epoch

| Field | Detail |
|---|---|
| **Where** | `provisioning_provider.dart` ~pollForUnlinkedDevice |
| **Algorithm** | SoftAP / Claim |
| **Impact** | Cancel mid-poll can resurrect polling UI. |
| **Fix** | Same `_cloudWaitEpoch` guard as other pollers. |

---

### P2-09 — `smartplug://claim` deep link dropped if logged out

| Field | Detail |
|---|---|
| **Where** | `mobile/lib/routes/app_router.dart` redirect + `/claim` route |
| **Algorithm** | Claim |
| **Impact** | QR install → login → lands `/` without serial/token. |
| **Missing logic** | Pending deep-link store restored post-login. |
| **Fix** | Persist URI query; after auth navigate to `/provision/claim?...`. |

---

### P2-10 — Household list omits household-scope sharees

| Field | Detail |
|---|---|
| **Where** | `backend/app/services/access_control.py` (household listing via members only) |
| **Algorithm** | Sharing / Households |
| **Impact** | Sharee may control shared devices but not see household in selectors. |
| **Fix** | Merge accepted household-scope shares into list/detail ACL. |

---

### P2-11 — Accepting share ignores `expires_at`

| Field | Detail |
|---|---|
| **Where** | `backend/app/routers/shares.py` accept path ~L160–176 |
| **Algorithm** | Sharing |
| **Impact** | Expired invite can be marked accepted; ACL still denies → confusing UX. |
| **Fix** | Reject accept when `expires_at <= now`. |

---

## 5. Missing logic / gaps (not always a crash, but incomplete algorithm)

| ID | Gap | Algorithms | Notes |
|---|---|---|---|
| ML-01 | No post-login deep-link resume | Claim | Same as P2-09 |
| ML-02 | Device `local_token` never persisted after SoftAP | SoftAP → Control | Same as P2-04 |
| ML-03 | No user-visible error taxonomy for share/household writes | Share / Households | Same as P2-07 |
| ML-04 | Dev OTP not gated by `is_development` | Auth | Same as P1-04 |
| ML-05 | Cloud control confirm ignores retained telemetry | Control / Realtime | Same as P1-03 |
| ML-06 | Session expiry does not drive auth+WS teardown | Auth / Realtime | Same as P1-01 / P2-06 |
| ML-07 | Headless provisioning household pick ≠ admin filter used in SoftAP UI | SoftAP / Claim | Same as P1-02 |
| ML-08 | Full SoftAP E2E unverified on production plugs this pass | SoftAP | Hardware blocker EF4F; need C873/587E or wall-powered SoftAP |
| ML-09 | Web `(auth)` / admin guards are **client-only** | Web / Admin | HTML shell 200; API still needs JWT — OK if intentional, but no middleware |
| ML-10 | Product text historically said SoftAP→LAN→cloud; app Auto order is **cloud→LAN→SoftAP** (intentional in code comments) | Control | Document as product decision, not silent mismatch |
| ML-11 | Register idempotency on lost HTTP 201 was **partially fixed** (`finishApCloudRegister` serial lookup) — still needs live SoftAP E2E proof | SoftAP | Code present; not field-verified |
| ML-12 | Firmware LED status patterns added (1.0.1 fw) — not correlated in app UI | Firmware | Diagnostic only |
| ML-13 | Note 8 / Android 9 Settings join path not device-tested this pass | SoftAP | S24 Android 17 only |
| ML-14 | Bale OTP channel exists on web/mobile; default SMS — Bale path not re-tested this pass | Auth | Prior: unlinked Bale → 400 |

---

## 6. Algorithm checklist (explicit pass/fail)

### 6.1 Auth

```
[ ] Live send-otp SMS
[ ] Live send-otp Bale
[ ] Live verify-otp
[x] Code: refresh + clear on failure
[ ] Live: expired refresh → lands on login   ← FAILS by design today (P1-01)
[x] Logout menu entry visible
```

### 6.2 SoftAP provision

```
[x] Entry screens (prepare / choose path)
[x] Find hotspot → noPlug UX when SSID absent
[ ] Join SmartPlug-* in-app
[ ] GET /v1/info
[ ] Online pairing-token
[ ] POST /v1/setup
[ ] restoreInternet Wi‑Fi-validated
[ ] register + wait MQTT online
[ ] link household
[x] Code review of steps + recent fixes (boot order, poll length, register recover)
```

### 6.3 Claim

```
[x] Claim UI reachable
[ ] Get Token success path
[ ] Register with valid token
[ ] Deep link cold start while logged out   ← missing (P2-09)
```

### 6.4 Control

```
[ ] Cloud ON/OFF success without 504
[ ] LAN ON/OFF
[ ] SoftAP ON/OFF
[x] Static: retain mismatch (P1-03)
[x] Static: fallback skip (P2-03)
[x] Static: local token never saved (P2-04)
```

### 6.5 Realtime

```
[x] Unit: WS reconnect uses current token
[ ] Live WS state while device online
[ ] Events page with real events
```

### 6.6 Sharing / Households

```
[x] Incoming empty state
[x] Menu → manage households entry
[ ] Create household live
[ ] Create share + accept + revoke
[x] Static: household sharee list gap (P2-10)
[x] Static: accept ignores expiry (P2-11)
```

### 6.7 Firmware

```
[x] Flash latest build + RF init restore
[x] SoftAP not on air for EF4F
[x] LED status firmware flashed
[ ] SoftAP HTTP curl /v1/info on 192.168.4.1
```

### 6.8 Admin / Web

```
[x] Landing + login pages 200 EN/FA
[x] Auth layout client guard present
[ ] Admin login + stats
[ ] Web add/claim device E2E
[ ] Web device power E2E
```

---

## 7. Recommended fix order

1. **P1-01** session → logout wiring (mobile)  
2. **P1-03** MQTT confirm retain mismatch (backend and/or firmware)  
3. **P1-02** admin household for pairing token (mobile)  
4. **P1-04** tighten dev OTP gate (backend)  
5. **P2-04 / P2-09 / P2-03 / P2-02 / P2-07** batch  
6. Re-run **full SoftAP E2E** on a plug that broadcasts `SmartPlug-*`  
7. Re-run **cloud power + WS + share** on an online linked device  

---

## 8. Related artifacts

- Algorithm canvas: `canvases/smartplug-system-algorithm.canvas.tsx`  
- QA summary canvas: `canvases/flow-qa-bugs.canvas.tsx`  
- Prior hunt notes: `docs/bugs/PASS_*.md`, `docs/bugs/REMAINING.md`  
- SoftAP plan: `.cursor/plans/fix_softap_flow_*.plan.md` (implemented boot order, Android restore, register recover, 1.0.8)

---

## 9. Bottom line

We **mapped and audited** every algorithm in the algorithm file, **unit-tested** mobile SoftAP/session helpers, and **live-walked** mobile navigation for the empty-account happy shell.  

We did **not** complete full E2E for SoftAP join→register, cloud power, OTP, sharing mutations, or admin CRUD — blocked by hardware SoftAP absence and empty device inventory.  

The bugs and missing logics above are **real code defects** (with file evidence), independent of those blockers; P1-03 especially can break cloud control even when MQTT hardware works.
