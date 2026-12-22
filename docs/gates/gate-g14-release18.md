# Gate G14: build 18 (Yash's build 17 notes)

PASS, 2026-12-22.

| Check | Result |
|---|---|
| Rules tests (`-s tests/test_combat.gd`) | ALL PASS; scripted Kylian wins in about 6-8 s (was 20 s) |
| Autoplay, all 4 levels, trap, loot, campfire, solo as Ana | no script errors |
| Kylian endings: kill and puppet (puppet could hang when both heroes fell: fixed) | reach "ending" |
| Online (local lobby), host plays Ana: fight, and the Kylian kill ending | both PCs agree |
| Exported pack runs (Cubbon with the new landmarks) | yes |
| Stills looked at: title, opening view, Cubbon play, campfire (bubbles, panel, orbit), Manali fire cone, Kylian aim | ok |

Root cause of "his bar switched to Ash's powers, then a crash": the mouse wheel called
`_update_slots()` during the villain ending; `set_slots` freed his tiles while
`update_villain` still used them (a freed-object call crashes a release build).

Not checked here: mouse feel, sound levels, the two-home internet test.
