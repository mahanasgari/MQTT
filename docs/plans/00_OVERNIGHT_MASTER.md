# Overnight master plan — complete SmartPlug apps

**Goal:** While you sleep, ship a coherent product story across **mobile + web + backend** for:

1. One user → **many devices**
2. Each device usable **with and without internet** (SoftAP / LAN / Cloud)
3. **Sharing** by phone + **household sections** for access groups
4. First-run **onboarding** that teaches the three control modes
5. Iterative **bug-hunt → plan MD → fix** loops

## Pass schedule (repeat 3+ times)

| Pass | Plan MD | Work | Bug MD |
|------|---------|------|--------|
| 0 | This file + feature plans | Scaffold gaps | — |
| 1 | `docs/plans/WAVE1_*.md` | Implement P0 | `docs/bugs/PASS1.md` |
| 2 | `docs/plans/WAVE2_*.md` | Fix + P1 | `docs/bugs/PASS2.md` |
| 3 | `docs/plans/WAVE3_*.md` | Polish + ideas | `docs/bugs/PASS3.md` |
| Final | `docs/plans/STATUS.md` | Summary for morning | `docs/bugs/REMAINING.md` |

## Product answers (your concerns)

### Many devices, online + offline
- **Cloud list** is source of truth when internet works (OTP login, households, shares).
- **Per-device local cache**: serial, name, `lan_ip`, local token → still toggle via SoftAP/LAN when API is down.
- **Path picker** always: SoftAP → LAN → Cloud. Offline = SoftAP or LAN only; UI explains why cloud failed.
- Adding device N+1 = same provision wizard (AP → Wi‑Fi → claim → link household). No special “second device” protocol.

### Sharing & sections
- **Household** = section (“Home”, “Shop”, “Farm”). Devices belong to one household.
- Share **device** OR whole **household** with a phone: `view` | `control` | `admin`.
- Sharee accepts under **Incoming shares**; then devices appear in their home list.
- Owner can revoke anytime.

### Web vs app
- **App**: SoftAP + LAN + Cloud.
- **Web**: Cloud only + setup/help guides for SoftAP (browser cannot SoftAP reliably).

## Feature plan index

| File | Topic |
|------|--------|
| `01_MULTI_DEVICE_OFFLINE.md` | Many plugs, offline cache, path UX |
| `02_SHARING_HOUSEHOLDS.md` | Phone shares, household sections |
| `03_ONBOARDING_PROVISION.md` | Onboarding + add-device wizard |
| `04_WEB_ALIGNMENT.md` | Web parity for cloud/share/household |
| `05_BACKEND_HARDENING.md` | Access control, list filters, API gaps |
| `06_IDEAS_BACKLOG.md` | Extra ideas (timers, QR, etc.) |

## Implementation order (simplest first)

1. Docs + mental model (this pass)
2. Mobile: household CRUD + incoming shares entry + offline device cache
3. Mobile: control-path chip + failure guidance per device
4. Backend: confirm multi-device list + share scopes work end-to-end
5. Web: household share + multi-device clarity
6. Bug passes ×3
7. STATUS.md for morning

## Non-goals tonight (unless free time)
- OTA, Alexa, billing, energy monitoring, Zigbee
- Customer-side MQTT broker (never)

## Success criteria morning
- [x] New user sees onboarding explaining 3 modes _(mobile `/onboarding` + help copy; web `/guide`)_
- [x] Can add ≥2 devices to different/same household _(provision/link flows + household CRUD)_
- [ ] Toggle works SoftAP, LAN, Cloud; UI shows which path _(resolver + path chip in code; **needs lab plug smoke**)_
- [x] Can share device/household by phone; sharee accepts _(API + mobile/web incoming shares)_
- [x] Offline: cached devices still controllable on SoftAP/LAN _(mobile `OfflineDeviceCache` + banner)_
- [x] Bug MDs list what was fixed vs remaining _(PASS0–5 + `docs/bugs/REMAINING.md`)_
- [x] Debug APK ready: `/home/mahan/builds/app-debug.apk` _(built on home disk; `/mnt/d` was full)_
- [x] Morning checklist: `docs/plans/MORNING_CHECKLIST.md`
