# Gate G3: the whole Cubbon Park level (build 7)

Asked by Yash after build 6: a right-click ability for Ash, left and right click never at once,
weaker or fewer potions, a modern bottom HUD with the help text hidden under tips, then the
next set of work.

| Check | Result |
|---|---|
| Rules tests (`-s tests/test_combat.gd`): guard 30% damage, no attack while guarding or healing, only Ash guards, brute slam and charge, full-level bot run (3 stages, 96/96 kills, 0 fails) | PASS |
| Solo autoplay, stages 2-3 at 4x: dogs, brute, stage hand-over, level clear, no script errors | PASS |
| Stills: brute + boss bar, new slot bar, tips panel, guard ring | PASS (looked at) |
| Two copies online via local lobby: Ana gets snapshots, events, Ash's state, no errors | PASS |
| Windows export | PASS |

Changes: Ash guard (RMB, 30% damage, pulls enemies within 7 m); potion +25, one carrier per
wave (3 per stage); stage 2 stray dog packs; stage 3 gardener brute (900 hp, full-circle slam,
charge lane, enraged under 40%); stage banners, curse darkens across the level; HUD slot tiles
with keycaps, H toggles tips, boss bar. Test hooks: `--stage=N`, `--speed=N`, `--shot-boss`,
`--shot-tips`, `--shot-guard`.

Not verified here: feel on Yash's PC, two homes over the internet (still needs a second PC).
