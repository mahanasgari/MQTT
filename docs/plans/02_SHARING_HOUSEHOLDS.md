# Sharing + household sections

## Mental model
| Concept | Meaning |
|---------|---------|
| Household | Named section (“Home”, “Office”) grouping devices |
| Device share | Grant one plug to a phone |
| Household share | Grant all plugs in that section to a phone |
| Permission | `view` read · `control` ON/OFF · `admin` manage shares |

## Flows
1. Owner creates household → links devices into it.
2. Owner opens Share → enters phone → picks permission → create.
3. Sharee: Incoming → Accept → devices appear on Home.
4. Owner or admin: Revoke.

## Mobile tasks
- [ ] Home menu → Incoming shares
- [ ] Household manage screen: create / rename / delete empty
- [ ] Device shares screen (exists) — polish errors
- [ ] Household share screen (new): share whole section
- [ ] Show badge on shared devices (“Shared with you” / permission)
- [ ] Hide admin UI for view-only sharees

## Web tasks
- [ ] Same share + household flows in cloud UI
- [ ] Incoming shares page discoverable from nav

## Backend tasks
- [ ] Verify household-scope shares expand into device list
- [ ] Accept share links grantee user id when phone matches
- [ ] Fix any permission holes (view cannot control)

## Acceptance
- Share device → accept → control works
- Share household → all devices visible to sharee
- Revoke → access gone
- view permission: no toggle
