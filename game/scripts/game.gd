extends Node3D
## Gate G2: the first playable online fight, Cubbon Park stage 1.
## The host's game runs the fight rules (Combat) and sends what happens; the partner's game draws it.
## Each player moves their own hero on their own PC and sends its position (host = Ash, partner = Ana).
## Keys: WASD move, mouse aim, left click attack, 1/2 or wheel weapons, Q potion,
## Right click (hold): Ash guards, Ana heals Ash. Ana: hold E beside Ash to revive (once per game). Campfire: hold Space
## together. H tips, F1 quality, Esc quit.
## Build 5: aim guides on the ground, enemy wind-ups you can dodge, hit flashes and numbers, new HUD.
## Build 7: the whole Cubbon Park level: 3 stages, stray dog packs, the gardener brute mini-boss.
## Build 8: powers on R and F from a meter, Ash's guard cocoon (3 s, then it breaks), healing effects.
## Build 9: Ash's 3-hit stick combo with a lunge and swing trails; bond powers on B (rage, diamond shell).

const HERO_PATHS := ["res://assets/characters/ash.glb", "res://assets/characters/ana.glb"]
## build 17: an outfit per place (plan doc): park casual, lab jackets, puffers and beanies, bronze armour
const OUTFITS := [HERO_PATHS, ["res://assets/characters/ash_mumbai.glb", "res://assets/characters/ana_mumbai.glb"],
	["res://assets/characters/ash_manali.glb", "res://assets/characters/ana_manali.glb"],
	["res://assets/characters/ash_hampi.glb", "res://assets/characters/ana_hampi.glb"]]
const ENEMY_PATHS := ["res://assets/characters/zombie_jogger.glb", "res://assets/characters/thief.glb",
	"res://assets/characters/dog.gltf", "res://assets/characters/brute.gltf", "res://assets/characters/zombie_commuter.glb",
	"res://assets/characters/drone.gltf", "res://assets/characters/ninja.glb", "res://assets/characters/riot_brute.glb",
	"res://assets/characters/it_manager.glb",
	"res://assets/characters/trekker.glb", "res://assets/characters/wolf.gltf", "res://assets/characters/yeti.gltf",
	"res://assets/characters/wraith.glb", "res://assets/characters/yeti.gltf", "res://assets/characters/villain.glb",
	"res://assets/characters/monk.glb", "res://assets/characters/guardian.glb", "res://assets/characters/monkroose.gltf",
	"res://assets/characters/ninja.glb", "res://assets/characters/guardian.glb", "res://assets/characters/villain.glb"]
## Mumbai's neon lights: position, colour, energy, range
const MUMBAI_LIGHTS := [
	[Vector3(-27.5, 4.0, -15.0), Color(1.0, 0.55, 0.2), 2.2, 13.0],   # chai and market, west
	[Vector3(-28.0, 4.0, 2.0), Color(0.2, 0.9, 1.0), 1.8, 11.0],      # mobile repair
	[Vector3(27.5, 4.0, -14.0), Color(0.35, 1.0, 0.45), 2.0, 13.0],   # vada pav, east
	[Vector3(28.0, 4.0, 4.0), Color(0.65, 0.3, 1.0), 2.0, 11.0],      # cyber cafe
	[Vector3(0.0, 5.0, -29.0), Color(1.0, 0.3, 0.7), 2.4, 15.0],      # station neon
	[Vector3(18.0, 6.0, -48.0), Color(0.5, 0.85, 1.0), 3.0, 16.0],    # IT tower lobby
	[Vector3(0.0, 9.0, -6.0), Color(0.55, 0.6, 1.0), 1.2, 18.0],      # city glow over the forecourt
	[Vector3(-21.0, 3.2, -19.5), Color(1.0, 0.86, 0.66), 2.4, 10.0],  # build 19: the film shoot's lamps on the set
]
## Manali: the dhaba's warm lamps and the cave's cold glow. Hampi: torchlight at the fort gate and the pavilions.
const LEVEL_LIGHTS := [[], MUMBAI_LIGHTS,
	[[Vector3(21.0, 3.0, -24.0), Color(1.0, 0.62, 0.3), 2.0, 12.0], [Vector3(0.0, 3.0, -36.0), Color(0.4, 0.7, 1.0), 1.8, 12.0],
	[Vector3(-18.0, 3.0, 12.0), Color(1.0, 0.65, 0.35), 1.3, 10.0],
	[Vector3(-15.5, 1.6, 2.5), Color(1.0, 0.5, 0.18), 2.8, 11.0]],  # build 19: the trek camp's bonfire
	[[Vector3(0.0, 4.0, -36.0), Color(1.0, 0.55, 0.25), 2.4, 15.0], [Vector3(17.0, 3.0, -26.0), Color(1.0, 0.6, 0.3), 1.6, 10.0],
	[Vector3(-17.0, 3.0, -26.0), Color(1.0, 0.6, 0.3), 1.6, 10.0]]]
const ARENAS := ["res://assets/places/cubbon.glb", "res://assets/places/mumbai.glb", "res://assets/places/manali.glb",
	"res://assets/places/hampi.glb"]
const ENEMY_Y := [0.0, 0.0, 0.0, 0.0, 0.0, 1.1, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.35, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]  # drones and the wraith hover
## per kind, clips for the anim codes: run, attack wind-up, hit, idle, charge (brute)
const ENEMY_CLIPS := [["Jog_Fwd", "Zombie_Scratch", "Hit_Chest", "Zombie_Idle", "Jog_Fwd"],
	["Sprint", "Punch_Jab", "Hit_Chest", "Idle", "Sprint"],
	["Run", "Attack", "HitReact_Left", "Idle", "Run"],
	["Walk", "Idle_Attack", "HitReact", "Idle", "Run"],
	["Zombie_Walk_Fwd", "Zombie_Scratch", "Hit_Chest", "Zombie_Idle", "Zombie_Walk_Fwd"],
	["Run", "Shoot", "Idle", "Idle", "Run"],
	["Sprint", "Punch_Cross", "Hit_Chest", "Idle", "Sprint"],
	["Zombie_Walk_Fwd", "Zombie_Scratch", "Hit_Chest", "Zombie_Idle", "Zombie_Walk_Fwd"],
	["Walk", "OverhandThrow", "Hit_Chest", "Idle", "Walk"],
	["Zombie_Walk_Fwd", "Zombie_Scratch", "Hit_Chest", "Zombie_Idle", "Jog_Fwd"],    # trekker
	["Gallop", "Attack", "Idle_HitReact1", "Idle", "Gallop"],                        # wolf
	["Run", "Punch", "HitReact", "Idle", "Run"],                                     # bear
	["Walk", "Spell_Simple_Shoot", "Hit_Chest", "Idle", "Walk"],                     # ice wraith
	["Run", "Punch", "HitReact", "Idle", "Run"],                                     # alpha bear
	["Walk", "OverhandThrow", "Hit_Chest", "Idle", "Sprint"],                        # the masked man, tech suit
	["Sprint", "Sword_Attack", "Hit_Chest", "Idle", "Sprint"],                       # Hollow Bell monk
	["Zombie_Walk_Fwd", "Zombie_Scratch", "Hit_Chest", "Zombie_Idle", "Jog_Fwd"],    # stone guardian
	["Run", "Punch", "HitReact", "Idle", "Run"],                                     # cursed monkey
	["Sprint", "Punch_Cross", "Hit_Chest", "Idle", "Sprint"],                        # elite ninja
	["Zombie_Walk_Fwd", "Zombie_Scratch", "Hit_Chest", "Zombie_Idle", "Jog_Fwd"],    # stone colossus
	["Walk", "OverhandThrow", "Hit_Chest", "Idle", "Sprint"]]                        # the masked man, turned to stone
const ENEMY_DEATH := ["Death01", "Death01", "Death", "Death", "Death01", "Dead", "Death01", "Death01", "Death01",
	"Death01", "Death", "Death", "Death01", "Death", "Death01", "Death01", "Death01", "Death", "Death01", "Death01", "Death01"]
## per kind: model scale, tint, health bar height (before scale), how many to keep ready
const ENEMY_LOOK := [[1.0, Color(1, 1, 1), 2.1, 12], [1.0, Color(1, 1, 1), 2.1, 10],
	[1.0, Color(0.66, 0.74, 0.58), 1.35, 14], [1.6, Color(0.78, 0.92, 0.66), 2.0, 1],
	[1.0, Color(1, 1, 1), 2.1, 16], [1.0, Color(1, 1, 1), 1.4, 6],
	[1.0, Color(1, 1, 1), 2.1, 8], [1.25, Color(1, 1, 1), 2.2, 4], [1.5, Color(1, 1, 1), 2.1, 1],
	[1.0, Color(0.85, 0.93, 1.05), 2.1, 10], [0.32, Color(0.62, 0.64, 0.7), 3.0, 10], [0.68, Color(0.55, 0.36, 0.22), 3.1, 5],
	[1.0, Color(1, 1, 1), 2.2, 4], [0.9, Color(0.97, 0.98, 1.0), 3.1, 1], [1.1, Color(1, 1, 1), 2.1, 1],
	[1.0, Color(1, 1, 1), 2.1, 10], [1.3, Color(1, 1, 1), 2.2, 6], [0.38, Color(0.8, 0.72, 0.85), 3.3, 10],
	[1.05, Color(1.0, 0.55, 0.5), 2.1, 6], [2.3, Color(0.85, 0.8, 0.72), 2.1, 1], [2.2, Color(1, 1, 1), 2.1, 1]]
const LOOPED := ["Run", "Walk", "Idle", "Gallop"]
const STICK_CLIPS := ["Sword_Attack", "Punch_Cross", "OverhandThrow"]  # swing, backhand, overhead smash
const ATTACK_CLIPS := ["Sword_Attack", "OverhandThrow", "Spell_Simple_Shoot", "Punch_Cross", "Pistol_Shoot"]
const POWER_CLIPS := {"slam": "Sword_Attack", "volley": "OverhandThrow", "vines": "Spell_Simple_Shoot", "bloom": "Spell_Simple_Shoot",
	"dash": "Punch_Cross", "sweep": "Pistol_Shoot", "decoy": "Spell_Simple_Shoot", "emp": "Spell_Simple_Shoot",
	"firewave": "Sword_Attack", "avalanche": "OverhandThrow", "icewall": "Spell_Simple_Shoot", "star": "Spell_Simple_Shoot",
	"barrage": "Pistol_Shoot", "boulder": "OverhandThrow", "slowtime": "Spell_Simple_Shoot", "spirit": "Spell_Simple_Shoot"}  # the zombie kit clips come in without looping
## Each place adds one weapon per hero (the old ones are kept): the park's sticks, stones and cards; the lab's laser and
## shock (Mumbai); the curse's fire and ice (Manali); the stolen rocket launcher and light gun (Hampi). 3 slots (build 18): from
## Manali on Ash has 4 (Hampi 5) and leaves the oldest by the fire unless he picks others.
const ALL_WEAPONS := [["stick", "stones", "laser", "fire", "rocket"], ["cards", "shock", "ice", "gun"]]
const SLOTS := 3   # build 18: three weapon slots (Yash)
const WEAPON_NAMES := {"stick": "Stick", "stones": "Stones", "cards": "Playing cards", "laser": "Laser pistol", "shock": "Shock chain",
	"fire": "Curse fire", "ice": "Ice shards", "rocket": "Rocket launcher", "gun": "Light gun"}
const WEAPON_CLIPS := {"stick": "Sword_Attack", "stones": "OverhandThrow", "cards": "Spell_Simple_Shoot",
	"laser": "Pistol_Shoot", "shock": "Spell_Simple_Shoot", "fire": "Spell_Simple_Shoot", "ice": "Spell_Simple_Shoot",
	"rocket": "Pistol_Shoot", "gun": "Pistol_Shoot"}
## The computer's weapon when an enemy is out of stick reach (the first one it has, in this order).
const AI_RANGED := [["fire", "rocket", "laser", "stones"], ["gun", "ice", "shock", "cards"]]
const CLIP_SPEED := {"Sword_Attack": 2.2, "OverhandThrow": 2.4, "Spell_Simple_Shoot": 1.6, "Hit_Chest": 1.6,
	"Zombie_Scratch": 1.2, "Punch_Jab": 1.0, "Interact": 1.0, "Attack": 2.2, "Idle_Attack": 1.25, "HitReact": 1.4,
	"HitReact_Left": 1.4, "Death": 0.8}
const HERO_SPEED := 4.5
const LEASH := 15.0
const CAM_MAX_ZOOM := 1.8      # build 18: the camera may pull back this far to keep you both in view
const CAM_LEAD_RUN := 2.4      # metres the view leans ahead of where you run
const CAM_LEAD_HIT := 1.8      # ... and toward where you hit
const INTRO_SHOT := 6.0        # build 18: seconds of the wide opening view at a level's start
const SIM_DT := 1.0 / 30.0
const CAM_DIST := 14.16        # the shared high camera: 48 degrees down by default
const NAMES := ["Ash", "Ana"]
const CAMP_AT := Vector3(700, 0, 0)            # far from the park: the camera's far plane hides one from the other
const CAMP_SEATS := [Vector3(-0.3, 0, 2.3), Vector3(0.3, 0, 2.3)]
const CAMP_ORBIT_SPEED := 0.09  # build 18: radians a second the campfire camera circles while you pack
## The Cubbon constellation: a leaf on its stem (9 stars = 9 lanterns), and its lines.
const LEAF := [Vector2(0, 0), Vector2(0, 1.5), Vector2(-1.8, 3.0), Vector2(-2.0, 5.0), Vector2(-1.1, 6.8),
	Vector2(0, 8.0), Vector2(1.1, 6.8), Vector2(2.0, 5.0), Vector2(1.8, 3.0)]
const LEAF_LINES := [0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 1, 1, 5]
## Mumbai's constellation: the Sea Link, a cable-stayed bridge (deck, two pylons and their cables).
const SEA_LINK := [Vector2(-4.5, 0), Vector2(-2.8, 0), Vector2(-1, 0), Vector2(1, 0), Vector2(2.8, 0), Vector2(4.5, 0),
	Vector2(-1, 6), Vector2(1, 6), Vector2(0, 7.4)]
const SEA_LINK_LINES := [0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 2, 6, 3, 7, 6, 8, 8, 7, 6, 0, 6, 1, 7, 4, 7, 5]
## Manali's constellation: the mountain, two peaks and the star over the higher one.
const MOUNTAIN := [Vector2(-4.5, 0), Vector2(-2.6, 3.2), Vector2(-1.3, 1.8), Vector2(0.4, 6.2), Vector2(1.6, 4.0),
	Vector2(2.8, 3.0), Vector2(4.5, 0), Vector2(0, 0), Vector2(0.4, 8.2)]
const MOUNTAIN_LINES := [0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 0, 3, 8]
const CONSTELLATIONS := [{"name": "THE CUBBON LEAF", "pts": LEAF, "lines": LEAF_LINES},
	{"name": "THE SEA LINK", "pts": SEA_LINK, "lines": SEA_LINK_LINES},
	{"name": "THE MOUNTAIN", "pts": MOUNTAIN, "lines": MOUNTAIN_LINES}]
const CAMP_LOOK := {
	"sun_color": Color("8fa6ff"), "sun": 0.3, "sun_elev": 35.0, "sun_azim": 160.0,
	"sky_top": Color("05071a"), "sky_horizon": Color("1d2244"), "ground": Color("0a0c12"),
	"fog": Color("12172c"), "fog_near": 14.0, "fog_far": 60.0, "fog_amount": 0.8,
	"ambient": 0.35, "exposure": 1.15, "saturation": 0.95, "glow": 0.9, "lamps": 0.0,
}
const COLORS := [Color(0.35, 0.62, 0.95), Color(0.93, 0.36, 0.42)]
## In-game story cards: how each level starts (and how you got there), the campfire talk after it, and the endings.
const STORY_INTRO := [
	["Cubbon Park, Bengaluru", "A slow Sunday morning walk, hand in hand. Then the joggers stop running... and turn around."],
	["By train to Mumbai", "The thief's phone pointed to a tech lab in the suburbs. At Andheri station, rush hour has already turned."],
	["By bus up to Manali", "The lab's notes talked about the mountains. A blizzard is coming down the valley, and so is he."],
	["Through the portal to Hampi", "He ran to the ruins where the curse began. At dusk, the stones of Hampi are waking up."]]
const CAMP_TALK := [
	["Ana: Joggers. Gardeners. Dogs. What is happening to this city?", "Ash: Someone is doing this. The thief kept saying 'the lab'... in Mumbai.",
		"Ana: Then we take the morning train. Together."],
	["Ash: His old boss was a monster even before the curse.", "Ana: The lab notes talk about a mountain. Manali.",
		"Ash: Pack the warm jackets. I'll carry the chai."],
	["Ana: He ran through a portal... to Hampi.", "Ash: Where the curse began.", "Ana: Whatever happens there... it's you and me."]]
## Build 19: the bosses' lines become a conversation: Ash or Ana answers some of them back.
const REPLIES := {
	"What is the status, team?": "Ash: Status: we're kicking your zombies.",
	"Leave not approved.": "Ana: We're not asking for leave. We're leaving.",
	"No promotion this year.": "Ash: We don't work for you!",
	"No salary hike.": "Ana: Nobody's paying us for this anyway.",
	"Let's take this offline.": "Ash: Happily. Let's unplug you.",
	"Per my last email...": "Ana: We never read your emails.",
	"Can we close this by EOD?": "Ash: We'll close YOU by EOD.",
	"Why are you not on the call?": "Ana: We're on a date, actually.",
	"Meeting invite sent. Attendance is mandatory!": "Ash: Declined.",
	"Mandatory weekend work for everyone!": "Ana: Not this weekend, sir.",
	"The deadline is TODAY!": "Ash: Then you'd better run!",
	"Time for your performance review!": "Ana: Ash, watch the floor!",
	"You can't save them all.": "Ana: We'll save each other, then.",
	"The system made me. I'm only returning the favour.": "Ash: Hurting people isn't a favour.",
	"Run, little heroes.": "Ash: We're done running.",
	"She would have lived, if they had listened.": "Ana: Who? Who are you talking about?",
	"Every puppet was someone who trusted them.": "Ana: Then we'll set them free.",
	"Blizzard, rise!": "Ash: Stay close to me, Ana!",
	"Enough games!": "Ana: He's angry. That means it's working.",
	"This isn't over. Hampi is where it began... and where it ends.": "Ash: Then we'll see you in Hampi.",
	"The curse was always waiting here.": "Ana: So were we.",
	"Look at me. This is what they made.": "Ana: You still chose what to do with it.",
	"I only wanted her back.": "Ana: ...we know. We're sorry.",
	"One of you will stay. That is the price.": "Ash: Nobody is paying your price.",
	"Rise, my order!": "Ana: More bells. Ash, the monks!",
	"I am the stone now!": "Ash: Stone cracks.",
	"Kneel!": "Ash: Never.",
}
const TALK_NAMES := {Combat.MANAGER: "The IT manager", Combat.SUIT: "The masked man", Combat.GIANT: "The masked man"}
const CLEAR_LINES := ["Cubbon Park is safe... for now", "Mumbai can breathe again... for now", "The peak is quiet. He is gone, south, to Hampi",
	"Hampi is quiet"]
const BOSS_HINTS := {3: "The gardener brute! Watch for his slam and his charge",
	8: "The IT manager! Step out of the red circles where his laptops land",
	13: "The white alpha bear! Dodge his slam and his charge; he howls in the wolves",
	14: "The masked man, in his tech suit! Ice falls where the red circles are",
	19: "The stone colossus! Stone skin: the stick, stones, rockets and the laser crack it",
	20: "The masked man, turned to stone. End this."}
const SUMMON_LINES := {3: "The gardener whistles... his dogs come running!", 13: "The alpha howls... the wolves answer!",
	14: "He calls the ice wraiths down from the peak!", 19: "The colossus stamps: the guardians wake up!",
	20: "The Hollow Bell rings... his monks pour in!"}
const GOAL_TEXT := {"potion": "Reach the potion in the middle of the fort and hold it", "puppet": "Defeat both heroes and make them your puppets",
	"kill": "Bring both heroes down"}
const ENDINGS := {
	"good_ash": ["She stayed", "Ash gave his life so Ana could end it. The masked man broke apart into the stones of Hampi, and the curse went with him.\nAna walks home alone, under a sky with one new star."],
	"good_ana": ["He stayed", "Ana gave her life so Ash could end it. The masked man broke apart into the stones of Hampi, and the curse went with him.\nAsh walks home alone, under a sky with one new star."],
	"villain_potion": ["Kylian wins", "You picked different answers, and he took the potion of invincibility.\nHis name was Kylian. He lost his wife to his own formula, and now nothing can stop him."],
	"villain_puppet": ["Kylian's puppets", "You wanted you both to live. Kylian saw to it: as his puppets.\nThe curse spreads out from Hampi, and Ash and Ana walk at his side."],
	"villain_kill": ["Nobody stays", "You chose to go together. Kylian granted it.\nIn the rain at Hampi fort he stands alone, holding his wife's locket."],
	"villain_lost": ["Kylian falls", "Even as Kylian you could not break them. Ash and Ana held the fort, together.\nThe curse fades with the storm."]}
const ENDING_FOOT := "\n\nThe other answers lead to other endings.   Enter: play the final stage again\n\nThanks for playing You or Me?\nMusic (CC-BY): Battle in the Winter by jobromedia, Power of Karma by Jotabot, Sons of the Storm by Patrick Maney,\nSoliloquy and Heroic Demise by Matthew Pablo. All other music and every sound: CC0 creators on OpenGameArt (see CREDITS.md)."

var env: Environment
var sun: DirectionalLight3D
var cam: Camera3D
var lamp_mats: Array = []
var heroes: Array = []        # Node3D per hero
var hero_aps: Array = []
var anims: Array = []         # HeroAnim per hero (legs + upper body layers)
var face_t := [0.0, 0.0]      # keep facing the aim this long after an attack
var spawns: Array = []
var stick: Node3D
var combat := Combat.new()
var sim_acc := 0.0
var snap: Array = []          # latest stage snapshot (from our own Combat, or from the host)
var enemy_views := {}         # id -> {node, ap, kind, pos, rot, anim}
var pools: Array = []         # per enemy kind: hidden models ready to use (filled per level, see _prefill)
var arena: Node3D
var arena_level := 0
var bolt_views: Array = []   # glowing drone bolts, pooled
var laser_mat: StandardMaterial3D
var aim_targets: Array = []  # rings under the enemies the laser or the shock will hit
var lob_views: Array = []    # the IT manager's laptops in the air: {node, marker, from, to, t, dur}
var cell_views: Array = []   # his spreadsheet storm: {node, mat, pos, half, t, dur}
var bubble: Label3D          # the IT manager's speech bubble
var bubble_t := 0.0
var bubble_id := -1
var fight_talk: Array = []    # build 19: [{who 0 Ash / 1 Ana / 2 the boss, id, text}], one bubble at a time
var fight_talk_t := 0.0
var talk_showing := false
var another_t := 0.0           # test hook --another
var another_sent := false
var told_block := false
var dying: Array = []
var shot_views := {}          # id -> {node, dir, left, speed}
var pickup_views := {}
var meshes := {}
var weapon_i := 0
var music: Music
var title_on := false         # the title screen: nothing moves until Play solo, or a partner joins
var saved := {}               # Save.read(): the furthest level reached, music on/off
var view_as := -1  # --shot-ana: the host looks through Ana's eyes, for a picture
var shot_aim := Vector2.ZERO  # --shot-aim: hold the aim still, for a picture
var cool := 0.0
var sfx: Sfx
var gore := true               # G: blood for turned humans, or curse dust for everyone
var benched: Array = []        # build 17: weapons you left at a campfire (3 slots since build 18; from Hampi Ash owns 5)
var pick_sig := ""             # the campfire weapon pick on screen (rebuilt only when it changes)
var paused := false            # Esc: the game stops (both PCs when you play together)
static var to_title := false   # Main menu: the scene reloads and shows the title again
var loot_views: Array = []     # the boss's glowing weapon drops
var choice_cam := 0.0          # the final choice: how far the camera has moved in
var beat_t := 0.0
var choice_light: OmniLight3D
var lineup_cam := Vector3.ZERO  # --outfits: the camera stays on the line-up
var worn := -1                 # which place's outfits the heroes have on
var camp_talk: Array = []      # build 18: campfire lines still to say (speech bubbles)
var camp_talk_t := 0.0
var camp_orbit := 0.0
var camp_sky := 0.0
var host_hero := Combat.ASH   # build 18: the hero the host plays (its partner plays the other)
var vaim_at := Vector2.ZERO
var vmove_dir := Vector2.ZERO  # build 18: where the walker last pushed him (his charge lane points there)
var vrole := ""                # a villain ending: which of his moves this PC has (attack / move / both)
var weather: GPUParticles3D    # Manali snow, Hampi's storm rain
var weather_kind := ""
var lightning: DirectionalLight3D
var flash_t := 0.0
var bolt_t := 5.0
var flames := [null, null]     # the curse fire: a cone of flame from each hero's hands
var flame_t := [0.0, 0.0]
var ice_block: MeshInstance3D  # the injured chapter: the pinned hero under the ice
var shields: Array = []        # spirit shield bubbles, per hero
var puzzle_ring: MeshInstance3D
var puzzle_tag: Label3D
var walls: Array = []          # Ana's ice walls: {node, pos}
var ending_shown := ""
var spirit_set := -1
var vfire_cd := 0.0
var auto_pick := 0             # --pick=N: what an autoplay player answers at the final choice
var auto_pick_t := 0.0
var told := {}                 # one-time hints already shown
var pools_ready := false
var heal_on := false
var guard_on := false
var advancing := false
var force_guard := false      # test hooks for stills
var force_heal := false
var freeze_trails := false
var power_cd := 0.0
var punch := 0.0             # a quick camera push-in when a power fires
var fx_mat: ShaderMaterial   # fx_ring.gdshader: heal range, bloom, vines, shock rings
var zones: Array = []        # power effects on the ground: {node, t, dur, parts}
var cocoon: MeshInstance3D
var heal_plus: CPUParticles3D
var tether: MeshInstance3D
var tether_mat: StandardMaterial3D
var plus_mat: StandardMaterial3D
var heal_acc := 0.0
var lunge_v := Vector2.ZERO  # Ash steps into each swing
var lunge_t := 0.0
var trails: Array = []       # stick swing arcs: {i, dir, step, t}
var trail: MeshInstance3D
var shell_mesh: MeshInstance3D
var rage_parts: CPUParticles3D
var rage_ring: MeshInstance3D
var bond_hint := false       # between stages: keep the heroes where they are
var revive_on := false
var camp: Node3D             # the campfire set, built the first time a level is cleared
var camp_on := false
var camp_stray := 0.0  # build 23: seconds this PC has sat at the fire while the host is elsewhere
var snap_wait := -1
var dev_unlocked := false   # build 23: this PC typed the dev password
var dev_partner_ok := false  # build 23 (host): the partner proved the password, so their dev commands count
var preloading := {}
var lose_snaps := 0  # test hook
var cut_wait_t := 0.0  # build 23: how long this PC has waited for the partner to finish a film  # build 23: map files being read in the background  # build 23: after a level change, the level a snapshot must show before it is used
var camp_t := 0.0
var camp_light: OmniLight3D
var camp_glow: Array = []
var camp_motes: CPUParticles3D
var camp_lanterns: Array = []  # {node, t, from, to, phase}
var camp_lines: MeshInstance3D
var camp_lines_mat: StandardMaterial3D
var lines_t := -1.0
var camp_shape: Dictionary = CONSTELLATIONS[0]
var camp_hearts: CPUParticles3D
var camp_star: MeshInstance3D
var star_t := 6.0
var camp_star_mat: StandardMaterial3D
var cam_yaw := 0.0            # the player can turn the camera (middle mouse drag, Z / X)
var cam_pitch := deg_to_rad(48.0)
var cam_drag := false
var cam_focus := Vector3.ZERO   # build 18: the smoothed point the camera looks at
var cam_lead := Vector2.ZERO
var cam_last := Vector3.ZERO
var cam_d := CAM_DIST
var intro_t := 0.0
var petals: CPUParticles3D = null
var sand: Array = []          # build 19: the blowing sand in Hampi (streaks, dust clouds)
var hold_on := false
var curse := -1.0
var auto_replay_t := 0.0
var quality := "low"
var looks: Looks
var net: Net
var partner_target := {}
var send_timer := 0.0
var snap_timer := 0.0
var stats := {"snaps": 0, "states": 0, "events": 0}
var autoplay := false
var auto_quit := -1.0
var shake := 0.0
var hud: Hud
var marker_mat: ShaderMaterial
var bar_quad: QuadMesh
var bar_mat: ShaderMaterial
var unit_plane: PlaneMesh
var aim := {}                # local aim guides: cone, ring, line (ImmediateMesh), heal, revive
var line_mat: StandardMaterial3D
var flash_mats: Array = []   # per hero: overlay material for the red hit flash
var aim_vec := Vector2.ZERO


