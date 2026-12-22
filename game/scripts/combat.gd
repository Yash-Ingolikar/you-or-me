class_name Combat
extends RefCounted
## The fight rules for one level (Cubbon Park, 3 stages): waves of enemies, chasing and hitting,
## hero health, potions, revive, Ash's guard, the gardener brute mini-boss, and stage clear / fail. Only the host runs this; the partner's game draws the host's
## snapshots. Pure logic on the ground plane (Vector2 = x, z), no nodes, so it can be unit-tested.

const ASH := 0
const ANA := 1
const JOGGER := 0
const THIEF := 1
const DOG := 2
const BRUTE := 3
const COMMUTER := 4   # Mumbai: zombie office workers pouring out of the station
const DRONE := 5      # Mumbai: the lab's security drones; hover, then fire a bolt down a marked lane
const NINJA := 6      # Mumbai: the villain's shadow security; mark a lane, then dash down it
const RIOT := 7       # Mumbai: turned riot police; the shield soaks up hits from the front
const MANAGER := 8    # Mumbai mini-boss: the IT manager; laptops, meeting invites, corporate lines
const TREKKER := 9     # Manali: frozen zombie trekkers; slow, tough, hit hard
const WOLF := 10       # Manali: snow wolves, in packs
const BEAR := 11       # Manali: bears; a heavy swipe and a short charge
const WRAITH := 12     # Manali: the ice wraith; floats at range and throws ice bolts down a lane
const ALPHA := 13      # Manali stage-2 mini-boss: the white alpha bear; slams, charges, howls in wolves
const SUIT := 14       # Manali stage 3: the masked man in his tech suit; escapes through a portal at 25%
const MONK := 15       # Hampi: monks of a made-up order (the Hollow Bell); quick staff strikes
const GUARDIAN := 16   # Hampi: stone guardian statues; stone skin (only heavy hits and the laser bite)
const MONKEY := 17     # Hampi: cursed monkeys; fast, they go for Ana's bag
const ELITE := 18      # Hampi: elite ninjas who followed him; dash down a lane
const COLOSSUS := 19   # Hampi stage-2 mini-boss: the stone colossus at the fort gate
const GIANT := 20      # Hampi stage 3: the masked man, huge and part-stone; at 10% the heroes must choose
const KIND_NAMES := ["jogger", "thief", "dog", "brute", "commuter", "drone", "ninja", "riot brute", "IT manager",
	"trekker", "wolf", "bear", "ice wraith", "alpha bear", "masked man", "monk", "stone guardian", "monkey", "elite ninja",
	"stone colossus", "masked giant"]
## windup: seconds an enemy telegraphs before its hit lands; step out of the red marker to dodge.
const KINDS := [
	{"hp": 70.0, "speed": 3.0, "dmg": 14.0, "reach": 1.4, "cool": 1.2, "radius": 0.4, "windup": 0.7},   # zombie jogger
	{"hp": 40.0, "speed": 4.8, "dmg": 8.0, "reach": 1.2, "cool": 0.8, "radius": 0.35, "windup": 0.45},  # thief (goes for Ana)
	{"hp": 28.0, "speed": 6.2, "dmg": 6.0, "reach": 1.0, "cool": 0.9, "radius": 0.35, "windup": 0.35},  # zombie stray dog (packs)
	# the gardener brute: slam = a full circle around him; charge = a long lane towards a hero
	# build 8: stronger; whistles up stray dogs (2, or 3 when angry) every 14 s (9 s when angry)
	{"hp": 1500.0, "speed": 2.6, "dmg": 34.0, "reach": 2.6, "cool": 1.3, "radius": 0.9, "windup": 1.0, "boss": true,
		"charge_windup": 0.85, "charge_speed": 15.0, "charge_len": 11.0, "charge_dmg": 30.0, "charge_cool": 4.5,
		"summon_cool": 14.0, "name": "The gardener brute"},
	{"hp": 60.0, "speed": 2.5, "dmg": 12.0, "reach": 1.3, "cool": 1.3, "radius": 0.4, "windup": 0.75},  # zombie commuter (crowds)
	{"hp": 46.0, "speed": 3.6, "dmg": 11.0, "reach": 0.0, "cool": 2.4, "radius": 0.45, "windup": 0.8,     # security drone
		"ranged": true, "range": 12.0, "keep": 8.0},
	{"hp": 55.0, "speed": 4.6, "dmg": 15.0, "reach": 1.3, "cool": 1.3, "radius": 0.38, "windup": 0.4,     # ninja
		"charge_windup": 0.6, "charge_speed": 17.0, "charge_len": 9.0, "charge_dmg": 14.0, "charge_cool": 4.5, "charge_min": 3.5},
	# riot brute: hits from the front (basic attacks) do a fifth and don't stagger; flank him, or hold him in vines
	{"hp": 240.0, "speed": 2.1, "dmg": 25.0, "reach": 1.7, "cool": 1.8, "radius": 0.6, "windup": 0.9, "shield": 0.2},
	# the IT manager (build 14: about 3x the health): a laptop barrage (3, or 5 when angry) onto circles to step out of,
	# a "deadline" charge down a lane, a spreadsheet storm (a grid of cells that blow up in two halves),
	# a slam up close, and meeting invites that call in zombie employees
	{"hp": 4000.0, "speed": 2.4, "dmg": 32.0, "reach": 2.2, "cool": 1.3, "radius": 0.75, "windup": 0.75, "boss": true,
		"throw_cool": 2.3, "throw_windup": 0.5, "throw_time": 1.1, "throw_r": 1.7, "throw_dmg": 22.0, "barrage": 3,
		"charge_windup": 0.8, "charge_speed": 16.0, "charge_len": 12.0, "charge_dmg": 30.0, "charge_cool": 7.0, "charge_min": 5.0,
		"grid_cool": 15.0, "grid_n": 5, "grid_step": 2.6, "grid_t": 1.5, "grid_dmg": 22.0,
		"summon_cool": 13.0, "summon_kind": COMMUTER, "summon_n": 4, "name": "The IT manager"},
	# ---- Manali (build 16)
	{"hp": 110.0, "speed": 2.6, "dmg": 18.0, "reach": 1.4, "cool": 1.3, "radius": 0.42, "windup": 0.75},  # frozen trekker
	{"hp": 45.0, "speed": 6.6, "dmg": 9.0, "reach": 1.1, "cool": 0.85, "radius": 0.4, "windup": 0.35, "pack": true},  # snow wolf
	{"hp": 300.0, "speed": 3.2, "dmg": 30.0, "reach": 1.9, "cool": 1.6, "radius": 0.75, "windup": 0.85,  # bear
		"charge_windup": 0.7, "charge_speed": 13.0, "charge_len": 8.0, "charge_dmg": 26.0, "charge_cool": 6.0, "charge_min": 3.5},
	{"hp": 70.0, "speed": 3.2, "dmg": 14.0, "reach": 0.0, "cool": 2.2, "radius": 0.45, "windup": 0.8,  # ice wraith
		"ranged": true, "range": 13.0, "keep": 9.0},
	# build 23 (Yash: the Manali boss fight felt tough): less health, softer hits, fewer wolves
	{"hp": 1900.0, "speed": 3.0, "dmg": 28.0, "reach": 2.8, "cool": 1.6, "radius": 1.0, "windup": 1.05, "boss": true,  # alpha bear
		"charge_windup": 0.95, "charge_speed": 15.0, "charge_len": 12.0, "charge_dmg": 24.0, "charge_cool": 7.5,
		"summon_cool": 18.0, "summon_kind": WOLF, "summon_n": 2, "name": "The white alpha bear"},
	# the masked man in his suit: cryo grenades onto circles, a dash, an ice floor that cracks in two halves, wraiths
	# build 23 (Yash: too tough): about a third less health to chew through, slower and softer attacks, one wraith at a time
	{"hp": 3400.0, "speed": 2.6, "dmg": 26.0, "reach": 2.2, "cool": 1.5, "radius": 0.6, "windup": 0.85, "boss": true,
		"throw_cool": 3.3, "throw_windup": 0.65, "throw_time": 1.15, "throw_r": 1.9, "throw_dmg": 17.0, "barrage": 2, "throw_look": "ice",
		"charge_windup": 0.9, "charge_speed": 16.0, "charge_len": 12.0, "charge_dmg": 20.0, "charge_cool": 8.5, "charge_min": 5.0,
		"grid_cool": 22.0, "grid_n": 5, "grid_step": 2.6, "grid_t": 1.8, "grid_dmg": 16.0,
		"summon_cool": 20.0, "summon_kind": WRAITH, "summon_n": 1, "escape": 0.25, "name": "The masked man"},
	# ---- Hampi (build 16)
	{"hp": 85.0, "speed": 4.0, "dmg": 15.0, "reach": 1.6, "cool": 1.0, "radius": 0.4, "windup": 0.5},  # monk
	{"hp": 260.0, "speed": 2.0, "dmg": 28.0, "reach": 1.8, "cool": 1.7, "radius": 0.6, "windup": 0.95, "stone": 0.35},  # guardian
	{"hp": 38.0, "speed": 6.0, "dmg": 8.0, "reach": 1.0, "cool": 0.7, "radius": 0.32, "windup": 0.3, "thief": true},  # monkey
	{"hp": 95.0, "speed": 5.2, "dmg": 20.0, "reach": 1.4, "cool": 1.1, "radius": 0.4, "windup": 0.35,  # elite ninja
		"charge_windup": 0.5, "charge_speed": 19.0, "charge_len": 10.0, "charge_dmg": 18.0, "charge_cool": 4.0, "charge_min": 3.5},
	{"hp": 4200.0, "speed": 2.2, "dmg": 42.0, "reach": 3.2, "cool": 1.6, "radius": 1.3, "windup": 1.0, "boss": true, "stone": 0.5,
		"throw_cool": 3.0, "throw_windup": 0.7, "throw_time": 1.3, "throw_r": 2.2, "throw_dmg": 30.0, "barrage": 2, "throw_look": "rock",
		"charge_windup": 1.0, "charge_speed": 14.0, "charge_len": 12.0, "charge_dmg": 36.0, "charge_cool": 7.0, "charge_min": 5.0,
		"summon_cool": 15.0, "summon_kind": GUARDIAN, "summon_n": 2, "name": "The stone colossus"},
	{"hp": 8000.0, "speed": 2.6, "dmg": 44.0, "reach": 3.4, "cool": 1.3, "radius": 1.2, "windup": 0.85, "boss": true, "stone": 0.6,
		"throw_cool": 2.6, "throw_windup": 0.55, "throw_time": 1.2, "throw_r": 2.3, "throw_dmg": 30.0, "barrage": 4, "throw_look": "rock",
		"charge_windup": 0.8, "charge_speed": 17.0, "charge_len": 14.0, "charge_dmg": 34.0, "charge_cool": 6.0, "charge_min": 5.0,
		"grid_cool": 14.0, "grid_n": 5, "grid_step": 2.8, "grid_t": 1.4, "grid_dmg": 28.0,
		"summon_cool": 12.0, "summon_kind": MONK, "summon_n": 3, "choice": 0.1, "name": "The masked man, turned to stone"},
]
const MANAGER_LINES := ["What is the status, team?", "Leave not approved.", "No promotion this year.", "No salary hike.",
	"Let's take this offline.", "Per my last email...", "Can we close this by EOD?", "Why are you not on the call?"]
