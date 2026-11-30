# PASS_MOBILE_HUNT1 — Full hunt list (mobile)

**Loop:** hunt → fix batch → re-hunt → fix  
**Scope:** Flutter app only (flow, UI, UX, copy EN/FA, logic)  
**Date:** 2026-11-15  
**Status:** Hunt 1 complete (code + known field issues). Phone walkthrough still needed for severity P0s.

### Batch A notes (2026-11-15) — setup survival

Fixed in app: **H1-01, H1-02, H1-06, H1-07, H1-08**.

- **H1-06:** `_stepIndex` is Prepare(0) → Serial(1) → Wi‑Fi(2) → Password(3) → Finish(4); `pickWifi` / `enterWifiCreds` / SoftAP+wait no longer share index 2.
- **H1-07:** After password, wizard always lands on explicit SoftAP connect before `sendApWifiCreds`; send failures return to connect / change-password with mapped copy.
- **H1-01:** Waiting + sending show primary **Change Wi‑Fi password** (cancels cloud wait) + Back; failed defaults to change Wi‑Fi / reconnect SoftAP.
- **H1-02:** SoftAP/`PlatformException` codes map to EN+FA strings; no raw `Exception:` dumps on connect.
- **H1-08:** Serial step **Find plug hotspot** → SoftAP list → `getInfo` auto-fill when reachable, else require serial ending with SoftAP tail.

### Batch B notes (2026-11-15) — list truth

Fixed in app: **H1-04, H1-05, H1-12**.

- **H1-04/H1-05:** Device list uses fetch epoch + tombstones so stale in-flight responses / cache merges cannot resurrect deleted rows; remove confirms, drops cache+LAN IP, restores on hard API failure; offline fallback also strips tombstones.
- **H1-12:** Register/claim 409 (and other fatal codes) map to EN+FA strings; cloud wait stops retrying on conflict instead of spinning ~90s.

### Batch C notes (2026-11-15) — copy EN/FA

Fixed in app: **H1-13–H1-20, H1-22** (also clears H1-09 hub clarity + H1-10 path labels via jargon rewrite).

- Login / provision hub / pairing snackbar / help body all from arb (EN+FA).
- User copy drops SoftAP/LAN/MQTT/claim jargon → plug hotspot / home Wi‑Fi / internet / pairing code.
- Onboarding **5 → 3** plain slides; control path chip uses l10n path labels.
- Provision errors + home load failure use localized strings.

### Batch D notes (2026-11-15) — control / offline UX

Fixed in app: **H1-11, H1-21** (H1-10 was Batch C).

- Control tab: situation-aware offline tips; Change Wi‑Fi only when offline; Retry CTAs; no raw error dumps; success toast uses l10n path labels.
- Empty states: primary CTAs on home / households / device shares / household shares / incoming (+ Help link).

H1-03 fixed in Hunt 2 (poll until online before success). See `PASS_MOBILE_HUNT2.md`.

---

## Hunt path (order we walk every loop)

| # | Path | Screens / routes |
|---|------|------------------|
| 1 | Cold start | `/splash` → `/login` or `/` or `/onboarding` |
| 2 | Auth | Login phone → OTP → home |
| 3 | Onboarding | 3 slides + “Set up Wi‑Fi now” |
| 4 | Home | List, search, household filter, offline banner, FAB +, menus |
| 5 | Add device hub | `/provision` |
| 6 | Wi‑Fi setup (happy) | `/provision/ap-setup` prepare → serial → pick Wi‑Fi → password → SoftAP connect → wait → link |
| 7 | Wi‑Fi setup (fail) | Wrong SSID/password, stuck waiting, back, Change password |
| 8 | Change Wi‑Fi | Device detail → Change Wi‑Fi password (`wifiOnly=1`) |
| 9 | Remove / re-add | Detail → Remove → FAB → setup again |
| 10 | Claim + link | `/provision/claim`, `/provision/link/:id` |
| 11 | Control | Detail power, path picker, offline tips |
| 12 | Households | `/households` create/rename/delete |
| 13 | Shares | Device shares, household shares, incoming |
| 14 | Events / Help | `/device/:id/events`, `/help` |
| 15 | Locale | Switch EN ↔ FA on every screen above |

After each fix batch, re-run **6–9** first (setup is the hottest path), then a full pass.

---

## P0 — Blocks real use (fix first)

| ID | Area | Bug | Evidence |
|----|------|-----|----------|
| H1-01 | Setup flow | ~~Wizard can still **stick** on waiting / sending~~ **Fixed Batch A** — Change Wi‑Fi + Back cancel wait | Field: wrong SSID/password; waiting copy still weak |
| H1-02 | Setup flow | ~~raw exceptions~~ **Fixed Batch A** — SoftAP errors mapped EN+FA | `SoftApWifi` / `ap_setup_screen` error strings |
| H1-03 | Setup → cloud | ~~success before online~~ **Fixed Hunt 2** — poll `isOnline` after register / Change Wi‑Fi | See PASS_MOBILE_HUNT2 |
| H1-04 | Home list | ~~offline cache ghosts~~ **Fixed Batch B** — epoch + tombstones + cache merge exclude | `OfflineDeviceCache`; we hit this when deleting Lab Plug / نشیمن |
| H1-05 | Remove device | ~~ghost resurrect~~ **Fixed Batch B** — confirm + local drop + fail restore | `removeDevice` + cache merge |

