class_name Combat
extends RefCounted
## The fight rules for one stage: waves of enemies, chasing and hitting, hero health, potions,
## revive, and stage clear / fail. Only the host runs this; the partner's game draws the host's
## snapshots. Pure logic on the ground plane (Vector2 = x, z), no nodes, so it can be unit-tested.

const ASH := 0
const ANA := 1
const KIND_NAMES := ["jogger", "thief"]
## windup: seconds an enemy telegraphs before its hit lands; step out of the red marker to dodge.
const KINDS := [
	{"hp": 60.0, "speed": 3.0, "dmg": 12.0, "reach": 1.4, "cool": 1.2, "radius": 0.4, "windup": 0.7},   # zombie jogger
	{"hp": 35.0, "speed": 4.8, "dmg": 7.0, "reach": 1.2, "cool": 0.8, "radius": 0.35, "windup": 0.45},  # thief (goes for Ana)
]
const STRIKE_COS := 0.2      # an enemy hit covers a wide cone in front of it
## stun: how long a hit staggers an enemy; a stagger also cancels its wind-up (cards don't stagger).
const WEAPONS := {
	# the stick out-reaches every Cubbon enemy by about a metre, swings wide and knocks back
	"stick": {"hero": ASH, "dmg": 42.0, "cool": 0.5, "reach": 2.5, "arc": 0.1, "stun": 0.45, "knock": 1.0},  # arc: min cos of the swing
	"stones": {"hero": ASH, "dmg": 22.0, "cool": 0.75, "range": 12.0, "lob": true, "splash": 1.1, "stun": 0.2},
	"cards": {"hero": ANA, "dmg": 13.0, "cool": 0.28, "speed": 24.0, "range": 16.0, "stun": 0.0},
}
const HERO_HP := [150.0, 100.0]
const HERO_RADIUS := 0.45
const WAVES := [[5, 1], [7, 3], [9, 5], [12, 8]]  # [joggers, thieves] per wave of stage 1
const WAVE_GAP := 4.0
const SPAWN_GAP := 0.6
const HEAL_RATE := 14.0      # Ana's heal on Ash, hp per second while held
const HEAL_RANGE := 5.0
const REVIVE_TIME := 2.0
const REVIVE_RANGE := 2.2
const REVIVE_HP := 0.5
const CARRIERS_PER_WAVE := 1   # enemies marked with a potion; they always drop one (4 per stage)
const POTION_HEAL := 40.0      # only Ana drinks; it heals both heroes
const PICKUP_RANGE := 1.2
const END_DELAY := 4.0

var heroes: Array = []       # [{pos, hp, max, down, heal, revive_t, cool}]
var enemies := {}            # id -> {kind, pos, hp, cool, rot, anim, stun, waypoint}
var shots: Array = []        # {id, hero, weapon, pos, dir, left}
var pickups := {}            # id -> Vector2
var potions := 1
var wave := -1
var to_spawn: Array = []     # kinds still to come in this wave
var timer := 2.0
var wave_live := false
var carriers_left := 0
var state := "fight"         # fight | clear | failed
var kills := 0
var contribution := [0.0, 0.0]
var events: Array = []       # fx for both screens, drained by the host every tick
var gates: Array = []
var spawns: Array = []
var circles: Array = []
var boxes: Array = []
var play := 30.0
var rng := RandomNumberGenerator.new()
var _next_id := 1


func setup(gate_points: Array, hero_spawns: Array, colliders: Dictionary, play_half: float, seed := 1) -> void:
	gates = gate_points
	spawns = hero_spawns
	circles = colliders.get("circles", [])
	boxes = colliders.get("boxes", [])
	play = play_half
	rng.seed = seed
	reset()


func reset() -> void:
	heroes.clear()
	for i in 2:
		heroes.append({"pos": spawns[i], "hp": HERO_HP[i], "max": HERO_HP[i], "down": false,
			"heal": false, "revive_t": 0.0, "cool": 0.0, "reviving": false})
	enemies.clear()
	shots.clear()
	pickups.clear()
	potions = 1
	wave = -1
	to_spawn.clear()
	timer = 2.0
	wave_live = false
	kills = 0
	contribution = [0.0, 0.0]
	state = "fight"
	events.append(["reset"])


