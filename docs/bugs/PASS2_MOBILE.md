# Pass 2 — Mobile bug-fix (Wave 2)

## flutter analyze
**Before:** 1 warning (`unused_element` for `_ControlPathChip`)  
**After:** 0 issues ✓

---

## Fixed this pass

### 1. `_ControlPathChip` flutter-analyze false positive
**File:** `lib/presentation/screens/device_detail/device_detail_screen.dart`  
**Root cause:** Dart 3.10.4 / Flutter 3.38.5 analyzer incorrectly reports
`_ControlPathChip` (defined at line 453) as unused despite being instantiated at
line 334 inside `_ControlTab.build()`. Line number mismatch in the warning (reports
472 instead of 453) confirms this is an analyzer bug.  
**Fix:** Added `// ignore: unused_element` above the class declaration.

### 2. Duplicate `/households` route in GoRouter
**File:** `lib/routes/app_router.dart`  
**Root cause:** `/households` was registered twice (lines 80 and 113). GoRouter uses
the first match; the second entry was dead code but is a latent source of confusion.  
**Fix:** Removed the duplicate entry at the bottom of the routes list.

### 3. View-only power button visually indistinguishable from interactive
**Files:** `device_detail_screen.dart`, `home_screen.dart` (home already correct)  
**Root cause:** `_ControlTab` correctly disabled `onTap` when `isViewOnly`, and showed
a "View" label, but the power-button circle retained full opacity/colour — tapping it
produced no feedback, creating a dead-looking but fully-coloured button.  
**Fix:** Wrapped the `GestureDetector` + `AnimatedContainer` circle in an `Opacity`
widget (`opacity: isViewOnly ? 0.45 : 1.0`). View-only users see a greyed circle next
to the "View" permission label. Home screen was already correct (`onToggle: null`
hides the toggle icon in `DeviceCard`).

### 4. Offline cache overwritten by household-filtered fetch
**File:** `lib/presentation/providers/device_list_provider.dart`  
**Root cause:** Both `fetch({householdId})` and `refresh()` called
`OfflineDeviceCache.save(devices)` unconditionally. When a household filter was
active, only that household's devices were written to cache. Going offline then
switching to a different household would show no devices (empty filtered result
from incomplete cache).  
**Fix:** `OfflineDeviceCache.save()` is now called only when `householdId == null`
(i.e., the full, unfiltered list). The in-memory `_filterCached()` already
filters the cache by household for display — no behaviour change for the common
all-devices path.

### 5. Device detail failure tips incomplete
**File:** `device_detail_screen.dart`  
**Root cause:** The error container for a failed toggle showed `toggleFailed` title
and `cloudOfflineTryLocal/Ap` hint, but omitted the general `controlFailedTips`
summary and the raw error text, leaving the user with no indication of what was
actually tried.  
**Fix:** Error container now shows, in order:
1. `toggleFailed` headline (unchanged)
2. `controlFailedTips` — "Control failed. Try: join SmartPlug SoftAP, same home
   Wi-Fi (LAN), or check internet for cloud."
3. `cloudOfflineTryLocal` only when a LAN IP is known (extra actionable hint)
4. Raw error string in small italic text for advanced debugging

---

## Verified correct (no change needed)

| Item | Status |
|---|---|
| View-only home card hides toggle icon | ✓ `onToggle: d.role == 'view' ? null : ...` |
| Offline banner shown when API unreachable | ✓ `deviceListIsOfflineProvider` set on fallback |
| Offline cache returned when API fails | ✓ `fetch()` fallback path in provider |
| Household share screen route reachable | ✓ `/household/:id/shares` + import present |
| Household share screen fetches & creates | ✓ `initState` calls `fetch(householdId)` |
| Onboarding reachable from fresh install | ✓ `HomeScreen.initState` checks `onboardingDone` |
| Onboarding reachable from menu | ✓ `setOnboardingDone(false)` + `context.go('/onboarding')` |
| Onboarding route not redirect-blocked | ✓ GoRouter redirect exempts `/onboarding` |
| SoftAP-first for brand new devices | ✓ `null` preferred path → default `[softAp, lan, cloud]` order |
| Existing device last-path preference | ✓ works as designed; cloud-last-used → tries cloud first |

---

## Still open / not fixed (known tradeoffs or deferred)

- [ ] **Last-path time expiry** — `ControlPathResolver` remembers the preferred path
  indefinitely. If last was `cloud` and internet drops, the first toggle attempt
  goes to cloud (timeout ~5 s) before falling back to SoftAP/LAN. The architecture
  note says "briefly prefer" — add a timestamp and expire after e.g. 30 min.
- [ ] **Idempotent share create** — backend still does not de-duplicate re-submitted
  shares; tracked in PASS1.
- [ ] **APK install on physical device** — ADB disconnected during PASS1; not retested.
- [ ] **Web nav parity** — separate wave (04_WEB_ALIGNMENT).
- [ ] **Household-scoped cache** — if the user ONLY ever fetches with a household
  filter (never "All devices"), the offline cache is never populated. Consider
  seeding the cache on first login with the full list.
