# Gate G17: build 21 (Yash's build 20 notes)

## Asked (2026-12-22 10:42 UTC)
Only Ana is ever trapped (one cutscene); no "Furthest" line on the title; F3 dev mode out of the tips (kept secret);
use the sounds Yash downloaded; apply a graphics list to all four maps (baseline, displacement mapping, fractal
trees, alpha masking, procedural textures, soft shadows, AO, planar reflections, flow map, particles, volumetric
lighting, emissive + bloom) and say whether each helps. Coordinator: check speed as well as look.

## Built
- combat: pinned = ANA always; story card without the "gave a little less" line; only manali_trap_ana.ogv.
- Sounds: tools/sfx/import_b21.py makes zap (qubodup CC-BY + charge.wav), gun (Kenney laserSmall), ice (qubodup),
  shatter (IgnasD), click + drop (Kenney Interface), step_snow (qubodup). game.gd: button clicks via node_added,
  Manali footsteps every 1.3 m, splash/drop/pinned/unpinned/thaw sounds.
- scripts/looks.gd: the graphics list per map and quality; shaders/drift.gdshader (flow map), ice.gdshader
  reflection_tex. Start quality: high on a discrete GPU, low otherwise (--quality= hook). --no-looks, --no-mirror hooks.
- Films wired (fallback = story card): bus_to_manali, portal_to_hampi, final_choice (first time per session),
  sacrifice_ash/_ana, ending_ash_dies/_ana_dies/_puppets/_both_die.

## Checked
- Rules tests ALL PASS. Autoplay on high: all four levels, trap, endings, another ending, as Ana, campfire: 0 errors.
- Online two-instance test through the trap film: both PCs play it, 0 errors.
- Stand-in videos: choice film once (not on replay), ending film, goodbye film, opening + train online.
- Speed on lavapipe (CPU, no GPU; ms per frame, coarse): Cubbon low 250 -> 250, high 333 -> 500;
  Manali low 200 -> 200, high 333 -> 1000 (500 without the ice mirror).

## Not verified
- Real GPU speed and look (Yash's GTX on high, the partner's laptop on low).
