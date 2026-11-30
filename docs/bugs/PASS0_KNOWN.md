# Pass 0 — bugs found before Wave 1 agents finish

## Critical
1. **FIXED** `get_device_shares` used flat `OR` so share matching was wrong (too broad / incorrect pairing of scope+id). Now AND-paired.
2. **FIXED** AndroidManifest lacked `INTERNET` + cleartext for SoftAP/LAN HTTP.
3. **OPEN** Unlinked devices (`household_id=NULL`) may not appear in `GET /devices` because `list_accessible_device_ids` only includes household membership + accepted shares. Claim/register without immediate link → invisible until linked. Need claimer tracking (pairing_token.created_by → include those device ids) or force link in UX.

## Mobile build
4. Flutter run on phone failed — see gradle/assemble error in terminal 98055 (investigate).

## Product gaps (being implemented Wave 1)
5. No offline device list cache
6. Incoming shares not discoverable from Home
7. No household manage screen on mobile
8. Web nav for shares/households incomplete
