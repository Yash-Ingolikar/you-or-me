# Gate G8: Mumbai begins (build 12)

Asked (Yash, 2026-12-18): "next set of development" = the first Mumbai slice (arena + two enemies).

| Check | Result |
|---|---|
| Combat tests (Mumbai level start, level event, commuters in wave 1, drone bolt hits a hero in its lane and misses one who steps out) | PASS (all) |
| Mumbai arena loads: 5 gates, 9 circle + 10 box colliders, 369k tris before optimise | PASS |
| Solo autoplay: Mumbai stage 1, 3 waves, clear, campfire with the Sea Link | PASS |
| Cubbon campfire -> Enter -> Mumbai (autoplay presses Enter in test runs) | PASS |
| Online (two copies, local lobby): joiner follows the host from the Cubbon campfire into the Mumbai arena, 861 snapshots, 0 script errors | PASS |
| Windows export | PASS (166 MB exe) |

Notes
- Enemies: zombie commuter (blender/characters/zombie_commuter.py), lab drone (Quaternius Cyberpunk Game Kit Enemy_Flying_Gun, CC0).
- Look: hazy evening into dusk across stage 1 (curse = progress / 3 planned stages); neon night is saved for later stages.
- Still hook: `--mumbai --shot-drone` brings a drone in front of Ash to fire.
- Open: Mumbai stages 2-3 (ninjas, riot brute, IT manager mini-boss); arena is large and a bit empty near the spawn.