func _ready() -> void:
	if "--bench" in Cmdline.args() or "--spike" in Cmdline.args():
		get_tree().change_scene_to_file.call_deferred("res://scenes/spike.tscn")
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	for k in ENEMY_PATHS.size():
		pools.append([])
	_build_world()
	var markers := _load_arena(0)
	_spawn_heroes()
	_make_meshes()
	_build_aim()  # before the enemy pool: each enemy carries a wind-up marker
	bubble = Label3D.new()
	bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	bubble.font_size = 56
	bubble.pixel_size = 0.0075
	bubble.outline_size = 16
	bubble.outline_modulate = Color(0.1, 0.05, 0.16)
	bubble.no_depth_test = true
	bubble.visible = false
	add_child(bubble)
	pools_ready = true
	_prefill(0)
	_build_story_props()
	combat.setup(markers.gates, spawns, markers.colliders, markers.play, 7)
	combat.puzzle_at = markers.get("puzzle", combat.puzzle_at)
	hud = Hud.new()
	add_child(hud)
	get_tree().node_added.connect(_wire_clicks)  # build 21: every button clicks (Kenney Interface Sounds)
	hud.setup(NAMES, COLORS, HERO_PATHS)
	net = Net.new()
	net.name = "Net"
	add_child(net)
	hud.host_pressed.connect(func(): host_hero = hud.hero_pick; _update_slots(); net.host(); hud.lock_room(true))
	hud.join_pressed.connect(func(c): net.join(c))
	hud.dev_pressed.connect(func(c): _send_act("dev_" + c))
	hud.dev_password.connect(_try_dev_password)
	hud.choose_pressed.connect(_choose)
	hud.resume_pressed.connect(func(): _pause(false))
	hud.menu_pressed.connect(_main_menu)
	hud.another_ending.connect(func(): _send_act("replay"))  # build 19: from the credits back to the final choice
	hud.cut_finished.connect(_cut_skip)  # build 20: the video ended on this PC
	hud.ending_menu.connect(_main_menu)
	hud.quit_pressed.connect(func(): get_tree().quit())
	hud.room_pressed.connect(func(): hud.show_room(true); hud.show_pause(false, ""))
	hud.room_closed.connect(func(): hud.show_room(false); if paused: hud.show_pause(true, _pause_note()))
	hud.loadout_toggled.connect(_toggle_weapon)
	net.status_changed.connect(_on_status)
	_update_slots()
	net.partner_connected.connect(_on_partner)
	music = Music.new()
	music.name = "Music"
	add_child(music)
	sfx = Sfx.new()
	sfx.name = "Sfx"
	add_child(sfx)
	saved = Save.read()
	music.set_muted(saved.mute)
	title_on = to_title or Cmdline.args().is_empty() or "--title" in Cmdline.args()
	to_title = false
	if title_on:
		hud.build_title(saved.furthest, Combat.LEVELS.map(func(lv): return lv.name))
		hud.start_pressed.connect(_start_from_title)
	net.partner_left.connect(func(): _say("Your partner left", 3.0); hud.lock_room(false); dev_partner_ok = false)  # build 23: the next partner unlocks dev mode again
	set_quality(_start_quality())
	if "--as-ana" in Cmdline.args():  # test hook (build 18): host or play solo as Ana
		hud.hero_pick = 1
		host_hero = Combat.ANA
	for arg in Cmdline.args():
		if arg == "--auto-host":
			host_hero = hud.hero_pick
			net.host()
		elif arg.begins_with("--auto-join-file="):
			_auto_join(arg.trim_prefix("--auto-join-file="))
		elif arg.begins_with("--quit-after="):
			auto_quit = float(arg.trim_prefix("--quit-after="))
		elif arg == "--autoplay":
			autoplay = true
		elif arg.begins_with("--stage="):  # test hook: start at stage N (1-3)
			combat.stage = clampi(int(arg.trim_prefix("--stage=")) - 1, 0, combat.stages.size() - 1)
			combat.start_stage(true)
		elif arg == "--mumbai":  # test hook: start in Mumbai
			_go_level(1)
		elif arg.begins_with("--level="):  # test hook: start in level N (1-4); put it before --stage
			_go_level(clampi(int(arg.trim_prefix("--level=")) - 1, 0, Combat.LEVELS.size() - 1))
		elif arg.begins_with("--dev="):  # test hook: a dev panel command (choice, puzzle, boss...)
			_apply_act(me(), "dev_" + arg.trim_prefix("--dev="), Vector2.ZERO)
		elif arg == "--outfits":  # test hook: both heroes in all four outfits, side by side, for a picture
			_outfit_lineup.call_deferred()
		elif arg == "--lineup":  # test hook: every Manali and Hampi enemy in two rows, frozen, for a picture
			_lineup.call_deferred()
		elif arg.begins_with("--pick="):  # test hook: autoplay's answer at the final choice (0-3)
			auto_pick = clampi(int(arg.trim_prefix("--pick=")), 0, 3)
		elif arg == "--camp":  # test hook: go straight to the campfire
			combat.start_campfire.call_deferred()
		elif arg.begins_with("--speed="):  # test hook: run the game faster
			Engine.time_scale = float(arg.trim_prefix("--speed="))
		elif arg.begins_with("--shot="):
			_shoot(arg.trim_prefix("--shot="))
	if title_on:
		return
	if "--pause" in Cmdline.args():  # test hook: open the pause menu
		_pause(true)
	if "--room" in Cmdline.args():  # test hook: open the room screen
		hud.show_room(true)
	_announce("%s  ·  Stage 1 of %d" % [Combat.LEVELS[arena_level].name, combat.stages.size()], combat.stages[0].name, 3.0)
	_story_intro(arena_level)


## Play solo from the title screen, at the level picked there.
func _start_from_title(l: int) -> void:
	if is_client():
		return
	host_hero = hud.hero_pick  # build 18: solo as Ash or Ana (the game plays the other)
	_update_slots()  # build 20 fix: Ana's bar showed Ash's weapons until the wheel was turned
	_leave_title()
	if l != arena_level:
		_go_level(l)
	combat.reset()
	_announce("%s  ·  Stage 1 of %d" % [Combat.LEVELS[l].name, _stages().size()], _stages()[0].name, 3.0)
	_story_intro(l, l == 0)  # build 20: a new story opens with the Cubbon morning film


func _leave_title() -> void:
	if not title_on:
		return
	title_on = false
	hud.hide_title()
	cam_yaw = 0.0


# ---------------------------------------------------------------- who is who

func _on_status(t: String) -> void:
	hud.lobby_status.text = t
	hud.set_room_code(net.code if net.is_host else "")
	_auto_code()
	if not net.online and not t.begins_with("Room code") and not t.begins_with("Connecting") and not t.contains("connecting"):
		hud.lock_room(false)  # build 18: a failed try lets you pick again


func is_client() -> bool:
	return net != null and net.rtc != null and not net.is_host


func me() -> int:
	if view_as >= 0:  # test pictures only
		return view_as
	return (1 - host_hero) if is_client() else host_hero  # build 18: the host may be Ash or Ana


## Build 18: the host tells the partner who it plays; the partner is the other one.
@rpc("authority", "reliable")
func _roles(h: int) -> void:
	if is_client() and h != host_hero:
		host_hero = h
		_update_slots()
		_say("You are %s" % NAMES[me()], 3.0)


func other() -> int:
	return 1 - me()


func _on_partner() -> void:
	hud.show_room(false)
	_pause(false)
	var pick: int = hud.title_pick
	var from_title := title_on
	_leave_title()
	hud.lock_room(true)
	if not is_client():
		_roles.rpc(host_hero)
		if from_title and pick != arena_level:  # the host's title pick decides where you start together
			_go_level(pick)
		combat.reset()  # start the stage together
		if "--camp" in Cmdline.args():  # test hook: meet at the campfire
			combat.start_campfire()
		for arg in Cmdline.args():  # test hook: meet at stage N
			if arg.begins_with("--stage="):
				combat.dev("stage" + arg.trim_prefix("--stage="))
			elif arg.begins_with("--dev="):
				_apply_act(me(), "dev_" + arg.trim_prefix("--dev="), Vector2.ZERO)
	_say("Connected! You are %s" % NAMES[me()], 3.0)
	if not is_client():  # build 20: the host says whether this start gets the opening film, on both PCs
		var fresh := from_title and arena_level == 0 and combat.state == "fight" and combat.stage == 0
		for arg in Cmdline.args():
			if arg == "--camp" or arg.begins_with("--stage=") or arg.begins_with("--dev="):
				fresh = false
		_open_story.rpc(arena_level, fresh)
	_update_slots()


# ---------------------------------------------------------------- network messages

@rpc("any_peer", "unreliable_ordered")
func _hero_state(pos: Vector3, rot: float, anim: Array) -> void:
	if camp_on or pos.x > 500.0:  # at the campfire, or a late packet from it
		return
	partner_target = {"pos": pos, "rot": rot, "anim": anim}
	stats.states += 1


@rpc("any_peer", "reliable")
func _act(kind: String, dx: float, dz: float) -> void:
	if is_client():
		return
	if kind.begins_with("dev_") and not dev_partner_ok:
		return  # build 23: the host obeys dev commands only from a partner who unlocked dev mode with the password
	_apply_act(other(), kind, Vector2(dx, dz))


@rpc("authority", "unreliable_ordered")
func _snap(data: Array) -> void:
	if lose_snaps > 0:  # test hook --lose-snaps: as if the network dropped the updates after a level change
		lose_snaps -= 1
		return
	if snap_wait >= 0:  # build 23: after a level change, drop snapshots sent before it (they still say "campfire")
		if data.size() <= 31 or int(data[31]) != snap_wait:
			return
		snap_wait = -1
	snap = data
	stats.snaps += 1


@rpc("authority", "reliable")
func _events(evs: Array) -> void:
	stats.events += evs.size()
	for ev in evs:
		if String(ev[0]) == "level" and "--lose-level-event" in Cmdline.args():
			continue  # test hook: the worst case, the level message never arrives
		_fx(ev)


## Build 23: the dev password. Only a salted, stretched hash is kept here (the repo is public).
const DEV_SALT := "yom-dev-2327fab77f3f3d17:"
const DEV_HASH := "5e2aaf7c6a2dfc0470758d6aaf1e007ceedc1a502084e1a8c3e623a2d270ac1d"

static func _dev_check(word: String) -> bool:
	var h := (DEV_SALT + word.strip_edges()).sha256_text()
	for i in 20000:
		h = (DEV_SALT + h).sha256_text()
	return h == DEV_HASH


func _try_dev_password(word: String) -> void:
	if not _dev_check(word):
		_say("Wrong password", 1.5)
		return
	dev_unlocked = true
	if is_client():
		_dev_unlock.rpc_id(1, word.strip_edges())  # the host checks it again before it obeys our dev buttons
	hud.toggle_dev()
	_say("Dev mode unlocked", 1.5)


@rpc("any_peer", "reliable")
func _dev_unlock(word: String) -> void:
	if not is_client() and word.length() < 64 and _dev_check(word):
		dev_partner_ok = true


## Host: switch level. Load its arena, then the rules start its stage 1; the revive carries over (one per game).
func _go_level(l: int) -> void:
	var keep: int = combat.revives_left
	combat.start_level(l)
	var mk := _load_arena(l)
	combat.setup(mk.gates, spawns, mk.colliders, mk.play, 7 + l)
	combat.puzzle_at = mk.get("puzzle", Vector2(0, -8))
	combat.revives_left = keep
	curse = -1.0


## Client: make sure the arena matches the host's level.
func _ensure_arena(l: int) -> void:
	if l != arena_level:
		_load_arena(l)
		curse = -1.0


func _apply_act(i: int, kind: String, dir: Vector2) -> void:
	var go := ["dev_cubbon", "dev_mumbai", "dev_manali", "dev_hampi"].find(kind)
	if go >= 0:
		_go_level(go)
		return
	if kind == "dev_trap":  # the injured chapter: Manali stage 2, the cave trap springs in its first wave
		if arena_level != 2:
			_go_level(2)
		combat.dev("stage2")
		return
	if kind.begins_with("vpow_"):  # a villain ending: one of his moves (Ana's player: charge, puppets, skin)
		combat.villain_power(kind.trim_prefix("vpow_"), dir)
		return
	if kind.begins_with("pz"):  # Ana's puzzle: an arrow key (0 up, 1 right, 2 down, 3 left)
		combat.puzzle_key(i, int(kind.substr(2)))
		return
	if kind.begins_with("pick"):  # the final choice; solo, your answer counts for you both
		combat.choose(i, int(kind.substr(4)))
		if not net.online:
			combat.choose(1 - i, int(kind.substr(4)))
		return
	if kind == "vfire":  # villain endings: Ana's player hurls a boulder at a point
		combat.villain_fire(dir)
		return
	if kind.begins_with("dev_"):
		combat.dev(kind.trim_prefix("dev_"))
		return
	match kind:
		"heal_on": combat.set_heal(i, true)
		"heal_off": combat.set_heal(i, false)
		"guard_on": combat.set_guard(i, true)
		"power0": combat.power(i, 0, dir)
		"power1": combat.power(i, 1, dir)
		"bond": combat.bond(i)
		"guard_off": combat.set_guard(i, false)
		"revive_on": combat.set_revive(i, true)
		"revive_off": combat.set_revive(i, false)
		"drink": combat.drink(i)
		"hold_on": combat.set_hold(i, true)
		"hold_off": combat.set_hold(i, false)
		"replay":  # from the campfire on to the next level (the last one so far plays again)
			if combat.state == "campfire" and combat.lanterns >= Combat.LANTERNS:
				_go_level(mini(combat.level + 1, Combat.LEVELS.size() - 1))
			elif combat.state == "ending":  # build 19: straight back to the final choice, for another ending
				combat.dev("rechoice")
		_: combat.act(i, kind, dir)


func _send_act(kind: String, dir := Vector2.ZERO) -> void:
	if is_client():
		if net.online:
			_act.rpc_id(1, kind, dir.x, dir.y)
	else:
		_apply_act(me(), kind, dir)


# ---------------------------------------------------------------- per frame

func _process(delta: float) -> void:
	if not hud.code_edit.has_focus():
		cam_yaw += (float(Input.is_key_pressed(KEY_X)) - float(Input.is_key_pressed(KEY_Z))) * 1.8 * delta
	if title_on:  # the title screen: the camera drifts slowly around the scene, nothing else moves
		cam_yaw += delta * 0.05
		sim_acc = 0.0
	elif _frozen():
		pass
	elif not camp_on and snap.size() > 40 and snap[0] == "villain":
		_villain_frame(delta)  # a villain ending: the players are him, the game plays the heroes
	elif not camp_on:
		_local_hero(delta)
		_partner_hero(delta)
	_steps()
	var hold := _frozen() and not title_on
	if hold != music.held:  # build 19: pause stops the music and the ambience too
		music.set_paused(hold)
		sfx.set_paused(hold)
	if cut_on:
		_cut_frame(delta)
	if not is_client():
		if not title_on and not _frozen():
			sim_acc += delta
		while sim_acc >= SIM_DT:
			sim_acc -= SIM_DT
			if combat.state != "villain":  # in a villain ending the rules move the heroes
				combat.set_hero_pos(me(), _flat(heroes[me()].position))
				if net.online and not partner_target.is_empty():
					combat.set_hero_pos(other(), _flat(partner_target.pos))
				elif not net.online:
					combat.set_hero_pos(other(), _flat(heroes[other()].position))
			combat.step(SIM_DT)
		var evs := combat.events.duplicate()
		combat.events.clear()
		for ev in evs:
			_fx(ev)
		snap = combat.snapshot()
		snap.append(host_hero)  # [43] build 18: who the host plays
		snap_timer += delta
		if net.online:
			if not evs.is_empty():
				_events.rpc(evs)
			if snap_timer >= 1.0 / 15.0:
				snap_timer = 0.0
				_snap.rpc(snap)
	_draw_stage(delta)
	_petals_frame()
	_sand_frame()
	_draw_aim()
	_draw_fx(delta)
	_draw_story(delta)
	_send_state(delta)
	if not camp_on and snap.size() > 31 and snap[0] == "campfire" and (not is_client() or int(snap[31]) == arena_level):
		_enter_camp()  # joined during the campfire
	# build 23: self-heal. If this PC still sits at the fire while the host has moved on, follow the host.
	camp_stray = camp_stray + delta if camp_on and snap.size() > 31 and String(snap[0]) not in ["campfire", ""] else 0.0
	if camp_stray > 1.5:
		print("net: left the campfire to follow the host (state %s, level %d)" % [snap[0], int(snap[31])])
		camp_stray = 0.0
		_ensure_arena(int(snap[31]))
		_exit_camp()
		_story_intro(int(snap[31]), true)  # the host waits for this PC to watch the journey film too
	if is_client() and snap.size() > 43 and int(snap[43]) != host_hero:  # in case the roles message was missed
		_roles(int(snap[43]))
	if is_client() and snap.size() > 31 and int(snap[31]) != arena_level:
		_ensure_arena(int(snap[31]))
	# build 23: never wait forever for a partner who is not watching (their film never started); go on after 15 s
	cut_wait_t = cut_wait_t + delta if cut_on and net.online and cut_done[me()] and not cut_done[other()] else 0.0
	if cut_wait_t > 15.0:
		print("cutscene: partner did not finish, going on")
		_cut_end()
	if camp_on:
		_camp_frame(delta)
	elif shot_close != null:  # test pictures only: close on one hero
		var f := shot_close.global_transform.basis.z
		cam.position = shot_close.global_position + Vector3(0, 1.25, 0) + f * 2.3 + f.cross(Vector3.UP) * 1.0
		cam.look_at(shot_close.global_position + Vector3(0, 0.85, 0), Vector3.UP)
	elif lineup_cam != Vector3.ZERO:  # test pictures only
		cam.position = lineup_cam + Vector3(0, 1.6, 8.6)
		cam.look_at(lineup_cam + Vector3(0, 0.95, 0), Vector3.UP)
	elif choice_cam <= 0.0:
		_camera(delta)
	hud.update(snap, me(), Combat.HERO_HP, delta, quality)
	music.play(_music_scene())
	hud.set_ability(heal_on or guard_on)
	if snap.size() > 7 and _down(Combat.ASH) and float(snap[7]) > 0.0:
		hud.say("Reviving Ash... %d%%" % int(float(snap[7]) * 100.0), 0.2)
	if auto_quit > 0.0:
		auto_quit -= delta
		if auto_quit <= 0.0:
			print("g2 where: level=%d camp=%s cut=%s hero=%s" % [arena_level, camp_on, cut_on, heroes[me()].position.round()])
			print("g2 result: role=%s online=%s state=%s lanterns=%s wave=%s kills=%s hp=%s/%s potions=%s snaps=%d states=%d events=%d enemies_drawn=%d" % [
				NAMES[me()], net.online, snap[0] if snap.size() else "-", snap[28] if snap.size() > 28 else "-", snap[1] if snap.size() else "-",
				snap[10] if snap.size() else "-", snap[3] if snap.size() else "-", snap[4] if snap.size() else "-",
				snap[2] if snap.size() else "-", stats.snaps, stats.states, stats.events, enemy_views.size()])
			get_tree().quit()


func _stages() -> Array:
	return Combat.LEVELS[arena_level].stages


## Which playlist fits right now (see Music.SCENES and assets/music/README.md).
const MUSIC_BY_STAGE := [["cubbon", "cubbon", "cubbon_boss"],  # build 24: as before (the noise Yash meant was in the opening film) ["mumbai", "mumbai_chaos", "mumbai_chaos"],
	["manali", "manali_boss", "manali_boss"], ["hampi", "hampi", "final"]]

func _music_scene() -> String:
	if title_on:
		return "menu"
	if snap.size() < 15:
		return music.scene
	var st := String(snap[0])
	if st == "gameover":
		return "gameover"
	if st == "ending":
		return "ending"
	if st == "choice" or st == "villain":
		return "final"
	if camp_on or st == "campfire":
		return "camp"
	var by: Array = MUSIC_BY_STAGE[clampi(arena_level, 0, MUSIC_BY_STAGE.size() - 1)]
	return by[clampi(int(snap[13]), 0, by.size() - 1)]


func _down(i: int) -> bool:
	return snap.size() > 6 and bool(snap[5 + i])


func _local_hero(delta: float) -> void:
	var i := me()
	var h: Node3D = heroes[i]
	cool = maxf(0.0, cool - delta)
	power_cd = maxf(0.0, power_cd - delta)
	var typing := hud != null and (hud.code_edit.has_focus() or hud.dev_typing())
	var dir := Vector3.ZERO
	var aim := Vector2.ZERO
	var fire := false
	var want_heal := false
	var want_guard := false
	var want_revive := false
	if autoplay or not get_window().has_focus():  # a window you are not in plays itself (handy for one-PC tests)
		var ai := _ai(i)
		dir = ai.move
		aim = ai.aim
		fire = ai.fire
		want_heal = ai.heal
		want_guard = ai.guard
		want_revive = ai.revive
		if ai.drink:
			_send_act("drink")
		if ai.pz >= 0:
			_send_act("pz%d" % ai.pz)
		if ai.power >= 0 and power_cd <= 0.0:
			_use_power(ai.power, ai.aim)
		if _bond_ready(i) and power_cd <= 0.0:
			power_cd = 1.0
			_send_act("bond")
	elif not typing:
		if Input.is_key_pressed(KEY_W): dir.z -= 1
		if Input.is_key_pressed(KEY_S): dir.z += 1
		if Input.is_key_pressed(KEY_A): dir.x -= 1
		if Input.is_key_pressed(KEY_D): dir.x += 1
		dir = dir.rotated(Vector3.UP, cam_yaw)  # W is always "away from the camera"
		aim = _mouse_ground() - _flat(h.position)
		# left click attacks, right click (hold) is the hero's ability; never both at once
		var rmb := Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and not _over_ui()
		fire = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not rmb and not _over_ui()
		want_heal = i == Combat.ANA and rmb
		want_guard = i == Combat.ASH and rmb
		want_revive = i == Combat.ANA and Input.is_key_pressed(KEY_E)
	if shot_aim != Vector2.ZERO:
		aim = shot_aim
		dir = Vector3.ZERO
		fire = false
	if _down(i) or (snap.size() and snap[0] != "fight"):
		if not (snap.size() and snap[0] == "loot" and not _down(i)):  # after the boss: walk to your weapon
			dir = Vector3.ZERO
		fire = false
	if i == Combat.ANA and snap.size() > 22 and bool(snap[22]):
		dir = Vector3.ZERO  # inside the diamond shell
	if _pinned() == i:  # the injured chapter: stuck under the ice, can't move or fight
		dir = Vector3.ZERO
		fire = false
		want_heal = false
		want_guard = false
	if _spirit() == i:  # a spirit moves and watches, nothing more
		fire = false
		want_heal = false
		want_guard = false
		want_revive = false
	if want_heal != heal_on:
		heal_on = want_heal
		_send_act("heal_on" if heal_on else "heal_off")
	want_guard = want_guard or force_guard
	if _down(i):
		want_guard = false
	if want_guard != guard_on:
		guard_on = want_guard
		_send_act("guard_on" if guard_on else "guard_off")
	if want_revive != revive_on:
		revive_on = want_revive
		_send_act("revive_on" if revive_on else "revive_off")
	aim_vec = aim
	var attacking: bool = anims[i].busy(ATTACK_CLIPS)
	var speed := HERO_SPEED * (0.55 if heal_on or guard_on else 1.0) * (0.7 if attacking else 1.0)
	if i == Combat.ASH and snap.size() > 21 and float(snap[21]) > 0.0:
		speed *= Combat.RAGE.speed
	var weapon: String = _weapons(i)[mini(weapon_i, _weapons(i).size() - 1)]
	if guard_on or heal_on:
		fire = false
	if fire and cool <= 0.0 and aim.length() > 0.1:
		cool = Combat.WEAPONS[weapon].cool
		face_t[i] = 0.45
		var clip: String = WEAPON_CLIPS[weapon]
		_send_act(weapon, aim)
		if weapon == "stick" and not is_client():  # the host knows which swing of the combo it was
			var step: int = combat.heroes[i].swing
			cool = maxf(combat.heroes[i].cool, 0.05)
			clip = STICK_CLIPS[step]
			lunge_v = aim.normalized() * (8.0 if step == 2 else 4.5)
			lunge_t = 0.1
		anims[i].act(clip)
	elif heal_on:
		anims[i].act("Spell_Simple_Shoot", false)
	elif guard_on:
		anims[i].act("Pistol_Aim_Neutral", false)
	elif revive_on and _down(Combat.ASH):
		anims[i].act("Interact", false)
	if fire or heal_on or guard_on:
		face_t[i] = maxf(face_t[i], 0.15)
	if lunge_t > 0.0 and not _down(i):
		lunge_t -= delta
		var lp := Combat.resolve(_flat(h.position) + lunge_v * delta, Combat.HERO_RADIUS, combat.circles, combat.boxes, combat.play)
		h.position = Vector3(lp.x, 0, lp.y)
	_move_hero(i, dir, aim, speed, delta, true)
	if _bond_ready(i) and not bond_hint and not autoplay:
		bond_hint = true
		_say(("Ana is in danger!  Press B: RAGE" if i == Combat.ASH else "Ash is in danger!  Press B: DIAMOND SHELL"), 3.5)


## Move a hero, keep it facing where it attacks (else where it walks), and set its legs.
func _move_hero(i: int, dir: Vector3, aim: Vector2, speed: float, delta: float, leash: bool) -> void:
	var h: Node3D = heroes[i]
	face_t[i] = maxf(0.0, face_t[i] - delta)
	var moving := dir != Vector3.ZERO and not _down(i)
	if moving:
		dir = dir.normalized()
		var p := _flat(h.position) + Vector2(dir.x, dir.z) * speed * delta
		p = Combat.resolve(p, Combat.HERO_RADIUS, combat.circles, combat.boxes, combat.play)
		var mate := _flat(heroes[1 - i].position)
		if leash and p.distance_to(mate) > LEASH:
			p = mate + (p - mate).normalized() * LEASH
		h.position = Vector3(p.x, 0, p.y)
	var facing_aim: bool = face_t[i] > 0.0 and aim.length() > 0.1
	var want: float = atan2(aim.x, aim.y) if facing_aim else (atan2(dir.x, dir.z) if moving else h.rotation.y)
	h.rotation.y = lerp_angle(h.rotation.y, want, minf(1.0, 20.0 * delta))
	var a: HeroAnim = anims[i]
	if _down(i):
		a.set_base("Death01")
	elif moving and i != ghost_of:  # build 23: the ghost glides, no walking
		var fwd := Vector2(sin(h.rotation.y), cos(h.rotation.y))
		a.set_base("Jog_Fwd", -1.0 if fwd.dot(Vector2(dir.x, dir.z)) < -0.3 else 1.0)
	else:
		a.set_base("Idle")
	a.process(delta)


func _partner_hero(delta: float) -> void:
	var i := other()
	var h: Node3D = heroes[i]
	if net.online and not partner_target.is_empty():
		h.position = h.position.lerp(partner_target.pos, minf(1.0, 12.0 * delta))
		h.rotation.y = lerp_angle(h.rotation.y, partner_target.rot, minf(1.0, 12.0 * delta))
		if partner_target.anim is Array and partner_target.anim.size() == 4:
			anims[i].apply_state(partner_target.anim)
		anims[i].process(delta)
		return
	if net.online or is_client():
		anims[i].process(delta)
		return
	# solo: the computer plays the other hero
	var ai := _ai(i)
	combat.set_heal(i, ai.heal or force_heal)
	combat.set_guard(i, ai.guard)
	combat.set_revive(i, ai.revive)
	if ai.drink:
		combat.drink(i)
	if _bond_ready(i):
		combat.bond(i)
	var pw: Array = Combat.powers_for(arena_level, i)
	if ai.power >= 0 and combat.heroes[i].meter >= Combat.POWERS[pw[ai.power]].cost and _spirit() != i:
		anims[i].act(POWER_CLIPS[pw[ai.power]])
		face_t[i] = 0.45
		combat.power(i, ai.power, ai.aim)
	if ai.pz >= 0:
		combat.puzzle_key(i, ai.pz)
	if _pinned() == i:
		ai.move = Vector3.ZERO
		ai.fire = false
	var w: String = _ai_weapon(i, ai.dist)
	if ai.fire and ai.aim.length() > 0.1 and heroes[i].get_meta("cool", 0.0) <= 0.0 and _spirit() != i:
		heroes[i].set_meta("cool", Combat.WEAPONS[w].cool)
		face_t[i] = 0.45
		anims[i].act(WEAPON_CLIPS[w])
		combat.act(i, w, ai.aim)
	elif ai.heal:
		face_t[i] = 0.15
		anims[i].act("Spell_Simple_Shoot", false)
	elif ai.revive:
		anims[i].act("Interact", false)
	heroes[i].set_meta("cool", maxf(0.0, heroes[i].get_meta("cool", 0.0) - delta))
	_move_hero(i, ai.move, ai.aim if not ai.heal else _flat(heroes[me()].position - h.position), HERO_SPEED * 0.9, delta, false)


## Simple computer control, used for the solo partner and for --autoplay test runs.
func _ai(i: int) -> Dictionary:
	var h: Node3D = heroes[i]
	var me_p := _flat(h.position)
	var mate_p := _flat(heroes[1 - i].position)
	var target := Vector2.ZERO
	var best := INF
	for v in enemy_views.values():
		var d: float = me_p.distance_to(v.pos)
		if d < best:
			best = d
			target = v.pos
	var out := {"move": Vector3.ZERO, "aim": target - me_p, "fire": best < 14.0, "close": best < 2.3,
		"heal": false, "guard": false, "revive": false, "drink": false, "power": -1, "pz": -1, "dist": best}
	var want_w := maxi(0, _weapons(i).find(_ai_weapon(i, best)))
	if i == me() and weapon_i != want_w and shot_aim == Vector2.ZERO:
		weapon_i = want_w
		_update_slots()
	var goal := mate_p
	var keep := 2.5
	if i == Combat.ANA:
		if snap.size() > 4 and int(snap[2]) > 0 and (float(snap[3]) < 70.0 or float(snap[4]) < 45.0) \
				and h.get_meta("drink_cd", 0.0) <= 0.0:
			out.drink = true
			h.set_meta("drink_cd", 3.0)
		h.set_meta("drink_cd", maxf(0.0, h.get_meta("drink_cd", 0.0) - get_process_delta_time()))
		if _down(Combat.ASH):
			keep = 1.2
			out.revive = me_p.distance_to(mate_p) < 2.0
		elif snap.size() > 3 and float(snap[3]) < 105.0 and me_p.distance_to(mate_p) < 4.5:
			out.heal = true
			out.fire = false
		# a puzzle is open: go to its ring and press the arrows, one every half second
		var pz: Array = snap[33] if snap.size() > 33 and snap[33] is Array else []
		if not pz.is_empty() and not _down(Combat.ASH):
			var pp := Vector2(pz[1], pz[2])
			goal = pp
			keep = 0.7
			var seq: Array = pz[3]
			if me_p.distance_to(pp) < Combat.PUZZLE_RANGE - 0.5 and h.get_meta("pz_cd", 0.0) <= 0.0 and int(pz[4]) < seq.size():
				out.pz = int(seq[int(pz[4])])
				h.set_meta("pz_cd", 0.45)
			h.set_meta("pz_cd", maxf(0.0, h.get_meta("pz_cd", 0.0) - get_process_delta_time()))
	elif best < 12.0 and best > 1.6:
		goal = target
		keep = 1.5
	if i == Combat.ASH and snap.size() > 3 and float(snap[3]) < 55.0 and best < 3.0:
		out.guard = true  # hurt and crowded: brace and let Ana heal
		out.fire = false
	# powers: Ash slams a crowd or volleys a far one; Ana blooms when hurt, traps a crowd
	if _meter(i) >= 50.0:
		var crowd := 0
		for v in enemy_views.values():
			if me_p.distance_to(v.pos) < 4.0:
				crowd += 1
		var hurt: bool = snap.size() > 4 and (float(snap[3]) < 90.0 or float(snap[4]) < 60.0)
		if i == Combat.ASH:
			out.power = 0 if crowd >= 3 else (1 if best > 4.0 and best < 11.0 else -1)
		else:
			out.power = 1 if hurt and me_p.distance_to(mate_p) < 3.0 else (0 if crowd >= 2 or best < 7.0 else -1)
	var lt: Array = snap[41] if snap.size() > 41 and snap[41] is Array else []
	if snap.size() and snap[0] == "loot" and i < lt.size() and not bool(lt[i][3]):
		goal = Vector2(lt[i][1], lt[i][2])
		keep = 0.3
	if me_p.distance_to(goal) > keep:
		var d2 := (goal - me_p).normalized()
		out.move = Vector3(d2.x, 0, d2.y)
	# step out of red markers (sideways out of a charge lane), and Ana keeps clear of the brute
	var dodge := Vector2.ZERO
	for v in enemy_views.values():
		var away: Vector2 = me_p - v.pos
		if v.wind_t > 0.0 and away.length() < v.marker.scale.x + 1.0:
			if v.get("cone", 0.0) > 0.9:
				var side: Vector2 = v.wdir.orthogonal()
				dodge += side * (1.0 if side.dot(away) >= 0.0 else -1.0)
			else:
				dodge += away.normalized()
		if Combat.KINDS[v.kind].get("boss", false) and i == Combat.ANA and away.length() < 5.0:
			dodge += away.normalized() * 0.7
	for cv in cell_views:
		var dc: Vector2 = me_p - cv.pos
		if cv.t < 0.9 and absf(dc.x) < cv.half + 0.3 and absf(dc.y) < cv.half + 0.3:
			dodge += (Vector2(signf(dc.x), 0.0) if absf(dc.x) > absf(dc.y) else Vector2(0.0, signf(dc.y))) if dc.length() > 0.05 else Vector2(1, 0)
	for l in lob_views:
		var aw: Vector2 = me_p - Vector2(l.to.x, l.to.z)
		if aw.length() < l.marker.scale.x + 0.8:
			dodge += aw.normalized() if aw.length() > 0.01 else Vector2(1, 0)
	if dodge != Vector2.ZERO:
		dodge = dodge.normalized()
		out.move = Vector3(dodge.x, 0, dodge.y)
		out.heal = false
	return out