## P1 — Flow / logic wrong or confusing

| ID | Area | Bug | Evidence |
|----|------|-----|----------|
| H1-06 | AP wizard steps | ~~shared step index 2~~ **Fixed Batch A** — distinct 0–4 mapping | `ap_setup_screen.dart` `_stepIndex` |
| H1-07 | AP wizard order | ~~unclear SoftAP~~ **Fixed Batch A** — explicit connect step after password before send | Flow: pickWifi → creds → SoftAP → send |
| H1-08 | Serial UX | ~~manual serial only~~ **Fixed Batch A** — Find plug hotspot + getInfo / suffix validate | Setup requires knowing serial |
| H1-09 | Claim vs Wi‑Fi | ~~unclear paths~~ **Fixed Batch C** — Wi‑Fi primary; pairing-code secondary | `provisioning_screen` |
| H1-10 | Preferred path | ~~SoftAP/LAN/Cloud~~ **Fixed Batch C** — Plug hotspot / Home Wi‑Fi / Internet | `pathSoftAp`, chip labels |
| H1-11 | Control offline | ~~mixed tips~~ **Fixed Batch D** — situational tips + offline-only Change Wi‑Fi | Detail control tab |
| H1-12 | Register conflict | ~~raw 409~~ **Fixed Batch B** — localized already-registered / stop retry on fatal | Backend 409 / provider `toString()` |

## P2 — Copy / i18n / UX polish

| ID | Area | Bug | Evidence |
|----|------|-----|----------|
| H1-13 | Login | ~~hardcoded EN~~ **Fixed Batch C** | `login_screen.dart` |
| H1-14 | Provision hub | ~~hardcoded EN~~ **Fixed Batch C** | `provisioning_screen.dart` |
| H1-15 | Claim | ~~Claim link copied~~ **Fixed Batch C** | `claim_device_screen.dart` |
| H1-16 | Help | ~~EN-only body~~ **Fixed Batch C** — sections in arb | `help_screen.dart` |
| H1-17 | Errors | ~~raw dumps~~ **Fixed Batch C** — provision codes + home load l10n | `provisioning_provider.dart`, home |
| H1-18 | Jargon | ~~SoftAP/MQTT/LAN/claim~~ **Fixed Batch C** | `app_en.arb` / `app_fa.arb` |
| H1-19 | FA quality | ~~English tokens~~ **Fixed Batch C** | `app_fa.arb` |
| H1-20 | Detail chip | ~~hardcoded SoftAP~~ **Fixed Batch C** | `device_detail_screen.dart` |
| H1-21 | Empty states | ~~weak CTAs~~ **Fixed Batch D** — primary next-action buttons EN+FA | Home / households / shares |
| H1-22 | Onboarding length | ~~5 jargon slides~~ **Fixed Batch C** — 3 plain slides | `onboarding_screen` |

## P3 — Nice-to-have / consistency

| ID | Area | Bug |
|----|------|-----|
| H1-23 | Theme | Generic Material look; OK for pilot, not product polish |
| H1-24 | Events | Readings tab still `--` placeholders |
| H1-25 | Deep link claim | Claim QR/copy useful for lab, confusing for end users |
| H1-26 | Step labels | AP steps Prepare / Serial / WiFi / Password / Wait — OK but Connect step naming vs pickWifi confusing |

---

## Fix batches (suggested loop)

1. **Batch A — Setup survival:** H1-01, H1-02, H1-06, H1-07, H1-08  
2. **Batch B — List truth:** H1-04, H1-05, H1-12  
3. **Batch C — Copy EN/FA:** H1-13–H1-20, H1-22  
4. **Batch D — Control / offline UX:** H1-10, H1-11, H1-21  
5. **Re-hunt** on phone (path 6–9 + 15) → new IDs → next loop  

---

## Phone walkthrough checklist (do on device each re-hunt)

- [ ] Login EN + FA  
- [ ] Add device → Wi‑Fi list → password → Connect prompt → home  
- [ ] Device appears online; toggle works  
- [ ] Change Wi‑Fi password end-to-end  
- [ ] Remove device; ghost gone after refresh  
- [ ] Re-add same serial  
- [ ] Wrong password → recover without kill app  
- [ ] Airplane mode → offline banner + local control if possible  
- [ ] Help readable in FA  

---

## Notes from field (prior sessions)

- SoftAP SSID = `SmartPlug-` + last 4 of chip id; serial = `SP` + 8 hex chip id  
- Samsung needs Connect prompt approval; do not send user to browser  
- Laptop Wi‑Fi must not be changed during SoftAP tests  