# ---------------------------------------------------------------- inputs from the two players

func set_hero_pos(i: int, pos: Vector2) -> void:
	heroes[i].pos = pos


## aim: from the hero to where the player points (its length sets how far a lobbed stone flies).
func act(i: int, weapon: String, aim: Vector2) -> void:
	var h: Dictionary = heroes[i]
	var w: Dictionary = WEAPONS.get(weapon, {})
	if state != "fight" or h.down or w.is_empty() or w.hero != i or h.cool > 0.0 or aim.length() < 0.01:
		return
	var dir := aim.normalized()
	h.cool = w.cool
	if weapon == "stick":
		events.append(["swing", i, dir.x, dir.y])
		for id in enemies:
			var e: Dictionary = enemies[id]
			var to: Vector2 = e.pos - h.pos
			if to.length() < w.reach + KINDS[e.kind].radius and (to.length() < 0.5 or to.normalized().dot(dir) > w.arc):
				_damage(id, w.dmg, i, dir * w.knock * 5.0, w.stun)
	elif w.get("lob", false):
		var dist := clampf(aim.length(), 1.5, w.range)
		var to: Vector2 = h.pos + dir * dist
		var dur := lob_time(dist)
		var id := _id()
		shots.append({"id": id, "hero": i, "weapon": weapon, "lob": true, "from": h.pos, "to": to, "t": 0.0, "dur": dur})
		events.append(["lob", id, h.pos.x, h.pos.y, to.x, to.y, dur])
	else:
		var id := _id()
		shots.append({"id": id, "hero": i, "weapon": weapon, "lob": false, "pos": h.pos + dir * 0.5, "dir": dir, "left": w.range})
		events.append(["shot", id, weapon, h.pos.x, h.pos.y, dir.x, dir.y])


func set_heal(i: int, on: bool) -> void:
	heroes[i].heal = on and i == ANA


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

func step(dt: float) -> void:
	if state != "fight":
		timer -= dt
		if timer <= 0.0 and state == "failed":
			reset()
		return
	for h in heroes:
		h.cool = maxf(0.0, h.cool - dt)
	_waves(dt)
	_move_enemies(dt)
	_move_shots(dt)
	_support(dt)
	_pickups()
	if heroes[ANA].down:  # Ana down fails the stage (Ash must protect her)
		state = "failed"
		timer = END_DELAY
		events.append(["failed"])


func _waves(dt: float) -> void:
	timer -= dt
	if to_spawn.is_empty() and enemies.is_empty():
		if wave_live:
			wave_live = false
			if wave + 1 >= WAVES.size():
				state = "clear"
				timer = END_DELAY
				events.append(["clear"])
				return
			timer = WAVE_GAP
		elif timer <= 0.0:
			wave += 1
			wave_live = true
			for k in WAVES[wave][0]:
				to_spawn.append(0)
			for k in WAVES[wave][1]:
				to_spawn.append(1)
			for n in range(to_spawn.size() - 1, 0, -1):  # shuffle with our own seed
				var j := rng.randi_range(0, n)
				var tmp: int = to_spawn[n]
				to_spawn[n] = to_spawn[j]
				to_spawn[j] = tmp
			carriers_left = CARRIERS_PER_WAVE
			events.append(["wave", wave + 1, WAVES.size()])
	elif not to_spawn.is_empty() and timer <= 0.0:
		var kind: int = to_spawn.pop_back()
		var g: Vector2 = gates[rng.randi() % gates.size()]
		# spread the potion carriers through the wave: each new enemy carries with chance left / (still to come)
		var carrier := carriers_left > 0 and rng.randf() * (to_spawn.size() + 1) < carriers_left
		if carrier:
			carriers_left -= 1
		enemies[_id()] = {"kind": kind, "pos": g, "hp": KINDS[kind].hp, "cool": 1.0, "rot": 0.0,
			"anim": 0, "stun": 0.0, "wind": 0.0, "wdir": Vector2.ZERO, "carrier": carrier, "side": 0.0, "side_dir": Vector2.ZERO, "wp": g.length() > play - 2.0, "waypoint": g.normalized() * (play - 2.0)}
		timer = SPAWN_GAP


