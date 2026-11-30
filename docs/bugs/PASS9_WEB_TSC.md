# Pass 9 — Web frontend TypeScript sanity

Lightweight check only: **`tsc --noEmit`** (no `npm install`, no `next build`). **No git commit.**

## Command

```bash
cd frontend && ./node_modules/.bin/tsc --noEmit -p .
```

| Metric | Value |
|--------|--------|
| Exit code | **0** |
| Errors | **0** |
| Duration | ~2.5s |

## Scope: role / permission / households / incoming shares

No TypeScript fixes were required in this pass. Relevant types and usage are aligned:

| Area | Frontend convention | Notes |
|------|---------------------|--------|
| **Device access** | `DeviceResponse.role` | Used on dashboard (`d.role === "view"`) and device detail (`device.role === "view"`). |
| **Households** | `HouseholdResponse.role` | `households/page.tsx`, `HouseholdSelector.tsx`. |
| **Shares API** | `ShareResponse.permission`, `ShareCreate.permission`, etc. | Correct per API contract; not renamed to `role`. |
| **Incoming shares** | `shares/incoming/page.tsx` | Uses `s.permission` on share rows (not device). |

### `device.permission` grep

```bash
rg 'device\.permission' frontend/
```

**Result:** no matches (expected — devices use `role`, shares use `permission`).

Related patterns also clean: no `d.permission` in `frontend/src`.

## Intentional `permission` (not leftovers)

These are share/grant flows, not device fields:

- `frontend/src/types/index.ts` — share request/response types
- `frontend/src/app/[locale]/(auth)/shares/page.tsx` — outgoing + household share create
- `frontend/src/app/[locale]/(auth)/shares/incoming/page.tsx` — incoming list labels
- `frontend/src/app/[locale]/(auth)/devices/[id]/shares/page.tsx` — per-device share UI

## Graphify

- `graphify` not on default `PATH` in this shell; available at `/home/mahan/.local/bin/graphify`.
- Query run: `frontend DeviceResponse role permission households shares incoming`
- **No frontend code edits** → `graphify update` skipped (nothing to re-index).

## Manual follow-up (optional)

If you want stricter checking than `tsc --noEmit` alone:

1. `npm run lint` in `frontend/` (ESLint only; no full build).
2. Smoke: `/en/households`, `/en/shares`, `/en/shares/incoming` with a sharee account.

## Related

- `docs/bugs/PASS4.md` — shares/incoming polish
- `api_contract.md` — device `role` vs share `permission`
