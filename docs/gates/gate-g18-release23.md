# Gate G18: build 23 (Yash's build 22b notes)

Zip: YouOrMe-build-23.zip (434 MB; exe 501 MB). Branch claude/foundation, commit 2e08cc8 (+ merge of PR 1).

| Check | Result |
|---|---|
| Rules tests | ALL PASS (Manali boss numbers changed) |
| Online, campfire -> Mumbai, both PCs | both "camp: out (level 1)", both play the train film, 0 errors |
| Online, 30 snapshots lost after the level change (--lose-snaps) | joiner stays in Mumbai (before the fix the stale "campfire" snapshot pulled it back) |
| Online, level message lost (--lose-level-event) | joiner follows the host; host goes on after 15 s without the joiner's film |
| Mumbai load after the campfire (headless) | 1937 ms -> 540 ms (map read in the background at the fire) |
| Exported pack, campfire -> Mumbai | 523 ms, film plays; tests/ left out of the pack |
| Music | Cubbon stage 1 silent; stage 2 "cubbon" |
| Autoplay: levels 1, 2, Manali stage 3, trap, puppets ending, Ana + another ending | 0 errors |
| Ghost stills (Ash, Ana) | legless, veil with wavy hem, floating |
| Credits end card with support.txt + support_qr.png beside the exe | shows; the on-screen QR decodes to the UPI ID |
| Dev password | right word unlocks, wrong and empty refused; host checks the partner's word before obeying dev buttons |
| git grep for the private lobby host / UPI ID / password | none in the repo |

Not checked here: a real GPU, two homes over the internet, Yash's own feel of the easier Manali bosses.