const INVITE_LINE := "Meeting invite sent. Attendance is mandatory!"
const RAGE_LINE := "Mandatory weekend work for everyone!"
const DEADLINE_LINE := "The deadline is TODAY!"
const GRID_LINE := "Time for your performance review!"
## What the bosses say (speech bubbles). The villain stays nameless in play.
const BOSS_LINES := {
	MANAGER: {"idle": MANAGER_LINES, "summon": INVITE_LINE, "rage": RAGE_LINE, "charge": DEADLINE_LINE, "grid": GRID_LINE},
	SUIT: {"idle": ["You can't save them all.", "The system made me. I'm only returning the favour.", "Run, little heroes.",
			"She would have lived, if they had listened.", "Every puppet was someone who trusted them."],
		"summon": "Blizzard, rise!", "rage": "Enough games!", "charge": "Out of my way!", "grid": "The ice remembers everything.",
		"escape": "This isn't over. Hampi is where it began... and where it ends."},
	GIANT: {"idle": ["The curse was always waiting here.", "Look at me. This is what they made.", "I only wanted her back.",
			"One of you will stay. That is the price."],
		"summon": "Rise, my order!", "rage": "I am the stone now!", "charge": "Kneel!", "grid": "The fort will bury you.",
		"choice": "Choose, then. One of you... or neither."},
}
## the IT manager's lines (Yash's own first four), shown as speech bubbles
const BOLT_SPEED := 14.0     # a drone's bolt flies straight down the lane it marked
const CHARGE_COS := 0.985    # the charge lane drawn as a thin wedge
const STRIKE_COS := 0.2      # an enemy hit covers a wide cone in front of it
## stun: how long a hit staggers an enemy; a stagger also cancels its wind-up (cards don't stagger).
const WEAPONS := {
	# the stick out-reaches every Cubbon enemy by about a metre, swings wide and knocks back
	"stick": {"hero": ASH, "dmg": 36.0, "cool": 0.36, "reach": 2.5, "arc": 0.1, "stun": 0.45, "knock": 1.0, "heavy": true},  # arc: min cos
	"stones": {"hero": ASH, "dmg": 22.0, "cool": 0.75, "range": 12.0, "lob": true, "splash": 1.1, "stun": 0.2, "heavy": true},
	"cards": {"hero": ANA, "dmg": 13.0, "cool": 0.28, "speed": 24.0, "range": 16.0, "stun": 0.0},
	# Mumbai (level 2 on): tech stolen from the villain's lab
	"laser": {"hero": ASH, "dmg": 20.0, "cool": 0.32, "range": 14.0, "speed": 40.0, "pierce": 3, "stun": 0.1, "level": 1},
	"shock": {"hero": ANA, "dmg": 15.0, "cool": 0.7, "range": 9.0, "chain": 3, "hop": 4.5, "stun": 0.35, "level": 1,
		"pierce_shield": true},  # the spark jumps round riot shields
	# Manali (level 3 on): the curse's own fire and ice, turned against him
	"fire": {"hero": ASH, "dmg": 13.0, "cool": 0.16, "reach": 4.6, "arc": 0.55, "stun": 0.08, "cone": true, "level": 2},
	"ice": {"hero": ANA, "dmg": 11.0, "cool": 0.5, "speed": 22.0, "range": 13.0, "fan": 3, "spread": 0.2, "slow": 1.6, "stun": 0.0, "level": 2},
	# Hampi (level 4): a rocket launcher and a light machine gun
	"rocket": {"hero": ASH, "dmg": 30.0, "cool": 1.1, "speed": 18.0, "range": 18.0, "explode": 2.6, "blast": 62.0, "stun": 0.6,
		"heavy": true, "level": 3},
	"gun": {"hero": ANA, "dmg": 8.0, "cool": 0.11, "speed": 34.0, "range": 16.0, "jitter": 0.07, "stun": 0.0, "level": 3},
	# not hand-held: what powers throw (hero -1, so act() refuses them)
	"avalanche": {"hero": -1, "dmg": 85.0, "splash": 3.4, "stun": 1.4, "heavy": true},
	"star": {"hero": -1, "dmg": 110.0, "splash": 3.2, "stun": 1.0, "heavy": true},
	"rocket_lob": {"hero": -1, "dmg": 45.0, "splash": 2.0, "stun": 0.5, "heavy": true},
}
const HERO_HP := [150.0, 100.0]
const HERO_RADIUS := 0.45
## Cubbon Park: per stage a list of waves, each [joggers, thieves, dogs, brutes].
const STAGES := [
	{"name": "Morning in Cubbon Park", "waves": [[5, 1, 0, 0], [7, 3, 0, 0], [10, 5, 0, 0]]},
	{"name": "Stray dogs", "waves": [[3, 2, 4, 0], [4, 3, 8, 0], [5, 4, 12, 0]]},
	{"name": "The glasshouse gardener", "waves": [{JOGGER: 5, THIEF: 3, DOG: 4, "puzzle": "vines"}, [3, 0, 4, 1]]},
]
## waves: how many of each kind, in KINDS order (jogger, thief, dog, brute, commuter, drone)
const MUMBAI_STAGES := [
	{"name": "Rush hour at Andheri station", "waves": [[0, 0, 0, 0, 8, 0], [0, 0, 0, 0, 10, 2], [0, 0, 0, 0, 12, 4]]},
	{"name": "Shadows on the skywalk", "waves": [[0, 0, 0, 0, 5, 0, 3, 0], {COMMUTER: 6, DRONE: 1, NINJA: 4, RIOT: 1, "puzzle": "wires"},
		[0, 0, 0, 0, 6, 2, 5, 2]]},
	{"name": "The IT manager's all-hands", "waves": [[0, 0, 0, 0, 6, 2, 3, 1], [0, 0, 0, 0, 3, 0, 2, 0, 1]]},
]
## build 16: a wave can also be a Dictionary {kind: count, "puzzle": kind, "pin": true}.
const MANALI_STAGES := [
	{"name": "The blizzard climb", "waves": [{TREKKER: 6, WOLF: 4}, {TREKKER: 6, WOLF: 4, WRAITH: 1, "puzzle": "ice"},
		{TREKKER: 8, WOLF: 8, BEAR: 1, WRAITH: 2}]},
	{"name": "The cave trap", "waves": [{TREKKER: 6, WOLF: 4, "pin": true}, {TREKKER: 6, WOLF: 4, BEAR: 1},
		{WOLF: 4, BEAR: 1, WRAITH: 2}, {WOLF: 2, ALPHA: 1}]},
	{"name": "The peak", "waves": [{TREKKER: 6, WRAITH: 3, BEAR: 1}, {TREKKER: 3, WRAITH: 1, SUIT: 1}]},
]
const HAMPI_STAGES := [
	{"name": "Dusk at the stone bazaar", "waves": [{MONK: 6, MONKEY: 4}, {MONK: 6, MONKEY: 6, GUARDIAN: 1},
		{MONK: 8, MONKEY: 6, GUARDIAN: 2, ELITE: 2}]},
	{"name": "The fort gate", "waves": [{MONK: 5, MONKEY: 4, GUARDIAN: 1, "puzzle": "wheel"}, {MONK: 6, ELITE: 3, GUARDIAN: 2},
		{MONKEY: 4, MONK: 3, COLOSSUS: 1}]},
	{"name": "The storm", "waves": [{ELITE: 4, MONK: 6, GUARDIAN: 2}, {ELITE: 2, MONK: 2, GIANT: 1}]},
]
const LEVELS := [{"name": "Cubbon Park", "stages": STAGES}, {"name": "Mumbai", "stages": MUMBAI_STAGES},
	{"name": "Manali", "stages": MANALI_STAGES}, {"name": "Hampi", "stages": HAMPI_STAGES}]
## Ana's puzzles (plan doc): an arrow-key sequence per lock, 3 locks, while Ash holds them off.
const PUZZLES := {"vines": "Untangle the vines on the gate", "wires": "Hack the wires", "ice": "Slide the ice blocks",
	"wheel": "Turn the stone symbol wheel"}
const PUZZLE_LOCKS := 3
const PUZZLE_RANGE := 2.4
const PUZZLE_TRICKLE := 5.0     # while the puzzle is open, a straggler walks in this often
const TRAP_AT := Vector2(0.0, -24.0)  # Manali: where the cave trap holds a hero, in front of the cave mouth
const PIN_WAVES := 2            # the injured chapter: pinned under the ice for two waves
const PIN_TAKEN := 0.5
## The choice (plan doc): both lock an answer in secret.
const PICKS := ["He stays", "She stays", "Both live", "Both die"]
const VILLAIN_HP := 3000.0
const VILLAIN_SPEED := 4.4
const POTION_AT := Vector2(0, -4)  # the invincibility potion, in the middle of the fort courtyard
const POTION_TIME := 4.0
const AI_HERO_SPEED := 3.4        # villain endings: the heroes the game plays are a bit slower than him
const VILLAIN_AI_WEAPONS := ["rocket", "gun"]
const PUPPET_TIME := 2.0
## build 17: his kit in a villain ending. Ash's player attacks (LMB hurl, RMB slam); Ana's player walks him
## and uses the rest (R charge, F puppets, B stone skin). Solo, you do it all.
const VILLAIN_KIT := {
	"hurl": {"name": "Boulder hurl", "cool": 1.0, "dmg": 32.0, "r": 2.4, "reach": 15.0, "fall": 0.75},
	"slam": {"name": "Ground slam", "cool": 5.0, "dmg": 45.0, "r": 4.6, "push": 3.5},
	"charge": {"name": "Stone charge", "cool": 6.0, "dmg": 42.0, "len": 8.0, "time": 0.4},
	"puppets": {"name": "Puppet call", "cool": 16.0, "n": 2},
	"skin": {"name": "Stone skin", "cool": 15.0, "time": 4.0},
}
const VILLAIN_KEYS := ["hurl", "slam", "charge", "puppets", "skin"]
const AI_DODGE := 0.65          # build 18: the share of his boulders the game-played heroes see in time
const VILLAIN_TAKEN := 0.38       # the heroes the game plays hurt him much less than real players would
const AI_HERO_COOL := 2.0         # and fire more slowly
const AI_HEAL := 4.5              # Ana (the game's) heals them both a little every second while he is not on her
const REVEAL_TIME := 4.0          # after both picks: the answers are shown, the game waits
## build 17: after the boss of levels 1-3 each hero's new weapon lies glowing where he fell.
const LOOT_RANGE := 1.5
const LOOT_WAIT := 25.0           # after this the drops fly to their heroes by themselves
const GLASSHOUSE := Vector2(0, -37.5)  # the brute comes from the gate nearest to it
const WAVE_GAP := 4.0
const SPAWN_GAP := 0.6
const HEAL_RATE := 14.0      # Ana's heal on Ash, hp per second while held
const HEAL_RANGE := 5.0
const REVIVE_TIME := 2.0
const REVIVE_RANGE := 2.2
const REVIVE_HP := 0.5
const CARRIERS_PER_WAVE := 1   # enemies marked with a potion; they always drop one (3 per stage)
const POTION_HEAL := 25.0      # only Ana drinks; it heals both heroes (lower, since Ana can heal)
const GUARD_TAKEN := 0.5       # Ash guarding (hold right click) takes half damage...
const GUARD_PULL := 5.0        # ...enemies this close (not the brute) turn on him instead of Ana...
const GUARD_TIME := 3.0        # ...for up to 3 s; then the cocoon breaks...
const GUARD_RECHARGE := 0.2    # ...and refills in 5 s before he can guard again
## Powers (plan doc, Cubbon Park): fired from a meter that hits, combos and kills fill.
const METER_MAX := 100.0
const POWERS := {
	"slam": {"hero": ASH, "name": "Ground slam", "cost": 50.0, "radius": 4.0, "dmg": 45.0, "stun": 1.6},
	"volley": {"hero": ASH, "name": "Stone volley", "cost": 50.0, "stones": 7, "spread": 2.6, "range": 11.0},
	"vines": {"hero": ANA, "name": "Vine trap", "cost": 50.0, "radius": 3.2, "time": 4.5, "range": 13.0},
	"bloom": {"hero": ANA, "name": "Healing bloom", "cost": 50.0, "radius": 3.5, "time": 6.0, "rate": 12.0},
	# Mumbai
	"dash": {"hero": ASH, "name": "Shock dash", "cost": 50.0, "len": 7.0, "width": 1.4, "dmg": 50.0, "stun": 0.8},
	"sweep": {"hero": ASH, "name": "Laser sweep", "cost": 50.0, "radius": 7.0, "arc": -0.17, "dmg": 55.0, "stun": 0.4},
	"decoy": {"hero": ANA, "name": "Hologram decoy", "cost": 50.0, "radius": 1.0, "time": 5.0, "range": 12.0, "pull": 16.0},
	"emp": {"hero": ANA, "name": "EMP pulse", "cost": 50.0, "radius": 8.0, "dmg": 25.0, "stun": 2.5},
	# Manali
	"firewave": {"hero": ASH, "name": "Fire wave", "cost": 50.0, "radius": 5.5, "dmg": 60.0, "stun": 0.5},
	"avalanche": {"hero": ASH, "name": "Avalanche smash", "cost": 50.0, "range": 12.0, "radius": 3.4},
	"icewall": {"hero": ANA, "name": "Ice wall", "cost": 50.0, "dist": 3.0, "half": 3.0, "time": 6.0},
	"star": {"hero": ANA, "name": "Shooting star", "cost": 50.0, "range": 14.0, "radius": 3.2, "delay": 0.9},
	# Hampi
	"barrage": {"hero": ASH, "name": "Rocket barrage", "cost": 50.0, "rockets": 6, "spread": 3.0, "range": 14.0},
	"boulder": {"hero": ASH, "name": "Boulder roll", "cost": 50.0, "len": 15.0, "width": 1.6, "dmg": 80.0, "stun": 1.0},
	"slowtime": {"hero": ANA, "name": "Slow time", "cost": 50.0, "radius": 6.0, "time": 6.0, "slow": 0.35},
	"spirit": {"hero": ANA, "name": "Spirit shield", "cost": 50.0, "time": 6.0, "taken": 0.3, "heal": 25.0},
}
## Each level gives each hero 2 new powers (plan doc table), on R and F.
const LEVEL_POWERS := [[["slam", "volley"], ["vines", "bloom"]], [["dash", "sweep"], ["decoy", "emp"]],
	[["firewave", "avalanche"], ["icewall", "star"]], [["barrage", "boulder"], ["slowtime", "spirit"]]]
