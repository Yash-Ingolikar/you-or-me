# Gate 3: first four characters (built, waiting for Yash's look approval), 2026-12-16

Built by `blender/build_all.sh` (Blender 5.3 as a Python module, headless) and rendered with three.js in
headless Chromium (`tools/stills/`), so the stills show the in-browser look, not an offline render.
Lighting in the stills is a plain placeholder; the real Cubbon Park lighting is Gate 4.

| Character | Triangles (before optimisation) | Clips | Build time |
|---|---|---|---|
| Ana | 22,038 | 18 | 12 s |
| Ash | 20,429 | 18 | 12 s |
| Thief | 19,440 | 11 | 9 s |
| Zombie jogger | 18,231 | 7 | 9 s |

`node --test tests/*.test.mjs`: 4/4 pass (one 65-bone skin, required clips present and animating the whole
body, material names kept, under 25k triangles).

## How it works
- Bodies: Universal Base Characters (male/female). Hair recoloured from the pack's textures.
- Clothes: the body surface copied where the garment goes, cut along clean planes, pushed out 1 to 3.5 cm,
  smoothed so muscles don't show through jackets, edges relaxed. Skin hidden under clothes is deleted, so
  nothing pokes through when the body bends.
- Kurta skirt: lofted rings sized from the hips and legs, closed at the top, split front/back with side slits,
  skinned from the body near the waist and to the thighs towards the hem.
- Clips: the library's 86 clips are on a mannequin whose rest pose differs by up to 23 degrees from these bodies.
  Each clip is retargeted by matching every bone's world-space rotation change from rest, then baked.

## Choices made (for Yash to confirm)
- Ana's long hair: the longest free hairstyle is shoulder length, so a long braid down the back was added.
- Skin tones: the pack's warm medium tone for Ash and Ana; zombie skin tinted grey-green with blotches.
- Thief: all-dark hoodie with hood up and mask, tan sling bag.

## Known issues (fix in polish, not blocking the look decision)
- Jacket front edge and necklines are slightly wavy up close.
- Deep lunges push the kurta skirt through the legs (expected without cloth physics).
- Clothes are flat colours; fabric detail textures come with the lighting pass.
- Enemies at about 18k triangles are too heavy for crowds: the optimisation step simplifies them to about 3 to 5k.