## The bond power is ready for hero i: not used this level, and the partner is under 20% but up.
func _bond_ready(i: int) -> bool:
	if snap.size() < 25 or snap[0] != "fight" or bool(snap[23 + i]) or _down(i) or _down(1 - i):
		return false
	return float(snap[3 + (1 - i)]) < Combat.HERO_HP[1 - i] * Combat.BOND_BELOW


func _meter(i: int) -> float:
	return float(snap[17 + i]) if snap.size() > 18 else 0.0


## R / F: fire a power if the meter has enough (the host checks again).
func _use_power(slot: int, aim: Vector2) -> void:
	var i := me()
	var key: String = Combat.powers_for(arena_level, i)[slot]
	if power_cd > 0.0 or _down(i) or _meter(i) < Combat.POWERS[key].cost or heal_on or guard_on or _pinned() == i or _spirit() == i:
		if _meter(i) < Combat.POWERS[key].cost and not autoplay:
			_say("%s needs a half-full power meter" % Combat.POWERS[key].name, 1.2)
		return
	power_cd = 0.6
	face_t[i] = 0.45
	anims[i].act(POWER_CLIPS[key])
	_send_act("power%d" % slot, aim)


func _send_state(delta: float) -> void:
	send_timer += delta
	if not net.online or send_timer < 0.05:
		return
	send_timer = 0.0
	var h: Node3D = heroes[me()]
	_hero_state.rpc(h.position, h.rotation.y, anims[me()].state())


# ---------------------------------------------------------------- drawing the stage

func _draw_stage(delta: float) -> void:
	if snap.size() < 10:
		return
	var seen := {}
	var boss_frac := -1.0
	var es: PackedFloat32Array = snap[8]
	for j in range(0, es.size(), Combat.SNAP_STRIDE):
		var id := int(es[j])
		seen[id] = true
		var v: Dictionary = enemy_views.get(id, {})
		if v.is_empty():
			v = _pool_take(int(es[j + 1]))
			v.pos = Vector2(es[j + 2], es[j + 3])
			v.node.position = Vector3(es[j + 2], 0, es[j + 3])
			enemy_views[id] = v
		v.pos = Vector2(es[j + 2], es[j + 3])
		v.rot = es[j + 4]
		v.anim = int(es[j + 6])
		v.bar.set_instance_shader_parameter("value", es[j + 5])
		v.bar.visible = es[j + 5] < 0.999 or es[j + 7] > 0.5
		v.potion.visible = es[j + 7] > 0.5
		if Combat.KINDS[v.kind].get("boss", false):
			boss_frac = es[j + 5]
			hud.boss_title = str(Combat.KINDS[v.kind].name).to_upper()
			v.bar.visible = false  # the brute's health is the big bar at the top
	var vsn: Array = snap[37] if snap.size() > 37 and snap[37] is Array else []
	if snap[0] == "villain" and not vsn.is_empty():  # you are him now: his bar is your health
		boss_frac = float(vsn[3])
		hud.boss_title = "YOU ARE KYLIAN"
	if snap[0] == "ending":  # build 19: the story is over; no boss bar over the credits
		boss_frac = -1.0
	hud.set_boss(boss_frac, delta)
	for id in enemy_views.keys():
		if not seen.has(id):
			var v: Dictionary = enemy_views[id]
			enemy_views.erase(id)
			v.marker.visible = false
			v.bar.visible = false
			v.potion.visible = false
			v.wind_t = 0.0
			v.ap.play(ENEMY_DEATH[v.kind], 0.1, CLIP_SPEED.get(ENEMY_DEATH[v.kind], 1.0))
			v.t = 1.4
			dying.append(v)
			if v.kind == Combat.DRONE:  # drones spark and drop
				_puff(v.node.position + Vector3(0, 0.6, 0), Color(2.0, 1.5, 0.5), 16, 0.45)
	var k := minf(1.0, (12.0 if is_client() else 30.0) * delta)
	for v in enemy_views.values():
		var n: Node3D = v.node
		var hover: float = ENEMY_Y[v.kind] + (sin(Time.get_ticks_msec() / 300.0 + v.pos.x) * 0.12 if ENEMY_Y[v.kind] > 0.0 else 0.0)
		n.position = n.position.lerp(Vector3(v.pos.x, hover, v.pos.y), k)
		n.rotation.y = lerp_angle(n.rotation.y, v.rot, k)
		var clip: String = ENEMY_CLIPS[v.kind][v.anim]
		if v.ap.current_animation != clip and not (v.anim == 1 and v.wind_t <= 0.0 and v.ap.is_playing()):
			v.ap.play(clip, 0.15, CLIP_SPEED.get(clip, 1.0))
	for v in dying.duplicate():
		v.t -= delta
		if v.node.position.y > 0.0:
			v.node.position.y = maxf(0.0, v.node.position.y - delta * 3.5)
		if v.t <= 0.0:
			dying.erase(v)
			v.node.visible = false
			pools[v.kind].append(v)
	# potions on the ground
	var ps: PackedFloat32Array = snap[9]
	var seen_p := {}
	for j in range(0, ps.size(), 3):
		var id := int(ps[j])
		seen_p[id] = true
		if not pickup_views.has(id):
			var m := MeshInstance3D.new()
			m.mesh = meshes.potion
			add_child(m)
			m.position = Vector3(ps[j + 1], 0.35, ps[j + 2])
			var tag := _text3d("Healing potion +%d" % int(Combat.POTION_HEAL), 44, Color(1, 0.78, 0.88))
			m.add_child(tag)
			tag.position = Vector3(0, 0.45, 0)
			pickup_views[id] = m
	for id in pickup_views.keys():
		if not seen_p.has(id):
			pickup_views[id].queue_free()
			pickup_views.erase(id)
	var bob := sin(Time.get_ticks_msec() / 250.0) * 0.08
	for m in pickup_views.values():
		m.position.y = 0.4 + bob
	for v in enemy_views.values():
		if v.potion.visible:
			v.potion.position.y = float(ENEMY_LOOK[v.kind][2]) + 0.45 + bob
			v.potion.rotation.y += delta * 2.5
	# thrown stones and cards (drawn on both screens; the host decides what they hit)
	for id in shot_views.keys():
		var s: Dictionary = shot_views[id]
		if s.lob:
			s.t += delta
			if s.get("fall", false):  # the shooting star comes straight down out of the sky
				s.node.position = s.to + Vector3(0.6, 0.2, 0) + Vector3(-0.6, 16.0, 0) * maxf(0.0, 1.0 - s.t / s.dur)
			else:
				s.node.position = _arc_point(s.from, s.to, minf(1.0, s.t / s.dur))
			s.node.rotation.x += delta * 9.0
			if s.t > s.dur + 0.5:
				s.node.queue_free()
				shot_views.erase(id)
			continue
		var step: float = s.speed * delta
		s.node.position += s.dir * step
		if s.get("spin", true):
			s.node.rotation.y += delta * 14.0
		s.left -= step
		if s.left <= 0.0:
			s.node.queue_free()
			shot_views.erase(id)
	# enemy wind-up markers fill up until the hit lands
	for v in enemy_views.values():
		if v.wind_t > 0.0:
			v.marker.global_position = v.node.global_position + Vector3(0, 0.06, 0)
			v.wind_t -= delta
			v.marker.set_instance_shader_parameter("fill", clampf(1.0 - v.wind_t / v.wind_dur, 0.05, 1.0))
			if v.wind_t <= 0.0:
				v.marker.visible = false
	# the curse creeps in through the level: a sunny morning in stage 1, dark by the brute
	var waves := maxf(1.0, float(snap[14])) if snap.size() > 14 else 3.0
	var done := float(snap[13] if snap.size() > 14 else 0) + clampf(float(snap[1]) / waves, 0.0, 1.0)
	var target_curse := clampf(done / _stages().size(), 0.0, 1.0) * 0.6 if snap[0] != "clear" else 0.65
	if arena_level >= 1:
		# Mumbai: hazy evening into the neon night; Manali: into the blizzard night; Hampi: dusk into the storm
		target_curse = clampf(done / 3.0, 0.0, 1.0) if snap[0] != "clear" else 0.4
		if snap[0] in ["choice", "villain", "ending"]:
			target_curse = 1.0
	if absf(target_curse - curse) > 0.002 and not camp_on:
		curse = target_curse if curse < 0.0 else move_toward(curse, target_curse, delta * 0.05)
		Look.apply(Look.at(Look.PLACES[arena_level], curse), env, sun, lamp_mats)
	# the stick is only in Ash's hand while it is the chosen weapon (or the partner is Ash)
	var ws: Array = _weapons(0)
	stick.visible = me() != Combat.ASH or ws[mini(weapon_i, ws.size() - 1)] == "stick"


## Sounds per enemy kind: its voice on a wind-up, and its death (bank, pitch). See assets/sfx/CREDITS.md.
const KIND_VOICE := [["zombie", 1.0], ["", 1.0], ["dog", 1.0], ["roar", 0.9], ["zombie", 0.9], ["drone", 1.0], ["", 1.0],
	["zombie", 0.8], ["", 1.0], ["zombie", 0.75], ["wolf", 1.0], ["bear", 1.0], ["ice", 0.6], ["bear", 0.8], ["villain", 1.0],
	["", 1.0], ["crumble", 1.3], ["dog", 1.7], ["", 1.0], ["roar", 0.7], ["villain", 0.8]]
const KIND_DIE := [["zombie_die", 1.0], ["poof", 1.0], ["dog_die", 1.0], ["zombie_die", 0.75], ["zombie_die", 1.0], ["zap", 0.8],
	["poof", 1.0], ["zombie_die", 0.85], ["zombie_die", 0.9], ["zombie_die", 0.8], ["dog_die", 0.85], ["bear", 0.75],
	["poof", 0.7], ["bear", 0.6], ["villain_die", 1.0], ["poof", 1.0], ["crumble", 1.0], ["dog_die", 1.5], ["poof", 0.9],
	["crumble", 0.7], ["villain_die", 0.8]]
## How each kind goes: 0 gore (turned humans), 1 curse dust, 2 crumbling stone, 3 sparks (machines)
const KIND_DEATH_FX := [0, 1, 1, 0, 0, 3, 1, 0, 0, 0, 1, 1, 1, 1, 0, 1, 2, 1, 1, 2, 2]
const STONE_KINDS := [16, 19, 20]
const SHOT_SOUND := {"cards": "card", "laser": "laser", "ice": "ice", "gun": "gun", "rocket": "rocket"}
const LOB_SOUND := {"stones": "throw", "avalanche": "throw", "star": "power", "rocket_lob": "rocket"}


func _sound(ev: Array) -> void:
	match ev[0]:
		"swing": sfx.play("swing", heroes[ev[1]].position, 1.0 if ev.size() < 5 or int(ev[4]) < 2 else 0.8)
		"shot": sfx.play(SHOT_SOUND.get(str(ev[2]), "card"), Vector3(ev[3], 1.2, ev[4]))
		"lob": sfx.play(LOB_SOUND.get(str(ev[7]) if ev.size() > 7 else "stones", "throw"), Vector3(ev[2], 1.2, ev[3]),
			0.7 if ev.size() > 7 and ev[7] == "avalanche" else 1.0)
		"flame": sfx.play("flame", heroes[ev[1]].position)
		"chain": sfx.play("zap", heroes[ev[1]].position)
		"hit":
			var v: Dictionary = enemy_views.get(ev[1], {})
			if not v.is_empty():
				var big: bool = ev.size() > 2 and float(ev[2]) >= 60.0
				sfx.play("clang" if v.kind in STONE_KINDS else ("hit_heavy" if big else "hit"), v.node.position)
		"stone", "block", "guard_break":
			var at: Vector3 = heroes[Combat.ASH].position
			if ev[0] != "guard_break" and enemy_views.has(ev[1]):
				at = enemy_views[ev[1]].node.position
			sfx.play("clang", at)
		"boom": sfx.play("boom", Vector3(ev[1], 0.5, ev[2]), 1.0 if float(ev[3]) >= 2.0 else 1.25)
		"windup":
			var v: Dictionary = enemy_views.get(ev[1], {})
			if not v.is_empty() and randf() < 0.45 and KIND_VOICE[v.kind][0] != "":
				sfx.play(KIND_VOICE[v.kind][0], v.node.position, KIND_VOICE[v.kind][1])
		"slam":
			sfx.play("thud", Vector3(ev[2], 0.3, ev[3]), 0.8)
		"boss", "summon":
			var bv: Dictionary = enemy_views.get(ev[1], {})
			var at: Vector3 = bv.node.position if not bv.is_empty() else heroes[me()].position
			sfx.play("roar", at, 0.8 if ev[0] == "boss" else 1.15)
		"line":
			var lv: Dictionary = enemy_views.get(ev[1], {})
			if not lv.is_empty() and lv.kind in [Combat.SUIT, Combat.GIANT] and randf() < 0.6:
				sfx.play("villain", lv.node.position, 1.0 if lv.kind == Combat.SUIT else 0.85)
		"laptop": sfx.play("throw", heroes[me()].position, 0.9)
		"land": sfx.play("thud", Vector3(ev[1], 0.3, ev[2]))
		"cell": sfx.play("zap", Vector3(ev[1], 0.3, ev[2]), 0.6)
		"bolt": sfx.play("laser", enemy_views[ev[1]].node.position if enemy_views.has(ev[1]) else null, 0.75)
		"die":
			var d: Array = KIND_DIE[ev[2]]
			sfx.play(d[0], Vector3(ev[3], 1.0, ev[4]), d[1])
		"hurt": sfx.play("ash_hurt" if ev[1] == Combat.ASH else "ana_hurt", heroes[ev[1]].position)
		"down": sfx.play("ash_down" if ev[1] == Combat.ASH else "ana_down", heroes[ev[1]].position)
		"revived": sfx.play("revive")
		"drink": sfx.play("drink")
		"pickup": sfx.play("pickup")
		"heal_dry": sfx.play("pz_wrong", null, 0.8)
		"power", "bond":
			sfx.play("power", heroes[ev[1]].position)
			if ev[0] == "bond" and ev[2] == "rage":
				sfx.play("roar", heroes[ev[1]].position, 1.3)
		"wave": sfx.play("wave")
		"stage_clear", "clear", "constellation", "pz_done": sfx.play("clear")
		"failed", "gameover": sfx.play("fail")
		"lantern": sfx.play("lantern", null, 0.9 + 0.04 * float(ev[1]))
		"pz_ok": sfx.play("pz_ok", null, 1.0 + 0.08 * float(ev[1]))
		"pz_wrong": sfx.play("pz_wrong")
		"pz_lock", "puzzle", "picked": sfx.play("pz_lock")
		"escape": sfx.play("portal", Vector3(ev[2], 1.0, ev[3]))
		"choice", "mismatch", "villain": sfx.play("villain")
		"sacrifice": sfx.play("revive", null, 0.7)
		"pinned":
			sfx.play("crumble")
			sfx.play("shatter", null, 0.8)  # build 21: the ice comes down
		"unpinned", "thaw": sfx.play("shatter")  # build 21: real ice breaking (IgnasD)
		"drop":  # build 21: a potion falls from a defeated enemy
			if combat.pickups.has(ev[1]) and not is_client():
				var dp: Vector2 = combat.pickups[ev[1]]
				sfx.play("drop", Vector3(dp.x, 0.5, dp.y))
			else:
				sfx.play("drop", null, 1.0)
		"splash": sfx.play("thud", Vector3(ev[2], 0.2, ev[3]), 0.8)
		"ending": sfx.play("villain_die" if str(ev[1]).begins_with("good") or ev[1] == "villain_lost" else "villain")
		# build 20: moves that had no sound
		"vslam": sfx.play("boom", Vector3(ev[1], 0.5, ev[2]), 0.8)
		"vcharge": sfx.play("roar", null, 0.9)
		"vpuppets": sfx.play("villain", null, 0.8)
		"vskin": sfx.play("clang", null, 0.7)
		"looted": sfx.play("power", heroes[ev[1]].position, 1.2)