const HERO_POWERS := [["slam", "volley"], ["vines", "bloom"]]  # Cubbon's, kept for old callers
const METER_GAIN := {"stick": 1.2, "stones": 1.2, "cards": 0.45, "laser": 0.8, "shock": 0.9, "fire": 0.3, "ice": 0.45,
	"rocket": 1.8, "gun": 0.22}  # per hit, a little more in a combo (x2 in build 9)
const METER_KILL := 3.0
const METER_HEAL := 0.16       # per hp Ana heals
const HEAL_TIME := 4.0         # Ana's heal runs dry after 4 s of healing...
const HEAL_RECHARGE := 1.0 / 7.0  # ...and must refill (7 s) before it works again
## Ash's stick is a 3-hit combo: two quick swings, then a wide heavy smash (keep clicking).
const STICK_COMBO := [
	{"dmg": 36.0, "reach": 2.5, "arc": 0.1, "knock": 1.0, "stun": 0.45, "cool": 0.36},
	{"dmg": 40.0, "reach": 2.5, "arc": 0.1, "knock": 1.2, "stun": 0.45, "cool": 0.36},
	{"dmg": 72.0, "reach": 3.0, "arc": -0.35, "knock": 2.6, "stun": 1.0, "cool": 0.7},
]
const COMBO_WINDOW := 0.6      # after a swing's cooldown, this long to keep the combo going
## Secret bond powers (plan doc), once per level each, when the partner is under 20%.
const BOND_BELOW := 0.2
const RAGE := {"time": 15.0, "dmg": 1.6, "speed": 1.3, "taken": 0.6, "heal": 40.0}  # Ash, for Ana
const SHELL := {"heal_time": 3.0, "after": 10.0, "dmg": 0.3}  # Ana, for Ash: heals him full, breaks 10 s later
const STAGE_GAP := 5.0
const PICKUP_RANGE := 1.2
const END_DELAY := 4.0
const REVIVES_PER_GAME := 1    # Yash, build 10: one revive per game; Ash falling with none left = game over
const LANTERNS := 9            # campfire: lanterns the pair lights while holding hands
const LANTERN_GAP := 0.9

var heroes: Array = []       # [{pos, hp, max, down, heal, revive_t, cool}]
var enemies := {}            # id -> {kind, pos, hp, cool, rot, anim, stun, waypoint}
var shots: Array = []        # {id, hero, weapon, pos, dir, left}
var zones: Array = []        # vine traps and healing blooms on the ground: {kind, pos, r, t, by}
var pickups := {}            # id -> Vector2
var potions := 1
var level := 0
var stages: Array = STAGES    # the current level's stages
var stage := 0
var bolts: Array = []         # drone bolts in flight: {pos, dir, left, dmg}
var lobs: Array = []          # laptops in the air: {pos, t, r, dmg}; they land on a marked circle
var cells: Array = []         # the spreadsheet storm: {pos, half, t, dmg}; each cell blows up when t runs out
var stage_potions := 1       # the bag as the stage began (a failed stage restarts with it)
var wave := -1
var to_spawn: Array = []     # kinds still to come in this wave
var timer := 2.0
var wave_live := false
var carriers_left := 0
var pack_gate := Vector2.ZERO
var pack_left := 4
var state := "fight"         # fight | stage_clear | clear | failed
var kills := 0
var contribution := [0.0, 0.0]
var bond_used := [false, false]  # once per level each
var revives_left := REVIVES_PER_GAME
var camp_hold := [false, false]  # campfire: each player holding Space
var lanterns := 0
var camp_t := 0.0
var events: Array = []       # fx for both screens, drained by the host every tick
var god := false             # dev mode: the heroes take no damage
var gates: Array = []
var spawns: Array = []
var circles: Array = []
var boxes: Array = []
var play := 30.0
var boss_gate := Vector2.ZERO
var rng := RandomNumberGenerator.new()
var _next_id := 1
var base_boxes: Array = []    # the arena's own boxes (an ice wall adds one for a while)
var puzzle := {}              # Ana's open puzzle: {kind, pos, seq, at, done, t}
var puzzle_at := Vector2(0, -8)  # the arena's PUZZLE marker
var pinned := -1              # the injured chapter: the hero pinned under the ice, or -1
var pin_until := -1
var picks := [-1, -1]         # the choice: each player's secret pick (index into PICKS), -1 = not yet
var choice_done := false
var finale := false           # after a matching "He stays"/"She stays": the survivor finishes him
var sacrificed := -1
var ending := ""              # good_ash | good_ana | villain_potion | villain_puppet | villain_kill | villain_lost
var villain := {}             # villain endings: {id, goal, move, t, touch, cd, skin_t, dash_t, dash, hit}
var reveal_t := 0.0           # the choice's answers on screen: everything waits
var loot := []                # the boss's drops: [{weapon, pos, taken}] for Ash, then Ana
var boss_fell := Vector2.ZERO


func setup(gate_points: Array, hero_spawns: Array, colliders: Dictionary, play_half: float, seed := 1) -> void:
	gates = gate_points
	spawns = hero_spawns
	circles = colliders.get("circles", [])
	base_boxes = colliders.get("boxes", [])
	boxes = base_boxes.duplicate()
	play = play_half
	rng.seed = seed
	boss_gate = gates[0]
	for g in gates:
		if g.distance_to(GLASSHOUSE) < boss_gate.distance_to(GLASSHOUSE):
			boss_gate = g
	reset()


# ---------------------------------------------------------------- the campfire after the level

## After the level: the two sit by a fire, fully healed. Holding hands (both hold Space) lights
## lanterns that drift up into a constellation of the level.
func start_campfire() -> void:
	state = "campfire"
	enemies.clear()
	shots.clear()
	bolts.clear()
	lobs.clear()
	cells.clear()
	zones.clear()
	pickups.clear()
	for h in heroes:
		h.hp = h.max
		h.down = false
		h.heal = false
		h.guard = false
		h.rage_t = 0.0
		h.shell = false
	camp_hold = [false, false]
	lanterns = 0
	camp_t = 0.0
	events.append(["campfire"])


func set_hold(i: int, on: bool) -> void:
	camp_hold[i] = on


func _campfire(dt: float) -> void:
	if lanterns >= LANTERNS or not (camp_hold[ASH] and camp_hold[ANA]):
		return
	camp_t += dt
	if camp_t >= LANTERN_GAP:
		camp_t = 0.0
		lanterns += 1
		events.append(["lantern", lanterns])
		if lanterns == LANTERNS:
			events.append(["constellation"])


## Dev mode, for testing: jump to any stage, the boss or the campfire, or bend the rules.
func dev(cmd: String) -> void:
	match cmd:
		"stage1", "stage2", "stage3":
			stage = clampi(int(cmd.right(1)) - 1, 0, stages.size() - 1)
			bond_used = [false, false]
			revives_left = REVIVES_PER_GAME
			start_stage(true)
		"boss":  # the last stage, straight to its boss wave
			stage = stages.size() - 1
			start_stage(true)
			wave = stages[stage].waves.size() - 2
			timer = 1.0
		"camp":
			start_campfire()
		"loot":  # the boss's weapon drops, as if he just fell
			boss_fell = (spawns[ASH] + spawns[ANA]) * 0.5 + Vector2(0, -3.5) if spawns.size() > 1 else Vector2(0, -6)
			enemies.clear()
			_start_loot()
		"god":
			god = not god
			events.append(["dev", "God mode " + ("ON" if god else "OFF")])
		"power":
			for h in heroes:
				h.meter = METER_MAX
				h.guard_e = 1.0
				h.guard_lock = false
				h.heal_e = 1.0
				h.heal_lock = false
			bond_used = [false, false]
			events.append(["dev", "Full power, bond powers ready again"])
		"potions":
			potions += 3
			events.append(["dev", "+3 potions"])
		"revive":
			revives_left = REVIVES_PER_GAME
			events.append(["dev", "Revive refilled"])
		"choice":  # Hampi's last stage, the giant one hit from the choice
			if level == LEVELS.size() - 1:
				stage = stages.size() - 1
				start_stage(false)
				wave = stages[stage].waves.size() - 1
				wave_live = true
				timer = 0.0
				var gid := spawn(GIANT, Vector2(0, -14))
				enemies[gid].hp = KINDS[GIANT].hp * (KINDS[GIANT].choice + 0.01)
				events.append(["boss", gid, KINDS[GIANT].name])
				events.append(["dev", "The giant is one hit from the choice"])
			else:
				events.append(["dev", "The final choice is in Hampi (pick Hampi first)"])
		"rechoice":  # build 19: from the credits straight back to the final choice, for another ending
			if level == LEVELS.size() - 1:
				stage = stages.size() - 1
				start_stage(false)
				for h in heroes:
					h.hp = h.max
					h.down = false
					h.revive_t = 0.0
					h.shell = false
					h.shell_t = -1.0
				wave = stages[stage].waves.size() - 1
				wave_live = true
				timer = 0.0
				var cid := spawn(GIANT, Vector2(0, -14))
				events.append(["boss", cid, KINDS[GIANT].name])
				_start_choice(cid)
		"puzzle":
			if not puzzle.is_empty():
				events.append(["pz_done", puzzle.kind])
				puzzle = {}
		"wave":
			to_spawn.clear()
			for id in enemies.keys():
				_damage(id, 1e6, ASH, Vector2.ZERO, 0.0, false, true)


## Start the level again from stage 1.
func reset() -> void:
	stage = 0
	bond_used = [false, false]
	revives_left = REVIVES_PER_GAME
	stage_potions = 1
	start_stage(true)


## Start (or restart) the current stage: full health, the bag as it was when the stage began.
func start_stage(fresh_heroes: bool) -> void:
	if fresh_heroes or heroes.is_empty():
		heroes.clear()
		for i in 2:
			heroes.append({"pos": spawns[i], "hp": HERO_HP[i], "max": HERO_HP[i], "down": false,
				"heal": false, "revive_t": 0.0, "cool": 0.0, "reviving": false, "guard": false, "guard_want": false,
				"guard_e": 1.0, "guard_lock": false, "healing": false, "meter": 0.0, "combo": 0, "combo_t": 0.0,
				"heal_want": false, "heal_e": 1.0, "heal_lock": false, "swing": 0, "swing_t": 0.0,
				"rage_t": 0.0, "shell": false, "shell_t": -1.0, "spirit": false, "shield_t": 0.0})
	enemies.clear()
	shots.clear()
	bolts.clear()
	lobs.clear()
	cells.clear()
	zones.clear()
	pickups.clear()
	potions = stage_potions
	boxes = base_boxes.duplicate()
	puzzle = {}
	pinned = -1
	picks = [-1, -1]
	choice_done = false
	finale = false
	sacrificed = -1
	ending = ""
	villain = {}
	reveal_t = 0.0
	loot = []
	for h in heroes:
		h.spirit = false
		h.shield_t = 0.0
	wave = -1
	to_spawn.clear()
	timer = 2.0
	wave_live = false
	if stage == 0:
		kills = 0
		contribution = [0.0, 0.0]
	state = "fight"
	events.append(["reset", stage, stages[stage].name])


# ---------------------------------------------------------------- inputs from the two players

func set_hero_pos(i: int, pos: Vector2) -> void:
	if not heroes[i].shell and pinned != i:  # Ana can't move inside her diamond shell; a pinned hero can't move
		heroes[i].pos = pos


