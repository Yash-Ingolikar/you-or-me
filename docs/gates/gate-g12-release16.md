# Gate G12: build 16, the whole game (all four levels, sound effects, endings)

Result: PASS (in the sandbox), waiting on Yash's playtest.

- Rules tests (`-s tests/test_combat.gd`): ALL PASS, incl. every power of every level, puzzles, the cave trap,
  stone skin, the escape at 25%, and all four kinds of ending from the final choice.
- Headless autoplay runs: Cubbon 3, Mumbai 2, Manali 2 (cave trap pins and frees), Manali 3 (masked man),
  Hampi 1, Hampi 2 (wheel puzzle solved by the AI Ana); no script errors.
- Online two-process test through a local lobby: final choice synced (both "He stays" -> good_ash) and a
  mismatch (0 vs 1) -> villain mode -> villain_potion on both PCs.
- Exported pack loads 48 sound banks, the Hampi arena and the finale music. Exe 265 MB, zip 195 MB.
- Stills checked: Manali cave trap (ice block, snow), Hampi bazaar (loose stones added), colossus fight, the
  peak, an enemy line-up (`--lineup`: bears brown on a grey fur copy, white alpha, stone giant), the storm.

Not done in this build: hero outfits per place (park / lab jacket / mountain gear / bronze armour), Blender
story cutscenes (planned for the very end), the two-home NAT test (needs a second PC).