func _fx(ev: Array) -> void:
	if ev[0] in ["wave", "clear", "failed", "reset", "down", "revived", "stage_clear", "boss", "gameover", "campfire", "constellation",
			"choice", "picks", "sacrifice", "villain", "ending", "escape", "pinned", "unpinned", "puzzle", "pz_done", "level"]:
		print("event %s: %s" % [NAMES[me()], ev])
	_sound(ev)
	match ev[0]:
		"shot":
			var m := _shot_node(str(ev[2]))
			add_child(m)
			m.position = Vector3(ev[3], 1.2, ev[4])
			var spin: bool = m.mesh == meshes.card
			if not spin:  # bolts, shards and rockets fly nose first
				m.basis = Basis.looking_at(Vector3(ev[5], 0, ev[6]), Vector3.UP) * Basis(Vector3.RIGHT, PI / 2.0)
			var w: Dictionary = Combat.WEAPONS[ev[2]]
			shot_views[ev[1]] = {"node": m, "lob": false, "dir": Vector3(ev[5], 0, ev[6]), "left": float(w.range), "speed": float(w.speed),
				"spin": spin}
		"lob":
			var wk: String = str(ev[7]) if ev.size() > 7 else "stones"
			var m := _lob_node(wk)
			add_child(m)
			var from := Vector3(ev[2], 0, ev[3])
			m.position = _arc_point(from, Vector3(ev[4], 0, ev[5]), 0.0)
			shot_views[ev[1]] = {"node": m, "lob": true, "from": from, "to": Vector3(ev[4], 0, ev[5]), "t": 0.0, "dur": float(ev[6]),
				"fall": wk == "star"}
		"flame":
			_flame(int(ev[1]), Vector2(ev[2], ev[3]))
		"boom":  # rockets, the shooting star and the avalanche go off
			var at := Vector3(ev[1], 0, ev[2])
			var r: float = ev[3]
			var wk: String = str(ev[4])
			var c := Color(1.0, 0.55, 0.2) if wk.begins_with("rocket") else (Color(0.8, 0.9, 1.0) if wk == "avalanche" else Color(1.0, 0.95, 0.6))
			_zone(3.0, at, r + 0.4, 0.45, Color(c, 1.0), Color.WHITE, true)
			_puff(at + Vector3(0, 0.5, 0), Color(c.r * 2.0, c.g * 2.0, c.b * 2.0), 30, 0.5)
			_puff(at + Vector3(0, 0.3, 0), Color(0.4, 0.38, 0.36) if wk != "avalanche" else Color(0.9, 0.95, 1.0), 22, 0.9)
			shake = maxf(shake, 0.22 if r >= 2.0 else 0.12)
		"move_hero":  # a dash, or the rules putting a hero somewhere (the villain ending)
			heroes[ev[1]].position = Vector3(ev[2], 0, ev[3])
		"stone":
			var sv2: Dictionary = enemy_views.get(ev[1], {})
			if not sv2.is_empty():
				_puff(sv2.node.position + Vector3(0, 1.2, 0), Color(0.75, 0.72, 0.66), 8, 0.3)
			_hint("stone", "Stone skin! Only the stick, stones, rockets and the laser crack it", 3.5)
		"thaw":
			_puff(Vector3(ev[1], 0.6, ev[2]), Color(0.7, 0.9, 1.2), 24, 0.6)
			var best_w: Dictionary = {}
			for wv in walls:
				if best_w.is_empty() or wv.pos.distance_to(Vector2(ev[1], ev[2])) < best_w.pos.distance_to(Vector2(ev[1], ev[2])):
					best_w = wv
			if not best_w.is_empty():
				best_w.node.queue_free()
				walls.erase(best_w)
		"escape":  # the masked man tears open a portal and is gone
			var at := Vector3(ev[2], 0, ev[3])
			_zone(1.0, at, 2.2, 2.6, Color(0.55, 0.2, 1.0, 0.95), Color(0.3, 1.0, 0.5, 1.0), false,
				_ring_parts(meshes.bit, 40, 1.8, 2.4, Color(0.7, 0.4, 2.2)))
			_puff(at + Vector3(0, 1.2, 0), Color(0.8, 0.4, 2.0), 60, 0.9)
			shake = maxf(shake, 0.3)
			hud.show_story("He escaped", "The masked man tore open a portal and was gone. The curse pulls him south, to the ruins of Hampi.", 6.0)
		"puzzle":
			_say("%s!  Ana: stand in the glowing ring and press the arrow keys.  Ash: guard her" % Combat.PUZZLES.get(ev[1], "A puzzle"), 4.0)
		"pz_wrong":
			_pop(heroes[Combat.ANA].position + Vector3(0, 2.4, 0), "Wrong! Start the lock again", Color(1.0, 0.45, 0.4), 46)
		"pz_lock":
			_pop(heroes[Combat.ANA].position + Vector3(0, 2.4, 0), "Lock %d of %d open" % [ev[1], ev[2]], Color(0.6, 1.0, 0.8), 52)
		"pz_done":
			_say("Ana did it! The way is open", 3.0)
			if snap.size() > 33 and snap[33] is Array and not (snap[33] as Array).is_empty():
				_puff(Vector3(snap[33][1], 0.8, snap[33][2]), Color(0.6, 1.6, 1.0), 40, 0.8)
		"pinned":
			var pi: int = ev[1]
			var card := func() -> void:
				hud.show_story("The cave trap", "The cave roof gives way: %s is pinned under the ice! %s, hold them off for two waves." % [
					NAMES[pi], NAMES[1 - pi]], 7.0)
				_puff(heroes[pi].position + Vector3(0, 1.5, 0), Color(0.8, 0.95, 1.2), 50, 0.8)
				shake = maxf(shake, 0.35)
			if not _play_cut(CUT_TRAP, card):
				card.call()  # no video in this build: the story card alone
		"unpinned":
			hud.show_story("Together again", "The ice cracks, and %s is free." % NAMES[ev[1]], 4.0)
			_puff(heroes[ev[1]].position + Vector3(0, 1.0, 0), Color(0.8, 0.95, 1.2), 40, 0.7)
		"choice":
			choice_cam = 0.0
			beat_t = 1.5
			if not choice_film_seen:  # build 21: the finale film, then the choice screen takes over
				choice_film_seen = true
				_play_cut(CUT_CHOICE, Callable())
		"picked":
			pass  # the two little lights on the choice screen say who has chosen (never what)
		"picks":
			hud.show_reveal(int(ev[1]), int(ev[2]))
		"sacrifice":  # after the answers have been on screen
			var si: int = ev[1]
			var card := func() -> void:
				if si == Combat.ASH:  # build 24 (Yash): "She stays" = Ana lives, Ash gives his life
					hud.show_story("She stays", "Ash steps forward. \"Finish it, Ana.\" His light leaves him... and stays beside her as a spirit.", 7.0)
				else:
					hud.show_story("He stays", "Ana takes his hands. \"You or me... it was always going to be me.\" Her spirit stays to watch over him.", 7.0)
				_puff(heroes[si].position + Vector3(0, 1.2, 0), Color(0.8, 1.0, 1.6), 70, 1.0)
			get_tree().create_timer(Combat.REVEAL_TIME).timeout.connect(func():
				if not _play_cut(CUT_SACRIFICE % ("ash" if si == Combat.ASH else "ana"), card):  # build 21: the goodbye film
					card.call())
		"mismatch":  # build 20: the reveal says it, then both choose again
			hud.mark_pick(-1)
			get_tree().create_timer(Combat.REVEAL_TIME).timeout.connect(func():
				_announce("Different answers", "Choose again, together", 3.0, "warn"))
		"villain":
			var g: String = str(ev[1])
			var how := "WASD walks him. Left click hurls a boulder, right click slams the ground. R stone charge, F puppet call, B stone skin."
			if net.online:
				how = ("You are his hands: aim with the mouse, left click hurls a boulder, right click slams. Ana's player walks him." if me() == Combat.ASH
					else "You are his legs: WASD walks him. R stone charge, F puppet call, B stone skin. Ash's player throws.")
			get_tree().create_timer(Combat.REVEAL_TIME).timeout.connect(func():
				hud.show_story("Now you are him", "%s.\n%s" % [GOAL_TEXT.get(g, ""), how], 8.0, 0.62))
		"loot":
			hud.show_story("Something glows where he fell", "New weapons for the road ahead. Walk over yours to pick it up.", 6.0)
		"looted":
			var lh: int = ev[1]
			_say("%s picked up the %s" % [NAMES[lh], WEAPON_NAMES.get(ev[2], ev[2])], 2.5)
			_puff(heroes[lh].position + Vector3(0, 1.0, 0), COLORS[lh].lightened(0.5), 40, 0.8)
		"vslam":
			_puff(Vector3(ev[1], 0.2, ev[2]), Color(0.7, 0.66, 0.6), 60, 0.9)
			var ring := _fx_plane(3.0, Color(0.75, 0.7, 0.6, 0.9), Color.WHITE)
			add_child(ring)
			ring.position = Vector3(ev[1], 0.08, ev[2])
			var tw := create_tween()
			tw.tween_property(ring, "scale", Vector3(ev[3], 1, ev[3]), 0.3).from(Vector3(0.5, 1, 0.5))
			tw.tween_callback(ring.queue_free)
			shake = maxf(shake, 0.35)
		"vcharge":
			var cv: Dictionary = enemy_views.get(ev[1], {})
			if not cv.is_empty():
				_puff(cv.node.position + Vector3(0, 0.3, 0), Color(0.7, 0.66, 0.6), 30, 0.6)
		"vpuppets":
			var pv: Dictionary = enemy_views.get(ev[1], {})
			if not pv.is_empty():
				_puff(pv.node.position + Vector3(0, 1.5, 0), Color(0.6, 1.0, 0.5), 50, 0.9)
		"vskin":
			var sv: Dictionary = enemy_views.get(ev[1], {})
			if not sv.is_empty():
				_puff(sv.node.position + Vector3(0, 2.0, 0), Color(0.85, 0.8, 0.7), 50, 0.9)
		"splash":
			if shot_views.has(ev[1]):
				shot_views[ev[1]].node.queue_free()
				shot_views.erase(ev[1])
			_puff(Vector3(ev[2], 0.2, ev[3]), Color(0.62, 0.58, 0.5), 22, 0.5)
		"shot_end":
			if shot_views.has(ev[1]):
				shot_views[ev[1]].node.queue_free()
				shot_views.erase(ev[1])
		"hit":
			var v: Dictionary = enemy_views.get(ev[1], {})
			if not v.is_empty():
				var big: bool = ev.size() > 2 and float(ev[2]) >= 60.0
				_puff(v.node.position + Vector3(0, 1.1, 0), Color(1, 0.9, 0.7), 16 if big else 6, 0.3 if big else 0.25)
				_flash(v.flash, Color(1, 1, 1, 0.75))
				if ev.size() > 2 and float(ev[2]) >= 30.0:  # hit-stop: the enemy freezes for a blink
					var ap: AnimationPlayer = v.ap
					ap.speed_scale = 0.0
					get_tree().create_timer(0.09 if big else 0.06).timeout.connect(func(): ap.speed_scale = 1.0)
				if big:
					shake = maxf(shake, 0.1)
				if ev.size() > 2:
					_number(v.node.position + Vector3(0, 2.0, 0), int(ev[2]), Color(1, 0.95, 0.75))
		"windup":
			var v: Dictionary = enemy_views.get(ev[1], {})
			if not v.is_empty():
				v.wind_dur = float(ev[2])
				v.wind_t = v.wind_dur
				v.marker.scale = Vector3(ev[3], 1, ev[3])
				v.marker.global_position = v.node.global_position + Vector3(0, 0.06, 0)
				v.marker.global_rotation = Vector3(0, atan2(ev[4], ev[5]), 0)
				v.marker.set_instance_shader_parameter("fill", 0.05)
				var cone: float = float(ev[6]) if ev.size() > 6 else Combat.STRIKE_COS
				v.marker.set_instance_shader_parameter("cone_cos", cone)
				v["cone"] = cone
				v["wdir"] = Vector2(ev[4], ev[5])
				v.marker.visible = true
				if cone < 0.9:  # a hit or a slam (a charge just stands and stares down its lane)
					var clip: String = ENEMY_CLIPS[v.kind][1]
					v.ap.play(clip, 0.1, CLIP_SPEED.get(clip, 1.0))
					v.ap.seek(0.0, true)
		"slam":
			var v: Dictionary = enemy_views.get(ev[1], {})
			if not v.is_empty():
				v.wind_t = 0.0
				v.marker.visible = false
			for k in 10:  # a ring of dust where the ground was hit
				var a := TAU * k / 10.0
				_puff(Vector3(ev[2] + cos(a) * ev[4] * 0.8, 0.15, ev[3] + sin(a) * ev[4] * 0.8), Color(0.55, 0.47, 0.36), 8, 0.6)
			shake = maxf(shake, 0.3)
		"boss":
			var bk := -1
			if enemy_views.has(ev[1]):
				bk = enemy_views[ev[1]].kind
			else:
				for k in Combat.KINDS.size():
					if Combat.KINDS[k].get("name", "") == str(ev[2]):
						bk = k
			_say(BOSS_HINTS.get(bk, str(ev[2]) + "!"), 3.5)
		"laptop":  # a laptop (or a chunk of ice, or a boulder) flies from his hand to a red circle on the ground
			var to := Vector3(ev[2], 0, ev[3])
			var from := to
			var bv: Dictionary = enemy_views.get(ev[1], {})
			if not bv.is_empty():
				from = bv.node.position
			var mk := _marker(Color(1.0, 0.12, 0.08, 0.75), -1.0, 0.08)  # an outline from the start, filling as it falls
			mk.top_level = true
			add_child(mk)
			mk.global_position = to + Vector3(0, 0.07, 0)
			mk.scale = Vector3(ev[4], 1, ev[4])
			mk.set_instance_shader_parameter("fill", 0.05)
			var lap := _thrown(str(ev[6]) if ev.size() > 6 else "laptop")
			add_child(lap)
			lap.position = from + Vector3(0, 2.6, 0)
			lob_views.append({"node": lap, "marker": mk, "from": from + Vector3(0, 2.6, 0), "to": to, "t": 0.0, "dur": float(ev[5])})
		"grid":  # the spreadsheet storm: a checkerboard of cells; the bright half blows first, then the rest
			var n: int = ev[5]
			var st: float = ev[4]
			for gi in n:
				for gj in n:
					var p := Vector2(ev[2], ev[3]) + Vector2(gi - (n - 1) / 2.0, gj - (n - 1) / 2.0) * st
					if p.length() > 29.5:
						continue
					var first: bool = (gi + gj) % 2 == 0
					var pm := PlaneMesh.new()
					pm.size = Vector2(st * 0.92, st * 0.92)
					var cm := StandardMaterial3D.new()
					cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
					cm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					cm.albedo_color = Color(1.0, 0.15, 0.1, 0.3)
					var cn := MeshInstance3D.new()
					cn.mesh = pm
					cn.material_override = cm
					cn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					add_child(cn)
					cn.position = Vector3(p.x, 0.07, p.y)
					var dur: float = float(ev[6]) * (1.0 if first else 2.0)
					cell_views.append({"node": cn, "mat": cm, "pos": p, "half": st / 2.0, "t": dur, "dur": dur, "first": first})
		"cell":
			_puff(Vector3(ev[1], 0.3, ev[2]), Color(1.6, 0.5, 0.3), 10, 0.4)
		"chain":  # Ana's shock: a jagged spark from her hand from enemy to enemy
			var cp: PackedFloat32Array = ev[2]
			for k in range(0, cp.size() - 2, 2):
				var a3 := Vector3(cp[k], 1.15, cp[k + 1])
				var b3 := Vector3(cp[k + 2], 1.15, cp[k + 3])
				_streak(a3, b3, Color(1.2, 2.2, 2.8), 0.05, 0.25, true)
				_puff(b3, Color(1.4, 2.2, 2.8), 8, 0.3)
		"land":
			_puff(Vector3(ev[1], 0.3, ev[2]), Color(0.5, 0.5, 0.55), 18, 0.6)
			_puff(Vector3(ev[1], 0.4, ev[2]), Color(0.7, 1.6, 2.4), 12, 0.4)
			shake = maxf(shake, 0.15)
		"line":  # build 19: a boss talks in a speech bubble, and Ash or Ana answers back
			_boss_line(int(ev[1]), str(ev[2]))
		"block":  # straight into a riot shield
			var bv2: Dictionary = enemy_views.get(ev[1], {})
			if not bv2.is_empty():
				var fwd := Vector3(sin(bv2.rot), 0, cos(bv2.rot))
				_puff(bv2.node.position + fwd * 0.6 + Vector3(0, 1.3, 0), Color(1.8, 1.8, 2.2), 8, 0.25)
			if not told_block:
				told_block = true
				_say("Riot shields block hits from the front: go round them, or hold them in vines", 3.5)
		"swing":
			trails.append({"i": int(ev[1]), "dir": Vector2(ev[2], ev[3]), "step": int(ev[4]) if ev.size() > 4 else 0, "t": 0.0})
			if ev.size() > 4 and int(ev[4]) == 2:  # the heavy smash
				var hp3: Vector3 = heroes[ev[1]].position + Vector3(ev[2], 0, ev[3]) * 1.4
				_zone(3.0, hp3, 2.2, 0.35, Color(1.0, 0.75, 0.4, 0.9), Color.WHITE, true)
				_puff(hp3 + Vector3(0, 0.2, 0), Color(0.6, 0.5, 0.38), 14, 0.5)
				shake = maxf(shake, 0.16)
		"bond":
			var bi: int = ev[1]
			_pop(heroes[bi].position + Vector3(0, 2.5, 0), "RAGE!" if ev[2] == "rage" else "Diamond shell!",
				Color(1.0, 0.45, 0.2) if ev[2] == "rage" else Color(0.6, 0.95, 1.0), 80)
			_puff(heroes[bi].position + Vector3(0, 1.0, 0), Color(1.0, 0.4, 0.15) if ev[2] == "rage" else Color(0.7, 0.95, 1.0), 50, 0.8)
			punch = 1.0
			shake = maxf(shake, 0.25)
		"bond_end":
			_puff(heroes[ev[1]].position + Vector3(0, 1.0, 0), Color(0.7, 0.95, 1.0) if ev[1] == Combat.ANA else Color(1.0, 0.5, 0.2), 30, 0.6)
		"heal_dry":
			_pop(heroes[Combat.ANA].position + Vector3(0, 2.3, 0), "Heal empty", Color(0.7, 0.9, 0.75), 46)
		"summon":
			var sv: Dictionary = enemy_views.get(ev[1], {})
			if not sv.is_empty() and SUMMON_LINES.has(sv.kind):
				_say(SUMMON_LINES[sv.kind], 2.0)
		"guard_break":
			_puff(heroes[Combat.ASH].position + Vector3(0, 1.0, 0), Color(0.5, 0.8, 1.0), 40, 0.7)
			_pop(heroes[Combat.ASH].position + Vector3(0, 2.3, 0), "Guard broken!", Color(0.6, 0.85, 1.0), 48)
		"power":
			var hi: int = ev[1]
			var key: String = ev[2]
			var at := Vector3(ev[3], 0, ev[4])
			var r: float = ev[5]
			_pop(heroes[hi].position + Vector3(0, 2.4, 0), Combat.POWERS[key].name + "!", COLORS[hi].lightened(0.35), 60)
			punch = 1.0 if hi == me() else 0.5
			if hi != me() or not autoplay:
				anims[hi].act(POWER_CLIPS[key])
			match key:
				"slam":
					_zone(3.0, at, r + 0.6, 0.5, Color(1.0, 0.82, 0.45, 1.0), Color.WHITE, true)
					for k in 14:
						var ang := TAU * k / 14.0
						_puff(at + Vector3(cos(ang) * r * 0.6, 0.2, sin(ang) * r * 0.6), Color(0.6, 0.5, 0.38), 6, 0.6)
					shake = maxf(shake, 0.4)
				"volley":
					_zone(3.0, at, r + 1.2, 0.9, Color(1, 1, 1, 0.8), Color.WHITE, false)
				"vines":
					_zone(2.0, at, r, float(ev[6]), Color(0.16, 0.5, 0.12, 0.95), Color(0.55, 1.0, 0.3, 1.0), false,
						_ring_parts(meshes.bit, 30, r * 0.85, 0.9, Color(0.35, 1.3, 0.25)))
					_puff(at + Vector3(0, 0.3, 0), Color(0.3, 0.7, 0.2), 30, 0.6)
				"bloom":
					_zone(1.0, at, r, float(ev[6]), Color(1.0, 0.45, 0.72, 0.9), Color(0.55, 1.0, 0.65, 1.0), false,
						_ring_parts(_quad(0.24, plus_mat), 40, r * 0.8, 1.6, Color(0.6, 2.4, 1.0)))
				"dash", "boulder":  # a charge / a boulder rolling down a lane: from (ev5, ev6) to (ev3, ev4)
					var from := Vector3(ev[5], 0, ev[6])
					if key == "dash":
						_streak(from + Vector3(0, 1.0, 0), at + Vector3(0, 1.0, 0), Color(0.6, 1.4, 2.4), 0.4, 0.35, false)
						for k in 6:
							_puff(from.lerp(at, k / 5.0) + Vector3(0, 0.3, 0), Color(0.6, 0.55, 0.5), 5, 0.4)
					else:
						_roll_boulder(from, at)
				"sweep":
					_zone(3.0, at, r, 0.4, Color(1.0, 0.3, 0.3, 1.0), Color(1.0, 0.8, 0.8), true)
				"firewave":
					_zone(3.0, at, r, 0.6, Color(1.0, 0.55, 0.2, 1.0), Color(1.0, 0.9, 0.5), true)
					for k in 16:
						var ang := TAU * k / 16.0
						_puff(at + Vector3(cos(ang) * r * 0.7, 0.4, sin(ang) * r * 0.7), Color(2.2, 0.9, 0.25), 6, 0.5)
				"emp":
					_zone(3.0, at, r, 0.5, Color(0.45, 0.85, 1.0, 1.0), Color.WHITE, true)
					_puff(at + Vector3(0, 1.0, 0), Color(0.8, 1.8, 2.4), 30, 0.4)
				"decoy":  # a glowing copy of Ash that the enemies chase
					var dn := MeshInstance3D.new()
					var dm := CapsuleMesh.new()
					dm.radius = 0.32
					dm.height = 1.7
					dn.mesh = dm
					dn.material_override = _glow_mat(Color(0.25, 0.55, 1.0, 0.45), false)
					add_child(dn)
					dn.position = at + Vector3(0, 0.85, 0)
					var tag := _text3d("Decoy", 40, Color(0.7, 0.85, 1.0))
					dn.add_child(tag)
					tag.position = Vector3(0, 1.2, 0)
					_temp(dn, float(ev[6]))
				"avalanche", "star", "barrage":  # where it will come down
					_zone(3.0, at, r, 0.9, Color(1.0, 0.85, 0.6, 0.8), Color.WHITE, false)
				"icewall":  # a wall of ice across the aim (it melts with a "thaw")
					var wn := _ice_cluster(Vector3(float(ev[5]) * 2.0, 1.6, 0.9), 0.55)
					add_child(wn)
					wn.position = at + Vector3(0, 0.8, 0)
					wn.rotation.y = -float(ev[6])
					walls.append({"node": wn, "pos": Vector2(at.x, at.z)})
					_puff(at + Vector3(0, 0.8, 0), Color(0.8, 0.95, 1.2), 30, 0.6)
				"slowtime":
					_zone(1.0, at, r, float(ev[6]), Color(0.5, 0.6, 1.0, 0.6), Color(0.9, 0.9, 1.0, 1.0), false)
				"spirit":
					for hh in heroes:
						_puff(hh.position + Vector3(0, 1.2, 0), Color(1.0, 0.95, 0.7), 30, 0.7)
		"strike", "cancel":
			var v: Dictionary = enemy_views.get(ev[1], {})
			if not v.is_empty():
				v.wind_t = 0.0
				v.marker.visible = false
		"die":
			# turned humans bleed (G turns it off), animals, ninjas, thieves and monks go up in curse dust,
			# statues crumble, machines spark
			var kd: int = ev[2]
			var big: bool = Combat.KINDS[kd].get("boss", false) or kd in [Combat.RIOT, Combat.BEAR, Combat.GUARDIAN]
			var at := Vector3(ev[3], 0.9, ev[4])
			match KIND_DEATH_FX[kd]:
				0:
					_puff(at, Color(0.45, 0.05, 0.05) if gore else Color(0.42, 0.32, 0.55), 60 if big else 28, 0.9 if big else 0.7)
				1:
					_puff(at, Color(0.6, 0.9, 1.4) if kd == Combat.WRAITH else Color(0.55, 0.3, 0.85), 60 if big else 28, 0.9 if big else 0.7)
				2:
					var sz: float = ENEMY_LOOK[kd][0]
					_puff(at * Vector3(1, sz, 1), Color(0.55, 0.52, 0.47), 70 if big else 36, 1.0)
					_puff(Vector3(at.x, 0.3, at.z), Color(0.35, 0.33, 0.3), 30, 1.3)
				3:
					_puff(at, Color(2.0, 1.5, 0.5), 12, 0.35)
			if big:
				shake = maxf(shake, 0.35)
		"hurt":
			var hi: int = ev[1]
			_number(heroes[hi].position + Vector3(0, 2.1, 0), int(ev[2]) if ev.size() > 2 else 0, Color(1, 0.3, 0.3))
			if hi == Combat.ASH and cocoon.visible:  # the cocoon takes it: it flashes instead of Ash
				var tw := create_tween()
				tw.tween_method(func(v: float): cocoon.set_instance_shader_parameter("hit", v), 1.0, 0.0, 0.3)
				if hi == me():
					shake = maxf(shake, 0.08)
				return
			_flash(flash_mats[hi], Color(1, 0.1, 0.1, 0.6))
			if hi == me():
				shake = 0.18
				hud.hurt()
			if not anims[hi].busy(ATTACK_CLIPS):
				anims[hi].act("Hit_Chest")
		"down":
			if snap.size() and snap[0] == "villain":  # build 18: as him, a fallen hero is good news, not a revive hint
				_say("%s is down" % NAMES[int(ev[1])], 2.0)
			elif ev[1] == Combat.ASH and snap.size() > 27 and int(snap[27]) > 0:
				_say("Ash is down!  Ana: hold E beside him (the one revive of this game)", 3.5)
			elif ev[1] == Combat.ANA:
				_say("Ana is down!", 3.0)
		"revived":
			_say("Ash is back on his feet.  No revive left: don't fall again!", 3.0)
		"gameover":
			shake = 0.35
			_announce("Game over", "Ash fell with no revive left.  Back to the start of %s" % Combat.LEVELS[arena_level].name, 6.0, "warn")
		"campfire":
			_enter_camp()
			saved = Save.reach(arena_level + 1)  # this level is cleared: the next one opens on the title screen
			_announce("Campfire", "You are both healed", 3.0, "good")
			if arena_level < CAMP_TALK.size():  # build 18: the talk plays as speech bubbles over the two of them
				camp_talk = CAMP_TALK[arena_level].duplicate()
				camp_talk_t = -3.4  # build 19: after the "Campfire" ribbon has gone
		"dev":
			_say("DEV: " + String(ev[1]), 2.0)
		"level":
			if is_client():  # build 23 fix: the old campfire snapshot pulled this PC back to the fire (Yash: one of us stayed behind)
				snap_wait = int(ev[1])
				if "--lose-snaps" in Cmdline.args():
					lose_snaps = 30
				if snap.size() > 31:
					snap = snap.duplicate()
					snap[0] = "fight"
					snap[31] = int(ev[1])
			_ensure_arena(int(ev[1]))  # the new map first, so the heroes stand on its spawns
			_exit_camp()
			_announce("Level %d" % (int(ev[1]) + 1), String(ev[2]), 3.5)
			_story_intro(int(ev[1]), true)  # build 20: the journey film (train to Mumbai...) when there is one
		"bolt":
			if enemy_views.has(ev[1]):
				_puff(enemy_views[ev[1]].node.position + Vector3(0, 1.5, 0), Color(0.4, 1.6, 2.0), 6, 0.25)
		"constellation":
			_announce("A new constellation", camp_shape.name, 5.0, "good")
		"pickup":
			_say("+1 potion", 1.0)
		"drink":
			for h in heroes:
				_puff(h.position + Vector3(0, 1.0, 0), Color(1, 0.4, 0.6), 14, 0.5)
				_number(h.position + Vector3(0, 2.1, 0), int(Combat.POTION_HEAL), Color(0.45, 1.0, 0.55))
		"wave":
			_announce("", "Wave %d of %d" % [ev[1], ev[2]], 2.0)
		"stage_clear":
			advancing = true
			_announce("Stage clear", "Next: %s" % ev[2], 4.5, "good")
		"clear":
			_announce("Level clear", CLEAR_LINES[mini(arena_level, CLEAR_LINES.size() - 1)], 4.0, "good")
		"failed":
			_announce("Ana fell", "Restarting the stage...", 3.5, "warn")
		"reset":
			_exit_camp()
			bond_hint = false
			for wv in walls:
				wv.node.queue_free()
			walls.clear()
			if not advancing:  # a new level or a failed stage starts at the gate; the next stage goes on from here
				var i := me()
				heroes[i].position = Vector3(spawns[i].x, 0, spawns[i].y)
				if not net.online and not is_client():
					heroes[other()].position = Vector3(spawns[other()].x, 0, spawns[other()].y)
				anims[i].set_base("Idle")
			advancing = false
			_announce("%s  ·  Stage %d of %d" % [Combat.LEVELS[arena_level].name, int(ev[1]) + 1, _stages().size()], String(ev[2]), 3.0)


## Where a lobbed stone is at time t (0..1) of its flight: out of the hand, up, and down on the target.
static func _arc_point(from: Vector3, to: Vector3, t: float) -> Vector3:
	var flat := Vector3(from.x, 0, from.z).lerp(Vector3(to.x, 0, to.z), t)
	var dist := Vector2(to.x - from.x, to.z - from.z).length()
	return flat + Vector3(0, lerpf(1.4, 0.15, t) + (1.0 + dist * 0.12) * 4.0 * t * (1.0 - t), 0)


func _text3d(text: String, size: int, color: Color) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.outline_size = 8
	l.pixel_size = 0.006
	l.modulate = color
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = false
	return l


## A number that pops up and floats away: damage dealt (light) or taken (red).
func _number(pos: Vector3, amount: int, color: Color) -> void:
	if amount > 0:
		_pop(pos, str(amount), color, 64)


## Text that pops up and floats away (numbers, power names).
func _pop(pos: Vector3, text: String, color: Color, size: int) -> void:
	var l := _text3d(text, size, color)
	add_child(l)
	l.position = pos + Vector3(randf_range(-0.3, 0.3), 0, 0)
	var tw := l.create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y + 0.9, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(l, "modulate:a", 0.0, 0.7).set_delay(0.2)
	tw.tween_property(l, "outline_modulate:a", 0.0, 0.7).set_delay(0.2)
	tw.chain().tween_callback(l.queue_free)


## Everything needed to flash a character a colour for a moment (overlay only while flashing).
func _flash_target(n: Node3D) -> Dictionary:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1, 1, 1, 0)
	return {"mat": mat, "meshes": n.find_children("*", "MeshInstance3D", true, false), "tween": null}


func _flash(f: Dictionary, color: Color) -> void:
	if f.tween and f.tween.is_valid():
		f.tween.kill()
	for m in f.meshes:
		(m as GeometryInstance3D).material_overlay = f.mat
	f.mat.albedo_color = color
	var tw := create_tween()
	tw.tween_property(f.mat, "albedo_color:a", 0.0, 0.22)
	tw.tween_callback(func():
		for m in f.meshes:
			if is_instance_valid(m):
				(m as GeometryInstance3D).material_overlay = null)
	f.tween = tw


# ---------------------------------------------------------------- aim guides on the ground

func _marker(color: Color, cone_cos: float, ring: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = unit_plane
	m.material_override = marker_mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.set_instance_shader_parameter("color", color)
	m.set_instance_shader_parameter("cone_cos", cone_cos)
	m.set_instance_shader_parameter("ring", ring)
	m.set_instance_shader_parameter("fill", 1.0)
	return m


func _build_aim() -> void:
	bar_quad = QuadMesh.new()
	bar_quad.size = Vector2(1.1, 0.14)
	bar_mat = ShaderMaterial.new()
	bar_mat.shader = load("res://shaders/enemy_bar.gdshader")
	unit_plane = PlaneMesh.new()
	unit_plane.size = Vector2(2, 2)
	marker_mat = ShaderMaterial.new()
	marker_mat.shader = load("res://shaders/ground_marker.gdshader")
	line_mat = StandardMaterial3D.new()
	line_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	line_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	line_mat.vertex_color_use_as_albedo = true
	line_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	line_mat.no_depth_test = true
	line_mat.render_priority = 1
	var stick_reach: float = Combat.WEAPONS.stick.reach + 0.35
	aim.cone = _marker(Color(1, 1, 1, 0.35), Combat.WEAPONS.stick.arc, 0.0)
	aim.cone.scale = Vector3(stick_reach, 1, stick_reach)
	aim.ring = _marker(Color(1.0, 0.86, 0.45, 0.9), -1.0, 0.14)
	var splash: float = Combat.WEAPONS.stones.splash
	aim.ring.scale = Vector3(splash, 1, splash)
	fx_mat = ShaderMaterial.new()
	fx_mat.shader = load("res://shaders/fx_ring.gdshader")
	aim.heal = _fx_plane(0.0, Color(0.35, 1.0, 0.55, 0.85), Color(0.85, 1.0, 0.7, 1.0))  # Ana's heal range, animated
	aim.heal.scale = Vector3(Combat.HEAL_RANGE, 1, Combat.HEAL_RANGE)
	plus_mat = StandardMaterial3D.new()
	plus_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	plus_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	plus_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	plus_mat.vertex_color_use_as_albedo = true
	plus_mat.albedo_texture = load("res://assets/ui/plus.svg")
	heal_plus = _ring_parts(_quad(0.2, plus_mat), 26, 0.55, 1.4, Color(0.55, 2.4, 1.0))  # + signs rising off Ash
	add_child(heal_plus)
	tether_mat = StandardMaterial3D.new()
	tether_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tether_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tether_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	tether_mat.vertex_color_use_as_albedo = true
	tether_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	tether = MeshInstance3D.new()
	tether.mesh = ImmediateMesh.new()
	tether.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tether)
	cocoon = MeshInstance3D.new()  # Ash's guard
	var sph := SphereMesh.new()
	sph.radius = 0.78
	sph.height = 1.95
	cocoon.mesh = sph
	cocoon.material_override = ShaderMaterial.new()
	cocoon.material_override.shader = load("res://shaders/cocoon.gdshader")
	cocoon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cocoon.visible = false
	add_child(cocoon)
	shell_mesh = MeshInstance3D.new()  # Ana's diamond shell: a faceted crystal
	var gem := SphereMesh.new()
	gem.radius = 0.72
	gem.height = 1.9
	gem.radial_segments = 7
	gem.rings = 3
	shell_mesh.mesh = gem
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/cocoon.gdshader")
	sm.set_shader_parameter("tint", Color(0.75, 0.95, 1.0))
	shell_mesh.material_override = sm
	shell_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shell_mesh.visible = false
	add_child(shell_mesh)
	rage_parts = _ring_parts(meshes.bit, 40, 0.5, 2.2, Color(2.4, 0.7, 0.15))  # flames off a raging Ash
	add_child(rage_parts)
	rage_ring = _fx_plane(3.0, Color(1.0, 0.35, 0.1, 0.8), Color.WHITE)
	rage_ring.scale = Vector3(1.2, 1, 1.2)
	rage_ring.visible = false
	add_child(rage_ring)
	trail = MeshInstance3D.new()
	trail.mesh = ImmediateMesh.new()
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(trail)
	aim.pull = _marker(Color(0.45, 0.72, 1.0, 0.35), -1.0, 0.012)  # how far his guard pulls enemies
	aim.pull.scale = Vector3(Combat.GUARD_PULL, 1, Combat.GUARD_PULL)
	aim.revive = _marker(Color(1.0, 0.82, 0.4, 0.8), -1.0, 0.0)
	aim.revive.scale = Vector3(Combat.REVIVE_RANGE, 1, Combat.REVIVE_RANGE)
	var line := MeshInstance3D.new()
	line.mesh = ImmediateMesh.new()
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	aim.line = line
	aim.shock = _marker(Color(0.45, 0.9, 1.0, 0.16), 0.7, 0.0)  # the shock's reach when nothing is in it
	aim.shock.scale = Vector3(Combat.WEAPONS.shock.range, 1, Combat.WEAPONS.shock.range)
	aim.fire = _marker(Color(1.0, 0.5, 0.15, 0.3), Combat.WEAPONS.fire.arc, 0.0)  # the flame's reach
	aim.fire.set_instance_shader_parameter("outline", 0.035)  # build 18: a dark edge, so it shows on snow
	aim.fire.scale = Vector3(Combat.WEAPONS.fire.reach, 1, Combat.WEAPONS.fire.reach)
	aim.blast = _marker(Color(1.0, 0.6, 0.2, 0.75), -1.0, 0.1)  # where the rocket bursts, and how wide
	aim.blast.scale = Vector3(Combat.WEAPONS.rocket.explode, 1, Combat.WEAPONS.rocket.explode)
	aim.vhurl = _marker(Color(0.62, 1.0, 0.45, 0.9), -1.0, 0.12)  # build 18: where his boulder lands
	aim.vhurl.scale = Vector3(Combat.VILLAIN_KIT.hurl.r, 1, Combat.VILLAIN_KIT.hurl.r)
	aim.vslam = _marker(Color(0.75, 0.45, 1.0, 0.55), -1.0, 0.05)  # how far his slam reaches
	aim.vslam.scale = Vector3(Combat.VILLAIN_KIT.slam.r, 1, Combat.VILLAIN_KIT.slam.r)
	for k in ["cone", "ring", "heal", "revive", "line", "pull", "shock", "fire", "blast", "vhurl", "vslam"]:
		add_child(aim[k])
		aim[k].visible = false
	for k in 4:
		var t := _marker(Color(1, 1, 1, 0.9), -1.0, 0.2)
		add_child(t)
		t.visible = false
		aim_targets.append(t)
	laser_mat = _glow_mat(Color(2.6, 0.35, 0.3), false)


func _draw_aim() -> void:
	if camp_on or _spirit() == me():  # build 24: a ghost has nothing to aim
		for k in aim:
			aim[k].visible = false
		return
	aim.vhurl.visible = false
	aim.vslam.visible = false
	if snap.size() > 40 and snap[0] == "villain":
		_draw_aim_villain()
		return
	var i := me()
	var h: Node3D = heroes[i]
	var hp := _flat(h.position)
	var w: String = _weapons(i)[mini(weapon_i, _weapons(i).size() - 1)]
	var alive: bool = snap.size() > 7 and snap[0] == "fight" and not _down(i)
	var dir := aim_vec.normalized() if aim_vec.length() > 0.1 else Vector2(sin(h.rotation.y), cos(h.rotation.y))
	var im: ImmediateMesh = aim.line.mesh
	im.clear_surfaces()
	aim.cone.visible = alive and w == "stick"
	aim.ring.visible = alive and w == "stones"
	aim.line.visible = alive and w != "stick" and w != "fire"
	if aim.cone.visible:
		aim.cone.position = h.position + Vector3(0, 0.06, 0)
		aim.cone.rotation.y = atan2(dir.x, dir.y)
		var in_reach := false
		for v in enemy_views.values():
			var to: Vector2 = v.pos - hp
			if to.length() < Combat.WEAPONS.stick.reach + 0.4 and to.normalized().dot(dir) > Combat.WEAPONS.stick.arc:
				in_reach = true
				break
		aim.cone.set_instance_shader_parameter("color", Color(1.0, 0.6, 0.15, 0.6) if in_reach else Color(1, 1, 1, 0.3))
	if w == "stones" and alive:
		var dist := clampf(aim_vec.length(), 1.5, Combat.WEAPONS.stones.range)
		var to3 := Vector3(hp.x + dir.x * dist, 0, hp.y + dir.y * dist)
		aim.ring.position = to3 + Vector3(0, 0.06, 0)
		var pts := PackedVector3Array()
		for k in 25:
			pts.append(_arc_point(h.position, to3, k / 24.0))
		_ribbon(im, pts, dir, 0.055, 0.9, Color(1.0, 0.86, 0.45))  # build 18: a golden arc, like the reference pictures
	elif w == "cards" and alive:
		var pts := PackedVector3Array()
		for k in 2:
			var d: float = lerpf(0.6, Combat.WEAPONS.cards.range, k)
			pts.append(Vector3(hp.x + dir.x * d, 0.07, hp.y + dir.y * d))
		_ribbon(im, pts, dir, 0.06, 0.7)
	for t in aim_targets:
		t.visible = false
	aim.shock.visible = false
	aim.fire.visible = false
	aim.blast.visible = false
	if alive and w in ["fire", "ice", "rocket", "gun"]:
		_draw_aim_hampi(w, hp, dir, im, h)
	if w == "laser" and alive:  # a red sight line to its range; rings under the (up to 3) enemies it will go through
		var lw: Dictionary = Combat.WEAPONS.laser
		var hits := []
		for v in enemy_views.values():
			var to: Vector2 = v.pos - hp
			var along := to.dot(dir)
			if along > 0.0 and along < lw.range and absf(to.cross(dir)) < Combat.KINDS[v.kind].radius + 0.3:
				hits.append([along, v])
		hits.sort_custom(func(a, b): return a[0] < b[0])
		var end_d: float = lw.range if hits.size() < lw.pierce else hits[lw.pierce - 1][0]
		var pts := PackedVector3Array([Vector3(hp.x + dir.x * 0.6, 0.07, hp.y + dir.y * 0.6),
			Vector3(hp.x + dir.x * end_d, 0.07, hp.y + dir.y * end_d)])
		_ribbon(im, pts, dir, 0.045, 0.9, Color(1.0, 0.25, 0.2))
		for k in mini(hits.size(), lw.pierce):
			_target_ring(k, hits[k][1].pos, Combat.KINDS[hits[k][1].kind].radius, Color(1.0, 0.25, 0.2, 0.95))
	elif w == "shock" and alive:  # lock-on: a ring on the first enemy, then the jumps it will make
		var sw: Dictionary = Combat.WEAPONS.shock
		var first: Dictionary = {}
		var best := INF
		for v in enemy_views.values():
			var to: Vector2 = v.pos - hp
			var d := to.length()
			if d < sw.range and (d < 1.0 or to.normalized().dot(dir) > 0.7) and d < best:
				best = d
				first = v
		if first.is_empty():
			aim.shock.visible = true
			aim.shock.position = h.position + Vector3(0, 0.06, 0)
			aim.shock.rotation.y = atan2(dir.x, dir.y)
		else:
			var chain := [first]
			while chain.size() < 1 + sw.chain:
				var nxt: Dictionary = {}
				var nd: float = sw.hop
				for v in enemy_views.values():
					if not (v in chain) and v.pos.distance_to(chain.back().pos) < nd:
						nd = v.pos.distance_to(chain.back().pos)
						nxt = v
				if nxt.is_empty():
					break
				chain.append(nxt)
			var prev: Vector2 = hp
			for k in chain.size():
				var v: Dictionary = chain[k]
				_target_ring(k, v.pos, Combat.KINDS[v.kind].radius, Color(0.5, 0.95, 1.0, 0.95 if k == 0 else 0.6))
				var seg: Vector2 = (v.pos - prev)
				_ribbon(im, PackedVector3Array([Vector3(prev.x, 0.08, prev.y), Vector3(v.pos.x, 0.08, v.pos.y)]),
					seg.normalized(), 0.04 if k == 0 else 0.025, 0.85 if k == 0 else 0.45, Color(0.5, 0.95, 1.0))
				prev = v.pos
	var healing: bool = snap.size() > 16 and bool(snap[16]) and snap[0] == "fight" and not camp_on
	aim.heal.visible = (i == Combat.ANA and heal_on and alive) or healing
	if aim.heal.visible:
		aim.heal.position = heroes[Combat.ANA].position + Vector3(0, 0.05, 0)
	var guarding: bool = snap.size() > 15 and bool(snap[15]) and not _down(Combat.ASH) and snap[0] == "fight"
	aim.pull.visible = guarding
	if guarding and not cocoon.visible:
		cocoon.scale = Vector3.ONE * 0.4  # grows round him
	cocoon.visible = guarding
	if guarding:
		aim.pull.position = heroes[Combat.ASH].position + Vector3(0, 0.07, 0)
		cocoon.position = heroes[Combat.ASH].position + Vector3(0, 0.9, 0)
		cocoon.scale = cocoon.scale.lerp(Vector3.ONE, minf(1.0, get_process_delta_time() * 14.0))
		cocoon.set_instance_shader_parameter("energy", float(snap[19]) if snap.size() > 19 else 1.0)
	if guarding and i == Combat.ASH:  # no attacks while guarding, so no attack guides
		aim.cone.visible = false
		aim.ring.visible = false
		aim.line.visible = false
	aim.revive.visible = _down(Combat.ASH) and snap.size() > 27 and snap[0] == "fight" and int(snap[27]) > 0
	if aim.revive.visible:
		aim.revive.position = heroes[Combat.ASH].position + Vector3(0, 0.05, 0)
		aim.revive.set_instance_shader_parameter("fill", maxf(0.02, float(snap[7])))