## aim: from the hero to where the player points (its length sets how far a lobbed stone flies).
func act(i: int, weapon: String, aim: Vector2) -> void:
	var h: Dictionary = heroes[i]
	var w: Dictionary = WEAPONS.get(weapon, {})
	if not (state == "fight" or state == "villain") or h.down or w.is_empty() or w.hero != i or h.cool > 0.0 \
			or aim.length() < 0.01 or h.heal or h.guard or w.get("level", 0) > level or pinned == i or h.spirit:
		return
	var dir := aim.normalized()
	h.cool = w.cool
	if weapon == "stick":
		var step: int = (h.swing + 1) % STICK_COMBO.size() if h.swing_t > 0.0 else 0
		var sc: Dictionary = STICK_COMBO[step]
		h.swing = step
		h.cool = sc.cool
		h.swing_t = sc.cool + COMBO_WINDOW
		events.append(["swing", i, dir.x, dir.y, step])
		for id in enemies.keys():
			var e: Dictionary = enemies[id]
			var to: Vector2 = e.pos - h.pos
			if to.length() < sc.reach + KINDS[e.kind].radius and (to.length() < 0.5 or to.normalized().dot(dir) > sc.arc):
				_damage(id, sc.dmg, i, dir * sc.knock * 5.0, sc.stun, true, false, "stick")
	elif w.get("cone", false):  # the fire: a short cone of flame in front, every tick it is held
		events.append(["flame", i, dir.x, dir.y])
		for id in enemies.keys():
			var to: Vector2 = enemies[id].pos - h.pos
			if to.length() < w.reach + KINDS[enemies[id].kind].radius and (to.length() < 0.5 or to.normalized().dot(dir) > w.arc):
				_damage(id, w.dmg, i, dir * 0.3, w.stun, true, false, weapon)
	elif w.get("fan", 0) > 0:  # the ice: a fan of shards that slow what they hit
		for k in int(w.fan):
			var d2 := dir.rotated((k - (w.fan - 1) / 2.0) * w.spread)
			var sid := _id()
			shots.append({"id": sid, "hero": i, "weapon": weapon, "lob": false, "pos": h.pos + d2 * 0.5, "dir": d2, "left": w.range, "hit": []})
			events.append(["shot", sid, weapon, h.pos.x, h.pos.y, d2.x, d2.y])
	elif w.get("lob", false):
		_lob(i, weapon, h.pos, h.pos + dir * clampf(aim.length(), 1.5, w.range), true)
	elif w.get("chain", 0) > 0:  # the shock: the nearest enemy ahead, then it jumps on to the next ones
		var first := -1
		var best := INF
		for id in enemies:
			var to: Vector2 = enemies[id].pos - h.pos
			var d := to.length()
			if d < w.range and (d < 1.0 or to.normalized().dot(dir) > 0.7) and d < best:
				best = d
				first = id
		var pts := PackedFloat32Array([h.pos.x, h.pos.y])
		if first < 0:
			pts.append_array([h.pos.x + dir.x * w.range * 0.6, h.pos.y + dir.y * w.range * 0.6])
			events.append(["chain", i, pts])
			return
		var hit := [first]
		while hit.size() < 1 + w.chain:
			var last: Vector2 = enemies[hit.back()].pos
			var nxt := -1
			var nd: float = w.hop
			for id in enemies:
				if not (id in hit) and enemies[id].pos.distance_to(last) < nd:
					nd = enemies[id].pos.distance_to(last)
					nxt = id
			if nxt < 0:
				break
			hit.append(nxt)
		for id in hit:
			pts.append_array([enemies[id].pos.x, enemies[id].pos.y])
		events.append(["chain", i, pts])
		var dmg: float = w.dmg
		for id in hit:
			_damage(id, dmg, i, Vector2.ZERO, w.stun, true, false, weapon)
			dmg *= 0.85
	else:
		var id := _id()
		if w.has("jitter"):  # the machine gun sprays a little
			dir = dir.rotated(rng.randf_range(-w.jitter, w.jitter))
		# build 19: a rocket flies as far as you aim (from 3 m up to its range) and bursts there, or on the first enemy
		var reach: float = clampf(aim.length(), 3.0, w.range) if w.has("explode") else w.range
		shots.append({"id": id, "hero": i, "weapon": weapon, "lob": false, "pos": h.pos + dir * 0.5, "dir": dir, "left": reach,
			"hit": []})
		events.append(["shot", id, weapon, h.pos.x, h.pos.y, dir.x, dir.y])


func _lob(i: int, weapon: String, from: Vector2, to: Vector2, fill: bool, delay := 0.0) -> void:
	var dur := lob_time(from.distance_to(to)) + delay
	var id := _id()
	shots.append({"id": id, "hero": i, "weapon": weapon, "lob": true, "from": from, "to": to, "t": 0.0, "dur": dur, "fill": fill})
	events.append(["lob", id, from.x, from.y, to.x, to.y, dur, weapon])


## A power (R = slot 0, F = slot 1): costs meter, never fills it.
func power(i: int, slot: int, aim: Vector2) -> void:
	var h: Dictionary = heroes[i]
	if not (state == "fight" or state == "villain") or h.down or h.guard or h.heal or slot < 0 or slot > 1 or pinned == i or h.spirit:
		return
	var key: String = powers_for(level, i)[slot]
	var p: Dictionary = POWERS[key]
	if h.meter < p.cost:
		return
	h.meter -= p.cost
	var dir := aim.normalized() if aim.length() > 0.01 else Vector2(0, -1)
	match key:
		"slam":
			events.append(["power", i, key, h.pos.x, h.pos.y, p.radius, 0.0])
			for id in enemies.keys():
				var to: Vector2 = enemies[id].pos - h.pos
				if to.length() < p.radius + KINDS[enemies[id].kind].radius:
					_damage(id, p.dmg, i, to.normalized() * 2.5, p.stun, false)
		"volley":
			var center: Vector2 = h.pos + dir * clampf(aim.length(), 3.0, p.range)
			events.append(["power", i, key, center.x, center.y, p.spread, 0.0])
			for k in int(p.stones):
				var off: Vector2 = Vector2.ZERO if k == 0 else Vector2.from_angle(TAU * k / (p.stones - 1.0)) * p.spread * rng.randf_range(0.6, 1.0)
				_lob(i, "stones", h.pos, center + off, false, k * 0.06)
		"vines":
			var at: Vector2 = h.pos + dir * minf(aim.length(), p.range)
			zones.append({"kind": key, "pos": at, "r": p.radius, "t": p.time, "by": i})
			events.append(["power", i, key, at.x, at.y, p.radius, p.time])
		"bloom":
			zones.append({"kind": key, "pos": h.pos, "r": p.radius, "t": p.time, "by": i})
			events.append(["power", i, key, h.pos.x, h.pos.y, p.radius, p.time])
		"dash":  # Ash charges through everything in his way
			var end := resolve(h.pos + dir * p.len, HERO_RADIUS, circles, boxes, play)
			_lane_hit(i, h.pos, end, p.width, p.dmg, p.stun, 3.0)
			events.append(["power", i, key, end.x, end.y, h.pos.x, h.pos.y])
			h.pos = end
			events.append(["move_hero", i, end.x, end.y])
		"sweep", "firewave":  # a wide arc of laser light / a ring of fire round Ash
			var arc: float = p.get("arc", -2.0)
			events.append(["power", i, key, h.pos.x, h.pos.y, p.radius, dir.angle()])
			for id in enemies.keys():
				var to: Vector2 = enemies[id].pos - h.pos
				if to.length() < p.radius + KINDS[enemies[id].kind].radius and (to.length() < 0.5 or to.normalized().dot(dir) > arc):
					_damage(id, p.dmg, i, to.normalized() * 2.0, p.stun, false)
		"decoy", "slowtime":
			var at2: Vector2 = h.pos + dir * minf(aim.length(), p.get("range", 0.0)) if key == "decoy" else h.pos
			zones.append({"kind": key, "pos": at2, "r": p.radius, "t": p.time, "by": i})
			events.append(["power", i, key, at2.x, at2.y, p.radius, p.time])
		"emp":
			events.append(["power", i, key, h.pos.x, h.pos.y, p.radius, 0.0])
			for id in enemies.keys():
				var e: Dictionary = enemies[id]
				if e.pos.distance_to(h.pos) < p.radius + KINDS[e.kind].radius:
					var tech: bool = e.kind in [DRONE, RIOT, SUIT, MANAGER]
					_damage(id, p.dmg * (2.0 if tech else 1.0), i, Vector2.ZERO, p.stun * (1.4 if tech else 1.0), false)
		"avalanche", "star":
			var target: Vector2 = h.pos + dir * clampf(aim.length(), 2.0, p.range)
			events.append(["power", i, key, target.x, target.y, p.radius, 0.0])
			if key == "star":  # it falls from the sky a moment later
				_lob(i, key, target + Vector2(0.1, -0.1), target, false, p.delay)
			else:
				_lob(i, key, h.pos, target, false)
		"icewall":  # a wall of ice across the aim: blocks the way and freezes what touches it
			var c2: Vector2 = h.pos + dir * p.dist
			var rot := dir.orthogonal().angle()
			var bx := [c2.x, c2.y, p.half, 0.45, rot]
			boxes.append(bx)
			zones.append({"kind": key, "pos": c2, "r": p.half, "t": p.time, "by": i, "box": bx, "rot": rot})
			events.append(["power", i, key, c2.x, c2.y, p.half, rot])
		"barrage":
			var center2: Vector2 = h.pos + dir * clampf(aim.length(), 3.0, p.range)
			events.append(["power", i, key, center2.x, center2.y, p.spread, 0.0])
			for k in int(p.rockets):
				var off2: Vector2 = Vector2.ZERO if k == 0 else Vector2.from_angle(TAU * k / (p.rockets - 1.0)) * p.spread * rng.randf_range(0.5, 1.0)
				_lob(i, "rocket_lob", h.pos, center2 + off2, false, k * 0.1)
		"boulder":  # a boulder rolls down a long lane
			var end2: Vector2 = h.pos + dir * p.len
			_lane_hit(i, h.pos, end2, p.width, p.dmg, p.stun, 3.0)
			events.append(["power", i, key, end2.x, end2.y, h.pos.x, h.pos.y])
		"spirit":  # both heroes: a shield that soaks most damage for a while, and a little heal
			events.append(["power", i, key, h.pos.x, h.pos.y, 2.0, p.time])
			for hh in heroes:
				if not hh.down:
					hh.shield_t = p.time
					var amt := minf(p.heal, hh.max - hh.hp)
					hh.hp += amt
					contribution[ANA] += amt


## Everyone in a lane from a to b (width wide) takes a hit and is shoved aside.
func _lane_hit(i: int, a: Vector2, b: Vector2, width: float, dmg: float, stun: float, push: float) -> void:
	for id in enemies.keys():
		var e: Dictionary = enemies[id]
		var cp := Geometry2D.get_closest_point_to_segment(e.pos, a, b)
		if e.pos.distance_to(cp) < width + KINDS[e.kind].radius:
			var side: Vector2 = (e.pos - cp).normalized() if e.pos.distance_to(cp) > 0.05 else (b - a).normalized().orthogonal()
			_damage(id, dmg, i, side * push, stun, false)


static func powers_for(l: int, i: int) -> Array:
	return LEVEL_POWERS[clampi(l, 0, LEVEL_POWERS.size() - 1)][i]


func _zones(dt: float) -> void:
	for z in zones.duplicate():
		z.t -= dt
		if z.t <= 0.0:
			zones.erase(z)
			if z.has("box"):
				boxes.erase(z.box)
				events.append(["thaw", z.pos.x, z.pos.y])
			continue
		if z.kind == "decoy":  # enemies chase the hologram (see _move_enemies)
			continue
		if z.kind == "slowtime" or z.kind == "icewall":
			for id in enemies.keys():
				var e: Dictionary = enemies[id]
				var inside: bool = e.pos.distance_to(z.pos) < z.r + KINDS[e.kind].radius
				if z.kind == "icewall":  # only the ones touching the wall
					var local: Vector2 = (e.pos - z.pos).rotated(-z.rot)
					inside = absf(local.x) < z.r + 0.4 and absf(local.y) < 1.1
				if inside:
					e.slow = maxf(e.get("slow", 0.0), 0.2)
					if z.kind == "icewall" and not KINDS[e.kind].get("boss", false):
						e.root = 0.2
			continue
		if z.kind == "vines":  # holds everyone inside stunned, no damage (the brute is only slowed)
			for id in enemies.keys():
				var e: Dictionary = enemies[id]
				if e.pos.distance_to(z.pos) < z.r + KINDS[e.kind].radius:
					e.root = 0.2
					if not KINDS[e.kind].get("boss", false):
						e.stun = maxf(e.stun, 0.2)
						e.wind = 0.0
		else:
			for h in heroes:
				if not h.down and h.pos.distance_to(z.pos) < z.r and h.hp < h.max:
					var amount := minf(POWERS.bloom.rate * dt, h.max - h.hp)
					h.hp += amount
					contribution[ANA] += amount


func _fill(i: int, amount: float) -> void:
	heroes[i].meter = minf(METER_MAX, heroes[i].meter + amount)


func set_heal(i: int, on: bool) -> void:
	heroes[i].heal_want = on and i == ANA and pinned != i and not heroes[i].spirit
	heroes[i].heal = heroes[i].heal_want and not heroes[i].heal_lock and not heroes[i].down and not heroes[i].shell


## B: the secret bond power, once per level, when the partner is under 20% (and still up).
func bond(i: int) -> void:
	var mate: Dictionary = heroes[1 - i]
	if state != "fight" or bond_used[i] or heroes[i].down or mate.down or mate.hp >= mate.max * BOND_BELOW \
			or heroes[i].spirit or mate.spirit:
		return
	bond_used[i] = true
	if i == ASH:  # rage: hits harder, runs faster, takes less, and a burst of health
		heroes[ASH].rage_t = RAGE.time
		heroes[ASH].hp = minf(heroes[ASH].max, heroes[ASH].hp + RAGE.heal)
		events.append(["bond", ASH, "rage"])
	else:  # diamond shell: Ana can't move or be hurt, Ash heals to full; it breaks 10 s after
		var n: Dictionary = heroes[ANA]
		n.shell = true
		n.shell_t = -1.0
		n.heal = false
		events.append(["bond", ANA, "shell"])


