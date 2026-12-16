# Gate 1: assets (PASS with findings), 2026-12-16

Checked by `assets-pipeline/scripts/gltf-inspect.mjs` (reads glTF/GLB JSON, no dependencies).

## Licences
All 12 packs ship a licence file stating CC0 1.0. See `LICENSES.md`.

## One skeleton for the heroes
Universal Base Characters (male + female body), the hair pieces, the Fantasy outfits and both
animation libraries use the same 65-bone skeleton (bone names compared one by one: identical).
Every library clip plays on Ash and Ana without retargeting.

| Model | Triangles |
|---|---|
| Superhero_Male_FullBody | 14,318 |
| Superhero_Female_FullBody | 15,060 |
| Hair_Long | 2,906 |
| Female_Ranger outfit | 22,712 |
| Male_Peasant outfit | 8,520 |

## Animation clips (free versions: 43 + 43 = 86, not ~250)
UAL1: A_TPose, Crouch_Fwd_Loop, Crouch_Idle_Loop, Dance_Loop, Death01, Driving_Loop, Fixing_Kneeling, Hit_Chest,
Hit_Head, Idle_Loop, Idle_Talking_Loop, Idle_Torch_Loop, Interact, Jog_Fwd_Loop, Jump_Land, Jump_Loop, Jump_Start,
PickUp_Table, Pistol_Aim_Down/Neutral/Up, Pistol_Idle_Loop, Pistol_Reload, Pistol_Shoot, Punch_Cross, Punch_Jab,
Push_Loop, Roll, Sitting_Enter/Exit/Idle_Loop/Talking_Loop, Spell_Simple_Enter/Exit/Idle_Loop/Shoot, Sprint_Loop,
Swim_Fwd_Loop, Swim_Idle_Loop, Sword_Attack, Sword_Idle, Walk_Formal_Loop, Walk_Loop.

UAL2: A_TPose, Chest_Open, ClimbUp_1m, Consume, Farm_Harvest, Farm_PlantSeed, Farm_Watering, Hit_Knockback,
Idle_FoldArms_Loop, Idle_Lantern_Loop, Idle_No_Loop, Idle_Rail_Call, Idle_Rail_Loop, Idle_Shield_Break,
Idle_Shield_Loop, Idle_TalkingPhone_Loop, LayToIdle, Melee_Hook, Melee_Hook_Rec, NinjaJump_Idle_Loop/Land/Start,
OverhandThrow, Shield_Dash, Shield_OneShot, Slide_Exit/Loop/Start, Sword_Block, Sword_Dash, Sword_Heavy_Combo,
Sword_Regular_A/A_Rec/B/B_Rec/C/Combo, TreeChopping_Loop, Walk_Carry_Loop, Yes, Zombie_Idle_Loop, Zombie_Scratch,
Zombie_Walk_Fwd_Loop.

### Clips to make by script in Blender (IK, baked)
Bow draw + release, two-handed gun hold + fire (rifle, rocket launcher), hand-in-hand walk (pair),
revive (kneel + potion, can start from Fixing_Kneeling), diamond-shell pose, rage roar, hold hands at campfire.

## Enemies and weapons that come ready-made
- Zombie Apocalypse Kit: Zombie_Basic (7.8k tris), Zombie_Chubby (6.2k), Zombie_Arm (5.7k), Zombie_Ribcage (4.8k),
  German Shepherd (4.9k) and Pug, each with its own skeleton and clips (Attack, Death, Eating, HitReact, Idle, Run, Walk).
- Animals: Wolf, Husky (about 2k tris each) with Attack, Death, Gallop, Idle, HitReact, Walk.
- Weapons: Pistol, SMG, Rifle, Shotgun, Knife, Axe, Spear, bats, Guitar. Rocket launcher is missing: model by script.

## Risks found
- Triangle budget: heroes are about 18-23k each and zombies 5-8k. 30 zombies on screen would pass 200k on their own,
  so enemies are simplified to about 2.5k triangles and on-screen counts are capped. Measured at Gate 5.
