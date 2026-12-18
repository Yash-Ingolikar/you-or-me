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
const KIND_NAMES := ["jogger", "thief", "dog", "brute", "commuter", "drone", "ninja", "riot brute", "IT manager"]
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
]
## the IT manager's lines (Yash's own first four), shown as speech bubbles
const MANAGER_LINES := ["What is the status, team?", "Leave not approved.", "No promotion this year.", "No salary hike.",
	"Let's take this offline.", "Per my last email...", "Can we close this by EOD?", "Why are you not on the call?"]
const INVITE_LINE := "Meeting invite sent. Attendance is mandatory!"
const RAGE_LINE := "Mandatory weekend work for everyone!"
const DEADLINE_LINE := "The deadline is TODAY!"
const GRID_LINE := "Time for your performance review!"
const BOLT_SPEED := 14.0     # a drone's bolt flies straight down the lane it marked
const CHARGE_COS := 0.985    # the charge lane drawn as a thin wedge
const STRIKE_COS := 0.2      # an enemy hit covers a wide cone in front of it
## stun: how long a hit staggers an enemy; a stagger also cancels its wind-up (cards don't stagger).
const WEAPONS := {
	# the stick out-reaches every Cubbon enemy by about a metre, swings wide and knocks back
	"stick": {"hero": ASH, "dmg": 36.0, "cool": 0.36, "reach": 2.5, "arc": 0.1, "stun": 0.45, "knock": 1.0},  # arc: min cos of the swing
	"stones": {"hero": ASH, "dmg": 22.0, "cool": 0.75, "range": 12.0, "lob": true, "splash": 1.1, "stun": 0.2},
	"cards": {"hero": ANA, "dmg": 13.0, "cool": 0.28, "speed": 24.0, "range": 16.0, "stun": 0.0},
	# Mumbai (level 2 on): tech stolen from the villain's lab
	"laser": {"hero": ASH, "dmg": 20.0, "cool": 0.32, "range": 14.0, "beam": true, "pierce": 3, "stun": 0.1, "level": 1},
	"shock": {"hero": ANA, "dmg": 15.0, "cool": 0.7, "range": 9.0, "chain": 3, "hop": 4.5, "stun": 0.35, "level": 1,
		"pierce_shield": true},  # the spark jumps round riot shields
}
const HERO_HP := [150.0, 100.0]
const HERO_RADIUS := 0.45
## Cubbon Park: per stage a list of waves, each [joggers, thieves, dogs, brutes].
const STAGES := [
	{"name": "Morning in Cubbon Park", "waves": [[5, 1, 0, 0], [7, 3, 0, 0], [10, 5, 0, 0]]},
	{"name": "Stray dogs", "waves": [[3, 2, 4, 0], [4, 3, 8, 0], [5, 4, 12, 0]]},
	{"name": "The glasshouse gardener", "waves": [[5, 3, 4, 0], [3, 0, 4, 1]]},
]
## waves: how many of each kind, in KINDS order (jogger, thief, dog, brute, commuter, drone)
const MUMBAI_STAGES := [
	{"name": "Rush hour at Andheri station", "waves": [[0, 0, 0, 0, 8, 0], [0, 0, 0, 0, 10, 2], [0, 0, 0, 0, 12, 4]]},
	{"name": "Shadows on the skywalk", "waves": [[0, 0, 0, 0, 5, 0, 3, 0], [0, 0, 0, 0, 6, 1, 4, 1], [0, 0, 0, 0, 6, 2, 5, 2]]},
	{"name": "The IT manager's all-hands", "waves": [[0, 0, 0, 0, 6, 2, 3, 1], [0, 0, 0, 0, 3, 0, 2, 0, 1]]},
]
const LEVELS := [{"name": "Cubbon Park", "stages": STAGES}, {"name": "Mumbai", "stages": MUMBAI_STAGES}]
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
}
const HERO_POWERS := [["slam", "volley"], ["vines", "bloom"]]
const METER_GAIN := {"stick": 1.2, "stones": 1.2, "cards": 0.45, "laser": 0.8, "shock": 0.9}  # per hit, a little more in a combo (x2 in build 9)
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


