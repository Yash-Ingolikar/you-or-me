# Gate G15: build 19 (Yash's build 18 notes)

Result: PASS (sandbox). Pending Yash's playtest.

| Check | Result |
|---|---|
| Rules tests (incl. rocket reach x2, rechoice) | ALL PASS |
| Headless autoplay: Cubbon, Mumbai 3, Manali trap, Hampi 3, loot, camp, Ana solo | no script errors |
| Choice pick 2 / 3 -> villain endings; --another -> back to choice -> ending | PASS |
| Online two-instance (local wrangler): host Ash, joiner Ana, choice -> good_ash ending | PASS, joiner synced |
| Pack check (exported pck, Mumbai) | runs |
| Stills: outfits, campfire cards, boss bubble, ending + credits, autos, film set, Manali camp, Hampi ground/chariot | looked at |

Changes: pause holds music + ambience; tips panel two columns, front, hides weapon pick; ribbons/toasts/camp card/parchment story card; boss conversation bubbles (REPLIES); credits roll + "Play another ending" (dev "rechoice"); rocket reach = aim length; Ana Mumbai tech jacket; Mumbai autos + film set (blender/lib/mumbai_props.py); Manali trek camp (blender/lib/manali_camp.py), TRAP_AT cave mouth; Hampi chariot + gopuram (blender/lib/hampi_landmarks.py), painted sand/dirt/slab ground with AO, blowing sand particles.

Not verified: real GPU look of the sand particles, gopuram framing in play, two-home NAT.
Test hooks added: --shot-credits=N, --shot-talk, --shot-at=x,z, --another.
