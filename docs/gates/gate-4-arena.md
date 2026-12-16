# Gate 4: Cubbon Park arena

Status: built, waiting for Yash's look check and an fps reading on his PC.

## What was built

`blender/places/cubbon.py` builds the Level 1 arena headless in about 55 s (`blender/build_all.sh` now
builds places too, into `build/places/`).

- 60 x 60 m play area (matches `ARENA = 30` in the server sim) inside an iron fence and hedge, with
  six gates where the paths leave the park.
- Laterite paths, a paved plaza with a bronze stag on a pedestal, four flower beds, 31 lamps,
  20 benches, 10 shade trees inside the play area, woods outside, the glasshouse to the north.
- Ground colour is painted from world-space noise (grass variation, worn path edges, pavers, beds) and
  soft shade under trees is baked with Cycles ambient occlusion into the same texture (2048 px inside,
  1024 px outside).
- The far tree line is 860 two-quad billboards rendered from the tree models, so wide shots have a
  horizon for about 3.4k triangles.
- Every repeated prop is a GPU instance, grouped in 16 m chunks so the game can cull them.
- Marker nodes for the game: `SPAWN_Ash`, `SPAWN_Ana`, `GATE_0..5`, `COLLIDERS` (35 circles, 21 boxes
  as JSON), `LAMPS` (31 lantern positions), `BOUNDS`.

## Lighting (tools/stills/look.js)

One `curse` value from 0 to 1 blends three stops: golden morning greens, amber dusk with the lamps
coming on, and a grey-purple cursed night with green and purple motes and low mist (plan palette:
"golden morning greens, turning grey-purple as the curse spreads"). Sky dome, matching fog, sun
shadows that follow the camera, a sky-made environment map, colour grade, bloom, ACES tone mapping.

## Numbers

| Check | Result |
|---|---|
| Arena triangles (instances counted) | 271,402 (budget 300k) |
| Arena file | 1.95 MB, textures as WebP |
| Draw calls, game camera, arena + 18 characters, incl. shadow pass | about 590 |
| Triangles drawn, same view, incl. shadow pass | about 816k (16 enemies at 18-22k each are most of it) |
| Character files after gltf-transform (WebP 1024, clips kept, names kept) | 1.4 to 2.1 MB, from 12 to 19 MB |
| `tests/places.test.mjs` + `tests/characters.test.mjs` | 5 of 5 pass |

Frame rate cannot be measured here (software renderer, about 1 fps). The live test page runs the same
scene with 18 animated characters and a "Run fps test" button that measures morning, dusk and cursed
for 5 s each: https://claude.ai/artifact/AAxn818tQmKhfMHPSuPniP

Pass mark for Gate 4: 60 fps average and 45 fps for the slowest 5% of frames at 1080p on Yash's PC.

## Not verified / known gaps

- Real fps on Yash's PC (needs the button above).
- The live page loads three.js 0.187 from cdn.jsdelivr.net, which this sandbox cannot reach; it was
  tested here with a local copy of the same files, not inside the claude.ai viewer.
- Trees and bushes are stand-ins from the Ultimate Modular Ruins Pack; the Stylized Nature MegaKit on
  Yash's PC (D:\Claude blender\assets\nature) replaces them when his desktop app is online.
- Enemy models are still 18-22k triangles each; simplifying them to about 2.5k is the next fps lever.
- No collision yet in the sim for the `COLLIDERS` marker; characters walk through benches in the test.
