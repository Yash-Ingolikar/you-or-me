# Gate G10: Mumbai polish, tougher IT manager, first tech weapons (build 14)

Asked (Yash, 2026-12-18 14:20 UTC): heal effect at full health; boss fight too dark (neon, market, IT vibes, an IT
building); "Cubbon Park is safe" after Mumbai; boss too easy, new powers; enemies a bit stronger; a Joker-like
IT manager (our own design, no film character copy); next development; a review with suggestions.

| Check | Result |
|---|---|
| Combat tests incl. barrage of 3, spreadsheet grid (second colour safe, then hurts), laser pierce, shock chain hits 4, laser locked in Cubbon | PASS (all) |
| Test harness: a local `fails` shadowed the counter, so the summary line could say ALL PASS after a FAIL; fixed (`stage_fails`) | FIXED |
| Mumbai pavement/road stood 0.15 m proud and hid every ground marker; sunk to y 0 | FIXED (markers visible in still) |
| Stills: grid storm, ninja lane, shock chain, laser aim; manager face close-up (Blender) | PASS (looked at) |
| Online: stage 3 boss to clear, campfire, Enter to Mumbai again; joiner 1443 snapshots, 624 events, 0 script errors | PASS |
| Windows export | PASS (179 MB exe) |

Notes: manager hp 4000 after the online run (bots still cleared 2600 fast). Weapons per level via `WEAPONS[].level`
and `_weapons(i)` in game.gd. Neon lights = 7 OmniLights (no shadows) added in `_load_arena` for Mumbai.