func _bonds(dt: float) -> void:
	var a: Dictionary = heroes[ASH]
	var n: Dictionary = heroes[ANA]
	if a.rage_t > 0.0:
		a.rage_t -= dt
		if a.rage_t <= 0.0:
			events.append(["bond_end", ASH])
	if n.shell:
		if n.shell_t < 0.0:
			if a.hp < a.max and not a.down:
				var amount := minf(a.max / SHELL.heal_time * dt, a.max - a.hp)
				a.hp += amount
				contribution[ANA] += amount
			else:
				n.shell_t = SHELL.after
		else:
			n.shell_t -= dt
			if n.shell_t <= 0.0:
				n.shell = false
				n.shell_t = -1.0
				events.append(["bond_end", ANA])


## Ash's right click: hold to guard (less damage, pulls nearby enemies onto him, can't attack).
func set_guard(i: int, on: bool) -> void:
	heroes[i].guard_want = on and i == ASH
	heroes[i].guard = heroes[i].guard_want and not heroes[i].guard_lock and not heroes[i].down


func set_revive(i: int, on: bool) -> void:
	heroes[i].reviving = on and i == ANA


## Only Ana can drink a healing potion; it heals both heroes (a downed Ash still needs a revive).
func drink(i: int) -> void:
	if i != ANA or potions <= 0 or heroes[ANA].down or state != "fight":
		return
	var useful := false
	for h in heroes:
		useful = useful or (not h.down and h.hp < h.max)
	if not useful:
		return
	potions -= 1
	for h in heroes:
		if not h.down:
			h.hp = minf(h.max, h.hp + POTION_HEAL)
	events.append(["drink", i])


# ---------------------------------------------------------------- the stage, step by step

## Ash's guard drains while held; empty, it breaks and must refill completely.
func _guard(dt: float) -> void:
	var a: Dictionary = heroes[ASH]
	a.guard = a.guard_want and not a.guard_lock and not a.down
	if a.guard:
		a.guard_e -= dt / GUARD_TIME
		if a.guard_e <= 0.0:
			a.guard_e = 0.0
			a.guard_lock = true
			a.guard = false
			events.append(["guard_break", ASH])
	else:
		a.guard_e = minf(1.0, a.guard_e + dt * GUARD_RECHARGE)
		if a.guard_lock and a.guard_e >= 1.0:
			a.guard_lock = false


func step(dt: float) -> void:
	if state == "campfire":
		_campfire(dt)
		return
	if reveal_t > 0.0:  # both answers on screen (build 20: also after different answers, before choosing again)
		reveal_t -= dt
		return
	if state == "choice" or state == "ending":  # waiting on both picks / the ending card
		return
	if state == "loot":
		_loot(dt)
		return
	if state == "villain":  # a villain ending: the players are him, the game plays the heroes
		for h in heroes:
			h.cool = maxf(0.0, h.cool - dt)
			h.shield_t = maxf(0.0, h.shield_t - dt)
		_villain(dt)
		_villain_heroes(dt)
		_move_enemies(dt)  # his puppets
		_move_shots(dt)
		_move_lobs(dt)
		_support(dt)
		_zones(dt)
		return
	if state != "fight":
		timer -= dt
		if timer <= 0.0 and state == "failed":
			start_stage(true)
		elif timer <= 0.0 and state == "gameover":
			reset()
		elif timer <= 0.0 and state == "clear":
			start_campfire()
		elif timer <= 0.0 and state == "stage_clear":
			if heroes[ASH].down:  # a downed Ash gets up between stages: that is the game's revive
				heroes[ASH].down = false
				heroes[ASH].hp = heroes[ASH].max * REVIVE_HP
				revives_left = maxi(0, revives_left - 1)
				events.append(["revived", ASH])
			stage += 1
			stage_potions = potions
			start_stage(false)
		return
	for h in heroes:
		h.cool = maxf(0.0, h.cool - dt)
		h.swing_t -= dt
		h.combo_t -= dt
		if h.combo_t <= 0.0:
			h.combo = 0
	_guard(dt)
	_bonds(dt)
	_waves(dt)
	_move_enemies(dt)
	_move_shots(dt)
	_move_bolts(dt)
	_move_lobs(dt)
	_move_cells(dt)
	_support(dt)
	_zones(dt)
	_pickups()
	for h in heroes:
		h.shield_t = maxf(0.0, h.shield_t - dt)
	if heroes[ANA].down and state == "fight":  # Ana down fails the stage (Ash must protect her)
		state = "failed"
		timer = END_DELAY
		events.append(["failed"])


func _waves(dt: float) -> void:
	var waves: Array = stages[stage].waves
	timer -= dt
	if to_spawn.is_empty() and enemies.is_empty() and puzzle.is_empty():
		if wave_live:
			wave_live = false
			if wave + 1 >= waves.size():
				var last := stage + 1 >= stages.size()
				pinned = -1
				state = "clear" if last else "stage_clear"
				timer = END_DELAY if last else STAGE_GAP
				events.append(["clear"] if last else ["stage_clear", stage + 1, stages[stage + 1].name])
				if last and level < LEVELS.size() - 1:
					_start_loot()
				return
			timer = WAVE_GAP
		elif timer <= 0.0:
			wave += 1
			wave_live = true
			var wd = waves[wave]
			for kind in wave_kinds(wd):
				to_spawn.append(kind)
			for n in range(to_spawn.size() - 1, 0, -1):  # shuffle with our own seed
				var j := rng.randi_range(0, n)
				var tmp: int = to_spawn[n]
				to_spawn[n] = to_spawn[j]
				to_spawn[j] = tmp
			carriers_left = CARRIERS_PER_WAVE
			events.append(["wave", wave + 1, waves.size()])
			if pinned >= 0 and wave >= pin_until:  # the reunion
				events.append(["unpinned", pinned])
				pinned = -1
			if wd is Dictionary and wd.has("puzzle"):
				_start_puzzle(wd.puzzle)
			if wd is Dictionary and wd.get("pin", false):
				pinned = ANA  # build 21 (Yash): Ana is always the one caught, so there is one film
				pin_until = wave + PIN_WAVES
				heroes[pinned].heal = false
				heroes[pinned].guard = false
				if level == 2:  # build 19: the trap springs at the cave mouth (it matches the story scene)
					var ph: Dictionary = heroes[pinned]
					ph.pos = resolve(TRAP_AT, HERO_RADIUS, circles, boxes, play)
					events.append(["move_hero", pinned, ph.pos.x, ph.pos.y])
				events.append(["pinned", pinned])
	elif not to_spawn.is_empty() and timer <= 0.0:
		var kind: int = to_spawn.pop_back()
		var is_boss: bool = KINDS[kind].get("boss", false)
		var g: Vector2 = boss_gate if is_boss else gates[rng.randi() % gates.size()]
		var pack: bool = KINDS[kind].get("pack", false) or kind == DOG
		if pack and pack_gate != Vector2.ZERO:
			g = pack_gate  # dogs and wolves arrive in packs through one gate
		# spread the potion carriers through the wave: each new enemy carries with chance left / (still to come)
		var carrier := not is_boss and carriers_left > 0 and rng.randf() * (to_spawn.size() + 1) < carriers_left
		if carrier:
			carriers_left -= 1
		var id := spawn(kind, g, carrier)
		if is_boss:
			events.append(["boss", id, KINDS[kind].name])
		timer = SPAWN_GAP
		if pack:
			pack_left -= 1
			if pack_left <= 0:
				pack_left = 4
				pack_gate = Vector2.ZERO
			else:
				if pack_gate == Vector2.ZERO:
					pack_gate = g
				timer = 0.15
		if not to_spawn.is_empty() and (to_spawn.back() == DOG or KINDS[to_spawn.back()].get("pack", false)) and pack_gate == Vector2.ZERO:
			pack_gate = gates[rng.randi() % gates.size()]
	elif to_spawn.is_empty() and not puzzle.is_empty():
		puzzle.t -= dt  # while Ana works, stragglers keep walking in
		if puzzle.t <= 0.0:
			puzzle.t = PUZZLE_TRICKLE
			if enemies.size() < 4:
				var ks := wave_kinds(waves[wave])
				var tk: int = ks[rng.randi() % ks.size()] if not ks.is_empty() else JOGGER
				if KINDS[tk].get("boss", false):
					tk = ks[0]
				spawn(tk, gates[rng.randi() % gates.size()])


## The kinds in a wave: an Array of counts in KINDS order, or a Dictionary {kind: count, "option": ...}.
static func wave_kinds(wd) -> Array:
	var out := []
	if wd is Array:
		for kind in wd.size():
			for n in wd[kind]:
				out.append(kind)
	else:
		for key in wd:
			if key is int:
				for n in wd[key]:
					out.append(key)
	return out


# ---------------------------------------------------------------- Ana's puzzles

func _start_puzzle(kind: String) -> void:
	var at := resolve(puzzle_at, 0.5, circles, boxes, play)
	puzzle = {"kind": kind, "pos": at, "seq": _puzzle_seq(4), "at": 0, "done": 0, "t": PUZZLE_TRICKLE}
	events.append(["puzzle", kind, at.x, at.y])


func _puzzle_seq(n: int) -> Array:
	var out := []
	for k in n:
		out.append(rng.randi() % 4)
	return out


## Ana presses an arrow (0 up, 1 right, 2 down, 3 left) while standing at the puzzle.
func puzzle_key(i: int, d: int) -> void:
	if puzzle.is_empty() or i != ANA or heroes[ANA].down or state != "fight" or pinned == ANA \
			or heroes[ANA].pos.distance_to(puzzle.pos) > PUZZLE_RANGE:
		return
	if d == puzzle.seq[puzzle.at]:
		puzzle.at += 1
		events.append(["pz_ok", puzzle.at])
		if puzzle.at >= puzzle.seq.size():
			puzzle.done += 1
			events.append(["pz_lock", puzzle.done, PUZZLE_LOCKS])
			if puzzle.done >= PUZZLE_LOCKS:
				events.append(["pz_done", puzzle.kind])
				_fill(ANA, 30.0)
				contribution[ANA] += 150.0  # solving it counts for her share
				puzzle = {}
				return
			puzzle.seq = _puzzle_seq(4 + puzzle.done)
			puzzle.at = 0
	else:
		puzzle.at = 0
		events.append(["pz_wrong"])


## A new enemy at pos (one from outside the park walks in through its gate first).
func spawn(kind: int, pos: Vector2, carrier := false) -> int:
	var id := _id()
	enemies[id] = {"kind": kind, "pos": pos, "hp": KINDS[kind].hp, "cool": 1.0, "rot": 0.0,
		"anim": 0, "stun": 0.0, "wind": 0.0, "wdir": Vector2.ZERO, "carrier": carrier, "side": 0.0,
		"side_dir": Vector2.ZERO, "wp": pos.length() > play - 2.0, "waypoint": pos.normalized() * (play - 2.0),
		"move": "", "dash": 0.0, "dash_hit": [], "charge_cool": 3.0, "root": 0.0,
		"summon_t": KINDS[kind].get("summon_cool", 0.0) * 0.6, "throw_t": 2.0, "line_t": 3.0, "angry": false, "grid_t": 8.0, "target": Vector2.ZERO, "slow": 0.0}
	return id


func _target(e: Dictionary) -> int:
	var best := -1
	var best_d := INF
	for i in 2:
		if heroes[i].down or heroes[i].spirit:
			continue
		var d: float = e.pos.distance_to(heroes[i].pos)
		if (e.kind == THIEF or KINDS[e.kind].get("thief", false)) and i == ANA:
			d *= 0.5  # thieves and monkeys go for Ana's bag
		if i == ASH and heroes[ASH].guard and d < GUARD_PULL and not KINDS[e.kind].get("boss", false):
			d *= 0.1  # Ash guarding draws everyone near onto him
		if d < best_d:
			best_d = d
			best = i
	return best


func _decoy_near(p: Vector2) -> Dictionary:
	for z in zones:
		if z.kind == "decoy" and z.pos.distance_to(p) < POWERS.decoy.pull:
			return z
	return {}