## Build 18: pink trumpet-tree petals drifting down over Cubbon Park, around wherever the camera looks.
func _petals_frame() -> void:
	var want := arena_level == 0 and not camp_on and quality != "potato"
	if petals == null:
		if not want:
			return
		petals = CPUParticles3D.new()
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.vertex_color_use_as_albedo = true
		m.albedo_texture = _soft_dot()
		var q := QuadMesh.new()
		q.size = Vector2(0.16, 0.11)
		q.material = m
		petals.mesh = q
		petals.amount = 70
		petals.lifetime = 9.0
		petals.preprocess = 9.0
		petals.local_coords = false
		petals.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		petals.emission_box_extents = Vector3(16, 0.5, 13)
		petals.direction = Vector3(0.4, -1, 0.2)
		petals.spread = 25.0
		petals.initial_velocity_min = 0.4
		petals.initial_velocity_max = 0.9
		petals.gravity = Vector3(0.25, -0.35, 0.1)
		petals.angular_velocity_min = -120.0
		petals.angular_velocity_max = 120.0
		petals.color = Color(1.0, 0.62, 0.82, 0.95)
		petals.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(petals)
	petals.emitting = want
	petals.visible = want
	if want:
		petals.global_position = cam_focus + Vector3(0, 7.0, 0)


## Build 19: Hampi's wind: low streaks of sand blowing east over the ground, and slow dust clouds.
func _sand_frame() -> void:
	var hampi := arena_level == 3 and not camp_on and quality != "potato"
	var storm: bool = hampi and snap.size() > 13 and (int(snap[13]) == 2 or snap[0] in ["choice", "villain", "ending"])
	if sand.is_empty():
		if not hampi:
			return
		for k in 2:
			var p := CPUParticles3D.new()
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
			m.vertex_color_use_as_albedo = true
			m.albedo_texture = _soft_dot()
			var q := QuadMesh.new()
			q.size = Vector2(1.3, 0.045) if k == 0 else Vector2(4.5, 2.2)
			q.material = m
			p.mesh = q
			p.amount = 140 if k == 0 else 26
			p.lifetime = 2.6 if k == 0 else 9.0
			p.preprocess = p.lifetime
			p.local_coords = false
			p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
			p.emission_box_extents = Vector3(24, 0.5, 18) if k == 0 else Vector3(26, 0.6, 20)
			p.direction = Vector3(1, 0.05, 0.12)
			p.spread = 6.0 if k == 0 else 15.0
			p.initial_velocity_min = 6.5 if k == 0 else 1.2
			p.initial_velocity_max = 10.0 if k == 0 else 2.2
			p.gravity = Vector3(0, -0.2, 0) if k == 0 else Vector3.ZERO
			var ramp := Gradient.new()  # fade in and out over each grain's life
			ramp.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
			ramp.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
			p.color_ramp = ramp
			p.color = Color(0.86, 0.66, 0.44, 0.3) if k == 0 else Color(0.85, 0.66, 0.45, 0.14)
			p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(p)
			sand.append(p)
	for k in sand.size():
		var on: bool = hampi and not (storm and k == 1)  # the storm's rain lays the big dust; the streaks stay
		sand[k].emitting = on
		sand[k].visible = on
		if on:
			sand[k].global_position = cam_focus + Vector3(-6.0, 0.45 if k == 0 else 1.1, 0)


## Build 18: Kylian's aim. The thrower sees where the boulder lands (and his slam's reach); the walker
## sees the lane his charge will run down. Bright when the move is ready, faint while it recharges.
func _draw_aim_villain() -> void:
	for k in ["cone", "ring", "heal", "revive", "pull", "shock", "fire", "blast"]:
		aim[k].visible = false
	for t in aim_targets:
		t.visible = false
	var im: ImmediateMesh = aim.line.mesh
	im.clear_surfaces()
	var vv := _villain_view()
	var vs: Array = snap[37]
	if vv.is_empty() or vs.size() < 5 or (snap.size() > 42 and bool(snap[42])):
		aim.line.visible = false
		return
	var cds: PackedFloat32Array = vs[4]
	var vp: Vector2 = vv.pos
	var v3: Vector3 = vv.node.position
	aim.line.visible = true
	if vrole != "move":
		var kit: Dictionary = Combat.VILLAIN_KIT.hurl
		var at := vaim_at
		var land: Vector2 = vp + (at - vp).limit_length(kit.reach)
		var ready := cds[0] <= 0.0
		aim.vhurl.visible = true
		aim.vhurl.position = Vector3(land.x, 0.07, land.y)
		aim.vhurl.set_instance_shader_parameter("color", Color(0.62, 1.0, 0.45, 0.95) if ready else Color(0.62, 1.0, 0.45, 0.35))
		var to3 := Vector3(land.x, 0, land.y)
		var pts := PackedVector3Array()
		for k in 25:
			pts.append(_arc_point(v3 + Vector3(0, 1.5, 0), to3, k / 24.0))
		_ribbon(im, pts, (land - vp).normalized() if land.distance_to(vp) > 0.1 else Vector2.UP, 0.07, 0.9 if ready else 0.35,
			Color(0.62, 1.0, 0.45))
		aim.vslam.visible = true
		aim.vslam.position = v3 + Vector3(0, 0.06, 0)
		aim.vslam.set_instance_shader_parameter("color", Color(0.75, 0.45, 1.0, 0.7) if cds[1] <= 0.0 else Color(0.75, 0.45, 1.0, 0.18))
	if vrole != "attack":
		var kit: Dictionary = Combat.VILLAIN_KIT.charge
		var mv: Vector2 = vmove_dir if vmove_dir.length() > 0.1 else Vector2(sin(vv.node.rotation.y), cos(vv.node.rotation.y))
		mv = mv.normalized()
		var reach: float = kit.len
		var ready := cds[2] <= 0.0
		var a := Vector3(vp.x + mv.x * 0.8, 0.08, vp.y + mv.y * 0.8)
		var b := Vector3(vp.x + mv.x * reach, 0.08, vp.y + mv.y * reach)
		_ribbon(im, PackedVector3Array([a, b]), mv, 0.75, 0.55 if ready else 0.16, Color(0.75, 0.45, 1.0))
		_ribbon(im, PackedVector3Array([b - Vector3(mv.x, 0, mv.y) * 0.25, b]), mv, 0.9, 0.9 if ready else 0.25, Color(1.0, 0.85, 1.0))


## Manali and Hampi weapons (build 17): the flame's cone, the ice fan, the rocket's burst, the gun's spray.
func _draw_aim_hampi(w: String, hp: Vector2, dir: Vector2, im: ImmediateMesh, h: Node3D) -> void:
	var wd: Dictionary = Combat.WEAPONS[w]
	match w:
		"fire":  # the cone it burns, brighter when someone is in it; rings on who will catch fire
			aim.fire.visible = true
			aim.fire.position = h.position + Vector3(0, 0.06, 0)
			aim.fire.rotation.y = atan2(dir.x, dir.y)
			var n := 0
			for v in enemy_views.values():
				var to: Vector2 = v.pos - hp
				if n < aim_targets.size() and to.length() < wd.reach + Combat.KINDS[v.kind].radius and (to.length() < 0.6 or to.normalized().dot(dir) > wd.arc):
					_target_ring(n, v.pos, Combat.KINDS[v.kind].radius, Color(1.0, 0.55, 0.15, 0.9))
					n += 1
			aim.fire.set_instance_shader_parameter("color", Color(0.95, 0.3, 0.02, 0.6) if n > 0 else Color(0.95, 0.42, 0.08, 0.42))
			aim.fire.set_instance_shader_parameter("outline_color", Color(0.45, 0.05, 0.0, 0.95) if n > 0 else Color(0.3, 0.06, 0.02, 0.85))
		"ice":  # three shards fan out; each line ends on the first enemy it meets
			var n := 0
			for k in int(wd.fan):
				var d2 := dir.rotated((k - (wd.fan - 1) / 2.0) * wd.spread)
				var hit := _first_along(hp, d2, wd.range)
				var a := Vector3(hp.x + d2.x * 0.6, 0.07, hp.y + d2.y * 0.6)
				var b := Vector3(hp.x + d2.x * hit[0], 0.07, hp.y + d2.y * hit[0])
				# build 20: on white snow a pale line vanished: a dark ink edge under a deep ice-blue core, and a shard tip
				_ribbon(im, PackedVector3Array([a, b]), d2, 0.1, 0.8, Color(0.04, 0.1, 0.26))
				_ribbon(im, PackedVector3Array([a, b]), d2, 0.045, 1.0, Color(0.2, 0.68, 1.0))
				var tip := Vector3(d2.x, 0, d2.y)
				_ribbon(im, PackedVector3Array([b - tip * 0.45, b, b + tip * 0.35]), d2, 0.16, 1.0, Color(0.06, 0.2, 0.5))
				_ribbon(im, PackedVector3Array([b - tip * 0.32, b, b + tip * 0.22]), d2, 0.08, 1.0, Color(0.55, 0.9, 1.0))
				if not hit[1].is_empty() and n < aim_targets.size():
					_target_ring(n, hit[1].pos, Combat.KINDS[hit[1].kind].radius, Color(0.1, 0.42, 0.95, 1.0))
					n += 1
		"rocket":  # flies straight as far as you aim (build 19); bursts on the first enemy or there; the ring shows the blast
			var hit := _first_along(hp, dir, clampf(aim_vec.length(), 3.0, wd.range))
			var end: Vector2 = hp + dir * float(hit[0])
			_ribbon(im, PackedVector3Array([Vector3(hp.x + dir.x * 0.6, 0.07, hp.y + dir.y * 0.6), Vector3(end.x, 0.07, end.y)]), dir, 0.05, 0.8,
				Color(1.0, 0.6, 0.25))
			aim.blast.visible = true
			aim.blast.position = Vector3(end.x, 0.07, end.y)
			var n := 0
			for v in enemy_views.values():
				if n < aim_targets.size() and v.pos.distance_to(end) < wd.explode + Combat.KINDS[v.kind].radius:
					_target_ring(n, v.pos, Combat.KINDS[v.kind].radius, Color(1.0, 0.6, 0.25, 0.85))
					n += 1
		"gun":  # a stream of light; the faint edges are how far it sprays
			var hit := _first_along(hp, dir, wd.range)
			_ribbon(im, PackedVector3Array([Vector3(hp.x + dir.x * 0.6, 0.07, hp.y + dir.y * 0.6),
				Vector3(hp.x + dir.x * hit[0], 0.07, hp.y + dir.y * hit[0])]), dir, 0.035, 0.85, Color(1.0, 0.95, 0.55))
			for sgn in [-1.0, 1.0]:
				var d2 := dir.rotated(sgn * wd.jitter)
				_ribbon(im, PackedVector3Array([Vector3(hp.x + d2.x * 0.6, 0.07, hp.y + d2.y * 0.6),
					Vector3(hp.x + d2.x * wd.range, 0.07, hp.y + d2.y * wd.range)]), d2, 0.015, 0.3, Color(1.0, 0.95, 0.55))
			if not hit[1].is_empty():
				_target_ring(0, hit[1].pos, Combat.KINDS[hit[1].kind].radius, Color(1.0, 0.95, 0.55, 0.9))


## The first enemy along a line from p: [distance (the full range if none), its view or {}].
func _first_along(p: Vector2, dir: Vector2, reach: float) -> Array:
	var best := reach
	var who: Dictionary = {}
	for v in enemy_views.values():
		var to: Vector2 = v.pos - p
		var along := to.dot(dir)
		if along > 0.0 and along < best and absf(to.cross(dir)) < Combat.KINDS[v.kind].radius + 0.3:
			best = along
			who = v
	return [best, who]


## Healing (link, rising + signs, numbers) and the power zones on the ground.
func _draw_fx(delta: float) -> void:
	_draw_bolts()
	for fi in 2:
		flame_t[fi] = maxf(0.0, flame_t[fi] - delta)
		if flames[fi] != null:
			flames[fi].emitting = flame_t[fi] > 0.0
	for l in lob_views.duplicate():
		l.t += delta
		var f := clampf(l.t / l.dur, 0.0, 1.0)
		l.node.position = l.from.lerp(l.to + Vector3(0, 0.2, 0), f) + Vector3(0, sin(f * PI) * 3.0, 0)
		l.node.rotation = Vector3(l.t * 9.0, l.t * 4.0, 0)
		l.marker.set_instance_shader_parameter("fill", clampf(f, 0.05, 1.0))
		if f >= 1.0:
			l.node.queue_free()
			l.marker.queue_free()
			lob_views.erase(l)
	for cv in cell_views.duplicate():
		cv.t -= delta
		var due: float = cv.t / cv.dur
		var live: bool = cv.first or cv.t < cv.dur * 0.5  # the second half lights up once the first has gone
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 70.0)
		cv.mat.albedo_color = Color(1.0, 0.15 + 0.25 * pulse * (1.0 - due), 0.1, (0.55 + 0.3 * (1.0 - due)) if live else 0.16)
		if cv.t <= 0.0:
			cv.node.queue_free()
			cell_views.erase(cv)
	if not camp_on:
		_fight_talk(delta)
	var healing: bool = snap.size() > 16 and bool(snap[16]) and snap[0] == "fight" and not camp_on
	var ash: Vector3 = heroes[Combat.ASH].position
	var ana: Vector3 = heroes[Combat.ANA].position
	var shell: bool = snap.size() > 22 and bool(snap[22])
	var shell_heal: bool = shell and float(snap[3]) < Combat.HERO_HP[0] and not _down(Combat.ASH)
	shell_mesh.visible = shell
	if shell:
		shell_mesh.position = ana + Vector3(0, 0.9, 0)
		shell_mesh.rotation.y += delta * 0.6
	var raging: bool = snap.size() > 21 and float(snap[21]) > 0.0
	rage_parts.position = ash
	rage_parts.emitting = raging
	rage_ring.visible = raging
	rage_ring.position = ash + Vector3(0, 0.06, 0)
	_draw_trails(delta)
	heal_plus.position = ash
	heal_plus.emitting = healing or shell_heal
	var im: ImmediateMesh = tether.mesh
	im.clear_surfaces()
	if healing or shell_heal:  # a glowing link from Ana's hands to Ash (green heal, white-blue shell)
		var t := Time.get_ticks_msec() / 1000.0
		var a := ana + Vector3(0, 1.15, 0)
		var b := ash + Vector3(0, 1.0, 0)
		var flat := Vector3(b.x - a.x, 0, b.z - a.z)
		var side := Vector3(-flat.z, 0, flat.x).normalized()
		for pass_i in 2:
			var w := 0.2 if pass_i == 0 else 0.06
			var c := Color(0.2, 1.4, 0.5, 0.35) if pass_i == 0 else Color(0.5, 2.6, 0.9, 1.0)
			if shell_heal:
				c = Color(0.5, 1.2, 1.6, 0.35) if pass_i == 0 else Color(1.6, 2.4, 2.8, 1.0)
			im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, tether_mat)
			for k in 25:
				var f := k / 24.0
				var p := a.lerp(b, f) + Vector3(0, sin(f * PI) * 0.45, 0) + side * sin(f * 14.0 - t * 9.0) * 0.06 * sin(f * PI)
				var cc := Color(c, c.a * minf(1.0, sin(f * PI) * 3.0))
				im.surface_set_color(cc)
				im.surface_add_vertex(p - side * w + Vector3(0, w * 0.5, 0))
				im.surface_set_color(cc)
				im.surface_add_vertex(p + side * w - Vector3(0, w * 0.5, 0))
			im.surface_end()
		heal_acc += Combat.HEAL_RATE * delta
		if heal_acc >= Combat.HEAL_RATE and healing:
			heal_acc = 0.0
			sfx.play("heal", ash)
			_pop(ash + Vector3(0, 2.0, 0), "+%d" % int(Combat.HEAL_RATE), Color(0.45, 1.0, 0.55), 56)
	else:
		heal_acc = 0.0
	punch = maxf(0.0, punch - delta * 2.0)
	for z in zones.duplicate():
		z.t += delta
		var k: float = z.t / z.dur
		var life: float
		if z.grow:  # a shock ring racing outwards
			var sc: float = lerpf(0.3, z.r, ease(minf(1.0, k), 0.35))
			z.node.scale = Vector3(sc, 1, sc)
			life = 1.0 - k
		else:
			life = minf(1.0, minf(z.t * 4.0, (z.dur - z.t) * 2.0))
		z.node.set_instance_shader_parameter("life", life)
		if z.parts and z.t > z.dur - 1.2:
			z.parts.emitting = false
		if z.t >= z.dur:
			z.node.queue_free()
			if z.parts:
				z.parts.queue_free()
			zones.erase(z)


## Stick swings leave a bright arc that sweeps across and fades (the smash: wider, warmer).
## Drone bolts: short glowing streaks, flying straight down their lanes.
## A glowing line from a to b that fades out; jagged = a zig-zag spark.
func _streak(a: Vector3, b: Vector3, c: Color, width: float, life: float, jagged: bool) -> void:
	var pts := [a]
	if jagged:
		var side := (b - a).cross(Vector3.UP).normalized()
		for k in range(1, 5):
			pts.append(a.lerp(b, k / 5.0) + side * randf_range(-0.35, 0.35) + Vector3(0, randf_range(-0.2, 0.2), 0))
	pts.append(b)
	var mat := _glow_mat(c, false)
	for k in pts.size() - 1:
		var seg := MeshInstance3D.new()
		var bm := BoxMesh.new()
		var len: float = (pts[k + 1] - pts[k]).length()
		bm.size = Vector3(width, width, maxf(0.01, len))
		seg.mesh = bm
		seg.material_override = mat
		seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(seg)
		seg.position = (pts[k] + pts[k + 1]) / 2.0
		if len > 0.01:
			seg.look_at(pts[k + 1], Vector3.UP if absf((pts[k + 1] - pts[k]).normalized().y) < 0.99 else Vector3.RIGHT)
		var tw := create_tween()
		tw.tween_property(seg, "scale", Vector3(0.1, 0.1, 1.0), life)
		tw.tween_callback(seg.queue_free)


## A thrown laptop: a dark base and an open lid with a glowing blue screen.
func _laptop() -> Node3D:
	var root := Node3D.new()
	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = Color(0.16, 0.17, 0.2)
	body_mat.metallic = 0.5
	body_mat.roughness = 0.35
	var base := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.5, 0.035, 0.36)
	base.mesh = bm
	base.material_override = body_mat
	root.add_child(base)
	var lid := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(0.5, 0.34, 0.025)
	lid.mesh = lm
	lid.material_override = _glow_mat(Color(0.45, 0.9, 1.8), false)
	lid.position = Vector3(0, 0.16, -0.19)
	lid.rotation.x = -0.25
	root.add_child(lid)
	root.scale = Vector3.ONE * 1.3
	return root


func _draw_bolts() -> void:
	var bs: PackedFloat32Array = snap[32] if snap.size() > 32 else PackedFloat32Array()
	var n := bs.size() / 4
	while bolt_views.size() < n:
		var m := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 0.09
		cap.height = 0.8
		m.mesh = cap
		m.material_override = _glow_mat(Color(0.6, 1.8, 2.4), false)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		bolt_views.append(m)
	for i in bolt_views.size():
		var m: MeshInstance3D = bolt_views[i]
		m.visible = i < n
		if i < n:
			var d := Vector3(bs[i * 4 + 2], 0, bs[i * 4 + 3])
			m.basis = Basis.looking_at(d, Vector3.UP) * Basis(Vector3.RIGHT, PI / 2.0)
			m.position = Vector3(bs[i * 4], 1.45, bs[i * 4 + 1])


func _draw_trails(delta: float) -> void:
	var im: ImmediateMesh = trail.mesh
	im.clear_surfaces()
	for tr in trails.duplicate():
		tr.t = minf(tr.t + delta, 0.09) if freeze_trails else tr.t + delta
		if tr.t > 0.26:
			trails.erase(tr)
			continue
		var sc: Dictionary = Combat.STICK_COMBO[tr.step]
		var span: float = acos(clampf(sc.arc, -1.0, 1.0))
		var heavy: bool = tr.step == 2
		var a0: float = atan2(tr.dir.x, tr.dir.y)
		var prog: float = minf(1.0, tr.t / 0.08)
		var fade: float = 1.0 - tr.t / 0.26
		var c := Color(2.4, 1.4, 0.6) if heavy else Color(1.8, 1.7, 1.5)
		var from: float = -span if tr.step != 1 else span  # the backhand sweeps the other way
		var to: float = -from
		var centre: Vector3 = heroes[tr.i].position + Vector3(0, 0.8 if not heavy else 0.4, 0)
		var r_in := 0.6
		var r_out: float = sc.reach
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, tether_mat)
		for k in 21:
			var f := k / 20.0
			var th: float = a0 + lerpf(from, lerpf(from, to, prog), f)
			var d := Vector3(sin(th), 0, cos(th))
			var alpha: float = (0.15 + 0.85 * f) * fade * (0.8 if heavy else 0.6)
			im.surface_set_color(Color(c, 0.0))
			im.surface_add_vertex(centre + d * r_in)
			im.surface_set_color(Color(c, alpha))
			im.surface_add_vertex(centre + d * r_out)
		im.surface_end()


func _fx_plane(style: float, c1: Color, c2: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = unit_plane
	m.material_override = fx_mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.set_instance_shader_parameter("style", style)
	m.set_instance_shader_parameter("color", c1)
	m.set_instance_shader_parameter("color2", c2)
	m.set_instance_shader_parameter("life", 1.0)
	return m


func _quad(size: float, mat: Material) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	q.material = mat
	return q


## Particles rising from a ring on the ground (glowing colour, fading in and out).
func _ring_parts(mesh: Mesh, amount: int, ring: float, height: float, c: Color) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.mesh = mesh
	p.amount = amount
	p.lifetime = 1.3
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = ring
	p.emission_ring_inner_radius = ring * 0.3
	p.emission_ring_height = 0.1
	p.direction = Vector3.UP
	p.spread = 10.0
	p.gravity = Vector3(0, height * 0.5, 0)
	p.initial_velocity_min = height * 0.3
	p.initial_velocity_max = height * 0.7
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.3
	var g := Gradient.new()
	g.set_color(0, Color(c, 0.0))
	g.set_color(1, Color(c, 0.0))
	g.add_point(0.2, Color(c, 1.0))
	g.add_point(0.75, Color(c, 0.8))
	p.color_ramp = g
	p.emitting = false
	return p


func _zone(style: float, at: Vector3, r: float, dur: float, c1: Color, c2: Color, grow: bool, parts: CPUParticles3D = null) -> void:
	var m := _fx_plane(style, c1, c2)
	add_child(m)
	m.position = at + Vector3(0, 0.08, 0)
	m.scale = Vector3(r, 1, r)
	if parts:
		add_child(parts)
		parts.position = at
		parts.emitting = true
	zones.append({"node": m, "t": 0.0, "dur": dur, "r": r, "grow": grow, "parts": parts})


## A flat strip through the points, fading out towards the end.
## A ring under an enemy that an attack will hit (laser: red, shock: cyan).
func _target_ring(k: int, at: Vector2, r: float, c: Color) -> void:
	var t: MeshInstance3D = aim_targets[k]
	t.visible = true
	t.position = Vector3(at.x, 0.07, at.y)
	var s := r + 0.35
	t.scale = Vector3(s, 1, s)
	t.set_instance_shader_parameter("color", c)


func _ribbon(im: ImmediateMesh, pts: PackedVector3Array, dir: Vector2, width: float, alpha: float, tint := Color.WHITE) -> void:
	var side := Vector3(-dir.y, 0, dir.x) * width
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, line_mat)
	for k in pts.size():
		var f := float(k) / maxf(1.0, pts.size() - 1)
		im.surface_set_color(Color(tint.r, tint.g, tint.b, alpha * (1.0 - f * 0.6)))
		im.surface_add_vertex(pts[k] - side)
		im.surface_set_color(Color(tint.r, tint.g, tint.b, alpha * (1.0 - f * 0.6)))
		im.surface_add_vertex(pts[k] + side)
	im.surface_end()


func _puff(pos: Vector3, color: Color, amount: int, life: float) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = amount
	p.lifetime = life
	p.explosiveness = 0.95
	p.mesh = meshes.bit
	p.direction = Vector3.UP
	p.spread = 80.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 4.0
	p.gravity = Vector3(0, -6, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	p.color = color
	add_child(p)
	p.position = pos
	p.emitting = true
	get_tree().create_timer(life + 0.3).timeout.connect(p.queue_free)


# ---------------------------------------------------------------- camera and input

func _camera(delta: float) -> void:
	# Build 18: the camera follows YOUR hero's run and hits (it leans ahead of you), and pulls back just
	# enough to keep both heroes on screen. If you are too far apart even for that, it stays on you.
	var mine: Vector3 = heroes[me()].position
	var pts: Array[Vector3] = [heroes[0].position, heroes[1].position]
	var center: Vector3 = (pts[0] + pts[1]) * 0.5
	var vv := _villain_view()
	if not vv.is_empty():  # a villain ending: the camera is on him and keeps the heroes in view
		mine = vv.node.position
		center = mine.lerp(Vector3(Combat.POTION_AT.x, 0, Combat.POTION_AT.y), 0.2)
		pts.append(mine)
	var dt := maxf(delta, 0.0001)
	var vel := Vector2.ZERO if cam_last == Vector3.ZERO else _flat(mine - cam_last) / dt
	cam_last = mine
	if vel.length() > 12.0:  # a teleport (stage start, campfire), not a run
		vel = Vector2.ZERO
	var want_lead := vel.limit_length(HERO_SPEED) / HERO_SPEED * CAM_LEAD_RUN
	if face_t[me()] > 0.0 and aim_vec.length() > 0.1 and vv.is_empty():
		want_lead += aim_vec.normalized() * CAM_LEAD_HIT
	cam_lead = cam_lead.lerp(want_lead, 1.0 - exp(-2.2 * dt))
	var pitch := cam_pitch
	var wide := 1.0
	if title_on:  # the title: a low, wide view of the place
		pitch = deg_to_rad(22.0)
		wide = 1.9
		center = Vector3(0, 0, 6.0)
	elif intro_t > 0.0:
		intro_t = maxf(0.0, intro_t - delta)
		var k := smoothstep(0.0, 3.0, intro_t)
		pitch = lerpf(cam_pitch, deg_to_rad(22.0), k)
		wide = lerpf(1.0, 1.9, k)
	var off_dir := Vector3(sin(cam_yaw) * cos(pitch), sin(pitch), cos(cam_yaw) * cos(pitch))
	var focus: Vector3 = center + Vector3(cam_lead.x, 0, cam_lead.y)
	var max_d := CAM_DIST * CAM_MAX_ZOOM * wide
	var need := _cam_need(focus, off_dir, pts)
	if need > max_d:  # too far apart to show both: keep your own hero in the middle of the view
		focus = mine.lerp(focus, clampf(max_d / need, 0.0, 1.0) * 0.6) + Vector3(cam_lead.x, 0, cam_lead.y) * 0.5
		need = max_d
	var d := clampf(need, CAM_DIST * wide, max_d) * (1.0 - 0.14 * ease(punch, 0.6))
	if cam_focus == Vector3.ZERO or cam.position == Vector3.ZERO:
		cam_focus = focus
		cam_d = d
	cam_focus = cam_focus.lerp(focus, 1.0 - exp(-5.0 * dt))
	cam_d = lerpf(cam_d, d, 1.0 - exp(-(3.5 if d > cam_d else 1.4) * dt))  # out quickly, back in gently
	shake = maxf(0.0, shake - delta)
	var jitter := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * shake * 0.6
	cam.position = cam_focus + off_dir * cam_d
	cam.look_at(cam_focus + Vector3(0, 1.0, 0) + jitter, Vector3.UP)


## How far back the camera must be (looking at `focus` from `off_dir`) to keep every point inside a
## safe frame: the middle of the screen, clear of the top cards and the bottom bar.
func _cam_need(focus: Vector3, off_dir: Vector3, pts: Array[Vector3]) -> float:
	var f := -off_dir
	var r_ax := f.cross(Vector3.UP).normalized()
	var u_ax := r_ax.cross(f)
	var tan_v := tan(deg_to_rad(cam.fov * 0.5))
	var vp := get_viewport().get_visible_rect().size
	var tan_h := tan_v * (vp.x / maxf(vp.y, 1.0))
	var need := 0.0
	for p in pts:
		var r: Vector3 = p + Vector3(0, 0.9, 0) - (focus + Vector3(0, 1.0, 0))
		var depth_off := r.dot(f)
		need = maxf(need, absf(r.dot(r_ax)) / (tan_h * 0.72) - depth_off)
		need = maxf(need, absf(r.dot(u_ax)) / (tan_v * 0.62) - depth_off)
	return need


func _mouse_ground() -> Vector2:
	var mp := get_viewport().get_mouse_position()
	var o := cam.project_ray_origin(mp)
	var d := cam.project_ray_normal(mp)
	if absf(d.y) < 0.001:
		return Vector2.ZERO
	var t := (1.0 - o.y) / d.y   # aim at chest height
	var hit := o + d * t
	return Vector2(hit.x, hit.z)


func _over_ui() -> bool:
	return hud.over_lobby(get_viewport().get_mouse_position())


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_MIDDLE:
		cam_drag = event.pressed
	if event is InputEventMouseMotion and cam_drag:
		cam_yaw -= event.relative.x * 0.008
		cam_pitch = clampf(cam_pitch + event.relative.y * 0.005, deg_to_rad(22.0), deg_to_rad(72.0))
	if event is InputEventMouseButton and event.pressed and vrole == "":
		var n: int = _weapons(me()).size()
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			weapon_i = (weapon_i + 1) % n
			_update_slots()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			weapon_i = (weapon_i + n - 1) % n
			_update_slots()
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if cut_on:  # build 20: a story cutscene is playing
		if event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_ESCAPE]:
			_cut_skip()
		get_viewport().set_input_as_handled()
		return
	var st: String = String(snap[0]) if snap.size() else ""
	if event.keycode >= KEY_1 and event.keycode <= KEY_6:
		var n: int = event.keycode - KEY_1
		if Input.is_key_pressed(KEY_T) and n < Hud.PHRASES.size():  # the quick-phrase wheel
			_say_phrase(n)
			return
		if st == "choice" and n < Combat.PICKS.size():
			_choose(n)
			return
		if st == "villain" and n < 4:
			return
		if camp_on and _camp_pick(n):
			return
	if event.keycode in [KEY_UP, KEY_RIGHT, KEY_DOWN, KEY_LEFT] and me() == Combat.ANA and snap.size() > 33 \
			and snap[33] is Array and not (snap[33] as Array).is_empty():
		_send_act("pz%d" % [KEY_UP, KEY_RIGHT, KEY_DOWN, KEY_LEFT].find(event.keycode))
		return
	match event.keycode:
		KEY_1, KEY_2, KEY_3, KEY_4:
			var w: int = event.keycode - KEY_1
			if w < _weapons(me()).size():
				weapon_i = w
				_update_slots()
		KEY_Q:
			if me() == Combat.ANA:
				_send_act("drink")
			else:
				_say("Only Ana can use healing potions (they heal you both)", 2.0)
		KEY_ENTER, KEY_KP_ENTER:
			if snap.size() > 28 and snap[0] == "campfire" and int(snap[28]) >= Combat.LANTERNS:
				_send_act("replay")
			elif st == "ending":
				_send_act("replay")
		KEY_G:
			gore = not gore
			_say("Gore on" if gore else "Gore off: curse dust for everyone", 1.5)
		KEY_N:
			sfx.set_muted(not sfx.muted)
			_say("Sound effects off" if sfx.muted else "Sound effects on", 1.5)
		KEY_H: hud.toggle_tips()
		KEY_M:
			music.set_muted(not music.muted)
			Save.set_mute(music.muted)
			_say("Music off" if music.muted else "Music on", 1.5)
		KEY_B:
			if st == "villain":
				_villain_key("skin")
			elif _bond_ready(me()):
				_send_act("bond")
			else:
				_say("Bond power: when %s is under 20%% health, once per level" % NAMES[other()], 2.0)
		KEY_R, KEY_F:
			if st == "villain":
				_villain_key("charge" if event.keycode == KEY_R else "puppets")
			else:
				_use_power(0 if event.keycode == KEY_R else 1, aim_vec)
		KEY_F1: set_quality("high" if quality == "low" else "low")
		KEY_F3:  # build 23 (Yash): locked behind the dev password, in every build
			if dev_unlocked:
				hud.toggle_dev()
			else:
				hud.ask_dev_password()
		KEY_V:
			cam_yaw = 0.0
			cam_pitch = deg_to_rad(48.0)
		KEY_F2:
			curse = fmod(curse + 0.5, 1.5)
			Look.apply(Look.at(Look.PLACES[arena_level], curse), env, sun, lamp_mats)
		KEY_ESCAPE:
			if hud.room.visible:
				hud.show_room(false)
				if paused:
					hud.show_pause(true, _pause_note())
			elif not title_on:
				_pause(not paused)