func setup(gate_points: Array, hero_spawns: Array, colliders: Dictionary, play_half: float, seed := 1) -> void:
	gates = gate_points
	spawns = hero_spawns
	circles = colliders.get("circles", [])
	boxes = colliders.get("boxes", [])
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
				"rage_t": 0.0, "shell": false, "shell_t": -1.0})
	enemies.clear()
	shots.clear()
	bolts.clear()
	lobs.clear()
	cells.clear()
	zones.clear()
	pickups.clear()
	potions = stage_potions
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
	if not heroes[i].shell:  # Ana can't move inside her diamond shell
		heroes[i].pos = pos


## aim: from the hero to where the player points (its length sets how far a lobbed stone flies).
func act(i: int, weapon: String, aim: Vector2) -> void:
	var h: Dictionary = heroes[i]
	var w: Dictionary = WEAPONS.get(weapon, {})
	if state != "fight" or h.down or w.is_empty() or w.hero != i or h.cool > 0.0 or aim.length() < 0.01 \
			or h.heal or h.guard or w.get("level", 0) > level:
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
	elif w.get("lob", false):
		_lob(i, weapon, h.pos, h.pos + dir * clampf(aim.length(), 1.5, w.range), true)
	elif w.get("beam", false):  # the laser: instant, through up to `pierce` enemies in a line
		var hits := []
		for id in enemies:
			var e: Dictionary = enemies[id]
			var to: Vector2 = e.pos - h.pos
			var along := to.dot(dir)
			if along > 0.0 and along < w.range and absf(to.cross(dir)) < 0.45 + KINDS[e.kind].radius:
				hits.append([along, id])
		hits.sort_custom(func(a, b): return a[0] < b[0])
		var end_d: float = w.range
		if hits.size() >= w.pierce:
			end_d = hits[w.pierce - 1][0]
		events.append(["beam", i, h.pos.x, h.pos.y, h.pos.x + dir.x * end_d, h.pos.y + dir.y * end_d])
		for k in mini(hits.size(), w.pierce):
			_damage(hits[k][1], w.dmg, i, dir, w.stun, true, false, weapon)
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
		shots.append({"id": id, "hero": i, "weapon": weapon, "lob": false, "pos": h.pos + dir * 0.5, "dir": dir, "left": w.range})
		events.append(["shot", id, weapon, h.pos.x, h.pos.y, dir.x, dir.y])


func _lob(i: int, weapon: String, from: Vector2, to: Vector2, fill: bool, delay := 0.0) -> void:
	var dur := lob_time(from.distance_to(to)) + delay
	var id := _id()
	shots.append({"id": id, "hero": i, "weapon": weapon, "lob": true, "from": from, "to": to, "t": 0.0, "dur": dur, "fill": fill})
	events.append(["lob", id, from.x, from.y, to.x, to.y, dur])


## A power (R = slot 0, F = slot 1): costs meter, never fills it.
func power(i: int, slot: int, aim: Vector2) -> void:
	var h: Dictionary = heroes[i]
	if state != "fight" or h.down or h.guard or h.heal or slot < 0 or slot > 1:
		return
	var key: String = HERO_POWERS[i][slot]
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


func _zones(dt: float) -> void:
	for z in zones.duplicate():
		z.t -= dt
		if z.t <= 0.0:
			zones.erase(z)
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
	heroes[i].heal_want = on and i == ANA
	heroes[i].heal = heroes[i].heal_want and not heroes[i].heal_lock and not heroes[i].down and not heroes[i].shell


## B: the secret bond power, once per level, when the partner is under 20% (and still up).
func bond(i: int) -> void:
	var mate: Dictionary = heroes[1 - i]
	if state != "fight" or bond_used[i] or heroes[i].down or mate.down or mate.hp >= mate.max * BOND_BELOW:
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
	if heroes[ANA].down and state == "fight":  # Ana down fails the stage (Ash must protect her)
		state = "failed"
		timer = END_DELAY
		events.append(["failed"])