func _move_enemies(dt: float) -> void:
	var list := enemies.values()
	for id in enemies.keys():
		if id == villain.get("id", -1):  # the players steer him in a villain ending
			continue
		var e: Dictionary = enemies[id]
		var k: Dictionary = KINDS[e.kind]
		e.cool = maxf(0.0, e.cool - dt)
		e.slow = maxf(0.0, e.get("slow", 0.0) - dt)
		var boss: bool = k.get("boss", false)
		var lines: Dictionary = BOSS_LINES.get(e.kind, {})
		var rage := 0.75 if boss and e.hp < k.hp * 0.4 else 1.0  # the brute speeds up when hurt
		e.charge_cool = maxf(0.0, e.charge_cool - dt)
		e.root = maxf(0.0, e.root - dt)
		var held := 0.0 if e.root > 0.0 and not boss else (0.45 if e.root > 0.0 else 1.0)  # vines
		if e.slow > 0.0:  # ice shards, slow time, an ice wall
			held *= 0.4
		if boss and not e.wp and e.dash <= 0.0:
			e.summon_t -= dt
			if e.summon_t <= 0.0:  # the brute whistles up stray dogs; the manager's invite calls in employees
				e.summon_t = k.summon_cool * (0.65 if rage < 1.0 else 1.0)
				events.append(["summon", id])
				var sk: int = k.get("summon_kind", DOG)
				if lines.has("summon"):
					events.append(["line", id, lines.summon])
					e.line_t = 5.0
				var sn: int = k.get("summon_n", 2)
				for n in (sn + 1 if rage < 1.0 else sn):
					spawn(sk, resolve(e.pos + Vector2.from_angle(rng.randf() * TAU) * 2.2, KINDS[sk].radius, circles, boxes, play))
		if not e.wp and not lines.is_empty():
			e.line_t -= dt
			if rage < 1.0 and not e.angry:
				e.angry = true
				events.append(["line", id, lines.rage])
				e.line_t = 6.0
			elif e.line_t <= 0.0:
				e.line_t = 6.5 + rng.randf() * 2.0
				events.append(["line", id, lines.idle[rng.randi() % lines.idle.size()]])
		if not e.wp and k.has("throw_cool"):
			e.throw_t -= dt
		if not e.wp and k.has("grid_cool"):
			e.grid_t -= dt
			if e.grid_t <= 0.0 and e.wind <= 0.0 and e.dash <= 0.0 and e.stun <= 0.0:
				e.grid_t = k.grid_cool * (0.75 if rage < 1.0 else 1.0)
				_grid(id, k)
		if e.stun > 0.0:
			e.stun -= dt
			e.anim = 2
			continue
		if e.dash > 0.0:  # the brute's charge: runs down the lane, hitting each hero once
			_dash(id, e, dt)
			continue
		if e.wind > 0.0:  # telegraphing: stands still, then the hit lands on whoever is still in front
			e.wind -= dt
			e.anim = 1 if e.move != "charge" else 3
			if e.wind <= 0.0:
				if e.move == "throw":  # the laptops leave his hand for the circles he marked
					var side: Vector2 = e.wdir.orthogonal()
					var n_l: int = k.get("barrage", 1) + (2 if rage < 1.0 else 0)
					for li in n_l:
						var off := 0.0 if li == 0 else (2.6 * ceilf(li / 2.0) * (1.0 if li % 2 == 1 else -1.0))
						var at: Vector2 = e.target + side * off + e.wdir * (rng.randf() - 0.5) * 1.2 * float(li > 0)
						var tt: float = k.throw_time + li * 0.12
						lobs.append({"pos": at, "t": tt, "r": k.throw_r, "dmg": k.throw_dmg})
						events.append(["laptop", id, at.x, at.y, k.throw_r, tt, k.get("throw_look", "laptop")])
					e.cool = 0.6
					e.anim = 3
				elif e.move == "shoot":
					bolts.append({"pos": e.pos + e.wdir * 0.6, "dir": e.wdir, "left": k.range + 2.0, "dmg": k.dmg})
					events.append(["bolt", id])
					e.cool = k.cool
					e.anim = 3
				elif e.move == "charge":
					e.dash = k.charge_len / k.charge_speed
					e.dash_hit = []
					e.anim = 4
					events.append(["strike", id])
				else:
					_strike(id, e)
					e.cool = k.cool * rage
					e.anim = 3
			continue
		var t := _target(e)
		if t < 0:
			e.anim = 3
			continue
		var decoy := _decoy_near(e.pos) if not boss else {}
		if not decoy.is_empty() and not e.wp:  # the hologram: they run to it and swing at nothing
			var tod: Vector2 = decoy.pos - e.pos
			e.rot = atan2(tod.x, tod.y)
			if tod.length() > k.reach + 0.6:
				e.pos = resolve(e.pos + tod.normalized() * k.speed * dt * held, k.radius, circles, boxes, play)
				e.anim = 0
			else:
				e.anim = 1
			continue
		# walk in through the gate first; only then chase (the old order let an enemy "hit" from the gate)
		if e.wp and e.pos.distance_to(e.waypoint) < 1.0:
			e.wp = false
		var goal: Vector2 = e.waypoint if e.wp else heroes[t].pos
		var to: Vector2 = goal - e.pos
		var dist := to.length()
		if k.get("ranged", false) and not e.wp:  # a drone: hover at a distance, circle a little, then fire
			e.rot = atan2(to.x, to.y)
			var dirn: Vector2 = to / maxf(dist, 0.001)
			if dist < k.range and e.cool <= 0.0:
				e.move = "shoot"
				e.wind = k.windup
				e.wdir = dirn
				e.anim = 1
				events.append(["windup", id, e.wind, k.range, e.wdir.x, e.wdir.y, CHARGE_COS])
				continue
			var want: Vector2 = (heroes[t].pos - dirn * k.keep) - e.pos
			var orbit := Vector2(-dirn.y, dirn.x) * (1.0 if id % 2 == 0 else -1.0)
			var mv: Vector2 = want.limit_length(1.0) + orbit * 0.45
			e.pos = resolve(e.pos + mv.normalized() * k.speed * dt * held, k.radius, circles, boxes, play)
			e.anim = 0
			continue
		if k.has("throw_cool") and not e.wp and e.throw_t <= 0.0 and dist > 4.0 and dist < 16.0:
			e.rot = atan2(to.x, to.y)
			e.move = "throw"
			e.wind = k.throw_windup
			e.wdir = to / dist
			e.target = heroes[t].pos
			e.throw_t = k.throw_cool * rage
			e.anim = 1
			continue
		if k.has("charge_len") and not e.wp and e.charge_cool <= 0.0 and dist > k.get("charge_min", 5.0) and dist < k.charge_len:
			e.rot = atan2(to.x, to.y)
			e.move = "charge"
			e.wind = k.charge_windup * rage
			e.wdir = to / dist
			e.charge_cool = k.charge_cool * (0.8 + rng.randf() * 0.4)
			if lines.has("charge"):
				events.append(["line", id, lines.charge])
				e.line_t = 5.0
			events.append(["windup", id, e.wind, k.charge_len, e.wdir.x, e.wdir.y, CHARGE_COS])
			continue
		if not e.wp and dist < k.reach + HERO_RADIUS:
			e.rot = atan2(to.x, to.y)
			if e.cool <= 0.0:
				e.move = "slam" if boss else "hit"
				e.wind = k.windup * rage
				e.wdir = to / maxf(dist, 0.001)
				e.anim = 1
				events.append(["windup", id, e.wind, k.reach + HERO_RADIUS, e.wdir.x, e.wdir.y, -1.0 if boss else STRIKE_COS])
			else:
				e.anim = 3
			continue
		e.anim = 0
		var move: Vector2 = to / maxf(dist, 0.001) * k.speed / rage * dt * held
		if e.side > 0.0:  # walking round something in the way
			e.side -= dt
			move = (e.side_dir + to / maxf(dist, 0.001) * 0.3).normalized() * k.speed * dt * held
		# keep a little space between enemies
		for o in list:
			if o != e:
				var away: Vector2 = e.pos - o.pos
				var d := away.length()
				var room: float = k.radius + KINDS[o.kind].radius + 0.15
				if d < room and d > 0.001:
					move += away / d * (room - d) * 0.5
		var before: Vector2 = e.pos
		e.pos += move
		e.rot = atan2(move.x, move.y)
		if not e.wp:
			e.pos = resolve(e.pos, k.radius, circles, boxes, play)
			if e.side <= 0.0 and e.pos.distance_to(before) < 0.3 * move.length():
				e.side = 0.9
				e.side_dir = to.orthogonal().normalized() * (1.0 if rng.randf() < 0.5 else -1.0)


func _strike(id: int, e: Dictionary) -> void:
	var k: Dictionary = KINDS[e.kind]
	events.append(["strike", id] if e.move != "slam" else ["slam", id, e.pos.x, e.pos.y, k.reach + HERO_RADIUS])
	for i in 2:
		if heroes[i].down:
			continue
		var to: Vector2 = heroes[i].pos - e.pos
		var d := to.length()
		var in_front: bool = d < 0.4 or to.normalized().dot(e.wdir) > STRIKE_COS or e.move == "slam"
		if d < k.reach + HERO_RADIUS + 0.15 and in_front:
			_hurt(i, k.dmg)


func _move_bolts(dt: float) -> void:
	for b in bolts.duplicate():
		b.pos += b.dir * BOLT_SPEED * dt
		b.left -= BOLT_SPEED * dt
		var hit := false
		for i in 2:
			if not heroes[i].down and heroes[i].pos.distance_to(b.pos) < HERO_RADIUS + 0.25:
				_hurt(i, b.dmg)
				hit = true
				break
		if hit or b.left <= 0.0:
			bolts.erase(b)


## Go to another level (the game loads its arena, then calls setup(), which starts stage 1).
func start_level(l: int) -> void:
	level = clampi(l, 0, LEVELS.size() - 1)
	stages = LEVELS[level].stages
	stage = 0
	events.append(["level", level, LEVELS[level].name])


## The spreadsheet storm: a grid of cells around the heroes; the checkerboard's first half blows up,
## then the other half, so stand on a cell of the second colour and then step across.
func _grid(id: int, k: Dictionary) -> void:
	var live := heroes.filter(func(h): return not h.down)
	if live.is_empty():
		return
	var c := Vector2.ZERO
	for h in live:
		c += h.pos
	c /= live.size()
	var n: int = k.grid_n
	var st: float = k.grid_step
	events.append(["line", id, BOSS_LINES.get(enemies[id].kind, {}).get("grid", GRID_LINE)])
	events.append(["grid", id, c.x, c.y, st, n, k.grid_t])
	for i in n:
		for j in n:
			var p := c + Vector2(i - (n - 1) / 2.0, j - (n - 1) / 2.0) * st
			if p.length() > play - 0.5:
				continue
			cells.append({"pos": p, "half": st / 2.0, "t": k.grid_t * (1.0 if (i + j) % 2 == 0 else 2.0), "dmg": k.grid_dmg})


func _move_cells(dt: float) -> void:
	for cl in cells.duplicate():
		cl.t -= dt
		if cl.t <= 0.0:
			cells.erase(cl)
			events.append(["cell", cl.pos.x, cl.pos.y])
			for i in 2:
				var d: Vector2 = (heroes[i].pos - cl.pos).abs()
				if not heroes[i].down and d.x < cl.half and d.y < cl.half:
					_hurt(i, cl.dmg)


func _move_lobs(dt: float) -> void:
	for l in lobs.duplicate():
		l.t -= dt
		if l.t <= 0.0:  # the laptop lands: whoever is still in the circle is hit
			lobs.erase(l)
			events.append(["land", l.pos.x, l.pos.y, l.r])
			for i in 2:
				if not heroes[i].down and heroes[i].pos.distance_to(l.pos) < l.r + HERO_RADIUS * 0.5:
					_hurt(i, l.dmg)


func _dash(id: int, e: Dictionary, dt: float) -> void:
	var k: Dictionary = KINDS[e.kind]
	var before: Vector2 = e.pos
	var slow := 0.45 if e.root > 0.0 else 1.0
	e.pos = resolve(e.pos + e.wdir * k.charge_speed * slow * dt, k.radius, circles, boxes, play)
	e.dash -= dt
	e.anim = 4
	for i in 2:
		if not heroes[i].down and not (i in e.dash_hit) and heroes[i].pos.distance_to(e.pos) < k.radius + HERO_RADIUS + 0.3:
			e.dash_hit.append(i)
			_hurt(i, k.charge_dmg)
	if e.pos.distance_to(before) < k.charge_speed * slow * dt * 0.3:
		e.dash = 0.0  # ran into something
	if e.dash <= 0.0:
		e.dash = 0.0
		e.cool = 0.8
		e.anim = 3


static func lob_time(dist: float) -> float:
	return 0.3 + dist * 0.04