# ---------------------------------------------------------------- campfire (between levels)

## A quiet night after the level: sit by the fire, hold hands (both hold Space), and every lantern you
## send up becomes a star of the level's constellation. Built once, far from the arena.
func _build_camp() -> void:
	camp = Node3D.new()
	camp.position = CAMP_AT
	add_child(camp)
	var ground := MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	ground.mesh.size = Vector2(90, 90)
	ground.material_override = _camp_mat(Color(0.09, 0.11, 0.07), 0.0)
	camp.add_child(ground)
	var stone := SphereMesh.new()
	stone.radius = 0.16
	stone.height = 0.22
	stone.radial_segments = 8
	stone.rings = 4
	var stone_mat := _camp_mat(Color(0.32, 0.3, 0.3), 0.0)
	for k in 11:
		var a := TAU * k / 11.0
		var s := MeshInstance3D.new()
		s.mesh = stone
		s.material_override = stone_mat
		s.position = Vector3(cos(a) * 0.62, 0.05, sin(a) * 0.62)
		s.rotation.y = a * 3.0
		camp.add_child(s)
	var wood := CylinderMesh.new()
	wood.top_radius = 0.07
	wood.bottom_radius = 0.08
	wood.height = 0.95
	wood.radial_segments = 8
	var wood_mat := _camp_mat(Color(0.3, 0.18, 0.1), 0.0)
	for k in 4:  # the logs lean together like a little tent
		var l := MeshInstance3D.new()
		l.mesh = wood
		l.material_override = wood_mat
		var a := TAU * k / 4.0 + 0.4
		l.position = Vector3(cos(a) * 0.16, 0.24, sin(a) * 0.16)
		l.rotation = Vector3(0, -a, 0)
		l.rotate_object_local(Vector3.FORWARD, 1.05)
		camp.add_child(l)
	var seat := CylinderMesh.new()  # the log the two of them sit on
	seat.top_radius = 0.2
	seat.bottom_radius = 0.22
	seat.height = 2.1
	var sl := MeshInstance3D.new()
	sl.mesh = seat
	sl.material_override = wood_mat
	sl.position = Vector3(0, 0.2, CAMP_SEATS[0].z + 0.12)
	sl.rotation.z = PI / 2.0
	camp.add_child(sl)
	# a ring of dark trees, mostly to the sides so the sky stays open
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 1.6
	cone.height = 5.5
	cone.radial_segments = 7
	var tree_mat := _camp_mat(Color(0.05, 0.08, 0.06), 0.0)
	for k in 16:
		var a := TAU * k / 16.0
		if absf(wrapf(a - 1.5 * PI, -PI, PI)) < 0.55:
			continue  # leave the view to the sky open
		var r := 11.0 + fmod(k * 3.7, 6.0)
		var t := MeshInstance3D.new()
		t.mesh = cone
		t.material_override = tree_mat
		t.position = Vector3(cos(a) * r, 2.75 + fmod(k * 1.3, 1.2), sin(a) * r)
		t.scale = Vector3.ONE * (0.8 + fmod(k * 0.37, 0.5))
		camp.add_child(t)
	# fire: flames, embers and a flickering warm light
	var flame_mat := _glow_mat(Color(1, 1, 1), true)
	flame_mat.vertex_color_use_as_albedo = true
	flame_mat.albedo_texture = _soft_dot()
	var flames := CPUParticles3D.new()
	flames.mesh = _quad(0.44, flame_mat)
	flames.amount = 40
	flames.lifetime = 0.85
	flames.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	flames.emission_sphere_radius = 0.16
	flames.direction = Vector3.UP
	flames.spread = 12.0
	flames.gravity = Vector3(0, 1.4, 0)
	flames.initial_velocity_min = 0.5
	flames.initial_velocity_max = 1.0
	flames.scale_amount_min = 0.6
	flames.scale_amount_max = 1.2
	var sc := Curve.new()
	sc.add_point(Vector2(0, 0.7))
	sc.add_point(Vector2(0.3, 1.0))
	sc.add_point(Vector2(1, 0.15))
	flames.scale_amount_curve = sc
	var g := Gradient.new()
	g.set_color(0, Color(2.2, 1.5, 0.6, 0.0))
	g.set_color(1, Color(0.6, 0.08, 0.02, 0.0))
	g.add_point(0.12, Color(1.5, 0.9, 0.32, 0.75))
	g.add_point(0.55, Color(1.3, 0.38, 0.1, 0.5))
	flames.color_ramp = g
	flames.position = Vector3(0, 0.3, 0)
	camp.add_child(flames)
	var embers := CPUParticles3D.new()
	embers.mesh = _quad(0.05, flame_mat)
	embers.amount = 14
	embers.lifetime = 2.4
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	embers.emission_sphere_radius = 0.2
	embers.direction = Vector3.UP
	embers.spread = 30.0
	embers.gravity = Vector3(0.2, 0.4, 0)
	embers.initial_velocity_min = 0.9
	embers.initial_velocity_max = 1.8
	var ge := Gradient.new()
	ge.set_color(0, Color(2.5, 1.4, 0.5, 1.0))
	ge.set_color(1, Color(1.5, 0.3, 0.1, 0.0))
	embers.color_ramp = ge
	embers.position = Vector3(0, 0.5, 0)
	camp.add_child(embers)
	camp_light = OmniLight3D.new()
	camp_light.light_color = Color(1.0, 0.58, 0.28)
	camp_light.omni_range = 11.0
	camp_light.light_volumetric_fog_energy = 0.25  # build 22: no foggy glow round the campfire
	camp_light.position = Vector3(0, 0.9, 0)
	camp.add_child(camp_light)
	# stars: one MultiMesh of tiny quads on a dome
	var star_mat := _glow_mat(Color(1, 1, 1), false)
	star_mat.vertex_color_use_as_albedo = true
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _quad(1.0, star_mat)
	mm.instance_count = 420
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for k in mm.instance_count:
		var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.04, 1.0), rng.randf_range(-1, 1)).normalized()
		var size := rng.randf_range(0.12, 0.42) * (1.8 if rng.randf() < 0.06 else 1.0)
		var up := Vector3.UP if absf(d.y) < 0.98 else Vector3.FORWARD
		mm.set_instance_transform(k, Transform3D(Basis.looking_at(d, up).scaled(Vector3.ONE * size), d * 95.0))
		var b := rng.randf_range(0.8, 2.2)
		mm.set_instance_color(k, Color(b, b, b * rng.randf_range(1.0, 1.25)))
	var stars := MultiMeshInstance3D.new()
	stars.multimesh = mm
	camp.add_child(stars)
	# what holding hands looks like: a warm light where the hands meet, and motes drifting up
	var glow_mat := _glow_mat(Color(1.5, 1.1, 0.5), false)
	var orb := SphereMesh.new()
	orb.radius = 0.06
	orb.height = 0.12
	for i in 2:
		var o := MeshInstance3D.new()
		o.mesh = orb
		o.material_override = glow_mat
		o.visible = false
		camp.add_child(o)
		camp_glow.append(o)
	camp_motes = _ring_parts(_quad(0.06, flame_mat), 18, 0.12, 2.2, Color(2.4, 1.8, 0.9))
	camp_motes.position = (CAMP_SEATS[0] + CAMP_SEATS[1]) * 0.5 + Vector3(0, 0.55, 0)
	camp.add_child(camp_motes)
	# cosy touches: a little tent, fairy lights, kulhad chai, fireflies, hearts when you hold hands
	var tent_mat := _camp_mat(Color(0.75, 0.42, 0.3), 0.0)
	var tent := MeshInstance3D.new()
	var prism := CylinderMesh.new()
	prism.top_radius = 1.05
	prism.bottom_radius = 1.05
	prism.height = 2.0
	prism.radial_segments = 3
	prism.rings = 1
	tent.mesh = prism
	tent.material_override = tent_mat
	tent.position = Vector3(-3.2, 0.52, -1.4)
	tent.rotation = Vector3(0, 2.73, PI / 2.0)  # its open end faces the fire
	camp.add_child(tent)
	var door := MeshInstance3D.new()  # the warm glow of a lamp inside
	door.mesh = _quad(0.7, null)
	door.material_override = _glow_mat(Color(1.3, 0.75, 0.3, 0.9), false)
	door.position = Vector3(-3.2, 0.35, -1.4) + Vector3(0.92, 0, 0.4) * 1.01
	door.rotation.y = 1.16
	camp.add_child(door)
	var bulb_mat := _glow_mat(Color(1.9, 1.35, 0.6), false)
	var bulb := SphereMesh.new()
	bulb.radius = 0.045
	bulb.height = 0.09
	bulb.radial_segments = 6
	bulb.rings = 3
	var pole := CylinderMesh.new()
	pole.top_radius = 0.03
	pole.bottom_radius = 0.04
	pole.height = 2.2
	var pole_at := Vector3(3.0, 1.1, -2.4)
	var pl := MeshInstance3D.new()
	pl.mesh = pole
	pl.material_override = wood_mat
	pl.position = pole_at
	camp.add_child(pl)
	var a0 := Vector3(-3.2, 1.55, -1.4)
	var a1 := pole_at + Vector3(0, 1.05, 0)
	for k in 22:  # a sagging string of warm bulbs from the tent to the pole
		var t := k / 21.0
		var p := a0.lerp(a1, t) - Vector3(0, sin(t * PI) * 0.55, 0)
		var b := MeshInstance3D.new()
		b.mesh = bulb
		b.material_override = bulb_mat
		b.position = p
		camp.add_child(b)
	var stump := CylinderMesh.new()
	stump.top_radius = 0.17
	stump.bottom_radius = 0.2
	stump.height = 0.36
	var st := MeshInstance3D.new()
	st.mesh = stump
	st.material_override = wood_mat
	st.position = Vector3(0.95, 0.18, 2.1)
	camp.add_child(st)
	var cup := CylinderMesh.new()  # kulhad: little clay chai cups
	cup.top_radius = 0.045
	cup.bottom_radius = 0.032
	cup.height = 0.085
	cup.radial_segments = 10
	var clay := _camp_mat(Color(0.62, 0.3, 0.18), 0.0)
	var steam_mat := _glow_mat(Color(1, 1, 1), true)
	steam_mat.vertex_color_use_as_albedo = true
	steam_mat.albedo_texture = _soft_dot()
	for k in 2:
		var cp := MeshInstance3D.new()
		cp.mesh = cup
		cp.material_override = clay
		cp.position = Vector3(0.9 + k * 0.11, 0.405, 2.08 - k * 0.04)
		camp.add_child(cp)
		var steam := CPUParticles3D.new()
		steam.mesh = _quad(0.09, steam_mat)
		steam.amount = 6
		steam.lifetime = 1.6
		steam.direction = Vector3.UP
		steam.spread = 8.0
		steam.gravity = Vector3(0.05, 0.12, 0)
		steam.initial_velocity_min = 0.12
		steam.initial_velocity_max = 0.2
		steam.scale_amount_min = 0.8
		steam.scale_amount_max = 1.6
		var gs := Gradient.new()
		gs.set_color(0, Color(0.5, 0.45, 0.42, 0.0))
		gs.set_color(1, Color(0.5, 0.45, 0.42, 0.0))
		gs.add_point(0.3, Color(0.5, 0.45, 0.42, 0.35))
		steam.color_ramp = gs
		steam.position = cp.position + Vector3(0, 0.05, 0)
		camp.add_child(steam)
	var flies := CPUParticles3D.new()
	flies.mesh = _quad(0.07, steam_mat)
	flies.amount = 28
	flies.lifetime = 6.0
	flies.preprocess = 6.0
	flies.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	flies.emission_box_extents = Vector3(7, 1.0, 6)
	flies.position = Vector3(0, 1.3, -1.0)
	flies.direction = Vector3.UP
	flies.spread = 180.0
	flies.gravity = Vector3.ZERO
	flies.initial_velocity_min = 0.1
	flies.initial_velocity_max = 0.35
	var gf := Gradient.new()
	gf.set_color(0, Color(1.3, 1.9, 0.5, 0.0))
	gf.set_color(1, Color(1.3, 1.9, 0.5, 0.0))
	gf.add_point(0.25, Color(1.3, 1.9, 0.5, 1.0))
	gf.add_point(0.5, Color(0.5, 0.8, 0.2, 0.2))
	gf.add_point(0.75, Color(1.3, 1.9, 0.5, 1.0))
	flies.color_ramp = gf
	camp.add_child(flies)
	var heart_mat := _glow_mat(Color(1, 1, 1), true)
	heart_mat.vertex_color_use_as_albedo = true
	heart_mat.albedo_texture = load("res://assets/ui/heart.svg")
	camp_hearts = CPUParticles3D.new()
	camp_hearts.mesh = _quad(0.16, heart_mat)
	camp_hearts.amount = 7
	camp_hearts.lifetime = 2.6
	camp_hearts.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	camp_hearts.emission_sphere_radius = 0.15
	camp_hearts.direction = Vector3.UP
	camp_hearts.spread = 20.0
	camp_hearts.gravity = Vector3(0, 0.15, 0)
	camp_hearts.initial_velocity_min = 0.3
	camp_hearts.initial_velocity_max = 0.5
	camp_hearts.scale_amount_min = 0.7
	camp_hearts.scale_amount_max = 1.3
	var gh := Gradient.new()
	gh.set_color(0, Color(1.7, 0.55, 0.8, 0.0))
	gh.set_color(1, Color(1.7, 0.55, 0.8, 0.0))
	gh.add_point(0.15, Color(1.7, 0.55, 0.8, 0.95))
	gh.add_point(0.7, Color(1.5, 0.45, 0.7, 0.7))
	camp_hearts.color_ramp = gh
	camp_hearts.position = (CAMP_SEATS[0] + CAMP_SEATS[1]) * 0.5 + Vector3(0, 1.25, 0)
	camp_hearts.emitting = false
	camp.add_child(camp_hearts)
	camp_star = MeshInstance3D.new()  # a shooting star now and then
	var streak := BoxMesh.new()
	streak.size = Vector3(4.0, 0.06, 0.06)
	camp_star.mesh = streak
	camp_star_mat = _glow_mat(Color(1.8, 1.8, 2.2, 0.0), false)
	camp_star.material_override = camp_star_mat
	camp_star.visible = false
	camp.add_child(camp_star)
	camp_lines = MeshInstance3D.new()
	camp_lines.mesh = ImmediateMesh.new()
	camp_lines_mat = _glow_mat(Color(1.6, 1.3, 0.7, 0.0), false)
	camp_lines.material_override = camp_lines_mat
	camp.add_child(camp_lines)
	camp.visible = false


## A round, soft-edged dot for fire particles.
func _soft_dot() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.35, Color(1, 1, 1, 0.75))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	return t


