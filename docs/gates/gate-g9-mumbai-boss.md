# Gate G9: Mumbai stages 2-3 and the IT manager (build 13)

Asked (Yash, 2026-12-18 12:23 UTC): build 12 "looks good", proceed with the next set of development.

| Check | Result |
|---|---|
| Combat tests: riot shield (front hit = 1/5, no stagger; behind = full + stagger; vines = shield down), ninja lane dash hits / dodged, laptop circle hits / dodged, meeting invite summons employees, corporate lines, stage 2 ninjas, stage 3 boss named | PASS (all) |
| Models: ninja 19.3k, riot brute 17.5k, IT manager 18.3k tris (optimised ~1.5 MB each) | PASS |
| Stills: boss bar, speech bubble, laptop in flight, riot shield block numbers | PASS (looked at) |
| Online (two copies, local lobby): stage 3 boss fight to clear and campfire, joiner 1082 snapshots, 566 events, 0 script errors | PASS |
| Windows export | PASS (178 MB exe) |

Notes
- Event "laptop" (not "lob", which the stones use). Bubble = one Label3D following the speaker.
- Hooks: `--shot-laptop`; host re-applies `--stage=N` when the partner joins.
- Open: bots clear the boss in under a minute; Yash's play decides difficulty. Mumbai weapons (lasers, light, shocks) not started.