func _move_shots(dt: float) -> void:
	for s in shots.duplicate():
		var w: Dictionary = WEAPONS[s.weapon]
		if s.lob:
			s.t += dt
			if s.t >= s.dur:  # the stone lands: everyone in the splash is hit
				if s.weapon in ["star", "avalanche", "rocket_lob"]:
					events.append(["boom", s.to.x, s.to.y, w.splash, s.weapon])
				for id in enemies.keys():
					var e: Dictionary = enemies[id]
					if e.pos.distance_to(s.to) < w.splash + KINDS[e.kind].radius:
						_damage(id, w.dmg, s.hero, (e.pos - s.to).normalized() * 1.5, w.stun, s.get("fill", true), false, s.weapon)
				shots.erase(s)
				events.append(["splash", s.id, s.to.x, s.to.y])
			continue
		var stride: float = w.speed * dt
		var from: Vector2 = s.pos
		s.pos += s.dir * stride
		s.left -= stride
		var done: bool = s.left <= 0.0
		for id in enemies.keys():  # a laser bolt flies on through up to `pierce` enemies
			if not enemies.has(id) or id in s.hit:
				continue
			var e: Dictionary = enemies[id]
			# swept test: a fast bolt can cover more than an enemy's width in one tick
			if e.pos.distance_to(Geometry2D.get_closest_point_to_segment(e.pos, from, s.pos)) < KINDS[e.kind].radius + 0.3:
				s.hit.append(id)
				if w.has("slow"):
					e.slow = maxf(e.get("slow", 0.0), w.slow)
				_damage(id, w.dmg, s.hero, s.dir * 1.2, w.stun, true, false, s.weapon)
				if s.hit.size() >= w.get("pierce", 1):
					done = true
					break
		if done and w.has("explode"):  # a rocket bursts where it hits (or at the end of its flight)
			_explode(s.hero, s.pos, w.explode, w.blast, w.stun, s.weapon)
		if done:
			shots.erase(s)
			events.append(["shot_end", s.id])


func _support(dt: float) -> void:
	var ash: Dictionary = heroes[ASH]
	var ana: Dictionary = heroes[ANA]
	var near: bool = ana.pos.distance_to(ash.pos) < HEAL_RANGE
	ana.heal = ana.heal_want and not ana.heal_lock and not ana.down and not ana.shell
	ana.healing = ana.heal and not ash.down and near and ash.hp < ash.max
	if ana.healing:
		var amount := minf(HEAL_RATE * dt, ash.max - ash.hp)
		ash.hp += amount
		contribution[ANA] += amount
		_fill(ANA, amount * METER_HEAL)
		ana.heal_e -= dt / HEAL_TIME
		if ana.heal_e <= 0.0:  # dry: it has to refill completely before it works again
			ana.heal_e = 0.0
			ana.heal_lock = true
			ana.heal = false
			ana.healing = false
			events.append(["heal_dry", ANA])
	else:
		ana.heal_e = minf(1.0, ana.heal_e + dt * HEAL_RECHARGE)
		if ana.heal_lock and ana.heal_e >= 1.0:
			ana.heal_lock = false
	if ash.down and ana.reviving and revives_left > 0 and ana.pos.distance_to(ash.pos) < REVIVE_RANGE:
		ana.revive_t += dt
		if ana.revive_t >= REVIVE_TIME:
			revives_left -= 1
			ash.down = false
			ash.hp = ash.max * REVIVE_HP
			ana.revive_t = 0.0
			events.append(["revived", ASH])
	else:
		ana.revive_t = 0.0


func _pickups() -> void:
	for id in pickups.keys():
		for i in 2:
			if not heroes[i].down and heroes[i].pos.distance_to(pickups[id]) < PICKUP_RANGE:
				pickups.erase(id)
				potions += 1
				events.append(["pickup", id, i])
				break


## fill: whether this hit fills the power meter (powers don't); quiet: no hit event (damage over time).
func _damage(id: int, amount: float, by: int, push: Vector2, stun: float, fill := true, quiet := false, weapon := "") -> void:
	if not enemies.has(id):
		return
	var e: Dictionary = enemies[id]
	var h: Dictionary = heroes[by]
	if h.rage_t > 0.0:
		amount *= RAGE.dmg
	if h.shell:
		amount *= SHELL.dmg
	var stone: float = KINDS[e.kind].get("stone", 1.0)
	if stone < 1.0 and weapon in WEAPONS and not WEAPONS[weapon].get("heavy", false) and WEAPONS[weapon].get("pierce", 1) <= 1 \
			and not e.get("weak", false):
		amount *= stone  # stone skin: only heavy hits (stick, stones, rockets) and the laser bite properly
		if not quiet and rng.randf() < 0.3:
			events.append(["stone", id])
	var sh: float = KINDS[e.kind].get("shield", 0.0)
	if sh > 0.0 and weapon in WEAPONS and not WEAPONS[weapon].get("pierce_shield", false) and e.stun <= 0.0 and e.root <= 0.0:
		var to_h: Vector2 = heroes[by].pos - e.pos
		if to_h.length() > 0.01 and to_h.normalized().dot(Vector2(sin(e.rot), cos(e.rot))) > 0.35:
			amount *= sh  # straight into the shield: a dull clang, no stagger
			stun = 0.0
			push = Vector2.ZERO
			events.append(["block", id])
	if id == villain.get("id", -1):
		amount *= VILLAIN_TAKEN
		if villain.skin_t > 0.0:
			amount = 0.0
			if not quiet and rng.randf() < 0.3:
				events.append(["stone", id])
	e.hp -= amount
	if fill:
		h.combo = h.combo + 1 if h.combo_t > 0.0 else 1
		h.combo_t = 1.6
		_fill(by, METER_GAIN.get(weapon, 0.4) * (1.0 + minf(h.combo, 10) * 0.05))
	if stun > 0.0 and not KINDS[e.kind].get("boss", false):  # the brute shrugs off staggers
		e.stun = stun
		e.pos += push * 0.2
		if e.wind > 0.0:
			e.wind = 0.0
			e.cool = KINDS[e.kind].cool * 0.5
			events.append(["cancel", id])
	contribution[by] += amount
	if not quiet:
		events.append(["hit", id, amount])
	var kd: Dictionary = KINDS[e.kind]
	if kd.has("escape") and e.hp < kd.hp * kd.escape and state == "fight":
		_escape(id)
		return
	if kd.has("choice") and not choice_done and e.hp < kd.hp * kd.choice and state == "fight":
		_start_choice(id)
		return
	if e.hp <= 0.0 and (finale or id == villain.get("id", -1)):
		e.hp = 0.0
		events.append(["die", id, e.kind, e.pos.x, e.pos.y])
		enemies.erase(id)
		_ending(("good_ash" if sacrificed == ASH else "good_ana") if finale else "villain_lost")
		return
	if e.hp <= 0.0:
		if KINDS[e.kind].get("boss", false):
			boss_fell = e.pos
		enemies.erase(id)
		kills += 1
		if fill:
			_fill(by, METER_KILL)
		events.append(["die", id, e.kind, e.pos.x, e.pos.y])
		# only carriers drop (build 9: no free potion while Ash is down; a revive has to be earned)
		if e.get("carrier", false):
			var pid := _id()
			pickups[pid] = e.pos
			events.append(["drop", pid])


func _hurt(i: int, amount: float) -> void:
	var h: Dictionary = heroes[i]
	if h.down or god:
		return
	if h.shell or h.spirit:  # inside the diamond shell nothing gets through; a spirit can't be hurt
		return
	if pinned == i:
		amount *= PIN_TAKEN
	if h.shield_t > 0.0:
		amount *= POWERS.spirit.taken
	if finale:  # he is weakened after the sacrifice
		amount *= 0.5
	if i == ASH and h.guard:
		amount *= GUARD_TAKEN
	if h.rage_t > 0.0:
		amount *= RAGE.taken
	h.hp = maxf(0.0, h.hp - amount)
	events.append(["hurt", i, amount])
	if h.hp <= 0.0:
		h.down = true
		h.heal = false
		events.append(["down", i])
		if i == ASH and revives_left <= 0 and state == "fight":  # no revive left: game over
			state = "gameover"
			timer = END_DELAY + 1.0
			events.append(["gameover"])


func _explode(i: int, at: Vector2, r: float, dmg: float, stun: float, weapon: String) -> void:
	events.append(["boom", at.x, at.y, r, weapon])
	for id in enemies.keys():
		var e: Dictionary = enemies[id]
		if enemies.has(id) and e.pos.distance_to(at) < r + KINDS[e.kind].radius:
			_damage(id, dmg, i, (e.pos - at).normalized() * 2.0, stun, true, true, weapon)


## Everyone else fades: the boss's minions go up in dust (no drops).
func _clear_minions(keep: int) -> void:
	to_spawn.clear()
	for id in enemies.keys():
		if id != keep:
			var o: Dictionary = enemies[id]
			events.append(["die", id, o.kind, o.pos.x, o.pos.y])
			enemies.erase(id)
	lobs.clear()
	cells.clear()
	bolts.clear()


## The masked man escapes the Manali peak through a portal (plan doc); the stage ends when he is gone.
func _escape(id: int) -> void:
	var e: Dictionary = enemies[id]
	events.append(["line", id, BOSS_LINES[e.kind].escape])
	events.append(["escape", id, e.pos.x, e.pos.y])
	boss_fell = e.pos
	_clear_minions(id)
	enemies.erase(id)


## Hampi: close to death he stops, and both players lock an answer in secret.
func _start_choice(id: int) -> void:
	var e: Dictionary = enemies[id]
	e.hp = KINDS[e.kind].hp * KINDS[e.kind].choice
	e.wind = 0.0
	e.dash = 0.0
	e.anim = 2
	choice_done = true
	_clear_minions(id)
	shots.clear()
	zones.clear()
	boxes = base_boxes.duplicate()
	state = "choice"
	picks = [-1, -1]
	# the two of them stand side by side in front of him, facing each other (the choice's shot)
	var mid: Vector2 = (heroes[ASH].pos + heroes[ANA].pos) * 0.5
	var away: Vector2 = (mid - e.pos).normalized() if mid.distance_to(e.pos) > 0.5 else Vector2(0, 1)
	var at: Vector2 = resolve(e.pos + away * 6.0, 1.0, circles, boxes, play)
	for i in 2:
		var h: Dictionary = heroes[i]
		h.heal = false
		h.guard = false
		h.down = false
		h.hp = maxf(h.hp, 1.0)
		h.pos = resolve(at + away.orthogonal() * (0.85 if i == ASH else -0.85), HERO_RADIUS, circles, boxes, play)
		events.append(["move_hero", i, h.pos.x, h.pos.y])
	events.append(["line", id, BOSS_LINES[e.kind].choice])
	events.append(["choice", id])


## A player's secret pick (index into PICKS). Solo: the game copies the player's pick for the partner.
func choose(i: int, pick: int) -> void:
	if state != "choice" or picks[i] >= 0 or pick < 0 or pick >= PICKS.size() or reveal_t > 0.0:
		return
	picks[i] = pick
	events.append(["picked", i])
	if picks[ASH] >= 0 and picks[ANA] >= 0:
		_resolve_choice()


func _resolve_choice() -> void:
	var a: int = picks[ASH]
	var b: int = picks[ANA]
	var id := -1
	for k in enemies:
		id = k
	events.append(["picks", a, b])
	reveal_t = REVEAL_TIME
	if a == b and a <= 1:  # the same hero gives their life; the survivor finishes him
		sacrificed = ANA if a == 0 else ASH  # build 24 (Yash): "He stays" = Ash lives, Ana gives her life; "She stays" = the other way
		finale = true
		heroes[sacrificed].spirit = true
		heroes[sacrificed].heal = false
		heroes[sacrificed].guard = false
		if enemies.has(id):
			enemies[id].weak = true
			enemies[id].hp = minf(enemies[id].hp, 600.0)
			enemies[id].summon_t = 999.0
		state = "fight"
		events.append(["sacrifice", sacrificed])
		return
	if a != b:  # build 20 (Yash): different answers are not an ending: you see both, then choose again
		events.append(["mismatch"])
		picks = [-1, -1]
		return
	var goal := "puppet" if a == 2 else "kill"
	state = "villain"
	villain = {"id": id, "goal": goal, "move": Vector2.ZERO, "t": 0.0, "touch": [0.0, 0.0], "skin_t": 0.0,
		"cd": {"hurl": 1.0, "slam": 2.0, "charge": 2.0, "puppets": 4.0, "skin": 3.0}, "dash_t": 0.0, "dash": Vector2.ZERO, "hit": []}
	if enemies.has(id):
		var e: Dictionary = enemies[id]
		e.hp = VILLAIN_HP
		e.stun = 0.0
		e.pos = Vector2(0, -18)
	for i in 2:
		var h: Dictionary = heroes[i]
		h.hp = h.max
		h.down = false
		h.pos = POTION_AT + Vector2(-1.5 + 3.0 * i, 3.0)
		events.append(["move_hero", i, h.pos.x, h.pos.y])
	events.append(["villain", goal])


## Villain endings: Ash's player steers him (WASD), Ana's player hurls boulders (left click).
func villain_move(dir: Vector2) -> void:
	if not villain.is_empty():
		villain.move = dir.limit_length(1.0)


