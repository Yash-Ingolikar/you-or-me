# Gate G1: Godot 4.8 spike (17 Dec 2026): PASS

| Check | Result |
|---|---|
| Cubbon arena, heroes, enemies load and render in Godot (Forward+) | PASS |
| fps on integrated graphics (AMD Radeon), bar is above 30 | PASS: low ~59-63 avg, high 37-44 avg (32 enemies, all looks) |
| fps on GTX 1650 | PASS: low 83-98, high 52-68 |
| First measured run slow on both GPUs (27 / 19 fps) | Shader compile on first frames. Fixed in bench with an unmeasured warm-up pass (rerun: iGPU low 57-64, high 36-47, slowest 5% >= 34); the game needs a load-screen pre-warm in Level 1 |
| Room-code online play (local: lobby + 2 game copies) | PASS |
| Room-code online play through the deployed lobby (two copies on one PC) | PASS (Yash, build 3) |
| Room-code online play between two homes | DEFERRED (no second PC yet); add TURN fallback before beta |

Low quality (FSR 75%, no SSAO, 2k shadows) is the default for integrated graphics.
If the two-home test cannot connect, add a TURN relay (Cloudflare TURN, free tier).