func _waves(dt: float) -> void:
	var waves: Array = stages[stage].waves
	timer -= dt
	if to_spawn.is_empty() and enemies.is_empty():
		if wave_live:
			wave_live = false
			if wave + 1 >= waves.size():
				var last := stage + 1 >= stages.size()
				state = "clear" if last else "stage_clear"
				timer = END_DELAY if last else STAGE_GAP
				events.append(["clear"] if last else ["stage_clear", stage + 1, stages[stage + 1].name])
				return
			timer = WAVE_GAP
		elif timer <= 0.0:
			wave += 1
			wave_live = true
			for kind in waves[wave].size():
				for n in waves[wave][kind]:
					to_spawn.append(kind)
			for n in range(to_spawn.size() - 1, 0, -1):  # shuffle with our own seed
				var j := rng.randi_range(0, n)
				var tmp: int = to_spawn[n]
				to_spawn[n] = to_spawn[j]
				to_spawn[j] = tmp
			carriers_left = CARRIERS_PER_WAVE
			events.append(["wave", wave + 1, waves.size()])
	elif not to_spawn.is_empty() and timer <= 0.0:
		var kind: int = to_spawn.pop_back()
		var is_boss: bool = KINDS[kind].get("boss", false)
		var g: Vector2 = boss_gate if is_boss else gates[rng.randi() % gates.size()]
		if kind == DOG and pack_gate != Vector2.ZERO:
			g = pack_gate  # dogs arrive in packs through one gate
		# spread the potion carriers through the wave: each new enemy carries with chance left / (still to come)
		var carrier := not is_boss and carriers_left > 0 and rng.randf() * (to_spawn.size() + 1) < carriers_left
		if carrier:
			carriers_left -= 1
		var id := spawn(kind, g, carrier)
		if is_boss:
			events.append(["boss", id, KINDS[kind].name])
		timer = SPAWN_GAP
		if kind == DOG:
			pack_left -= 1
			if pack_left <= 0:
				pack_left = 4
				pack_gate = Vector2.ZERO
			else:
				if pack_gate == Vector2.ZERO:
					pack_gate = g
				timer = 0.15
		if not to_spawn.is_empty() and to_spawn.back() == DOG and pack_gate == Vector2.ZERO:
			pack_gate = gates[rng.randi() % gates.size()]


## A new enemy at pos (one from outside the park walks in through its gate first).
func spawn(kind: int, pos: Vector2, carrier := false) -> int:
	var id := _id()
	enemies[id] = {"kind": kind, "pos": pos, "hp": KINDS[kind].hp, "cool": 1.0, "rot": 0.0,
		"anim": 0, "stun": 0.0, "wind": 0.0, "wdir": Vector2.ZERO, "carrier": carrier, "side": 0.0,
		"side_dir": Vector2.ZERO, "wp": pos.length() > play - 2.0, "waypoint": pos.normalized() * (play - 2.0),
		"move": "", "dash": 0.0, "dash_hit": [], "charge_cool": 3.0, "root": 0.0,
		"summon_t": KINDS[kind].get("summon_cool", 0.0) * 0.6, "throw_t": 2.0, "line_t": 3.0, "angry": false, "grid_t": 8.0, "target": Vector2.ZERO}
	return id


func _target(e: Dictionary) -> int:
	var best := -1
	var best_d := INF
	for i in 2:
		if heroes[i].down:
			continue
		var d: float = e.pos.distance_to(heroes[i].pos)
		if e.kind == THIEF and i == ANA:
			d *= 0.5  # thieves go for Ana's bag
		if i == ASH and heroes[ASH].guard and d < GUARD_PULL and not KINDS[e.kind].get("boss", false):
			d *= 0.1  # Ash guarding draws everyone near onto him
		if d < best_d:
			best_d = d
			best = i
	return best


