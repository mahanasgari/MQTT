# PASS_MOBILE_HUNT2 — Re-hunt + fixes

**Date:** 2026-11-15  
**Scope:** Flutter mobile (setup + list/control/shares)  
**Status:** Critical batch fixed in code; phone walkthrough still needed.

## Fixed this pass

| ID | Sev | Fix |
|----|-----|-----|
| H1-03 / setup online | P0 | After register + Change Wi‑Fi, poll until `isOnline` (45s) before success; timeout → failed with `provisionPollTimeout` |
| Cancel → Failed | P1 | `cancelCloudWait` clears polling; UI only shows Failed when `error != null` |
| H2-01 detail WS/toggle | P0 | `applyLiveUpdate(deviceId, …)` ignores other devices |
| H2-02 concurrent toggle | P0 | One toggle in flight; per-device rollback map |
| H2-03 SoftAP/LAN serial | P0 | Require non-empty serial match before HTTP power |
| H2-04 permissions | P1 | Rename/remove/share/Wi‑Fi only for owner/admin |
| H2-05 household filter | P1 | Filter matches selected household only (no unassigned ghosts) |
| H2-06 revoke accepted | P1 | Device shares show Revoke for pending + accepted |
| H2-07 WS reconnect | P1 | Preserve + re-subscribe device ids on connect |
| H2-08 detail flash | P1 | Detail starts loading (no fake error) |
| H2-09 switch lock | P1 | All card switches disabled while any toggle pending |
| H2-12 scopeId crash | P2 | Safe short id for incoming shares |
| Widget test | — | Flush splash timers; all `flutter test` green |

## Follow-up (hunter leftovers)

| ID | Sev | Fix |
|----|-----|-----|
| Prepare-token Back | P1 | Token-prep Back / Change Wi‑Fi → serial |
| H2-10 | P2 | Phone validator EN/FA |
| H2-11 | P2 | Share perm/status localized |
| H2-13 | P2 | Household role localized; admin-only menus |
| H2-14 | P2 | Stale power echoes ignored via `last_changed_at` |

## Still open (next loop)

| ID | Sev | Notes |
|----|-----|-------|
| H1-23–26 | P3 | Theme / events placeholders / claim QR |

## Phone checklist

See `PASS_MOBILE_WALKTHROUGH.md` (2026-11-15).

- [ ] New setup waits for online (wrong password → Failed, not home) — **blocked** (no plug / phone unplugged)
- [ ] Change Wi‑Fi waits for online — **blocked**
- [ ] Toggle A then B quickly — no wrong rollback — **blocked** (UI)
- [x] Shared control user: no Remove/Rename — **API PASS** (403 control; UI gated in code)
- [x] Household filter hides other houses’ plugs — **API PASS**
- [ ] Revoke an accepted share — pending phone UI
- [x] Cloud toggle Shop Plug — **API PASS**