func _camp_mat(c: Color, emit: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emit
	return m


## Unshaded, additive and not fogged: fire, stars, lanterns and the constellation lines.
func _glow_mat(c: Color, billboard: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = false
	m.disable_fog = true
	m.albedo_color = c
	if billboard:
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	return m


## Where lantern k ends up: a point of the level's constellation, high over the fire.
func _star_point(k: int) -> Vector3:
	var p: Vector2 = camp_shape.pts[k]
	return CAMP_AT + Vector3(p.x * 1.7, 8.5 + p.y * 1.1, -30.0)


func _enter_camp() -> void:
	if camp == null:
		_build_camp()
	camp_on = true
	print("camp: in (level %d)" % arena_level)
	camp_t = 0.0
	if arena_level + 1 < ARENAS.size() and not preloading.has(ARENAS[arena_level + 1]):  # build 23: no long freeze on Enter
		if ResourceLoader.load_threaded_request(ARENAS[arena_level + 1]) == OK:
			preloading[ARENAS[arena_level + 1]] = true
	camp_shape = CONSTELLATIONS[mini(arena_level, CONSTELLATIONS.size() - 1)]
	lines_t = -1.0
	camp.visible = true
	for l in camp_lanterns:
		l.node.queue_free()
	camp_lanterns.clear()
	(camp_lines.mesh as ImmediateMesh).clear_surfaces()
	for i in 2:
		heroes[i].position = CAMP_AT + CAMP_SEATS[i]
		heroes[i].rotation = Vector3(0, PI + (-0.45 if i == Combat.ASH else 0.45), 0)
		anims[i].set_base("Sitting_Idle")
	for t in trails:
		t.t = 0.0
	Look.apply(CAMP_LOOK, env, sun, lamp_mats)
	cam.fov = 55.0
	cam_yaw = 0.0
	camp_orbit = 0.0
	camp_sky = 0.0
	partner_target = {}


func _exit_camp() -> void:
	if not camp_on:
		return
	camp_on = false
	print("camp: out (level %d)" % arena_level)
	camp.visible = false
	hold_on = false
	cam.fov = 50.0
	hud.show_loadout("")
	hud.show_weapon_pick([], [], [], WEAPON_NAMES, me(), "")
	pick_sig = ""
	camp_talk.clear()
	hud.hide_speech()
	_update_slots()
	curse = -1.0  # _draw_stage puts the park's look back
	hud.set_camp(false)
	partner_target = {}
	cam_yaw = 0.0
	for i in 2:
		heroes[i].position = Vector3(spawns[i].x, 0, spawns[i].y)
		heroes[i].rotation.z = 0.0
		anims[i].set_base("Idle")


func _camp_frame(delta: float) -> void:
	camp_t += delta
	var holding := [snap.size() > 30 and bool(snap[29]), snap.size() > 30 and bool(snap[30])]
	var both: bool = holding[0] and holding[1]
	var lit: int = int(snap[28]) if snap.size() > 28 else 0
	# hold Space; a window you are not in holds by itself (one-PC tests), and the solo partner holds with you
	var typing := hud.code_edit.has_focus() or hud.dev_typing()
	var want := autoplay or not get_window().has_focus() or (not typing and Input.is_key_pressed(KEY_SPACE))
	if want != hold_on:
		hold_on = want
		_send_act("hold_on" if hold_on else "hold_off")
	# test runs: once the constellation is done, the host's autoplay presses Enter to travel on
	if autoplay and not is_client() and snap.size() > 28 and int(snap[28]) >= Combat.LANTERNS:
		auto_replay_t += delta
		if auto_replay_t > 4.0:
			auto_replay_t = 0.0
			_send_act("replay")
	if not net.online and not is_client():
		combat.set_hold(other(), hold_on)
	for i in 2:
		heroes[i].position = CAMP_AT + CAMP_SEATS[i]
		# holding hands, they lean in: Ana's head on Ash's shoulder
		var lean := (0.07 if i == Combat.ASH else -0.17) if both else 0.0
		heroes[i].rotation.z = move_toward(heroes[i].rotation.z, lean, delta * 0.25)
		anims[i].set_base("Sitting_Idle")
		anims[i].process(delta)
	camp_hearts.emitting = both
	star_t -= delta
	if star_t <= 0.0:
		star_t = randf_range(9.0, 16.0)
		var from := Vector3(randf_range(-30, 10), randf_range(24, 34), randf_range(-60, -45))
		var to := from + Vector3(randf_range(14, 22), -randf_range(5, 9), 0)
		camp_star.position = from
		camp_star.basis = Basis.looking_at(to - from, Vector3.UP) * Basis(Vector3.UP, PI / 2.0)  # the streak lies along its path
		camp_star.visible = true
		var tw := create_tween()
		tw.tween_property(camp_star, "position", to, 0.8)
		tw.parallel().tween_method(func(a: float): camp_star_mat.albedo_color = Color(1.8, 1.8, 2.2, sin(a * PI)), 0.0, 1.0, 0.8)
		tw.tween_callback(func(): camp_star.visible = false)
	var mid: Vector3 = (CAMP_SEATS[0] + CAMP_SEATS[1]) * 0.5 + Vector3(0, 0.55, 0)  # in the camp's own space
	for i in 2:
		var o: MeshInstance3D = camp_glow[i]
		o.visible = holding[i]
		o.position = mid if both else mid + Vector3(-0.2 if i == Combat.ASH else 0.2, 0, 0)
		o.scale = Vector3.ONE * ((1.0 + 0.15 * sin(camp_t * 5.0)) if both else 0.6)
	camp_motes.emitting = both and lit < Combat.LANTERNS
	camp_light.light_energy = 2.3 + 0.35 * sin(camp_t * 11.0) + 0.25 * sin(camp_t * 6.3 + 1.7) + randf_range(-0.12, 0.12)
	# lanterns drift up and settle as stars (counted from the snapshot, so a late joiner sees them too)
	while camp_lanterns.size() < mini(lit, Combat.LANTERNS):
		_send_lantern(camp_lanterns.size() + 1)
	if lit >= Combat.LANTERNS and lines_t < 0.0:
		lines_t = 0.0
	for l in camp_lanterns:
		l.t = minf(1.0, l.t + delta / 5.0)
		var e := ease(l.t, -1.8)
		var p: Vector3 = l.from.lerp(l.to, e)
		p.x += sin(l.t * TAU + l.phase) * 0.7 * (1.0 - l.t)
		l.node.position = p
		l.node.scale = Vector3.ONE * lerpf(1.0, 3.2, e)
	if lines_t >= 0.0:
		lines_t += delta
		_draw_lines()
	var next_l := mini(arena_level + 1, Combat.LEVELS.size() - 1)
	var all_next := _camp_weapons()
	var taking := all_next.filter(func(x): return not (x in benched))
	while taking.size() > SLOTS:  # 3 slots: the oldest stays by the fire (Ash keeps his stick) unless you pick another
		var drop: String = taking[1] if me() == Combat.ASH else taking[0]
		benched.append(drop)
		taking.erase(drop)
	var fresh := all_next.filter(func(x): return Combat.WEAPONS[x].get("level", 0) == next_l and next_l > arena_level)
	var sig := "%s|%s|%s" % [all_next, taking, next_l]
	if sig != pick_sig:
		pick_sig = sig
		hud.show_weapon_pick(all_next, taking, fresh, WEAPON_NAMES, me(), "Pack for %s   ·   %d / %d" % [Combat.LEVELS[next_l].name, taking.size(), SLOTS],
			"Click a weapon (or press 1-%d) to take it or leave it by the fire" % all_next.size())
	hud.set_camp(true)
	if lit >= Combat.LANTERNS:  # build 19: a card with a glowing Enter key, not a plain line
		hud.set_camp_card(true, "Enter", "Press Enter for the next adventure", "On to %s" % Combat.LEVELS[next_l].name,
			"First stop: %s" % Combat.LEVELS[next_l].stages[0].name)
	else:
		hud.set_camp_card(true, "Space", "Hold hands under the stars", "%s %s   ·   %s %s" % [
			NAMES[0], "is holding on" if holding[0] else "is waiting", NAMES[1], "is holding on" if holding[1] else "is waiting"],
			"Hold Space together    ·    Lanterns  %d / %d" % [lit, Combat.LANTERNS])
	_camp_camera(delta)


func _camp_camera(delta: float) -> void:
	# Build 18: while you pack, the camera circles slowly round the camp, left to right; once you hold
	# hands it settles behind the two of you, looking up at the lanterns and the stars.
	var lit: int = int(snap[28]) if snap.size() > 28 else 0
	var holding: bool = snap.size() > 30 and (bool(snap[29]) or bool(snap[30]))
	# build 23 (Yash): keep circling the whole camp; look up at the sky only while you hold hands
	var to_sky := 1.0 if holding and lit < Combat.LANTERNS else 0.0
	camp_sky = move_toward(camp_sky, to_sky, delta / 2.5)
	if camp_sky < 1.0:
		camp_orbit += delta * CAMP_ORBIT_SPEED * (1.0 - camp_sky)
	var k := ease(camp_sky, -2.0)
	var c := Vector3(0, 0.0, 1.0)
	var orbit_pos := c + Vector3(sin(camp_orbit) * 6.4, 2.3, cos(camp_orbit) * 6.4)
	var orbit_look := c + Vector3(0, 0.75, 0)
	var sway := sin(camp_t * 0.12) * 0.6
	var sky_pos := Vector3(1.4 + sway, 1.3, 5.9)
	var sky_look := Vector3(-0.3 + sway * 0.3, 3.9, -30.0)
	cam.position = CAMP_AT + orbit_pos.lerp(sky_pos, k).rotated(Vector3.UP, cam_yaw)
	cam.look_at(CAMP_AT + orbit_look.lerp(sky_look, k).rotated(Vector3.UP, cam_yaw), Vector3.UP)
	_camp_talk(delta)


## The campfire talk, one line at a time, as a bubble over whoever says it.
## Build 19: a boss line goes into the fight's little conversation queue, with Ash's or Ana's answer after it.
func _boss_line(id: int, text: String) -> void:
	if fight_talk.size() > 2:  # don't let the talk fall behind the fight
		return
	fight_talk.append({"who": 2, "id": id, "text": text})
	var reply: String = REPLIES.get(text, "")
	if reply != "":
		var who := Combat.ASH if reply.begins_with("Ash") else Combat.ANA
		fight_talk.append({"who": who, "id": -1, "text": reply.substr(reply.find(":") + 1).strip_edges()})


func _fight_talk(delta: float) -> void:
	if fight_talk.is_empty():
		if talk_showing:
			hud.hide_speech()
			talk_showing = false
		return
	var line: Dictionary = fight_talk[0]
	fight_talk_t += delta
	var text: String = line.text
	var dur := 2.0 + 0.05 * text.length()
	var head := Vector3.ZERO
	var name := ""
	if line.who == 2:
		var bv: Dictionary = enemy_views.get(line.id, {})
		if not bv.is_empty():
			head = bv.node.position + Vector3(0, 0.45 + 1.9 * float(ENEMY_LOOK[bv.kind][0]), 0)
			name = TALK_NAMES.get(bv.kind, "")
	elif not _down(line.who):
		head = heroes[line.who].position + Vector3(0, 2.0, 0)
	if fight_talk_t >= dur or head == Vector3.ZERO:
		fight_talk.remove_at(0)
		fight_talk_t = -0.3
		hud.hide_speech()
		return
	if fight_talk_t < 0.0:
		return
	var a := clampf(minf(fight_talk_t / 0.2, (dur - fight_talk_t) / 0.3), 0.0, 1.0)
	if cam.is_position_behind(head):
		hud.hide_speech()
		return
	talk_showing = true
	hud.speech(line.who, text, cam.unproject_position(head), a, name)


func _camp_talk(delta: float) -> void:
	if camp_talk.is_empty():
		hud.hide_speech()
		return
	camp_talk_t += delta
	var line: String = camp_talk[0]
	var who := Combat.ASH if line.begins_with("Ash") else Combat.ANA
	var text := line.substr(line.find(":") + 1).strip_edges()
	var dur := 2.4 + 0.055 * text.length()
	if camp_talk_t >= dur:
		camp_talk.remove_at(0)
		camp_talk_t = -0.45  # a breath between lines
		hud.hide_speech()
		return
	if camp_talk_t < 0.0:
		return
	var a := clampf(minf(camp_talk_t / 0.25, (dur - camp_talk_t) / 0.3), 0.0, 1.0)
	var head: Vector3 = heroes[who].position + Vector3(0, 1.3, 0)
	if cam.is_position_behind(head):
		hud.hide_speech()
		return
	hud.speech(who, text, cam.unproject_position(head), a)


func _send_lantern(n: int) -> void:
	var m := MeshInstance3D.new()
	var mat := _glow_mat(Color(1.7, 1.1, 0.45), false)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_texture = _soft_dot()
	m.mesh = _quad(0.55, null)
	m.material_override = mat
	camp.add_child(m)
	var from: Vector3 = CAMP_AT + (CAMP_SEATS[0] + CAMP_SEATS[1]) * 0.5 + Vector3(0, 0.7, 0)
	m.global_position = from
	camp_lanterns.append({"node": m, "t": 0.0, "from": from - CAMP_AT, "to": _star_point(n - 1) - CAMP_AT, "phase": n * 1.3})


## The constellation's lines draw in one by one once the last lantern is up.
func _draw_lines() -> void:
	var im := camp_lines.mesh as ImmediateMesh
	im.clear_surfaces()
	var lines: Array = camp_shape.lines
	var shown := clampf((lines_t - 3.0) / 0.3, 0.0, lines.size() / 2.0)
	if shown <= 0.0:
		return
	camp_lines_mat.albedo_color.a = 0.85
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in int(ceil(shown)):
		var a: Vector3 = _star_point(lines[s * 2]) - CAMP_AT
		var b: Vector3 = _star_point(lines[s * 2 + 1]) - CAMP_AT
		b = a.lerp(b, clampf(shown - s, 0.0, 1.0))
		var side := Vector3(-(b - a).y, (b - a).x, 0).normalized() * 0.07
		for v in [a - side, a + side, b + side, a - side, b + side, b - side]:
			im.surface_add_vertex(v)
	im.surface_end()


# ---------------------------------------------------------------- world (as in the G1 spike)

func _build_world() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_sky_affect = 0.5
	env.glow_enabled = true
	env.glow_hdr_threshold = 1.2
	env.adjustment_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	looks = Looks.new()  # build 21: Yash's graphics list (trees, particles, light...) on every map
	looks.setup(self)
	add_child(looks)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 55.0
	add_child(sun)
	lightning = DirectionalLight3D.new()  # Hampi's storm: a cold flash now and then
	lightning.light_color = Color(0.75, 0.82, 1.0)
	lightning.light_energy = 0.0
	lightning.rotation_degrees = Vector3(-65, 30, 0)
	add_child(lightning)
	cam = Camera3D.new()
	cam.fov = 50.0
	cam.far = 400.0
	add_child(cam)
	cam.current = true


func _load_arena(l: int) -> Dictionary:
	if arena:
		arena.queue_free()
	lamp_mats.clear()
	spawns = []
	arena_level = l
	_dress(l)
	var t_arena0 := Time.get_ticks_msec()
	var res: PackedScene
	if preloading.has(ARENAS[l]):  # build 23: read in the background while the heroes sat at the fire
		preloading.erase(ARENAS[l])
		res = ResourceLoader.load_threaded_get(ARENAS[l]) as PackedScene
	if res == null:
		res = load(ARENAS[l])
	print("timing: map file %d ms" % (Time.get_ticks_msec() - t_arena0))
	arena = res.instantiate()
	Instancing.merge(arena)
	add_child(arena)
	if l == 2:  # build 20: Manali's frozen puddles get the real ice look
		for m in arena.find_children("Ice_*", "MeshInstance3D", true, false):
			(m as MeshInstance3D).material_override = _ice_mat(0.86, 0.0)
	var out := {"gates": [], "colliders": {}, "play": 30.0}
	for n in arena.find_children("*", "Node3D", true, false):
		if not n.has_meta("extras"):
			continue
		var ex: Dictionary = n.get_meta("extras")
		var p: Vector3 = (n as Node3D).global_position
		if n.name.begins_with("GATE_"):
			out.gates.append(Vector2(p.x, p.z))
		elif n.name == "SPAWN_Ash":
			spawns.resize(2)
			spawns[0] = Vector2(p.x, p.z)
		elif n.name == "SPAWN_Ana":
			spawns.resize(2)
			spawns[1] = Vector2(p.x, p.z)
		elif n.name == "COLLIDERS":
			out.colliders = JSON.parse_string(str(ex.data))
		elif n.name == "BOUNDS":
			out.play = float(ex.play)
		elif n.name == "PUZZLE":
			out.puzzle = Vector2(p.x, p.z)
	if spawns.size() < 2 or spawns[0] == null:
		spawns = [Vector2(-0.7, 24), Vector2(0.7, 24)]
	var seen := {}
	for n in arena.find_children("*", "GeometryInstance3D", true, false):
		var mesh: Mesh = null
		if n is MeshInstance3D:
			mesh = n.mesh
		elif n is MultiMeshInstance3D and n.multimesh:
			mesh = n.multimesh.mesh
		if mesh == null:
			continue
		for i in mesh.get_surface_count():
			var mat := mesh.surface_get_material(i)
			if mat is BaseMaterial3D and mat.resource_name.contains("Lamp_Glow") and not seen.has(mat):
				seen[mat] = true
				lamp_mats.append(mat)
	if pools_ready:
		_prefill(l)
	# Mumbai's neon, Manali's lamps, Hampi's torches: a few coloured lights, no shadows (cheap on laptops)
	if l < LEVEL_LIGHTS.size():
		for li in LEVEL_LIGHTS[l]:
			var o := OmniLight3D.new()
			o.position = li[0]
			o.light_color = li[1]
			o.light_energy = li[2]
			o.omni_range = li[3]
			o.shadow_enabled = false
			arena.add_child(o)
	var t_looks := Time.get_ticks_msec()
	if not "--no-looks" in Cmdline.args():  # test hook: the maps as they were before build 21
		looks.dress(arena, l, float(out.play), quality)
	print("timing: arena %d loaded in %d ms, looks %d ms" % [l, t_looks - t_arena0, Time.get_ticks_msec() - t_looks])
	looks.play = float(out.play)
	_update_slots()
	print("arena: %d gates, %d circle + %d box colliders, play %.0f" % [out.gates.size(),
		out.colliders.get("circles", []).size(), out.colliders.get("boxes", []).size(), out.play])
	return out


func _spawn_heroes() -> void:
	for i in 2:
		heroes.append(null)
		hero_aps.append(null)
		anims.append(null)
		flash_mats.append(null)
		_make_hero(i, HERO_PATHS[i], Vector3(spawns[i].x, 0, spawns[i].y), PI)
	worn = 0


## Put hero i in the model at path (an outfit), where the old one stood.
func _make_hero(i: int, path: String, pos: Vector3, rot: float) -> void:
	var h: Node3D = load(path).instantiate()
	add_child(h)
	h.position = pos
	h.rotation.y = rot
	heroes[i] = h
	hero_aps[i] = h.find_child("AnimationPlayer", true, false)
	anims[i] = HeroAnim.make(h)
	flash_mats[i] = _flash_target(h)
	if i == Combat.ASH:  # Ash's stick, held in his right hand
		var sk: Skeleton3D = h.find_child("Skeleton3D", true, false)
		var att := BoneAttachment3D.new()
		att.bone_name = "hand_r"
		sk.add_child(att)
		stick = MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.025
		cyl.bottom_radius = 0.035
		cyl.height = 0.95
		var wood := StandardMaterial3D.new()
		wood.albedo_color = Color(0.42, 0.27, 0.14)
		cyl.material = wood
		(stick as MeshInstance3D).mesh = cyl
		att.add_child(stick)
		stick.position = Vector3(0, 0.08, 0.35)
		stick.rotation_degrees = Vector3(90, 0, 0)


## Each place has its own outfits: swap both heroes' models when the level changes.
func _dress(l: int) -> void:
	if heroes.size() < 2 or heroes[0] == null or worn == l:
		return
	worn = l
	for i in 2:
		var old: Node3D = heroes[i]
		_make_hero(i, OUTFITS[l][i], old.position, old.rotation.y)
		old.queue_free()
	spirit_set = -2  # see-through spirits get set again on the new models
	_set_ghost(-1)


func _make_meshes() -> void:
	var stone := SphereMesh.new()
	stone.radius = 0.09
	stone.height = 0.16
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.55, 0.53, 0.5)
	stone.material = sm
	var card := BoxMesh.new()
	card.size = Vector3(0.2, 0.01, 0.28)
	var cm := StandardMaterial3D.new()
	cm.albedo_color = Color(1, 0.95, 0.9)
	cm.emission_enabled = true
	cm.emission = Color(1.0, 0.25, 0.35)
	cm.emission_energy_multiplier = 1.6
	card.material = cm
	var potion := CylinderMesh.new()
	potion.top_radius = 0.07
	potion.bottom_radius = 0.13
	potion.height = 0.3
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(1.0, 0.35, 0.55)
	pm.emission_enabled = true
	pm.emission = Color(1.0, 0.3, 0.55)
	pm.emission_energy_multiplier = 2.5
	potion.material = pm
	var bit := BoxMesh.new()
	bit.size = Vector3(0.08, 0.08, 0.08)
	var bm := StandardMaterial3D.new()
	bm.vertex_color_use_as_albedo = true
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bit.material = bm
	meshes = {"stone": stone, "card": card, "potion": potion, "bit": bit}


func _pool_add(kind: int) -> void:
	var n: Node3D = load(ENEMY_PATHS[kind]).instantiate()
	add_child(n)
	n.visible = false
	var look: Array = ENEMY_LOOK[kind]
	n.scale = Vector3.ONE * float(look[0])
	var ap: AnimationPlayer = n.find_child("AnimationPlayer", true, false)
	for clip in LOOPED:
		if ap.has_animation(clip):
			ap.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	if look[1] != Color(1, 1, 1) or TINT_STYLE.has(kind):
		_tint(n, look[1], TINT_STYLE.get(kind, ""))
	var marker := _marker(Color(1.0, 0.12, 0.08, 0.75), Combat.STRIKE_COS, 0.0)
	marker.top_level = true
	marker.visible = false
	var flash := _flash_target(n)  # before the bar and potion are added: they never flash
	var bar := MeshInstance3D.new()
	bar.mesh = bar_quad
	bar.material_override = bar_mat
	bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bar.position = Vector3(0, float(look[2]), 0)
	bar.visible = false
	n.add_child(bar)
	var potion := MeshInstance3D.new()
	potion.mesh = meshes.potion
	potion.scale = Vector3.ONE * 0.9
	potion.position = Vector3(0, float(look[2]) + 0.45, 0)
	potion.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	potion.visible = false
	n.add_child(potion)
	pools[kind].append({"node": n, "ap": ap, "kind": kind,
		"pos": Vector2.ZERO, "rot": 0.0, "anim": 0, "t": 0.0, "marker": marker, "wind_t": 0.0, "wind_dur": 1.0,
		"flash": flash, "bar": bar, "potion": potion})
	n.add_child(marker)


## Recolour a zombie-kit model (one tinted copy of each material, shared by the whole pool).
## Bears are the Yeti on a grey copy of its fur, tinted (brown bears, a white alpha); the giant is the suit half turned to stone.
const TINT_STYLE := {11: "grey", 13: "grey", 20: "stone"}
var tints := {}
func _tint(n: Node3D, c: Color, style := "") -> void:
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		for k in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(k)
			if not (src is BaseMaterial3D):
				continue
			var key := "%s/%s/%s" % [src.get_instance_id(), c, style]
			if not tints.has(key):
				var t: BaseMaterial3D = src.duplicate()
				if style == "grey" and t.albedo_texture:
					t.albedo_texture = load("res://assets/characters/yeti_fur_grey.png")
				elif style == "stone":
					t.albedo_color = t.albedo_color.lerp(Color(0.56, 0.53, 0.49), 0.7)
				t.albedo_color = t.albedo_color * c
				tints[key] = t
			mi.set_surface_override_material(k, tints[key])


func _pool_take(kind: int) -> Dictionary:
	if pools[kind].is_empty():
		_pool_add(kind)
	var v: Dictionary = pools[kind].pop_back()
	v.node.visible = true
	return v


func set_quality(q: String) -> void:
	quality = q
	if looks and arena and not "--no-looks" in Cmdline.args():
		looks.dress(arena, arena_level, looks.play, q)
	var vp := get_viewport()
	if q == "low":
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
		vp.scaling_3d_scale = 0.75
		env.ssao_enabled = false
		RenderingServer.directional_shadow_atlas_set_size(2048, true)
	else:
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		vp.scaling_3d_scale = 1.0
		env.ssao_enabled = true
		RenderingServer.directional_shadow_atlas_set_size(4096, true)


static func _flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


# ---------------------------------------------------------------- HUD (see hud.gd)

## The weapons a hero has on this level (the lab's tech only from Mumbai on).
func _weapons(i: int, l := -1) -> Array:
	var lv := arena_level if l < 0 else l
	var all: Array = ALL_WEAPONS[i].filter(func(w): return Combat.WEAPONS[w].get("level", 0) <= lv)
	var ws: Array = all.filter(func(w): return i != me() or not (w in benched))  # your campfire pick
	while ws.size() > SLOTS:  # 3 slots: the oldest goes first (Ash keeps his stick) if nothing was left at the fire
		ws.remove_at(1 if i == Combat.ASH else 0)
	return ws if not ws.is_empty() else [all[0]]


## The computer's weapon: the stick up close (Ash), otherwise its best ranged one (fire only when in reach).
func _ai_weapon(i: int, dist: float) -> String:
	var ws := _weapons(i)
	if i == Combat.ASH and dist < 2.3 and "stick" in ws:
		return "stick"
	for w in AI_RANGED[i]:
		if w in ws and (w != "fire" or dist < float(Combat.WEAPONS.fire.reach)):
			return w
	return ws[-1]


func _update_slots() -> void:
	if hud == null:
		return
	if vrole != "":  # build 18 fix: in a villain ending the bar is HIS (a wheel scroll used to swap in Ash's
		return       # weapons, and the freed tiles then crashed the game)
	weapon_i = mini(weapon_i, _weapons(me()).size() - 1)
	hud.set_slots(_weapons(me()), weapon_i, WEAPON_NAMES, me(), arena_level)


func _say(text: String, t: float, kind := "") -> void:
	hud.say(text, t, kind)


## Build 19: a big moment gets the ribbon (stage, wave, clear, game over) instead of a plain line.
func _announce(kicker: String, title: String, t: float, kind := "") -> void:
	hud.announce(kicker, title, t, kind)


# ---------------------------------------------------------------- story, puzzles, the final choice (build 16)

## Fill the enemy pools for a level's kinds (and the ones its bosses call in), so nothing loads mid-fight.
func _prefill(l: int) -> void:
	var kinds := {}
	for st in Combat.LEVELS[l].stages:
		for wd in st.waves:
			for k in Combat.wave_kinds(wd):
				kinds[k] = true
	for k in kinds.keys():
		if Combat.KINDS[k].has("summon_kind"):
			kinds[Combat.KINDS[k].summon_kind] = true
	for k in kinds:
		while pools[k].size() < int(ENEMY_LOOK[k][3]):
			_pool_add(k)


func _build_story_props() -> void:
	ice_block = _ice_cluster(Vector3(1.3, 1.9, 1.3), 0.42)  # build 20: a crystal of real-looking ice
	ice_block.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ice_block.visible = false
	add_child(ice_block)
	for i in 2:
		var sh := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 1.0
		sm.height = 2.0
		sh.mesh = sm
		sh.material_override = _glow_mat(Color(1.0, 0.9, 0.55, 0.22), false)
		sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sh.visible = false
		add_child(sh)
		shields.append(sh)
	puzzle_ring = _marker(Color(0.4, 1.0, 0.8, 0.8), -1.0, 0.08)
	puzzle_ring.top_level = true
	puzzle_ring.visible = false
	puzzle_ring.scale = Vector3(Combat.PUZZLE_RANGE, 1, Combat.PUZZLE_RANGE)
	puzzle_ring.set_instance_shader_parameter("fill", 0.15)
	add_child(puzzle_ring)
	puzzle_tag = _text3d("", 64, Color(0.75, 1.0, 0.9))
	puzzle_tag.no_depth_test = true
	puzzle_tag.visible = false
	add_child(puzzle_tag)


## A story card when a level starts: where you are, and how you got here.
func _story_intro(l: int, film := false) -> void:
	var card := func() -> void:
		if hud != null and l < STORY_INTRO.size():
			hud.show_story(STORY_INTRO[l][0], STORY_INTRO[l][1], 6.5)
			intro_t = INTRO_SHOT  # build 18: open wide and low over the place (its landmarks), then settle in
	if film and CUT_LEVEL.has(l) and _play_cut(CUT_LEVEL[l], card):
		return  # build 20: the film first, then the level's card
	card.call()


## Build 20: the host starts the level's story on both PCs together (the opening film on a new game).
@rpc("authority", "reliable", "call_local")
func _open_story(l: int, film: bool) -> void:
	_story_intro(l, film)


func _hint(key: String, text: String, t: float) -> void:
	if not told.has(key):
		told[key] = true
		_say(text, t)


func _temp(n: Node, life: float) -> void:
	get_tree().create_timer(life).timeout.connect(n.queue_free)


func _pinned() -> int:
	return int(snap[34]) if snap.size() > 34 else -1


func _spirit() -> int:
	return int(snap[38]) if snap.size() > 38 else -1


## The final choice: 1-4 or a button. Each player answers in secret; solo, it counts for you both.
func _choose(pick: int) -> void:
	if snap.size() > 35 and snap[0] == "choice" and not bool(snap[35][me()]):
		hud.mark_pick(pick)
		sfx.play("pz_lock", null, 0.8)
		_send_act("pick%d" % pick)


func _say_phrase(k: int) -> void:
	if net.online:
		_phrase.rpc(me(), k)
	else:
		_phrase(me(), k)


@rpc("any_peer", "reliable", "call_local")
func _phrase(i: int, k: int) -> void:
	if i < 0 or i > 1 or k < 0 or k >= Hud.PHRASES.size():
		return
	_pop(heroes[i].position + Vector3(0, 2.8, 0), Hud.PHRASES[k], COLORS[i].lightened(0.45), 58)
	sfx.play("pickup", heroes[i].position, 1.3)


## The campfire weapon pick: 1-5 (or a click) takes a weapon along or leaves it at the fire. 3 slots, at least 1.
func _camp_pick(n: int) -> bool:
	var all_next := _camp_weapons()
	if n >= all_next.size():
		return false
	_toggle_weapon(all_next[n])
	return true


func _camp_weapons() -> Array:
	var next_l := mini(arena_level + 1, Combat.LEVELS.size() - 1)
	return ALL_WEAPONS[me()].filter(func(w): return Combat.WEAPONS[w].get("level", 0) <= next_l)


func _toggle_weapon(w: String) -> void:
	if not camp_on:
		return
	var all_next := _camp_weapons()
	var taking := all_next.filter(func(x): return not (x in benched))
	if w in benched:
		if taking.size() >= SLOTS:
			_say("%d slots: leave one first" % SLOTS, 1.8)
			return
		benched.erase(w)
	elif taking.size() > 1:
		benched.append(w)
	_say("%s %s" % [WEAPON_NAMES[w], "stays at the campfire" if w in benched else "comes along"], 1.6)
	sfx.play("pickup", null, 0.9 if w in benched else 1.2)
	pick_sig = ""


func _villain_view() -> Dictionary:
	if snap.size() < 38 or snap[0] != "villain" or not (snap[37] is Array) or (snap[37] as Array).is_empty():
		return {}
	return enemy_views.get(int(snap[37][0]), {})


## A villain ending: the game moves the heroes (positions in the snapshot); the players are him.
## Ash's PC walks him (WASD), Ana's PC hurls boulders (left click); solo, you do both.
func _villain_frame(delta: float) -> void:
	var hp: PackedFloat32Array = snap[40]
	var vv := _villain_view()
	var vpos: Vector2 = vv.pos if not vv.is_empty() else Vector2.ZERO
	for i in 2:
		var h: Node3D = heroes[i]
		var want := Vector3(hp[i * 2], 0, hp[i * 2 + 1])
		var moving := h.position.distance_to(want) > 0.04
		h.position = h.position.lerp(want, minf(1.0, 12.0 * delta))
		var to := vpos - _flat(h.position)
		h.rotation.y = lerp_angle(h.rotation.y, atan2(to.x, to.y), minf(1.0, 10.0 * delta))
		var a: HeroAnim = anims[i]
		if _down(i):
			a.set_base("Death01")
		elif moving and i != ghost_of:
			a.set_base("Jog_Fwd")
		else:
			a.set_base("Idle")
		a.process(delta)
	var role := "both" if not net.online else ("attack" if me() == Combat.ASH else "move")
	if role != vrole:
		vrole = role
		hud.set_villain_slots(role)
	var vs: Array = snap[37]
	if vs.size() > 4:
		hud.update_villain(vs[4])
	vfire_cd = maxf(0.0, vfire_cd - delta)
	var move := Vector2.ZERO
	var fire := false
	var slam := false
	var at := Vector2.ZERO
	var keys: Array = []
	if autoplay or not get_window().has_focus():  # test runs: walk to the goal, throw at the nearest hero, use his moves
		var near := Vector2(hp[0], hp[1]) if _down(Combat.ANA) or (not _down(Combat.ASH) and vpos.distance_to(Vector2(hp[0], hp[1])) < vpos.distance_to(Vector2(hp[2], hp[3]))) else Vector2(hp[2], hp[3])
		var goal: Vector2 = Combat.POTION_AT if not vs.is_empty() and vs[1] == "potion" else near
		if vpos.distance_to(goal) > 0.8:
			move = (goal - vpos).normalized()
		fire = vpos.distance_to(near) < 13.0
		at = near
		slam = vpos.distance_to(near) < 4.0
		if vpos.distance_to(near) < 8.0 and vpos.distance_to(near) > 4.0:
			keys.append("charge")
		keys.append("puppets")
		if vs.size() > 3 and float(vs[3]) < 0.6:
			keys.append("skin")
	elif not hud.code_edit.has_focus():
		var d3 := Vector3(float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)), 0,
			float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W))).rotated(Vector3.UP, cam_yaw)
		move = Vector2(d3.x, d3.z)
		fire = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not _over_ui()
		slam = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and not _over_ui()
		at = _mouse_ground()
	vmove_dir = move if move.length() > 0.1 else vmove_dir
	vaim_at = at
	if role == "attack":
		move = Vector2.ZERO
		keys.clear()
	elif role == "move":
		fire = false
		slam = false
	if not is_client():
		if role != "attack":
			combat.villain_move(move)
		if fire:
			combat.villain_power("hurl", at)
		if slam:
			combat.villain_power("slam")
		for k in keys:
			combat.villain_power(k)
	else:
		if role != "attack":
			_vmove.rpc_id(1, move.x, move.y)
		elif vfire_cd <= 0.0 and (fire or slam):  # build 18: the partner can be his thrower too
			vfire_cd = 0.15
			if slam:
				_send_act("vpow_slam")
			else:
				_send_act("vpow_hurl", at)
		for k in keys:
			_villain_key(k)


## His legs' moves (R charge, F puppets, B stone skin): this PC's if it walks him (or plays him alone).
func _villain_key(k: String) -> void:
	if vrole == "attack":
		_say("Your partner has his R, F and B moves. You throw (mouse)", 2.0)
		return
	if is_client():
		if vfire_cd <= 0.0:
			vfire_cd = 0.2
			_send_act("vpow_" + k)
	else:
		combat.villain_power(k)


@rpc("any_peer", "unreliable_ordered")
func _vmove(dx: float, dz: float) -> void:
	if not is_client():
		combat.villain_move(Vector2(dx, dz))


# ---------------------------------------------------------------- build 17: pause, main menu

func _frozen() -> bool:
	return paused or cut_on or (hud.room.visible and not net.online)


func _pause_note() -> String:
	return "Paused for you both. Either of you can resume." if net.online else "The game waits for you."


## Esc: stop the game; together, it stops on both PCs and either player can resume.
func _pause(on: bool) -> void:
	if net.online:
		_net_pause.rpc(on, me())
	else:
		_net_pause(on, me())


@rpc("any_peer", "reliable", "call_local")
func _net_pause(on: bool, who: int) -> void:
	paused = on
	hud.show_pause(on, ("%s paused the game. Either of you can resume." % NAMES[clampi(who, 0, 1)]) if net.online else _pause_note())
	if not on:
		hud.show_room(false)
	for k in ["heal_off", "guard_off", "revive_off"]:  # let go of held abilities
		_send_act(k)
	heal_on = false
	guard_on = false
	revive_on = false


func _main_menu() -> void:
	if net.online or net.rtc != null:
		multiplayer.multiplayer_peer = null
	to_title = true
	get_tree().reload_current_scene()


# ---------------------------------------------------------------- build 17: the final choice, the boss's drops

const CHOICE_LINE := "He is on his knees in the rain. \"One life ends this. Choose... and choose the same, or I win.\""

## The final choice: the camera comes down close to the two of them, the world greys and slows, a heartbeat.
func _choice_frame(delta: float, on: bool) -> void:
	var sat := 0.42 if on else -1.0
	if on:
		choice_cam = minf(1.0, choice_cam + delta / 5.0)
		env.adjustment_enabled = true
		env.adjustment_saturation = lerpf(env.adjustment_saturation, sat, minf(1.0, delta * 1.5))
		env.adjustment_contrast = lerpf(env.adjustment_contrast, 1.12, minf(1.0, delta * 1.5))
		if weather:
			weather.speed_scale = lerpf(weather.speed_scale, 0.12, minf(1.0, delta * 2.0))
		for i in 2:  # they turn to each other
			var to: Vector3 = heroes[1 - i].position - heroes[i].position
			heroes[i].rotation.y = lerp_angle(heroes[i].rotation.y, atan2(to.x, to.z), minf(1.0, delta * 3.0))
		beat_t -= delta
		if beat_t <= 0.0:
			beat_t = 1.15
			sfx.play("thud", null, 0.45, 2.0)
			get_tree().create_timer(0.2).timeout.connect(func(): sfx.play("thud", null, 0.5, -2.0))
		_choice_camera(delta)
	elif choice_cam > 0.0:
		choice_cam = 0.0
		if choice_light:
			choice_light.visible = false
		env.adjustment_saturation = 1.0
		env.adjustment_contrast = 1.0
		curse = -1.0  # _draw_stage puts the place's own look back
		if weather:
			weather.speed_scale = 1.0


func _choice_camera(delta: float) -> void:
	var a: Vector3 = heroes[0].position
	var b: Vector3 = heroes[1].position
	var mid := (a + b) * 0.5
	var side := Vector3(b.x - a.x, 0, b.z - a.z)
	side = side.normalized() if side.length() > 0.1 else Vector3.RIGHT
	var fwd := side.cross(Vector3.UP)
	for v in enemy_views.values():  # behind them, on his knees: the camera looks past them at him
		if Combat.KINDS[v.kind].get("boss", false):
			var aw: Vector3 = mid - v.node.position
			aw.y = 0.0
			if aw.length() > 0.5:
				fwd = aw.normalized()
	var e := ease(choice_cam, -2.2)
	var want := mid + fwd * lerpf(9.0, 3.6, e) + fwd.cross(Vector3.UP) * lerpf(0.0, 0.7, e) + Vector3(0, lerpf(5.5, 1.5, e), 0)
	cam.position = cam.position.lerp(want, minf(1.0, 2.5 * delta))
	cam.look_at(mid - fwd * 2.0 + Vector3(0, lerpf(0.9, 1.35, e), 0), Vector3.UP)
	if choice_light == null:
		choice_light = OmniLight3D.new()
		choice_light.light_color = Color(1.0, 0.78, 0.55)
		choice_light.omni_range = 7.0
		choice_light.shadow_enabled = false
		add_child(choice_light)
	choice_light.visible = true
	choice_light.position = mid + fwd * 2.2 + Vector3(0, 2.4, 0)
	choice_light.light_energy = lerpf(0.0, 3.0, e)


## The boss's drops: a beam of light, the weapon's icon turning above it, its name.
func _draw_loot() -> void:
	var lt: Array = snap[41] if snap.size() > 41 and snap[41] is Array else []
	if lt.size() != loot_views.size():
		for n in loot_views:
			n.queue_free()
		loot_views.clear()
		for i in lt.size():
			loot_views.append(_make_loot(String(lt[i][0]), i))
	var t := Time.get_ticks_msec() / 1000.0
	for i in lt.size():
		var n: Node3D = loot_views[i]
		n.visible = not bool(lt[i][3]) and snap[0] == "loot" and not camp_on
		n.position = Vector3(lt[i][1], 0, lt[i][2])
		var icon: Node3D = n.get_child(1)
		icon.position.y = 1.3 + 0.18 * sin(t * 2.2 + i)


func _make_loot(w: String, i: int) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	var beam := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.28
	cyl.bottom_radius = 0.55
	cyl.height = 7.0
	beam.mesh = cyl
	beam.position.y = 3.5
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bm.albedo_color = Color(COLORS[i].lightened(0.3), 0.22)
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam.material_override = bm
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(beam)
	var icon := Sprite3D.new()
	icon.texture = load(Hud.ICONS.get(w, Hud.ICONS.potion))
	icon.pixel_size = 0.012
	icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	icon.shaded = false
	icon.modulate = Color(1.6, 1.5, 1.2)
	icon.no_depth_test = true
	n.add_child(icon)
	var tag := _text3d("%s\nfor %s" % [WEAPON_NAMES.get(w, w), NAMES[i]], 40, COLORS[i].lightened(0.45))
	tag.position.y = 2.3
	n.add_child(tag)
	var ring := _fx_plane(0.0, Color(COLORS[i].lightened(0.3), 0.8), Color.WHITE)
	ring.scale = Vector3(Combat.LOOT_RANGE, 1, Combat.LOOT_RANGE)
	ring.position.y = 0.06
	n.add_child(ring)
	var light := OmniLight3D.new()
	light.light_color = COLORS[i].lightened(0.4)
	light.light_energy = 2.5
	light.omni_range = 5.0
	light.position.y = 1.4
	n.add_child(light)
	return n


## Per frame: the puzzle ring, the pinned hero's ice, the choice and ending cards, spirits, shields, weather.
func _draw_story(delta: float) -> void:
	if snap.size() < 41:
		return
	var st := String(snap[0])
	var pz: Array = snap[33] if snap[33] is Array else []
	if pz.is_empty() or camp_on:
		puzzle_ring.visible = false
		puzzle_tag.visible = false
		hud.show_puzzle("")
	else:
		var pp := Vector3(pz[1], 0.07, pz[2])
		puzzle_ring.visible = true
		puzzle_ring.global_position = pp
		puzzle_ring.set_instance_shader_parameter("fill", 0.15 + 0.1 * sin(Time.get_ticks_msec() / 200.0))
		var seq: Array = pz[3]
		var parts := []
		for k in seq.size():
			parts.append("✓" if k < int(pz[4]) else ("[%s]" % Hud.ARROWS[int(seq[k])] if k == int(pz[4]) else Hud.ARROWS[int(seq[k])]))
		puzzle_tag.visible = true
		puzzle_tag.text = " ".join(parts)
		puzzle_tag.global_position = pp + Vector3(0, 2.9, 0)
		var lock := "Lock %d of %d" % [int(pz[5]) + 1, Combat.PUZZLE_LOCKS]
		if me() == Combat.ANA:
			hud.show_puzzle("%s  ·  %s\nStand in the ring and press the arrow keys:   %s" % [Combat.PUZZLES.get(pz[0], ""), lock, " ".join(parts)])
		else:
			hud.show_puzzle("%s  ·  %s\nGuard Ana while she works" % [Combat.PUZZLES.get(pz[0], ""), lock])
	var pin := _pinned()
	ice_block.visible = pin >= 0 and st == "fight" and not camp_on
	if ice_block.visible:
		ice_block.global_position = heroes[pin].position + Vector3(0, 0.9, 0)
	# the final choice: in secret, both players lock one answer
	var locked: bool = snap[35] is Array and bool(snap[35][me()])
	var picked: Array = snap[35] if snap[35] is Array else [false, false]
	hud.choice_frame(st == "choice" and not camp_on, picked, me(), CHOICE_LINE + ("\nChoose in secret, keys 1-4 or click." +
		(" Playing solo: your answer counts for you both." if not net.online else "")), not net.online, delta)
	_choice_frame(delta, (st == "choice" or bool(snap[42] if snap.size() > 42 else false)) and not camp_on)
	_draw_loot()
	if st != "villain" and vrole != "":
		vrole = ""
		hud.clear_villain_slots()
		_update_slots()
	if st == "ending" and autoplay and "--another" in Cmdline.args() and not another_sent:
		another_t += delta  # test hook: "Play another ending" a few seconds into the credits
		if another_t > 4.0:
			another_sent = true
			hud.another_ending.emit()
	if st == "choice" and autoplay and not locked:
		auto_pick_t += delta
		if auto_pick_t > 2.0 and not "--no-pick" in Cmdline.args():  # --no-pick: test pictures of the choice cards
			auto_pick_t = 0.0
			_choose(auto_pick)
	var vs: Array = snap[37] if snap[37] is Array else []
	if st == "villain" and not vs.is_empty():
		hud.show_goal("YOU ARE KYLIAN  ·  %s  ·  %d%%" % [GOAL_TEXT.get(vs[1], ""), int(float(vs[2]) * 100.0)])
	else:
		hud.show_goal("")
	var ek := String(snap[36])
	if st == "ending" and ek != ending_shown and ENDINGS.has(ek):
		ending_shown = ek  # build 19: the ending's words over the darkening scene, then the credits roll
		var roll := func() -> void:
			hud.show_credits(ENDINGS[ek][0], ENDINGS[ek][1] + "\n\nThe other answers lead to other endings.", Save.see_ending(ek))
		if not (CUT_ENDING.has(ek) and _play_cut(CUT_ENDING[ek], roll)):  # build 21: the ending's film first
			roll.call()
		fight_talk.clear()
	elif st != "ending" and ending_shown != "":
		ending_shown = ""
		hud.hide_credits()
	# the sacrificed hero (build 20): the body falls where they stood; they walk on as a glowing spirit
	_ghost_frame(delta, _spirit())
	var sh: Array = snap[39] if snap[39] is Array else [0.0, 0.0]
	for i in 2:
		shields[i].visible = float(sh[i]) > 0.0 and not camp_on
		if shields[i].visible:
			shields[i].global_position = heroes[i].position + Vector3(0, 1.0, 0)
	hud.show_phrases(Input.is_key_pressed(KEY_T) and not hud.code_edit.has_focus() and not title_on)
	_weather(delta, st)
	var amb := []
	if camp_on:
		amb.append("amb_fire")
	elif not title_on:
		if arena_level == 2:  # build 20: no crowd noise under Mumbai's fights (Yash)
			amb.append("amb_wind")
		if weather_kind == "rain":
			amb.append("amb_rain")
	if not music.held:  # paused: the loops hold where they are
		sfx.ambience(amb)