func _target(e: Dictionary) -> int:
	var best := -1
	var best_d := INF
	for i in 2:
		if heroes[i].down:
			continue
		var d: float = e.pos.distance_to(heroes[i].pos)
		if e.kind == 1 and i == ANA:
			d *= 0.5  # thieves go for Ana's bag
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
		if e.stun > 0.0:
			e.stun -= dt
			e.anim = 2
			continue
		if e.wind > 0.0:  # telegraphing: stands still, then the hit lands on whoever is still in front
			e.wind -= dt
			e.anim = 1
			if e.wind <= 0.0:
				_strike(id, e)
				e.cool = k.cool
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
		if not e.wp and dist < k.reach + HERO_RADIUS:
			e.rot = atan2(to.x, to.y)
			if e.cool <= 0.0:
				e.wind = k.windup
				e.wdir = to / maxf(dist, 0.001)
				e.anim = 1
				events.append(["windup", id, k.windup, k.reach + HERO_RADIUS, e.wdir.x, e.wdir.y])
			else:
				e.anim = 3
			continue
		e.anim = 0
		var move: Vector2 = to / maxf(dist, 0.001) * k.speed * dt
		if e.side > 0.0:  # walking round something in the way
			e.side -= dt
			move = (e.side_dir + to / maxf(dist, 0.001) * 0.3).normalized() * k.speed * dt
		# keep a little space between enemies
		for o in list:
			if o != e:
				var away: Vector2 = e.pos - o.pos
				var d := away.length()
				if d < 0.9 and d > 0.001:
					move += away / d * (0.9 - d) * 0.5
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
	events.append(["strike", id])
	for i in 2:
		if heroes[i].down:
			continue
		var to: Vector2 = heroes[i].pos - e.pos
		var d := to.length()
		if d < k.reach + HERO_RADIUS + 0.15 and (d < 0.4 or to.normalized().dot(e.wdir) > STRIKE_COS):
			_hurt(i, k.dmg)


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
						_damage(id, w.dmg, s.hero, (e.pos - s.to).normalized() * 1.5, w.stun)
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
				_damage(id, w.dmg, s.hero, s.dir * 1.2, w.stun)
				done = true
				break
		if done:
			shots.erase(s)
			events.append(["shot_end", s.id])


func _support(dt: float) -> void:
	var ash: Dictionary = heroes[ASH]
	var ana: Dictionary = heroes[ANA]
	var near: bool = ana.pos.distance_to(ash.pos) < HEAL_RANGE
	if ana.heal and not ana.down and not ash.down and near and ash.hp < ash.max:
		var amount := minf(HEAL_RATE * dt, ash.max - ash.hp)
		ash.hp += amount
		contribution[ANA] += amount
	if ash.down and ana.reviving and potions > 0 and ana.pos.distance_to(ash.pos) < REVIVE_RANGE:
		ana.revive_t += dt
		if ana.revive_t >= REVIVE_TIME:
			potions -= 1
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


func _damage(id: int, amount: float, by: int, push: Vector2, stun: float) -> void:
	if not enemies.has(id):
		return
	var e: Dictionary = enemies[id]
	e.hp -= amount
	if stun > 0.0:
		e.stun = stun
		e.pos += push * 0.2
		if e.wind > 0.0:
			e.wind = 0.0
			e.cool = KINDS[e.kind].cool * 0.5
			events.append(["cancel", id])
	contribution[by] += amount
	events.append(["hit", id, amount])
	if e.hp <= 0.0:
		enemies.erase(id)
		kills += 1
		events.append(["die", id, e.kind, e.pos.x, e.pos.y])
		# carriers always drop; plus a safety potion when Ash is down and there is none to revive him with
		if e.get("carrier", false) or (heroes[ASH].down and potions == 0 and pickups.is_empty()):
			var pid := _id()
			pickups[pid] = e.pos
			events.append(["drop", pid])


func _hurt(i: int, amount: float) -> void:
	var h: Dictionary = heroes[i]
	if h.down:
		return
	h.hp = maxf(0.0, h.hp - amount)
	events.append(["hurt", i, amount])
	if h.hp <= 0.0:
		h.down = true
		h.heal = false
		events.append(["down", i])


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
		heroes[ANA].revive_t / REVIVE_TIME, es, ps, kills, contribution[ASH], contribution[ANA]]
