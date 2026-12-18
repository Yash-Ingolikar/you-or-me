# Gate G6: one revive per game + campfire (build 10)

Ask (Yash, 2026-12-18): one revive per game; if Ash falls with none left, game over. Next dev step: the campfire.

| Check | Result |
|---|---|
| Revive needs no potion, leaves 0; Ash down again = game over; level restarts after 6 s with a fresh revive (tests) | PASS |
| Campfire heals both; one holder lights nothing; both holding light 9 lanterns + constellation (tests) | PASS |
| combat tests | ALL PASS |
| Solo autoplay stage 3 -> clear -> campfire -> constellation, 0 script errors | PASS |
| Online two copies meet at the campfire, both hold, joiner sees 9 lanterns + constellation | PASS |
| Online fight (two copies), 0 script errors | PASS |
| Still: fire, seated heroes, hand-hold glow, Cubbon Leaf constellation | PASS |
| Windows export | PASS |

Notes: the campfire is built in code at x=700 (beyond the camera's far plane from the park). Snapshot [27] revives_left,
[28] lanterns, [29-30] hold. Test hook `--camp` (solo: start at the campfire; host: meet there when the partner joins).
Deferred: weapon pick at the campfire (needs Mumbai weapons).
