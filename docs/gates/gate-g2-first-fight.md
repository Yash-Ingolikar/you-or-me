# Gate G2: first playable online fight (17 Dec 2026)

Cubbon Park stage 1: 4 waves of zombie joggers and thieves; Ash (stick, stones) and Ana (cards,
heal, revive); potions; Ana down restarts the stage. The host runs the rules (scripts/combat.gd)
and sends snapshots at 15 Hz plus reliable events; each PC moves its own hero.

| Check | Result |
|---|---|
| Stage rules unit tests (tests/test_combat.gd, 13 checks) | PASS |
| Solo run (computer plays Ana) reaches wave 2+ | PASS |
| Two copies through a local lobby: same waves, same defeated count, same enemies on screen | PASS |
| Yash plays build 4 with two windows on one PC | PENDING |

Known gaps for later gates: attack clips play full-body (feet slide while attacking), no
dogs / gardener brute / powers / campfire yet, enemy models still full detail.
