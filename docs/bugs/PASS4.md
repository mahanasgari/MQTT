# Pass 4 — overnight polish

Small high-value items while the master plan continues. **No git commit** in this pass.

## Shipped

### 1. Mobile onboarding — households & sharing

- **Problem:** `app_en.arb` / `app_fa.arb` already had `onboardShareTitle` / `onboardShareBody`, but `onboarding_screen.dart` still had 4 pages and never showed them.
- **Fix:** Fifth onboarding page (icon `home_work_outlined`) between Wi‑Fi setup and “You’re ready”. Help screen unchanged (already documents households + sharing).
- **Files:** `mobile/lib/presentation/screens/onboarding/onboarding_screen.dart`

### 2. Web shares / incoming polish

| Issue | Fix |
|-------|-----|
| Incoming header repeated empty-state hint when list had items | Removed subtitle from page header; hint only on empty card |
| Accept + Decline both showed spinner on either click | Track `actionKey` as `shareId:accepted\|declined`; disable sibling while in flight |
| Accepted **household** share “Done” went to dashboard | Link to `/households` |
| Outgoing shares table showed raw permission enum | Use `permLabel()` like incoming cards |

- **Files:** `frontend/src/app/[locale]/(auth)/shares/incoming/page.tsx`, `shares/page.tsx`

### 3. Backend `GET /devices/{id}` role for sharees

- **Status:** Already implemented in PASS2 — no code change.
- `DeviceResponse.role` is set in `get_device` when user is not a household member (share-only access).
- **Files (reference):** `backend/app/routers/devices.py`, `backend/app/schemas/device.py`, `backend/app/services/access_control.py`

### 4. Morning checklist doc

- **Added:** `docs/plans/MORNING_CHECKLIST.md` — APK path, docker smoke, mobile/web/backend steps, doc index.

### 5. Flutter analyze

- **Command:** `/home/mahan/flutter-3.38/bin/flutter analyze` in `mobile/`
- **Result:** No issues found (before and after onboarding edit).

## Not in this pass

- Grantor phone on incoming share cards (API has no field today)
- Device/household friendly names on incoming scope line (would need join in API)
- Rebuild APK on D: (disk kept light; use `/home/mahan/builds/app-debug.apk`)

## Manual verify

1. Mobile: wipe app data → onboarding shows 5 dots → page 4 mentions households + incoming shares  
2. Web: `/en/shares/incoming` with pending invite → only clicked button spins  
3. Web: `/en/shares` table permission column shows “View” / “Control” / “Admin” (localized)  
4. Sharee: `GET /v1/devices/{id}` → `role` is `view`|`control`|`admin`

## Related docs

- `docs/bugs/PASS3.md` — prior polish wave  
- `docs/plans/MORNING_CHECKLIST.md` — your wake-up steps  
- `docs/plans/BACKEND_SMOKE.md` — curl sharing script  
