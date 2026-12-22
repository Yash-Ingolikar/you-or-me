# Gate G16: build 20 (Yash's build 19 notes)

## Asked (2026-12-22 09:35 UTC)
Roles text; no "story begins" line (a cutscene opens the game); a special title like the reference; key hints for
Esc/M/H; heroes must not move before the game starts; readable "coming along"; room UI like the "Walk together"
reference; remove the Mumbai fight background noise; a new electric zap for Ana's shock chain; Ana's bar shows her
weapons from the start; ice shard aim visible on daytime snow; pause menu, controls/tips, final choice and credits
improved like the references; Manali ice with a real ice texture; sounds for the light gun, ice shards and thunder;
a list of effects with no sound, with options; different final answers choose again; the chosen hero really dies
and moves as a ghost; "make them your puppets" goal text for both-alive.

## Built
- Title, room, pause, tips, final choice and credits rebuilt in one storybook look (`scripts/storybook.gd`:
  serif text, gradient words via `shaders/text_gradient.gdshader`, cream cards, keycaps, drawn ornaments).
- Final choice: a mismatch shows "Different answers", choose again (combat `_resolve_choice`); 4 endings now.
  The hero who stays falls (Death01 body) and walks on as a glowing ghost (`shaders/ghost.gdshader`).
- Ice: `shaders/ice.gdshader` (voronoi cracks, frost, rim, glints, see-through) on Manali's puddles, the trap ice
  (a crystal cluster) and Ana's ice wall.
- Sounds: code-made zap, gun and ice (`tools/sfx/synth_b20.py`); thunder cut from Rain + Long Thunder; Mumbai crowd
  loop removed; the masked man's slam/charge/puppets/skin and boss loot now play sounds.
- Fixes: `_start_from_title` refreshes the weapon bar for the chosen hero; ending clears storm tiles.

## Checked
- Rules tests ALL PASS (endings {[1,1] good_ana, [0,2] puppet, [2,2] puppet, [3,3] kill}).
- Headless autoplay: levels 1-4, the trap, all three final picks, another ending, as Ana, campfire, title: 0 errors.
- Online two-instance test through the final choice: both reach the same ending, 0 errors.
- Stills: title, room, pause, tips, choice, credits, ghost, ice (lavapipe; serif is DejaVu here, Georgia on Windows).

## Not verified
- Real GPU look of the ice and ghost shaders, sound levels on real speakers, the Georgia font on Windows.
- The pause, controls/tips and final choice reference pictures did not arrive; styled to match the others.