## Manali: snow all the time. Hampi: rain and lightning in the last stage and the finale.
func _weather(delta: float, st: String) -> void:
	var want := ""
	if not camp_on and not title_on:
		if arena_level == 2:
			want = "snow"
		elif arena_level == 3 and (int(snap[13]) == 2 or st in ["choice", "villain", "ending"]):
			want = "rain"
	if want != weather_kind:
		weather_kind = want
		if weather:
			weather.queue_free()
			weather = null
		if want != "":
			weather = _make_weather(want)
	if weather:
		weather.global_position = (heroes[0].position + heroes[1].position) * 0.5 + Vector3(0, 13.0 if want == "snow" else 11.0, 0)
	flash_t = maxf(0.0, flash_t - delta)
	if want == "rain":
		bolt_t -= delta
		if bolt_t <= 0.0:
			bolt_t = randf_range(5.0, 11.0)
			flash_t = 0.3
			get_tree().create_timer(randf_range(0.3, 1.2)).timeout.connect(func(): sfx.play("thunder", null, randf_range(0.85, 1.05)))
	lightning.light_energy = 0.0 if flash_t <= 0.0 else (3.5 if fmod(flash_t, 0.12) > 0.05 else 1.2) * flash_t / 0.3


func _make_weather(kind: String) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(24, 1, 24)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var q := QuadMesh.new()
	if kind == "snow":
		p.amount = 1400
		p.lifetime = 7.0
		m.direction = Vector3(0.3, -1, 0.1)
		m.spread = 20.0
		m.initial_velocity_min = 1.0
		m.initial_velocity_max = 2.2
		m.gravity = Vector3(0.7, -1.3, 0.25)
		m.scale_min = 0.6
		m.scale_max = 1.4
		q.size = Vector2(0.09, 0.09)
		mat.albedo_color = Color(1, 1, 1, 0.9)
		mat.albedo_texture = _soft_dot()
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	else:
		p.amount = 2200
		p.lifetime = 0.8
		m.direction = Vector3(0.08, -1, 0)
		m.spread = 3.0
		m.initial_velocity_min = 22.0
		m.initial_velocity_max = 26.0
		m.gravity = Vector3(0, -9.8, 0)
		q.size = Vector2(0.025, 0.7)
		mat.albedo_color = Color(0.72, 0.8, 0.95, 0.38)
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	p.preprocess = p.lifetime
	q.material = mat
	p.process_material = m
	p.draw_pass_1 = q
	p.local_coords = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-30, -20, -30), Vector3(60, 40, 60))
	add_child(p)
	return p


func _shot_node(weapon: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var looks := {"laser": [0.07, 1.1, Color(2.4, 0.35, 0.3)], "ice": [0.09, 0.7, Color(0.6, 1.6, 2.4)],
		"gun": [0.05, 0.55, Color(2.6, 2.3, 1.1)], "rocket": [0.14, 0.8, Color(2.2, 0.9, 0.3)]}
	if not looks.has(weapon):
		m.mesh = meshes.card
		return m
	var cap := CapsuleMesh.new()
	cap.radius = looks[weapon][0]
	cap.height = looks[weapon][1]
	m.mesh = cap
	if weapon == "laser":
		m.material_override = laser_mat
	else:
		if not meshes.has("mat_" + weapon):
			meshes["mat_" + weapon] = _glow_mat(looks[weapon][2], false)
		m.material_override = meshes["mat_" + weapon]
	return m


func _lob_node(weapon: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	match weapon:
		"avalanche":
			var sb := SphereMesh.new()
			sb.radius = 0.55
			sb.height = 1.1
			var sm := StandardMaterial3D.new()
			sm.albedo_color = Color(0.95, 0.97, 1.0)
			sb.material = sm
			m.mesh = sb
		"star":
			var st := SphereMesh.new()
			st.radius = 0.35
			st.height = 0.7
			m.mesh = st
			m.material_override = _glow_mat(Color(2.6, 2.4, 1.5), false)
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		"rocket_lob":
			return _shot_node("rocket")
		_:
			m.mesh = meshes.stone
	return m


## What a boss throws: a laptop (the IT manager), a chunk of ice (the suit), a boulder (the giant, and you as him).
func _thrown(look: String) -> Node3D:
	if look == "laptop":
		return _laptop()
	var m := MeshInstance3D.new()
	if look == "ice":
		var b := BoxMesh.new()
		b.size = Vector3(0.55, 0.45, 0.5)
		m.mesh = b
		m.material_override = _glow_mat(Color(0.5, 0.85, 1.4, 0.8), false)
	else:
		var r := SphereMesh.new()
		r.radius = 0.5
		r.height = 0.9
		var rm := StandardMaterial3D.new()
		rm.albedo_color = Color(0.5, 0.46, 0.42)
		rm.roughness = 1.0
		r.material = rm
		m.mesh = r
	return m


## Ash's boulder power: a rock that rolls down the lane.
func _roll_boulder(from: Vector3, to: Vector3) -> void:
	var b: MeshInstance3D = _thrown("rock") as MeshInstance3D
	b.scale = Vector3.ONE * 1.8
	add_child(b)
	b.position = from + Vector3(0, 0.9, 0)
	var tw := create_tween()
	tw.tween_property(b, "position", to + Vector3(0, 0.9, 0), 0.55)
	tw.parallel().tween_property(b, "rotation:x", -12.0, 0.55)
	tw.tween_callback(b.queue_free)
	for k in 5:
		_puff(from.lerp(to, k / 4.0) + Vector3(0, 0.2, 0), Color(0.55, 0.5, 0.42), 6, 0.6)
	shake = maxf(shake, 0.2)


## The curse fire: a short cone of flame from the hero's hands, kept alive while the button is held.
func _flame(i: int, d: Vector2) -> void:
	if flames[i] == null:
		var p := CPUParticles3D.new()
		p.amount = 70
		p.lifetime = 0.45
		p.local_coords = false
		var fm := _glow_mat(Color(1, 1, 1), true)  # build 18: soft round flames, mixed (not added) so they show on snow
		fm.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
		fm.vertex_color_use_as_albedo = true
		fm.albedo_texture = _soft_dot()
		p.mesh = _quad(0.5, fm)
		var g := Gradient.new()
		g.set_color(0, Color(1.0, 0.95, 0.55, 1.0))
		g.set_color(1, Color(0.35, 0.06, 0.02, 0.0))
		g.add_point(0.25, Color(1.0, 0.62, 0.12, 0.95))
		g.add_point(0.6, Color(0.9, 0.22, 0.03, 0.75))
		p.color_ramp = g
		p.direction = Vector3(0, 0, -1)
		p.spread = 16.0
		p.initial_velocity_min = 7.0
		p.initial_velocity_max = 10.5
		p.gravity = Vector3(0, 2.0, 0)
		p.scale_amount_min = 0.5
		p.scale_amount_max = 1.5
		var c := Curve.new()
		c.add_point(Vector2(0, 0.5))
		c.add_point(Vector2(0.3, 1.0))
		c.add_point(Vector2(1, 0.0))
		p.scale_amount_curve = c
		add_child(p)
		flames[i] = p
	flame_t[i] = 0.22
	var f: CPUParticles3D = flames[i]
	var d3 := Vector3(d.x, 0, d.y).normalized()
	f.global_position = heroes[i].position + d3 * 0.55 + Vector3(0, 1.1, 0)
	f.global_basis = Basis.looking_at(d3, Vector3.UP)
	f.emitting = true


# ---------------------------------------------------------------- test helpers

func _outfit_lineup() -> void:
	combat.dev("god")
	var base := _flat(heroes[0].position) + Vector2(-3.9, 6.0)
	lineup_cam = Vector3(base.x + 3.9, 0, base.y)
	hud.root.visible = false
	for l in 4:
		for i in 2:
			var h: Node3D = load(OUTFITS[l][i]).instantiate()
			add_child(h)
			h.position = Vector3(base.x + l * 2.3 + i * 0.95, 0, base.y)
			h.rotation.y = PI * 0.0 + 0.0
			h.look_at(h.position + Vector3(0, 0, 1), Vector3.UP, true)
			(h.find_child("AnimationPlayer", true, false) as AnimationPlayer).play("Idle")
			var tag := _text3d(["Cubbon", "Mumbai", "Manali", "Hampi"][l], 40, Color.WHITE)
			tag.position = Vector3(0, 2.0, 0)
			if i == 0:
				h.add_child(tag)


func _lineup() -> void:
	combat.god = true
	force_heal = true
	for k in range(Combat.TREKKER, Combat.GIANT + 1):
		var n := k - Combat.TREKKER
		var id := combat.spawn(k, Vector2(-6.5 + (n % 6) * 2.6, spawns[0].y - 2.5 - 4.5 * float(n / 6)))
		combat.enemies[id].stun = 999.0
	await get_tree().create_timer(1.0).timeout
	hud.show_story("", "", 0.01)
	for v in enemy_views.values():
		var tag := _text3d(Combat.KIND_NAMES[v.kind], 40, Color.WHITE)
		tag.no_depth_test = true
		v.node.add_child(tag)
		tag.position = Vector3(0, 0.5 / float(ENEMY_LOOK[v.kind][0]), 0)
		tag.scale = Vector3.ONE / float(ENEMY_LOOK[v.kind][0])


func _auto_code() -> void:
	for arg in Cmdline.args():
		if arg.begins_with("--code-file=") and net.is_host and net.code != "":
			var f := FileAccess.open(arg.trim_prefix("--code-file="), FileAccess.WRITE)
			f.store_string(net.code)
			f.close()


func _auto_join(path: String) -> void:
	while not FileAccess.file_exists(path):
		await get_tree().create_timer(0.5).timeout
	await get_tree().create_timer(0.5).timeout
	net.join(FileAccess.get_file_as_string(path))


## --shot=out.png [--shot-after=8]: save one frame after a few seconds of play, then quit
func _shoot(path: String) -> void:
	var wait := 8.0
	for arg in Cmdline.args():
		if arg.begins_with("--shot-after="):
			wait = float(arg.trim_prefix("--shot-after="))
	var args := Cmdline.args()
	if "--shot-boss" in args:  # wait for the brute first, then the usual wait
		while not enemy_views.values().any(func(v): return Combat.KINDS[v.kind].get("boss", false)):
			await get_tree().process_frame
	await get_tree().create_timer(wait).timeout
	for arg in args:  # build 20: --shot-cut=N waits for N seconds into a cutscene
		if arg.begins_with("--shot-cut="):
			while not (cut_on and cut_t >= float(arg.trim_prefix("--shot-cut="))):
				await get_tree().process_frame
	for arg in args:  # build 19: --shot-credits=N waits for N seconds into the credits; --shot-talk for a boss bubble
		if arg.begins_with("--shot-credits="):
			while hud.credits_t < float(arg.trim_prefix("--shot-credits=")):
				await get_tree().process_frame
			if "--jump-credits" in args:  # build 23: straight to the end card, as the Jump button does
				hud._jump_credits()
				await get_tree().create_timer(1.5).timeout
	for arg in args:  # build 19: --shot-at=x,z puts both heroes there for a picture of that corner
		if arg.begins_with("--shot-at="):
			var xz := arg.trim_prefix("--shot-at=").split(",")
			for i in 2:
				heroes[i].position = Vector3(float(xz[0]) + i * 1.4, 0, float(xz[1]))
				combat.set_hero_pos(i, _flat(heroes[i].position))
			cam_focus = heroes[0].position
			await get_tree().create_timer(2.0).timeout
	if "--shot-ghost" in args:  # build 23: a close picture of the spirit (after the final choice)
		while not (ghost_of >= 0 and spirit_age > Combat.REVEAL_TIME + 9.0):  # after the story card
			await get_tree().process_frame
		if not "--shot-wide" in args:
			shot_close = heroes[ghost_of]
		await get_tree().create_timer(1.0).timeout
	if "--shot-choice" in args:  # build 24: the final choice cards
		while not (snap.size() and String(snap[0]) == "choice"):
			await get_tree().process_frame
		await get_tree().create_timer(3.0).timeout
	if "--shot-talk" in args:
		while not (talk_showing and not fight_talk.is_empty() and fight_talk_t > 0.4):
			await get_tree().process_frame
	if "--shot-tips" in args:
		hud.toggle_tips()
	if "--shot-dev" in args:  # the dev panel open and the camera turned, for a picture
		hud.toggle_dev()
		cam_yaw = 0.9
		await get_tree().create_timer(1.0).timeout
	if "--shot-guard" in args:
		force_guard = true
		await get_tree().create_timer(0.6).timeout
	if "--shot-bond" in args:  # rage and the diamond shell at once, for a picture
		combat.heroes[Combat.ANA].hp = 15.0
		combat.bond(Combat.ASH)
		combat.heroes[Combat.ASH].hp = 25.0
		combat.bond(Combat.ANA)
		combat.heroes[Combat.ANA].hp = 80.0
		await get_tree().create_timer(1.0).timeout
		freeze_trails = true
		combat.heroes[Combat.ASH].cool = 0.0
		combat.heroes[Combat.ASH].swing = 1
		combat.heroes[Combat.ASH].swing_t = 1.0
		combat.act(Combat.ASH, "stick", aim_vec if aim_vec.length() > 0.1 else Vector2(0, -1))
		await get_tree().process_frame
	if "--shot-fx" in args:  # healing link, a bloom and a vine trap, all at once, for a picture
		autoplay = false
		combat.heroes[Combat.ASH].hp = 80.0
		heroes[Combat.ANA].position = heroes[Combat.ASH].position + Vector3(2.6, 0, 1.4)
		combat.set_hero_pos(Combat.ANA, _flat(heroes[Combat.ANA].position))
		combat.heroes[Combat.ANA].meter = 100.0
		combat.power(Combat.ANA, 1, Vector2.ZERO)
		combat.power(Combat.ANA, 0, Vector2(-4.5, -3.5))
		force_heal = true
		await get_tree().create_timer(1.2).timeout
	if "--shot-laptop" in args:  # the manager throws at Ash while a riot brute and a ninja close in, for a picture
		for id in combat.enemies:
			var e: Dictionary = combat.enemies[id]
			if e.kind == Combat.MANAGER:
				e.pos = combat.heroes[Combat.ASH].pos + Vector2(-2.5, -8.0)
				e.throw_t = 0.0
				e.summon_t = 99.0
				if "--shot-grid" in args:
					e.grid_t = 0.0
					e.throw_t = 99.0
					e.charge_cool = 99.0
					e.wind = 0.0
					e.dash = 0.0
		for kk in [Combat.RIOT, Combat.NINJA]:
			var nid := combat.spawn(kk, combat.heroes[Combat.ASH].pos + (Vector2(3.0, -3.2) if kk == Combat.RIOT else Vector2(4.5, 0.5)))
			combat.enemies[nid].wp = false
		await get_tree().create_timer(1.0).timeout
	if "--shot-drone" in args:  # bring a lab drone in front of Ash and let it fire, for a picture
		for id in combat.enemies:
			var e: Dictionary = combat.enemies[id]
			if e.kind == Combat.DRONE:
				e.wp = false
				e.pos = combat.heroes[Combat.ASH].pos + Vector2(4.5, -6.5)
				e.cool = 0.0
				break
		await get_tree().create_timer(1.25).timeout
	if "--shot-aim" in args:  # three enemies in a line: the laser sight (or, with --shot-ana, the shock lock-on)
		if "--shot-ana" in args:
			view_as = Combat.ANA
		var hp: Vector2 = combat.heroes[me()].pos
		for k in 3:
			var nid := combat.spawn([Combat.COMMUTER, Combat.COMMUTER, Combat.TREKKER, Combat.MONK][arena_level], hp + Vector2(0.4 * k + (1.2 if k == 2 else 0.0), -3.6 - 2.7 * k))
			combat.enemies[nid].wp = false
			combat.enemies[nid].stun = 99.0
		shot_aim = Vector2(0.12, -1.0)
		weapon_i = _weapons(me()).size() - 1
		_update_slots()
		await get_tree().create_timer(0.8).timeout
		combat.heroes[me()].cool = 0.0
		combat.act(me(), _weapons(me()).back(), shot_aim)
		await get_tree().create_timer(0.09).timeout
	if "--shot-windup" in Cmdline.args():  # show a long wind-up marker on the first enemy
		for id in enemy_views:
			var v: Dictionary = enemy_views[id]
			enemy_views.erase(id)  # a frozen copy placed in front of Ash, for the picture only
			v.node.position = heroes[0].position + Vector3(1.5, 0, -1.2)
			v.node.rotation.y = atan2(-1.5, 1.2)
			_fx(["windup", -1, 30.0, 1.85, -0.78, 0.62])
			v.marker.scale = Vector3(1.85, 1, 1.85)
			v.marker.global_position = v.node.position + Vector3(0, 0.06, 0)
			v.marker.global_rotation = Vector3(0, atan2(-0.78, 0.62), 0)
			v.marker.set_instance_shader_parameter("fill", 0.6)
			v.marker.visible = true
			v.bar.set_instance_shader_parameter("value", 0.55)
			v.bar.visible = true
			v.potion.visible = true
			break
		for f in 3:
			await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit()


# ---------------------------------------------------------------- build 20: story cutscenes (videos made in Blender)

## The cave trap, from the cutscene thread: one video for each hero who can be caught.
const CUT_TRAP := "res://assets/cutscenes/manali_trap_ana.ogv"  # build 21: only Ana is ever caught
## Films from the cutscene thread that start a level: the opening walk (a new game) and the train to Mumbai.
## A missing file means the level's story card shows instead, so they start playing once the files exist.
const CUT_LEVEL := {0: "res://assets/cutscenes/cubbon_morning.ogv", 1: "res://assets/cutscenes/train_to_mumbai.ogv",
	2: "res://assets/cutscenes/bus_to_manali.ogv", 3: "res://assets/cutscenes/portal_to_hampi.ogv"}
## Build 21: the finale films. The choice film plays the first time the giant falls to his knees (not on a replay);
## an ending's film plays when that ending is reached, before its words and the credits.
const CUT_CHOICE := "res://assets/cutscenes/final_choice.ogv"
const CUT_SACRIFICE := "res://assets/cutscenes/sacrifice_%s.ogv"  # after a matching He stays / She stays
const CUT_ENDING := {"good_ash": "res://assets/cutscenes/ending_ash_dies.ogv",
	"good_ana": "res://assets/cutscenes/ending_ana_dies.ogv",
	"villain_puppet": "res://assets/cutscenes/ending_puppets.ogv",
	"villain_kill": "res://assets/cutscenes/ending_both_die.ogv"}
var choice_film_seen := false
const CUT_SPARE := 8.0  # seconds past the video's end before the fight goes on anyway

var cut_on := false             # a cutscene is playing: the fight, the music and both heroes wait
var cut_t := 0.0
var cut_len := 60.0
var cut_done: Array = [false, false]  # who has watched to the end or skipped; it goes on when both have
var cut_after := Callable()     # what to show when it ends (the story card)


## Plays a video full screen on this PC. False when this build has no such video (then the caller
## shows its story card instead). Both PCs get the same event, so both start it together.
## Build 25: the Hampi finale films ship in a "films" folder beside the game (their own download, because one zip
## of everything is over the size the project folder takes). A film there wins over the one inside the game.
var film_dirs: Array = []  # build 26: where the films download landed (looked up once)

func _film_dirs() -> Array:
	if film_dirs.is_empty():
		# build 26 (Yash): Windows' "Extract all" puts the films one or two folders deeper
		# (YouOrMe-finale-films/films/), so look there too: the game folder, each folder in it, and their "films".
		var root := OS.get_executable_path().get_base_dir()
		film_dirs = [root.path_join("films"), root]
		for d in DirAccess.get_directories_at(root):
			film_dirs.append(root.path_join(d).path_join("films"))
			film_dirs.append(root.path_join(d))
	return film_dirs


func _film(path: String) -> VideoStream:
	var ext := ""
	for d: String in _film_dirs():
		if FileAccess.file_exists(d.path_join(path.get_file())):
			ext = d.path_join(path.get_file())
			break
	if ext != "":
		var s := VideoStreamTheora.new()
		s.file = ext
		print("film from the films folder: ", path.get_file())
		return s
	if ResourceLoader.exists(path):
		return load(path) as VideoStream
	return null


func _play_cut(path: String, after: Callable) -> bool:
	if "--no-cuts" in Cmdline.args():
		return false
	var t_cut := Time.get_ticks_msec()
	var stream := _film(path)
	if stream == null:
		return false
	cut_on = true
	cut_t = 0.0
	cut_done = [false, false]
	cut_after = after
	hud.show_cutscene(stream)
	cut_len = hud.cut_video.get_stream_length()
	if cut_len <= 0.0:
		cut_len = 60.0
	for k in ["heal_off", "guard_off", "revive_off"]:  # let go of held abilities, as the pause does
		_send_act(k)
	heal_on = false
	guard_on = false
	revive_on = false
	print("cutscene: ", path.get_file(), " ", snappedf(cut_len, 0.1), " s (started in %d ms)" % (Time.get_ticks_msec() - t_cut))
	return true


func _cut_frame(delta: float) -> void:
	cut_t += delta
	if autoplay and cut_t > 3.0 and not cut_done[me()] and not _shot_waits_cut():
		_cut_skip()  # tests don't sit through the film
	if cut_t > cut_len + CUT_SPARE or (cut_done[me()] and not net.online):
		_cut_end()  # the partner left, or never answered


func _shot_waits_cut() -> bool:
	for arg in Cmdline.args():
		if arg.begins_with("--shot-cut="):
			return true
	return false


## This player has seen enough (the video ended, or Enter / Space / Esc).
func _cut_skip() -> void:
	if not cut_on or cut_done[me()]:
		return
	if net.online:
		_cut_mark.rpc(me())
	else:
		_cut_mark(me())


@rpc("any_peer", "reliable", "call_local")
func _cut_mark(who: int) -> void:
	if not cut_on:
		return
	cut_done[clampi(who, 0, 1)] = true
	if not net.online or (cut_done[0] and cut_done[1]):
		_cut_end()
	elif who == me():
		hud.set_cut_note("Waiting for %s to finish watching" % NAMES[other()])
	else:
		hud.set_cut_note("%s is ready to go on" % NAMES[who])


func _cut_end() -> void:
	cut_wait_t = 0.0
	if not cut_on:
		return
	cut_on = false
	hud.hide_cutscene()
	if cut_after.is_valid():
		cut_after.call()
	cut_after = Callable()


# ---------------------------------------------------------------- build 20: the one who stays

var ghost_of := -1        # which hero walks as a spirit now (their body lies where they fell)
var spirit_age := 0.0
var ghost_body: Node3D = null
var ghost_body_anim: HeroAnim = null
var ghost_light: OmniLight3D = null
var ghost_mat: ShaderMaterial = null
var ghost_veil: MeshInstance3D = null
var shot_close: Node3D = null  # test hook --shot-ghost
var ghost_trail := 0.0
var ghost_last := Vector2.ZERO
const GHOST_LIFT := 0.20
const GHOST_BELT := 0.72  # metres from the feet to the belt on both heroes (pelvis bone 0.69 to 0.70)


func _ghost_frame(delta: float, sp: int) -> void:
	spirit_age = spirit_age + delta if sp >= 0 else 0.0
	var want := sp if sp >= 0 and spirit_age > Combat.REVEAL_TIME - 0.2 else -1  # after both answers were shown
	if want != ghost_of:
		_set_ghost(want)
	if ghost_body_anim != null:
		ghost_body_anim.process(delta)
	if ghost_of >= 0:  # the spirit floats: 0.20 m up, bobbing 4 cm (build 23, the same as the finale films)
		var h: Node3D = heroes[ghost_of]
		var lift := GHOST_LIFT + 0.04 * sin(spirit_age * 2.5)
		for c in h.get_children():
			if c is Node3D and c != ghost_light:
				(c as Node3D).position.y = lift
		ghost_mat.set_shader_parameter("cut_y", h.global_position.y + lift + GHOST_BELT)
		var speed := (_flat(h.global_position) - ghost_last).length() / maxf(delta, 0.001)
		ghost_last = _flat(h.global_position)
		ghost_trail = move_toward(ghost_trail, clampf(speed / 5.0, 0.0, 1.0), delta * 3.0)
		if is_instance_valid(ghost_veil):
			ghost_veil.position.y = lift + GHOST_BELT + 0.02
			ghost_veil.rotation.x = -0.12 * ghost_trail  # leans into the glide
			(ghost_veil.material_override as ShaderMaterial).set_shader_parameter("trail", ghost_trail)


func _set_ghost(i: int) -> void:
	if ghost_of >= 0 and ghost_of < heroes.size() and is_instance_valid(heroes[ghost_of]):
		for m in heroes[ghost_of].find_children("*", "GeometryInstance3D", true, false):
			(m as GeometryInstance3D).material_override = null
		for c in heroes[ghost_of].get_children():
			if c is Node3D and c != ghost_light:
				(c as Node3D).position.y = 0.0
	if is_instance_valid(ghost_body):
		ghost_body.queue_free()
	if is_instance_valid(ghost_light):
		ghost_light.queue_free()
	if is_instance_valid(ghost_veil):
		ghost_veil.queue_free()
	ghost_veil = null
	ghost_body = null
	ghost_body_anim = null
	ghost_light = null
	ghost_of = i
	print("ghost: ", i)
	hud.set_ghost(i >= 0 and i == me(), NAMES[maxi(i, 0)], NAMES[1 - maxi(i, 0)])  # build 24: no weapons for a ghost
	if i < 0:
		return
	var h: Node3D = heroes[i]
	ghost_body = load(OUTFITS[maxi(worn, 0)][i]).instantiate()  # the body: the same hero, fallen
	add_child(ghost_body)
	ghost_body.position = h.position
	ghost_body.rotation.y = h.rotation.y
	ghost_body_anim = HeroAnim.make(ghost_body)
	ghost_body_anim.set_base("Death01")
	if ghost_mat == null:
		ghost_mat = ShaderMaterial.new()
		ghost_mat.shader = load("res://shaders/ghost.gdshader")
	ghost_mat.set_shader_parameter("tint", Color(0.55, 0.82, 1.0) if i == Combat.ASH else Color(1.0, 0.62, 0.78))
	for m in h.find_children("*", "GeometryInstance3D", true, false):
		(m as GeometryInstance3D).material_override = ghost_mat
	ghost_light = OmniLight3D.new()
	ghost_light.light_color = Color(0.6, 0.85, 1.0) if i == Combat.ASH else Color(1.0, 0.7, 0.85)
	ghost_light.light_energy = 1.4
	ghost_light.omni_range = 4.5
	ghost_light.position = Vector3(0, 1.1, 0)
	h.add_child(ghost_light)
	ghost_veil = MeshInstance3D.new()  # build 23: no legs, a veil
	ghost_veil.mesh = _veil_mesh()
	ghost_veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ghost_veil.extra_cull_margin = 1.0
	var vm := ShaderMaterial.new()
	vm.shader = load("res://shaders/ghost_veil.gdshader")
	vm.set_shader_parameter("tint", ghost_mat.get_shader_parameter("tint"))
	ghost_veil.material_override = vm
	h.add_child(ghost_veil)
	ghost_last = _flat(h.global_position)
	_puff(h.position + Vector3(0, 1.2, 0), Color(0.8, 1.0, 1.6), 70, 1.0)


## Build 23: the veil's grid. The shape (flare, wavy hem, trailing) is made in ghost_veil.gdshader; UV carries angle and depth.
func _veil_mesh() -> ArrayMesh:
	var seg := 40
	var rings := 12
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in rings:
		for k in seg:
			var u0 := float(k) / seg
			var u1 := float(k + 1) / seg
			var v0 := float(r) / rings
			var v1 := float(r + 1) / rings
			for uv in [Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v0), Vector2(u1, v1), Vector2(u0, v1)]:
				st.set_uv(uv)
				st.add_vertex(Vector3(uv.x, -uv.y, 0.0))
	return st.commit()


# ---------------------------------------------------------------- build 20: real-looking ice

func _ice_mat(body: float, bend: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/ice.gdshader")
	m.set_shader_parameter("body", body)
	m.set_shader_parameter("bend", bend)
	return m


## A block of ice with crystal shards growing out of it (the cave trap, Ana's ice wall).
func _ice_cluster(sz: Vector3, body: float) -> MeshInstance3D:
	var mat := _ice_mat(body, 0.04)
	var main := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz * Vector3(0.92, 0.94, 0.92)
	main.mesh = bm
	main.material_override = mat
	var r := RandomNumberGenerator.new()
	r.seed = int(sz.x * 100.0 + sz.y * 10.0)
	var n := 4 + int(sz.x * 1.5)
	for k in n:
		var sh := MeshInstance3D.new()
		var pm := PrismMesh.new()
		var h := r.randf_range(0.45, 0.95) * sz.y
		pm.size = Vector3(r.randf_range(0.25, 0.45), h, r.randf_range(0.25, 0.4))
		sh.mesh = pm
		sh.material_override = mat
		var along := (float(k) + 0.5) / n - 0.5
		sh.position = Vector3(along * sz.x * 0.95, -sz.y * 0.5 + h * 0.45, r.randf_range(-0.5, 0.5) * sz.z * 0.9)
		sh.rotation = Vector3(r.randf_range(-0.35, 0.35), r.randf_range(0, TAU), r.randf_range(-0.45, 0.45))
		sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		main.add_child(sh)
	return main


# ---------------------------------------------------------------- build 21: clicks and footsteps

func _wire_clicks(n: Node) -> void:
	if n is BaseButton and not n.has_meta("clicks"):
		n.set_meta("clicks", true)
		(n as BaseButton).pressed.connect(func() -> void: sfx.play("click"))


var step_from: Array = [Vector3.ZERO, Vector3.ZERO]  # where each hero last put a foot down

## Footsteps in Manali's snow: one every 1.3 m a hero walks (the ghost floats, a pinned hero stands still).
func _steps() -> void:
	if title_on or _frozen() or camp_on or arena_level != 2 or heroes.size() < 2:
		return
	for i in 2:
		var p: Vector3 = heroes[i].position
		var d := Vector2(p.x - step_from[i].x, p.z - step_from[i].z).length()
		if d > 4.0:
			step_from[i] = p  # a jump (respawn, a new stage): no step
		elif d > 1.3:
			step_from[i] = p
			if ghost_of != i:
				sfx.play("step_snow", p, randf_range(0.9, 1.1))


## Build 21: a graphics card (Yash's GTX) starts on high, a laptop's built-in graphics on low. F1 still switches.
## --quality=low|high is a test hook.
func _start_quality() -> String:
	for arg in Cmdline.args():
		if arg.begins_with("--quality="):
			return arg.trim_prefix("--quality=")
	return "high" if RenderingServer.get_video_adapter_type() == RenderingDevice.DEVICE_TYPE_DISCRETE_GPU else "low"
