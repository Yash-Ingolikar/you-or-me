# Gate G7: camera turning, dev mode, vine stun, cosier campfire (build 11)

Ask (Yash, 2026-12-18 11:46 UTC): rotate to see the surroundings; dev cheats/modes to reach any level, boss or campfire;
vine trap stuns in place with no damage; campfire was "really good", make it cosier with cute couple touches.

| Check | Result |
|---|---|
| Vines: no damage, stunned enemies can't attack, still rooted (tests) | PASS |
| Dev: stage 2, boss within 10 s, god mode, clear wave, refills, campfire and back (tests) | PASS |
| combat tests | ALL PASS |
| Still: dev panel open, camera turned 0.9 rad | PASS |
| Still: campfire with tent, fairy lights, chai, fireflies, hearts, lean, round constellation | PASS |
| Online two copies, fight, 0 script errors | PASS |
| Windows export | PASS |

Dev commands go through the normal action path (`dev_<cmd>`), so the client can use them online. Hooks: `--shot-dev`.