func _move_enemies(dt: float) -> void:
	var list := enemies.values()
	for id in enemies.keys():
		var e: Dictionary = enemies[id]
		var k: Dictionary = KINDS[e.kind]
		e.cool = maxf(0.0, e.cool - dt)
		var boss: bool = k.get("boss", false)
		var rage := 0.75 if boss and e.hp < k.hp * 0.4 else 1.0  # the brute speeds up when hurt
		e.charge_cool = maxf(0.0, e.charge_cool - dt)
		e.root = maxf(0.0, e.root - dt)
		var held := 0.0 if e.root > 0.0 and not boss else (0.45 if e.root > 0.0 else 1.0)  # vines
		if boss and not e.wp and e.dash <= 0.0:
			e.summon_t -= dt
			if e.summon_t <= 0.0:  # the brute whistles up stray dogs; the manager's invite calls in employees
				e.summon_t = k.summon_cool * (0.65 if rage < 1.0 else 1.0)
				events.append(["summon", id])
				var sk: int = k.get("summon_kind", DOG)
				if e.kind == MANAGER:
					events.append(["line", id, INVITE_LINE])
					e.line_t = 5.0
				var sn: int = k.get("summon_n", 2)
				for n in (sn + 1 if rage < 1.0 else sn):
					spawn(sk, resolve(e.pos + Vector2.from_angle(rng.randf() * TAU) * 2.2, KINDS[sk].radius, circles, boxes, play))
		if e.kind == MANAGER and not e.wp:
			e.line_t -= dt
			if rage < 1.0 and not e.angry:
				e.angry = true
				events.append(["line", id, RAGE_LINE])
				e.line_t = 6.0
			elif e.line_t <= 0.0:
				e.line_t = 6.5 + rng.randf() * 2.0
				events.append(["line", id, MANAGER_LINES[rng.randi() % MANAGER_LINES.size()]])
			e.throw_t -= dt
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
						events.append(["laptop", id, at.x, at.y, k.throw_r, tt])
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
			if e.kind == MANAGER:
				events.append(["line", id, DEADLINE_LINE])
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
	events.append(["line", id, GRID_LINE])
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
				for id in enemies.keys():
					var e: Dictionary = enemies[id]
					if e.pos.distance_to(s.to) < w.splash + KINDS[e.kind].radius:
						_damage(id, w.dmg, s.hero, (e.pos - s.to).normalized() * 1.5, w.stun, s.get("fill", true), false, s.weapon)
				shots.erase(s)
				events.append(["splash", s.id, s.to.x, s.to.y])
			continue
		var stride: float = w.speed * dt
		s.pos += s.dir * stride
		s.left -= stride
		var done: bool = s.left <= 0.0
		for id in enemies:
			var e: Dictionary = enemies[id]
			if e.pos.distance_to(s.pos) < KINDS[e.kind].radius + 0.3:
				_damage(id, w.dmg, s.hero, s.dir * 1.2, w.stun, true, false, s.weapon)
				done = true
				break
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
	var sh: float = KINDS[e.kind].get("shield", 0.0)
	if sh > 0.0 and weapon in WEAPONS and not WEAPONS[weapon].get("pierce_shield", false) and e.stun <= 0.0 and e.root <= 0.0:
		var to_h: Vector2 = heroes[by].pos - e.pos
		if to_h.length() > 0.01 and to_h.normalized().dot(Vector2(sin(e.rot), cos(e.rot))) > 0.35:
			amount *= sh  # straight into the shield: a dull clang, no stagger
			stun = 0.0
			push = Vector2.ZERO
			events.append(["block", id])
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
	if e.hp <= 0.0:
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
	if h.shell:  # inside the diamond shell nothing gets through
		return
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
		revives_left, lanterns, camp_hold[ASH], camp_hold[ANA], level, _bolt_points()]


func _bolt_points() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for b in bolts:
		out.append_array([b.pos.x, b.pos.y, b.dir.x, b.dir.y])
	return out
