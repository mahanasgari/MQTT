# Pass 3 — Wave 3 polish

## Shipped (small / high value)
1. **Mobile home**: search/filter by device name or serial; online-first sort when listing.
2. **Mobile offline UX**: clearer offline banner copy; “How control works” opens help; empty list hint when cached/offline.
3. **Web guide** (`/guide`): SoftAP vs LAN vs cloud comparison table; control section steps aligned to paths.
4. **Web help panel + households**: households page subtitle + share hint (Share → `/shares?household_id=` already wired).
5. **Crash guard**: dashboard household rename no longer uses `find()!` when household missing from list.

## Verified unchanged (no code needed)
- Household **Share** button on `households/page.tsx` links to shares with `household_id` query (pre-opens household share form).

## Not in this pass
- Web dashboard device search (mobile only per backlog pick)
- QR claim, timers, pull-to-refresh badges (backlog defer)

## Manual smoke
1. Mobile: add 2+ devices → search by serial fragment → clear → order online first
2. Mobile: airplane mode → cached list → offline banner → tap help
3. Web: `/en/guide` table readable; `/en/households` share hint visible
4. Web: dashboard rename on selected household still works
