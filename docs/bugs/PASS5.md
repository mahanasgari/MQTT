# Bug Pass 5 — Edge Cases & Hardening

**Date**: 2026-11-12  
**Scope**: Backend access-control edge cases; mobile household error messaging; web audit.

---

## Bugs Fixed

### 1. Backend — Provisioner `best < 0` guard too strict (CRITICAL)

**File**: `backend/app/services/access_control.py` → `get_effective_permission`

**Problem**: The provisioner-is-admin fallback had a guard `best < PERMISSION_ORDER["view"]` (i.e. `best < 0`). This meant the provisioner only received "admin" on their unlinked device if they had absolutely zero other permissions. If anyone had shared even a "view" on the same unlinked device with the provisioner (unlikely but valid via API), the provisioner would silently drop to "view" and lose control of their own hardware.

**Fix**: Removed the `best < 0` guard. For an unlinked device the provisioner always wins — they registered the hardware.

```python
# Before
if device.household_id is None and best < PERMISSION_ORDER["view"]:

# After
if device.household_id is None:
```

---

### 2. Backend — `list_accessible_device_ids` leaked linked provisioned devices (MODERATE)

**File**: `backend/app/services/access_control.py` → `list_accessible_device_ids`

**Problem**: The `provisioned_subq` returned ALL devices ever provisioned by the user, regardless of whether they had since been linked to a household. After linking, if the provisioner lost household membership, they would still see the device in their list via `provisioned_subq`, even though `get_effective_permission` correctly grants no special rights on linked devices. This created a confusing ghost entry: visible but un-controllable.

**Fix**: Added `Device.household_id.is_(None)` and `Device.deleted_at.is_(None)` filters to the provisioned join, so only truly-unlinked devices are included.

```python
# Now joins Device and filters household_id IS NULL
provisioned_subq = (
    select(DeviceEvent.device_id)
    .join(Device, Device.id == DeviceEvent.device_id)
    .where(
        DeviceEvent.type == "provisioned",
        DeviceEvent.initiator_id == user_id,
        Device.household_id.is_(None),
        Device.deleted_at.is_(None),
    )
    .subquery()
)
```

---

### 3. Mobile — Rename/delete errors used wrong localization key (MINOR)

**File**: `mobile/lib/presentation/screens/households/households_screen.dart`

**Problem**: Both rename failure and delete failure showed the snackbar message `l10n.loadHouseholdsFailed` ("Failed to load households") — clearly wrong context for the user.

**Fix**:
- Added `renameFailed` key to ARB + localizations: "Failed to rename household" / "تغییر نام خانه ناموفق بود"
- Added `deleteHouseholdFailed` key: "Failed to delete household" / "حذف خانه ناموفق بود"
- Updated `_showRenameDialog` to use `l10n.renameFailed`
- Updated `_showDeleteDialog` to use `l10n.deleteHouseholdFailed`

**Files changed**:
- `mobile/lib/l10n/app_en.arb`
- `mobile/lib/l10n/app_fa.arb`
- `mobile/lib/l10n/app_localizations.dart` (abstract getter)
- `mobile/lib/l10n/app_localizations_en.dart`
- `mobile/lib/l10n/app_localizations_fa.dart`
- `mobile/lib/presentation/screens/households/households_screen.dart`

---

### 4. Mobile — Delete dialog used less-informative confirmation string (MINOR)

**File**: `mobile/lib/presentation/screens/households/households_screen.dart`

**Problem**: `_showDeleteDialog` used `l10n.confirmDeleteHousehold` ("Delete this household?") when a more informative string already existed: `l10n.deleteHouseholdConfirm` ("Delete this household? It must be empty.").

**Fix**: Changed dialog content to `l10n.deleteHouseholdConfirm` so users understand the pre-condition.

---

## Verified OK (no changes needed)

### Backend — view cannot control
`_sufficient("view", "control")` = `PERMISSION_ORDER["view"](0) >= PERMISSION_ORDER["control"](1)` = False. View-only sharees correctly rejected at `require_device_permission("control")`. ✅

### Backend — household share expands to all devices
`get_device_shares` includes an `AND scope=="household" AND scope_id==device.household_id` filter. A single household-scoped share grants the share's permission level to ALL devices in that household when `get_effective_permission` is called. ✅

### Backend — view cannot create/revoke shares
`create_share` checks `PERMISSION_ORDER.get(perm, -1) < PERMISSION_ORDER.get("admin", 2)` and returns 403 if caller doesn't have admin on the target scope. ✅

### Web — no `device.permission` references
Grep across all `*.tsx`/`*.ts` confirms zero references to `device.permission`. The field is correctly named `role` in both `DeviceResponse` type and all component usage (`d.role === "view"`). ✅

### Web — `shares?household_id=` prefill
`useSearchParams().get("household_id")` is read at mount, `hhHouseholdId` is initialised with it, and `showHouseholdForm` opens automatically when truthy. Dashboard "Share" button passes `?household_id=${selectedHousehold}`. Prefill works end-to-end. ✅

---

## Scale of changes
- Backend: 2 logic fixes in `access_control.py`
- Mobile: 6 files (localizations + screen)
- Web: 0 (clean)
- Docs: PASS5.md (this file), STATUS.md updated