func villain_fire(at: Vector2) -> void:
	villain_power("hurl", at)


## One of his moves (VILLAIN_KIT). at: where the mouse points (hurl), else unused.
func villain_power(kind: String, at := Vector2.ZERO) -> void:
	if villain.is_empty() or not enemies.has(villain.id) or not VILLAIN_KIT.has(kind) or villain.cd[kind] > 0.0 or reveal_t > 0.0:
		return
	var kit: Dictionary = VILLAIN_KIT[kind]
	var e: Dictionary = enemies[villain.id]
	villain.cd[kind] = kit.cool
	e.anim = 1
	match kind:
		"hurl":
			var target: Vector2 = e.pos + (at - e.pos).limit_length(kit.reach)
			lobs.append({"pos": target, "t": kit.fall, "r": kit.r, "dmg": kit.dmg, "seen": randf() < AI_DODGE})
			events.append(["laptop", villain.id, target.x, target.y, kit.r, kit.fall, "rock"])
		"slam":
			events.append(["vslam", e.pos.x, e.pos.y, kit.r])
			for i in 2:
				var h: Dictionary = heroes[i]
				var to: Vector2 = h.pos - e.pos
				if not h.down and to.length() < kit.r:
					_hurt(i, kit.dmg)
					var away := to.normalized() if to.length() > 0.01 else Vector2.RIGHT
					h.pos = resolve(h.pos + away * kit.push, HERO_RADIUS, circles, boxes, play)
		"charge":
			var d: Vector2 = villain.move if villain.move.length() > 0.1 else Vector2(sin(e.rot), cos(e.rot))
			villain.dash = d.normalized()
			villain.dash_t = kit.time
			villain.hit = []
			e.rot = atan2(d.x, d.y)
			events.append(["vcharge", villain.id, d.x, d.y])
		"puppets":
			var kind_id: int = [JOGGER, COMMUTER, TREKKER, MONK][clampi(level, 0, 3)]
			for k in int(kit.n):
				var a: float = TAU * k / float(kit.n)
				spawn(kind_id, resolve(e.pos + Vector2(cos(a), sin(a)) * 2.5, 0.5, circles, boxes, play))
			events.append(["vpuppets", villain.id])
		"skin":
			villain.skin_t = kit.time
			events.append(["vskin", villain.id])


func _villain(dt: float) -> void:
	if not enemies.has(villain.get("id", -1)):
		return
	var e: Dictionary = enemies[villain.id]
	var k: Dictionary = KINDS[e.kind]
	if reveal_t > 0.0:
		return
	for key in villain.cd:
		villain.cd[key] = maxf(0.0, villain.cd[key] - dt)
	villain.skin_t = maxf(0.0, villain.skin_t - dt)
	if villain.dash_t > 0.0:  # the stone charge: straight ahead, flattening whoever is in the way
		villain.dash_t -= dt
		var kit: Dictionary = VILLAIN_KIT.charge
		e.pos = resolve(e.pos + villain.dash * kit.len / kit.time * dt, k.radius, circles, boxes, play)
		for i in 2:
			if not heroes[i].down and not (i in villain.hit) and heroes[i].pos.distance_to(e.pos) < k.radius + 1.0:
				villain.hit.append(i)
				_hurt(i, kit.dmg)
				heroes[i].pos = resolve(heroes[i].pos + villain.dash.orthogonal() * (1.0 if villain.dash.orthogonal().dot(heroes[i].pos - e.pos) > 0.0 else -1.0) * 2.5,
					HERO_RADIUS, circles, boxes, play)
	elif villain.move.length() > 0.05:
		e.pos = resolve(e.pos + villain.move * VILLAIN_SPEED * dt, k.radius, circles, boxes, play)
		e.rot = atan2(villain.move.x, villain.move.y)
		e.anim = 0
	elif e.anim == 0:
		e.anim = 3
	match villain.goal:
		"potion":
			if e.pos.distance_to(POTION_AT) < 1.8:
				villain.t += dt
				if villain.t >= POTION_TIME:
					_ending("villain_potion")
		"puppet":
			for i in 2:
				if heroes[i].down:  # build 18 fix: a fallen hero is his already (the goal could never finish)
					villain.touch[i] = maxf(villain.touch[i], PUPPET_TIME)
				elif heroes[i].pos.distance_to(e.pos) < k.radius + 1.4:
					villain.touch[i] += dt
			if villain.touch[0] >= PUPPET_TIME and villain.touch[1] >= PUPPET_TIME:
				_ending("villain_puppet")
		"kill":
			if heroes[ASH].down and heroes[ANA].down:
				_ending("villain_kill")


## Villain endings: the game plays both heroes. They guard the potion (or keep away from him) and shoot him.
func _villain_heroes(dt: float) -> void:
	if not enemies.has(villain.get("id", -1)):
		return
	var vp: Vector2 = enemies[villain.id].pos
	if not heroes[ANA].down and heroes[ANA].pos.distance_to(vp) > 5.0:
		for h in heroes:
			if not h.down:
				h.hp = minf(h.max, h.hp + AI_HEAL * dt)
	for i in 2:
		var h: Dictionary = heroes[i]
		if h.down:
			continue
		var goal: Vector2 = h.pos
		var away: Vector2 = (h.pos - vp).normalized() if h.pos.distance_to(vp) > 0.01 else Vector2.RIGHT
		if villain.goal == "potion":  # stand between him and the potion, side by side
			var line: Vector2 = (vp - POTION_AT).normalized() if vp.distance_to(POTION_AT) > 0.01 else Vector2(0, -1)
			goal = POTION_AT + line * 2.6 + line.orthogonal() * (-1.3 + 2.6 * i)
		elif h.pos.distance_to(vp) < 8.0:  # keep away from his hands
			goal = h.pos + (away + away.orthogonal() * (0.6 if i == ASH else -0.6)).normalized() * 3.0
		elif h.pos.distance_to(vp) > 11.0:  # build 18: too far to hit him: come back into range (both keep fighting)
			goal = vp + away * 9.5
		for l in lobs:  # a boulder coming down on them: step out of its circle, sideways (they see about half in time)
			if l.get("seen", true) and l.pos.distance_to(h.pos) < l.r + HERO_RADIUS:
				var out: Vector2 = (h.pos - l.pos).normalized() if h.pos.distance_to(l.pos) > 0.05 else away.orthogonal()
				goal = h.pos + out * 3.0
		var to: Vector2 = goal - h.pos
		if to.length() > 0.3:
			h.pos = resolve(h.pos + to.normalized() * minf(to.length(), AI_HERO_SPEED * dt), HERO_RADIUS, circles, boxes, play)
		var aim_at := vp
		var near := 6.0
		for id in enemies:  # his puppets come first when they are close
			if id != villain.id and enemies[id].pos.distance_to(h.pos) < near:
				near = enemies[id].pos.distance_to(h.pos)
				aim_at = enemies[id].pos
		if aim_at.distance_to(h.pos) < 15.0 and h.cool <= 0.0:
			act(i, VILLAIN_AI_WEAPONS[i] if level >= 3 else ["stones", "cards"][i], aim_at - h.pos)
			h.cool *= AI_HERO_COOL


func _ending(kind: String) -> void:
	state = "ending"
	ending = kind
	shots.clear()
	lobs.clear()
	cells.clear()  # build 20: no attack tiles left on the floor under the ending
	zones.clear()
	events.append(["ending", kind])


func _id() -> int:
	_next_id += 1
	return _next_id


# ---------------------------------------------------------------- shared helpers

## Push a circle of `radius` at `p` out of the arena's colliders and keep it inside the play area.
static func resolve(p: Vector2, radius: float, circles: Array, boxes: Array, play_half: float) -> Vector2:
	for c in circles:
		var to := p - Vector2(c[0], c[1])
		var min_d: float = c[2] + radius
		if to.length_squared() < min_d * min_d:
			p = Vector2(c[0], c[1]) + (to.normalized() if to.length() > 0.001 else Vector2.RIGHT) * min_d
	for b in boxes:
		var rot: float = b[4]
		var local := (p - Vector2(b[0], b[1])).rotated(-rot)
		var hx: float = b[2] + radius
		var hz: float = b[3] + radius
		if absf(local.x) < hx and absf(local.y) < hz:
			if hx - absf(local.x) < hz - absf(local.y):
				local.x = signf(local.x) * hx
			else:
				local.y = signf(local.y) * hz
			p = Vector2(b[0], b[1]) + local.rotated(rot)
	var lim := play_half - radius
	return Vector2(clampf(p.x, -lim, lim), clampf(p.y, -lim, lim))


const SNAP_STRIDE := 8  # numbers per enemy in a snapshot: id, kind, x, z, rot, hp, anim, carrier

## What the partner's game needs to draw the stage, sent about 15 times a second.
func snapshot() -> Array:
	var es := PackedFloat32Array()
	for id in enemies:
		var e: Dictionary = enemies[id]
		es.append_array([id, e.kind, e.pos.x, e.pos.y, e.rot, e.hp / KINDS[e.kind].hp, e.anim, 1.0 if e.get("carrier", false) else 0.0])
	var ps := PackedFloat32Array()
	for id in pickups:
		ps.append_array([id, pickups[id].x, pickups[id].y])
	return [state, wave, potions, heroes[ASH].hp, heroes[ANA].hp, heroes[ASH].down, heroes[ANA].down,
		heroes[ANA].revive_t / REVIVE_TIME, es, ps, kills, contribution[ASH], contribution[ANA],
		stage, stages[stage].waves.size(), heroes[ASH].guard, heroes[ANA].healing and state == "fight",
		heroes[ASH].meter, heroes[ANA].meter, heroes[ASH].guard_e, heroes[ASH].guard_lock,
		heroes[ASH].rage_t, heroes[ANA].shell, bond_used[ASH], bond_used[ANA], heroes[ANA].heal_e, heroes[ANA].heal_lock,
		revives_left, lanterns, camp_hold[ASH], camp_hold[ANA], level, _bolt_points(),
		_puzzle_snap(), pinned, [picks[ASH] >= 0, picks[ANA] >= 0], ending, _villain_snap(),
		sacrificed if finale else -1, [heroes[ASH].shield_t, heroes[ANA].shield_t],
		PackedFloat32Array([heroes[ASH].pos.x, heroes[ASH].pos.y, heroes[ANA].pos.x, heroes[ANA].pos.y]),
		_loot_snap(), reveal_t > 0.0]


func _puzzle_snap() -> Array:
	if puzzle.is_empty():
		return []
	return [puzzle.kind, puzzle.pos.x, puzzle.pos.y, puzzle.seq, puzzle.at, puzzle.done]


func _villain_snap() -> Array:
	if villain.is_empty() or not enemies.has(villain.id):
		return []
	var e: Dictionary = enemies[villain.id]
	var prog := 0.0
	match villain.goal:
		"potion": prog = villain.t / POTION_TIME
		"puppet": prog = (minf(villain.touch[0], PUPPET_TIME) + minf(villain.touch[1], PUPPET_TIME)) / (2.0 * PUPPET_TIME)
		"kill": prog = float(int(heroes[ASH].down) + int(heroes[ANA].down)) / 2.0
	var cds := PackedFloat32Array()
	for key in VILLAIN_KEYS:
		cds.append(villain.cd[key] / VILLAIN_KIT[key].cool)
	return [villain.id, villain.goal, prog, e.hp / VILLAIN_HP, cds, villain.skin_t > 0.0]


func _bolt_points() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for b in bolts:
		out.append_array([b.pos.x, b.pos.y, b.dir.x, b.dir.y])
	return out


func _loot_snap() -> Array:
	var out := []
	for l in loot:
		out.append([l.weapon, l.pos.x, l.pos.y, l.taken])
	return out


## After the level's boss: each hero's weapon for the next place lies glowing where he fell. Walk over it.
func _start_loot() -> void:
	loot = []
	for i in 2:
		var w := ""
		for key in WEAPONS:
			if WEAPONS[key].hero == i and WEAPONS[key].get("level", 0) == level + 1:
				w = key
		var p := boss_fell + Vector2(-1.6 + 3.2 * i, 0.8)
		p = Vector2(clampf(p.x, -play + 2.0, play - 2.0), clampf(p.y, -play + 2.0, play - 2.0))
		loot.append({"weapon": w, "pos": resolve(p, 0.5, circles, boxes, play), "taken": false})
	state = "loot"
	timer = LOOT_WAIT
	events.append(["loot"])


func _loot(dt: float) -> void:
	timer -= dt
	var left := 0
	for i in loot.size():
		var l: Dictionary = loot[i]
		if l.taken:
			continue
		if heroes[i].pos.distance_to(l.pos) < LOOT_RANGE or timer <= 0.0:
			l.taken = true
			events.append(["looted", i, l.weapon])
		else:
			left += 1
	if left == 0:
		state = "clear"
		timer = END_DELAY
