extends SceneTree
## godot --headless --path game -s tests/test_combat.gd : checks the stage rules (exit code 1 on failure)

var fails := 0


func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func fresh() -> Combat:
	var c := Combat.new()
	var gates := [Vector2(33, 0), Vector2(-33, 0), Vector2(0, 33), Vector2(0, -33)]
	c.setup(gates, [Vector2(-0.7, 24), Vector2(0.7, 24)], {"circles": [], "boxes": [[0, 0, 1.7, 1.1, 0]]}, 30.0)
	return c


func nearest(c: Combat, from: Vector2) -> Vector2:
	var best := Vector2.ZERO
	var bd := INF
	for e in c.enemies.values():
		if e.pos.distance_to(from) < bd:
			bd = e.pos.distance_to(from)
			best = e.pos
	return best - from if bd < INF else Vector2.ZERO


func _init() -> void:
	# 1. the whole level (3 stages, brute included) with bots that fight back and step out of red markers
	var c := fresh()
	var waves_seen := 0
	var far_hits := 0
	var drops := 0
	var stage_fails := 0
	var stages_cleared := 0
	var total := 0
	for st in Combat.STAGES:
		for w in st.waves:
			total += Combat.wave_kinds(w).size()
	var kills_total := 0
	for f in 30 * 1500:
		for i in 2:
			var d := nearest(c, c.heroes[i].pos)
			var dodge := Vector2.ZERO
			for e in c.enemies.values():
				var to: Vector2 = c.heroes[i].pos - e.pos
				if (e.wind > 0.0 or e.dash > 0.0) and to.length() < Combat.KINDS[e.kind].get("charge_len", Combat.KINDS[e.kind].reach) + 1.5:
					dodge += (to.normalized() if e.move != "charge" else e.wdir.orthogonal()) * 4.5 / 30.0
			if dodge != Vector2.ZERO:
				c.set_hero_pos(i, Combat.resolve(c.heroes[i].pos + dodge, Combat.HERO_RADIUS, c.circles, c.boxes, c.play))
			elif d != Vector2.ZERO:
				c.act(i, ("stick" if d.length() < 2.4 else "stones") if i == 0 else "cards", d)
		c.set_heal(1, c.heroes[0].hp < 120 and c.heroes[0].hp > 0)
		c.set_revive(1, c.heroes[0].down)
		if c.heroes[1].hp < 50 or c.heroes[0].hp < 70:
			c.drink(1)
		if not c.puzzle.is_empty() and f % 8 == 0:  # bot Ana walks to the puzzle and keys it in
			c.set_hero_pos(1, c.puzzle.pos)
			c.puzzle_key(1, c.puzzle.seq[c.puzzle.at])
		for id in c.pickups.keys():  # bots collect potions instantly
			c.potions += 1
			c.pickups.erase(id)
		c.step(1.0 / 30.0)
		for ev in c.events:
			match ev[0]:
				"wave": waves_seen += 1
				"drop": drops += 1
				"failed": stage_fails += 1
				"stage_clear": stages_cleared += 1
				"die": kills_total += 1
				"hurt":
					var close := false
					for e in c.enemies.values():
						if e.pos.distance_to(c.heroes[ev[1]].pos) < Combat.KINDS[e.kind].reach + Combat.KINDS[e.kind].radius + Combat.HERO_RADIUS + 0.4:
							close = true
					if not close:
						far_hits += 1
		c.events.clear()
		if c.state == "clear":
			break
	var wave_count := 0
	for st in Combat.STAGES:
		wave_count += st.waves.size()
	print("  level: state=%s stage=%d waves=%d kills=%d/%d stage_fails=%d hp=%.0f/%.0f potions=%d drops=%d" % [
		c.state, c.stage + 1, waves_seen, kills_total, total, stage_fails, c.heroes[0].hp, c.heroes[1].hp, c.potions, drops])
	check(c.state == "clear" and stages_cleared == Combat.STAGES.size() - 1, "bots that dodge clear all 3 stages, brute included")
	check(stage_fails > 0 or (waves_seen == wave_count and kills_total >= total), "every wave spawns and every enemy can be killed (brute's dogs extra)")
	check(stage_fails > 0 or (drops >= wave_count and drops <= wave_count + 2), "one potion per wave (%d dropped)" % drops)
	check(far_hits == 0, "heroes only take damage from an enemy in reach (%d far hits)" % far_hits)

	# 1c. the brute: slam hits everyone around him, staggers don't stop him, a guarding Ash takes less
	c = fresh()
	c.timer = 99.0
	c.wave_live = true
	var bp: Vector2 = c.heroes[0].pos + Vector2(0, -2.0)
	var bid := c.spawn(Combat.BRUTE, bp)
	c.enemies[70] = c.enemies[bid]
	c.enemies.erase(bid)
	c.enemies[70].cool = 0.0
	c.enemies[70].charge_cool = 99.0
	c.enemies[70].summon_t = 99.0
	c.set_hero_pos(1, c.heroes[0].pos + Vector2(1.0, -3.5))
	c.step(0.05)
	check(c.enemies[70].wind > 0.0 and c.enemies[70].move == "slam", "the brute winds up a slam")
	c.act(0, "stick", Vector2(0, -1))
	check(c.enemies[70].wind > 0.0, "a stick hit does not stop the brute's slam")
	for f in 30:
		c.step(0.05)
	check(c.heroes[0].hp < Combat.HERO_HP[0] and c.heroes[1].hp < Combat.HERO_HP[1], "the slam hits both heroes, front and back")
	c = fresh()
	c.timer = 99.0
	c.set_guard(0, true)
	c._hurt(0, 20.0)
	check(is_equal_approx(c.heroes[0].hp, Combat.HERO_HP[0] - 20.0 * Combat.GUARD_TAKEN), "guarding Ash takes half damage")
	c.act(0, "stick", Vector2(0, -1))
	check(c.heroes[0].cool == 0.0, "no attacking while guarding")
	c.set_guard(1, true)
	check(not c.heroes[1].guard, "only Ash can guard")
	c.set_heal(1, true)
	c.act(1, "cards", Vector2(0, -1))
	check(c.shots.is_empty(), "no attacking while Ana heals")

	# 1d. the guard runs out: 3 s, then it breaks and must refill before Ash can guard again
	c = fresh()
	c.timer = 99.0
	c.set_guard(0, true)
	for f in 56:
		c.step(0.05)
	check(c.heroes[0].guard and c.heroes[0].guard_e < 0.1, "the guard lasts about 3 s")
	for f in 8:
		c.step(0.05)
	check(not c.heroes[0].guard and c.heroes[0].guard_lock, "then it breaks")
	check(c.events.any(func(ev): return ev[0] == "guard_break"), "a guard_break event tells both screens")
	for f in 60:
		c.step(0.05)
	check(not c.heroes[0].guard, "still held, but no guard until it has refilled")
	for f in 50:
		c.step(0.05)
	check(c.heroes[0].guard, "after the refill it comes back on its own while held")

	# 1e. the brute whistles up stray dogs, and ignores the guard's pull
	c = fresh()
	c.timer = 99.0
	c.wave_live = true
	var b2 := c.spawn(Combat.BRUTE, c.heroes[1].pos + Vector2(0, -6.0))
	c.enemies[b2].wp = false
	c.enemies[b2].summon_t = 0.1
	c.enemies[b2].charge_cool = 99.0
	c.step(0.05)
	c.step(0.05)
	var dogs := c.enemies.values().filter(func(e): return e.kind == Combat.DOG).size()
	check(dogs == 2, "the brute calls 2 dogs (%d)" % dogs)
	c.set_hero_pos(0, c.enemies[b2].pos + Vector2(0, 3.0))
	c.set_hero_pos(1, c.enemies[b2].pos + Vector2(0, 2.0))
	c.set_guard(0, true)
	check(c._target(c.enemies[b2]) == 1, "a guarding Ash does not pull the brute off Ana")

	# 1f. powers: the meter fills from hits (not from powers); each power costs 50
	c = fresh()
	c.timer = 99.0
	c.wave_live = true
	var near := []
	for k in 4:
		var id := c.spawn(Combat.JOGGER, c.heroes[0].pos + Vector2.from_angle(k * PI / 2.0) * 2.5)
		c.enemies[id].wp = false
		near.append(id)
	c.events.clear()
	c.power(0, 0, Vector2(0, -1))
	check(c.events.is_empty(), "no power without meter")
	c.act(0, "stick", c.enemies[near[0]].pos - c.heroes[0].pos)
	check(c.heroes[0].meter > 0.0, "a stick hit fills Ash's meter (%.2f)" % c.heroes[0].meter)
	c.heroes[0].meter = 60.0
	c.events.clear()
	c.power(0, 0, Vector2(0, -1))
	check(is_equal_approx(c.heroes[0].meter, 10.0), "the ground slam costs 50 and fills nothing")
	var stunned := 0
	for id in near:
		if not c.enemies.has(id) or c.enemies[id].stun > 1.0:  # knocked down (or finished off)
			stunned += 1
	check(stunned == 4, "the ground slam knocks down everyone near (%d/4)" % stunned)
	c.heroes[0].meter = 50.0
	c.shots.clear()
	c.power(0, 1, Vector2(0, -8))
	check(c.shots.size() == Combat.POWERS.volley.stones, "stone volley throws %d stones" % c.shots.size())
	# vine trap roots; healing bloom heals both
	c = fresh()
	c.timer = 99.0
	c.wave_live = true
	var j := c.spawn(Combat.JOGGER, c.heroes[1].pos + Vector2(0, -8.0))
	c.enemies[j].wp = false
	var start: Vector2 = c.enemies[j].pos
	c.heroes[1].meter = 100.0
	c.power(1, 0, start - c.heroes[1].pos)
	for f in 30:
		c.step(0.05)
	check(c.enemies[j].pos.distance_to(start) < 0.3, "the vine trap roots an enemy")
	check(c.enemies[j].hp == Combat.KINDS[Combat.JOGGER].hp, "the vine trap does no damage")
	# a jogger right beside Ash, caught in the vines, can't hit him
	c = fresh()
	c.timer = 99.0
	c.wave_live = true
	var vj := c.spawn(Combat.JOGGER, c.heroes[0].pos + Vector2(1.0, 0))
	c.enemies[vj].wp = false
	c.heroes[1].meter = 100.0
	c.power(1, 0, c.enemies[vj].pos - c.heroes[1].pos)
	var ash_hp: float = c.heroes[0].hp
	for f in 60:
		c.step(0.05)
	check(c.heroes[0].hp == ash_hp, "an enemy stunned by vines can't attack")
	check(c.enemies[vj].stun > 0.0, "the vine trap stuns enemies inside it")
	c.heroes[0].hp = 50.0
	c.heroes[1].hp = 50.0
	c.set_hero_pos(0, c.heroes[1].pos + Vector2(1, 0))
	c.power(1, 1, Vector2.ZERO)
	for f in 20:
		c.step(0.05)
	check(c.heroes[0].hp > 55.0 and c.heroes[1].hp > 55.0, "the healing bloom heals both heroes inside it")

	# 1g. Ana's heal runs dry after 4 s of healing, then refills before it works again
	c = fresh()
	c.timer = 99.0
	c.heroes[0].hp = 10.0
	c.set_hero_pos(1, c.heroes[0].pos + Vector2(1, 0))
	c.set_heal(1, true)
	for f in 90:
		c.step(0.05)
	check(c.heroes[1].heal_lock and not c.heroes[1].healing, "the heal runs dry after about 4 s")
	check(absf(c.heroes[0].hp - (10.0 + Combat.HEAL_RATE * Combat.HEAL_TIME)) < Combat.HEAL_RATE * 0.06, "it healed 4 s worth (%.1f)" % c.heroes[0].hp)
	for f in 150:
		c.step(0.05)
	check(c.heroes[1].healing, "after the refill it heals again while held")

	# 1h. no free potion while Ash is down: a revive has to be earned
	c = fresh()
	c.timer = 99.0
	c.wave_live = true
	c.potions = 0
	c._hurt(0, 999)
	var k1 := c.spawn(Combat.JOGGER, c.heroes[1].pos + Vector2(0, -2))
	c._damage(k1, 999, 1, Vector2.ZERO, 0.0)
	check(c.pickups.is_empty(), "killing a plain enemy while Ash is down drops nothing")

	# 1i. Ash's stick: two quick swings, then a wide heavy smash; the combo resets if he waits
	c = fresh()
	c.timer = 99.0
	c.wave_live = true
	var t1 := c.spawn(Combat.BRUTE, c.heroes[0].pos + Vector2(0, -2.0))
	c.enemies[t1].wp = false
	var dealt := []
	for n in 3:
		c.heroes[0].cool = 0.0
		var before: float = c.enemies[t1].hp
		c.act(0, "stick", Vector2(0, -1))
		dealt.append(before - c.enemies[t1].hp)
	check(dealt[2] > dealt[0] * 1.8, "the third hit is a heavy smash (%s)" % str(dealt))
	var side := c.spawn(Combat.JOGGER, c.heroes[0].pos + Vector2(2.0, 0.6))
	c.enemies[side].wp = false
	c.heroes[0].cool = 0.0
	c.heroes[0].swing = 1
	c.heroes[0].swing_t = 1.0
	c.act(0, "stick", Vector2(0, -1))
	check(not c.enemies.has(side) or c.enemies[side].hp < Combat.KINDS[Combat.JOGGER].hp, "the smash reaches wider, to the side")
	c.heroes[0].cool = 0.0
	c.heroes[0].swing_t = 0.0
	c.act(0, "stick", Vector2(0, -1))
	check(c.heroes[0].swing == 0, "the combo starts over after a pause")

	# 1j. bond powers: only when the partner is under 20%, once per level
	c = fresh()
	c.timer = 99.0
	c.bond(0)
	check(c.heroes[0].rage_t == 0.0, "no rage while Ana is fine")
	c.heroes[1].hp = 15.0
	c.bond(0)
	check(c.heroes[0].rage_t > 0.0, "Ash can rage when Ana is under 20%")
	c.heroes[0].rage_t = 0.0
	c.bond(0)
	check(c.heroes[0].rage_t == 0.0, "only once per level")
	c = fresh()
	c.timer = 99.0
	c.heroes[0].hp = 20.0
	var spot: Vector2 = c.heroes[1].pos
	c.bond(1)
	check(c.heroes[1].shell, "Ana's diamond shell when Ash is under 20%")
	c._hurt(1, 50.0)
	check(c.heroes[1].hp == Combat.HERO_HP[1], "nothing gets through the shell")
	c.set_hero_pos(1, spot + Vector2(3, 0))
	check(c.heroes[1].pos == spot, "Ana can't move inside it")
	for f in 70:
		c.step(0.05)
	check(c.heroes[0].hp == Combat.HERO_HP[0] and c.heroes[1].shell, "Ash is healed to full, the shell holds")
	for f in 205:
		c.step(0.05)
	check(not c.heroes[1].shell, "it breaks 10 s after Ash is full")

	# 1b. no friendly fire: Ana's cards and Ash's stick and stones never hurt a hero
	c = fresh()
	c.set_hero_pos(0, c.heroes[1].pos + Vector2(0, -1.0))
	c.act(1, "cards", Vector2(0, -1))
	c.act(0, "stick", Vector2(0, 1))
	for f in 30:
		c.step(1.0 / 30.0)
	check(c.heroes[0].hp == Combat.HERO_HP[0] and c.heroes[1].hp == Combat.HERO_HP[1], "no friendly fire")

	# 2. Ana going down fails the stage, then it restarts
	c = fresh()
	c._hurt(1, 999)
	c.step(0.1)
	check(c.state == "failed", "Ana down fails the stage")
	for f in 50:
		c.step(0.1)
	check(c.state == "fight" and c.heroes[1].hp == Combat.HERO_HP[1] and c.potions == 1, "a failed stage restarts fresh")

	# 3. revive costs a potion and takes REVIVE_TIME
	c = fresh()
	c._hurt(0, 999)
	check(c.heroes[0].down and c.state == "fight", "Ash down does not fail the stage")
	c.set_hero_pos(1, c.heroes[0].pos + Vector2(1, 0))
	c.set_revive(1, true)
	for f in 19:
		c.step(0.1)
	check(c.heroes[0].down, "revive is not instant")
	for f in 3:
		c.step(0.1)
	check(not c.heroes[0].down and c.potions == 1 and is_equal_approx(c.heroes[0].hp, 75.0), "revive brings Ash back at half health (no potion needed)")
	check(c.revives_left == 0, "that was the game's one revive")
	c._hurt(0, 999)
	check(c.state == "gameover", "Ash falling again with no revive left is game over")
	for f in 60:
		c.step(0.1)
	check(c.state == "fight" and c.stage == 0 and c.revives_left == 1, "game over starts the level again, with a fresh revive")

	# 3b. the campfire: both heal; lanterns only while BOTH hold hands; 9 make the constellation
	c = fresh()
	c.heroes[0].hp = 20.0
	c.start_campfire()
	check(c.state == "campfire" and c.heroes[0].hp == Combat.HERO_HP[0], "the campfire heals both")
	c.set_hold(0, true)
	for f in 30:
		c.step(0.1)
	check(c.lanterns == 0, "one player holding alone lights nothing")
	c.set_hold(1, true)
	for f in 100:
		c.step(0.1)
	check(c.lanterns == Combat.LANTERNS and c.events.any(func(ev): return ev[0] == "constellation"), "holding hands lights 9 lanterns into a constellation")

	# 4. healing only works close by, only for Ana
	c = fresh()
	c.heroes[0].hp = 50.0
	c.set_heal(0, true)
	c.step(1.0)
	check(c.heroes[0].hp == 50.0, "Ash cannot use Ana's heal")
	c.set_heal(1, true)
	c.step(1.0)
	check(is_equal_approx(c.heroes[0].hp, 50.0 + Combat.HEAL_RATE), "Ana heals Ash when close")
	c.set_hero_pos(1, c.heroes[0].pos + Vector2(9, 0))
	c.step(1.0)
	check(is_equal_approx(c.heroes[0].hp, 50.0 + Combat.HEAL_RATE), "no heal from far away")

	# 4b. only Ana drinks potions, and one heals both heroes
	c = fresh()
	c.heroes[0].hp = 50.0
	c.heroes[1].hp = 50.0
	c.drink(0)
	check(c.potions == 1 and c.heroes[0].hp == 50.0, "Ash cannot drink a healing potion")
	c.drink(1)
	check(c.potions == 0 and c.heroes[0].hp == 50.0 + Combat.POTION_HEAL and c.heroes[1].hp == 50.0 + Combat.POTION_HEAL, "Ana's potion heals both heroes")

	# 5. weapons belong to their hero, and the colliders push out
	c = fresh()
	c.enemies[99] = {"kind": 0, "pos": c.heroes[1].pos + Vector2(0, -1.5), "hp": 60.0, "cool": 1.0, "rot": 0.0, "anim": 0, "stun": 0.0, "wind": 0.0, "wdir": Vector2.ZERO, "side": 0.0, "side_dir": Vector2.ZERO, "wp": false, "waypoint": Vector2.ZERO, "move": "", "dash": 0.0, "dash_hit": [], "charge_cool": 9.0, "carrier": false, "root": 0.0, "summon_t": 99.0}
	c.act(1, "stick", Vector2(0, -1))
	check(c.enemies[99].hp == 60.0, "Ana cannot swing Ash's stick")
	var p := Combat.resolve(Vector2(0.5, 0.2), 0.4, [], [[0, 0, 1.7, 1.1, 0]], 30.0)
	check(absf(p.y) >= 1.5 - 0.001 or absf(p.x) >= 2.1 - 0.001, "the statue pedestal pushes heroes out")
	check(Combat.resolve(Vector2(40, 0), 0.4, [], [], 30.0).x <= 29.6 + 0.001, "the play area keeps heroes in")

	# 6. enemy hits telegraph: standing still gets you hit, stepping out dodges, a stagger cancels
	for case in ["stay", "dodge", "stagger"]:
		c = fresh()
		var hp0: float = c.heroes[0].hp
		c.enemies[50] = {"kind": 0, "pos": c.heroes[0].pos + Vector2(0, -1.2), "hp": 600.0, "cool": 0.0, "rot": 0.0, "anim": 0, "stun": 0.0, "wind": 0.0, "wdir": Vector2.ZERO, "side": 0.0, "side_dir": Vector2.ZERO, "wp": false, "waypoint": Vector2.ZERO, "move": "", "dash": 0.0, "dash_hit": [], "charge_cool": 9.0, "carrier": false, "root": 0.0, "summon_t": 99.0}
		c.timer = 99.0
		c.step(0.05)
		check(c.enemies[50].wind > 0.0 and c.heroes[0].hp == hp0, "%s: the jogger winds up before hitting" % case)
		if case == "dodge":
			c.set_hero_pos(0, c.heroes[0].pos + Vector2(0, 3.0))
		if case == "stagger":
			c.act(0, "stick", Vector2(0, -1))
		for f in 14:
			c.step(0.05)
		if case == "stay":
			check(c.heroes[0].hp == hp0 - Combat.KINDS[0].dmg, "stay: the hit lands after the wind-up")
		else:
			check(c.heroes[0].hp == hp0, "%s: no damage" % case)

	# 7. a lobbed stone lands where aimed and splashes everyone near
	c = fresh()
	c.timer = 99.0
	var at: Vector2 = c.heroes[0].pos + Vector2(0, -6)
	for n in 3:
		c.enemies[60 + n] = {"kind": 1, "pos": at + Vector2(n * 0.6 - 0.6, 0), "hp": 35.0, "cool": 9.0, "rot": 0.0, "anim": 0, "stun": 5.0, "wind": 0.0, "wdir": Vector2.ZERO, "side": 0.0, "side_dir": Vector2.ZERO, "wp": false, "waypoint": Vector2.ZERO, "move": "", "dash": 0.0, "dash_hit": [], "charge_cool": 9.0, "carrier": false, "root": 0.0, "summon_t": 99.0}
	c.act(0, "stones", at - c.heroes[0].pos)
	for f in 3:
		c.step(0.05)
	check(c.enemies[61].hp == 35.0, "a stone does nothing until it lands")
	for f in 20:
		c.step(0.05)
	var hit_all := true
	for n in 3:
		if c.enemies.has(60 + n) and c.enemies[60 + n].hp >= 35.0:
			hit_all = false
	check(hit_all, "the splash hits all three thieves")

	# 8. dev mode: jump to a stage, the boss, the campfire; god mode; refills
	c = fresh()
	c.dev("stage2")
	check(c.stage == 1 and c.state == "fight", "dev: jump to stage 2")
	c.dev("boss")
	var boss_seen := false
	for f in 200:
		c.step(0.05)
		for e in c.enemies.values():
			if Combat.KINDS[e.kind].get("boss", false):
				boss_seen = true
	check(c.stage == 2 and boss_seen, "dev: the boss fight starts within 10 s")
	c.dev("god")
	var hp_god: float = c.heroes[0].hp
	c._hurt(0, 50.0)
	check(c.heroes[0].hp == hp_god, "dev: god mode takes no damage")
	c.dev("god")
	c.dev("wave")
	check(c.enemies.is_empty(), "dev: clear the wave")
	c.potions = 0
	c.revives_left = 0
	c.dev("potions")
	c.dev("revive")
	c.dev("power")
	check(c.potions == 3 and c.revives_left == 1 and c.heroes[1].meter == Combat.METER_MAX, "dev: potions, revive and power refills")
	c.dev("camp")
	check(c.state == "campfire", "dev: jump to the campfire")
	c.dev("stage1")
	check(c.stage == 0 and c.state == "fight", "dev: back to stage 1 from the campfire")

	# 9. Mumbai: level switch keeps the revive; commuters pour in; a drone's bolt hits whoever stays in its lane
	c = fresh()
	c.revives_left = 0
	c.events.clear()
	c.start_level(1)
	c.setup([Vector2(33, 0), Vector2(-33, 0)], [Vector2(-0.7, 24), Vector2(0.7, 24)], {"circles": [], "boxes": []}, 30.0)
	check(c.level == 1 and c.stage == 0 and c.stages == Combat.MUMBAI_STAGES and c.state == "fight", "level 2 (Mumbai) starts at its stage 1")
	check(c.events.any(func(ev): return ev[0] == "level" and ev[1] == 1), "the level change is announced")
	var kinds := {}
	for f in 200:
		c.step(0.05)
		for e in c.enemies.values():
			kinds[e.kind] = true
	check(kinds.has(Combat.COMMUTER) and not kinds.has(Combat.JOGGER), "Mumbai's first wave is zombie commuters")
	for stay in [true, false]:
		c = fresh()
		c.timer = 99.0
		c.wave_live = true
		var d := c.spawn(Combat.DRONE, c.heroes[0].pos + Vector2(0, -9.0))
		c.enemies[d].wp = false
		var hp0: float = c.heroes[0].hp
		var marked := false
		for f in 60:
			c.step(0.05)
			if not marked and c.enemies[d].wind > 0.0:
				marked = true
				if not stay:
					c.set_hero_pos(0, c.heroes[0].pos + Vector2(2.5, 0))
			if c.heroes[0].hp < hp0:
				break
			c.heroes[1].pos = Vector2(20, 20)  # keep Ana out of it
		if stay:
			check(marked and c.heroes[0].hp < hp0, "a drone marks a lane, then its bolt hits a hero who stays in it")
		else:
			check(marked and c.heroes[0].hp == hp0, "stepping out of the drone's lane dodges the bolt")

	# 10. Mumbai stages 2-3: riot shield, ninja dash, the IT manager
	c = fresh()
	c.timer = 99.0
	c.wave_live = true
	var r := c.spawn(Combat.RIOT, c.heroes[0].pos + Vector2(0, -2.0))
	c.enemies[r].wp = false
	var to_ash: Vector2 = c.heroes[0].pos - c.enemies[r].pos
	c.enemies[r].rot = atan2(to_ash.x, to_ash.y)
	var hp_r: float = c.enemies[r].hp
	c._damage(r, 30.0, Combat.ASH, Vector2.ZERO, 0.4, true, false, "stick")
	check(is_equal_approx(hp_r - c.enemies[r].hp, 6.0) and c.enemies[r].stun <= 0.0, "a riot shield takes a front hit down to a fifth, no stagger")
	c.enemies[r].rot += PI
	hp_r = c.enemies[r].hp
	c._damage(r, 30.0, Combat.ASH, Vector2.ZERO, 0.4, true, false, "stick")
	check(is_equal_approx(hp_r - c.enemies[r].hp, 30.0) and c.enemies[r].stun > 0.0, "hit from behind, the riot brute takes it all and staggers")
	c.enemies[r].rot -= PI
	c.enemies[r].root = 1.0
	c.enemies[r].stun = 0.0
	hp_r = c.enemies[r].hp
	c._damage(r, 30.0, Combat.ASH, Vector2.ZERO, 0.0, true, false, "stick")
	check(is_equal_approx(hp_r - c.enemies[r].hp, 30.0), "held in vines, the shield is down")
	for stay in [true, false]:
		c = fresh()
		c.timer = 99.0
		c.wave_live = true
		var n := c.spawn(Combat.NINJA, c.heroes[0].pos + Vector2(0, -7.0))
		c.enemies[n].wp = false
		c.enemies[n].charge_cool = 0.0
		var hp0: float = c.heroes[0].hp
		var marked := false
		for f in 40:
			c.heroes[1].pos = Vector2(20, 20)
			c.step(0.05)
			if not marked and c.enemies.has(n) and c.enemies[n].move == "charge" and c.enemies[n].wind > 0.0:
				marked = true
				if not stay:
					c.set_hero_pos(0, c.heroes[0].pos + Vector2(3.0, 0))
			if marked and c.enemies.has(n) and c.enemies[n].dash <= 0.0 and c.enemies[n].wind <= 0.0:
				break
		if stay:
			check(marked and c.heroes[0].hp < hp0, "a ninja marks a lane and dashes through a hero who stays in it")
		else:
			check(marked and c.heroes[0].hp == hp0, "stepping out of the ninja's lane dodges the dash")
	for stay in [true, false]:
		c = fresh()
		c.timer = 99.0
		c.wave_live = true
		var b := c.spawn(Combat.MANAGER, c.heroes[0].pos + Vector2(0, -8.0))
		c.enemies[b].wp = false
		c.enemies[b].throw_t = 0.0
		c.enemies[b].summon_t = 99.0
		var hp0: float = c.heroes[0].hp
		var thrown := false
		for f in 50:
			c.heroes[1].pos = Vector2(20, 20)
			c.enemies[b].pos = c.heroes[0].pos + Vector2(0, -8.0) if not thrown else c.enemies[b].pos
			c.step(0.05)
			if not thrown and not c.lobs.is_empty():
				thrown = true
				if not stay:  # back away from him: the barrage's other laptops land to the sides
					c.set_hero_pos(0, c.heroes[0].pos + Vector2(0, 3.2))
			if thrown and c.lobs.is_empty():
				break
		if stay:
			check(thrown and c.heroes[0].hp < hp0, "the IT manager lobs a laptop onto a marked circle; staying in it hurts")
		else:
			check(thrown and c.heroes[0].hp == hp0, "stepping out of the laptop's circle dodges it")
	c = fresh()
	c.timer = 99.0
	c.wave_live = true
	var mg := c.spawn(Combat.MANAGER, Vector2(0, 10))
	c.enemies[mg].wp = false
	c.enemies[mg].summon_t = 0.0
	c.events.clear()
	c.step(0.05)
	var employees := c.enemies.values().filter(func(e): return e.kind == Combat.COMMUTER).size()
	check(employees >= 2 and c.events.any(func(ev): return ev[0] == "line" and ev[2] == Combat.INVITE_LINE),
		"a meeting invite calls zombie employees to his side")
	c.enemies[mg].line_t = 0.0
	c.events.clear()
	c.step(0.05)
	check(c.events.any(func(ev): return ev[0] == "line" and ev[2] in Combat.MANAGER_LINES), "he says his corporate lines")
	c = fresh()
	c.start_level(1)
	c.setup([Vector2(33, 0), Vector2(-33, 0)], [Vector2(-0.7, 24), Vector2(0.7, 24)], {"circles": [], "boxes": []}, 30.0)
	c.dev("stage2")
	kinds = {}
	for f in 600:
		c.step(0.05)
		for e in c.enemies.values():
			kinds[e.kind] = true
	check(c.stage == 1 and kinds.has(Combat.NINJA), "Mumbai stage 2 brings ninjas")
	c.dev("boss")
	c.events.clear()
	var named := false
	for f in 800:
		c.step(0.05)
		for ev in c.events:
			if ev[0] == "boss" and ev[2] == "The IT manager":
				named = true
		c.events.clear()
		if named:
			break
	check(named, "Mumbai stage 3 ends with the IT manager")

	# 11. build 14: the IT manager's new moves, Mumbai weapons
	c = fresh()
	c.timer = 99.0
	c.wave_live = true
	var bm := c.spawn(Combat.MANAGER, c.heroes[0].pos + Vector2(0, -8.0))
	c.enemies[bm].wp = false
	c.enemies[bm].throw_t = 0.0
	c.enemies[bm].grid_t = 99.0
	c.enemies[bm].summon_t = 99.0
	for f in 20:
		c.heroes[1].pos = Vector2(20, 20)
		c.step(0.05)
		if not c.lobs.is_empty():
			break
	check(c.lobs.size() == 3, "the IT manager throws a barrage of 3 laptops")
	c = fresh()
	c.timer = 99.0
	c.wave_live = true
	bm = c.spawn(Combat.MANAGER, Vector2(0, 0))
	c.enemies[bm].wp = false
	c.enemies[bm].grid_t = 0.0
	c.enemies[bm].throw_t = 99.0
	c.enemies[bm].summon_t = 99.0
	c.enemies[bm].charge_cool = 99.0
	c.heroes[1].pos = Vector2(20, 20)
	c.set_hero_pos(0, Vector2(6, 6))
	c.step(0.05)
	check(c.cells.size() >= 20 and c.events.any(func(ev): return ev[0] == "grid"), "the spreadsheet storm lays a grid of cells")
	var first_cell: Dictionary = c.cells.filter(func(cl): return cl.t < 2.0)[0]
	var second_cell: Dictionary = c.cells.filter(func(cl): return cl.t > 2.0)[0]
	c.set_hero_pos(0, second_cell.pos)
	var hp_g: float = c.heroes[0].hp
	for f in 34:  # first half blows (1.5 s): standing on a second-half cell is safe
		c.enemies[bm].pos = Vector2(-25, -25)
		c.step(0.05)
	check(c.heroes[0].hp == hp_g, "standing on the second colour survives the first blast")
	for f in 40:
		c.enemies[bm].pos = Vector2(-25, -25)
		c.step(0.05)
	check(c.heroes[0].hp < hp_g, "staying put when the second half blows hurts")
	c = fresh()
	c.wave_live = true
	c.timer = 99.0
	c.heroes[0].cool = 0.0
	c.act(Combat.ASH, "laser", Vector2(0, -1))
	check(c.heroes[0].cool == 0.0, "no laser in Cubbon Park (it comes with Mumbai)")
	c.level = 1
	var l1 := c.spawn(Combat.JOGGER, c.heroes[0].pos + Vector2(0, -3.0))
	var l2 := c.spawn(Combat.JOGGER, c.heroes[0].pos + Vector2(0.2, -6.0))
	for id in [l1, l2]:
		c.enemies[id].wp = false
	var h1: float = c.enemies[l1].hp
	var h2: float = c.enemies[l2].hp
	c.act(Combat.ASH, "laser", Vector2(0, -1))
	check(c.enemies[l1].hp == h1, "the laser is a bolt that travels (no instant hit)")
	for _k in 8:
		c.step(0.05)
	check(c.enemies[l1].hp < h1 and c.enemies[l2].hp < h2, "the laser goes through enemies in a line")
	c = fresh()
	c.wave_live = true
	c.timer = 99.0
	c.level = 1
	var sh := []
	for k in 4:
		var sid := c.spawn(Combat.COMMUTER, c.heroes[1].pos + Vector2(k * 3.0, -4.0))
		c.enemies[sid].wp = false
		sh.append(sid)
	c.act(Combat.ANA, "shock", Vector2(0, -1))
	var zapped := sh.filter(func(id): return c.enemies[id].hp < Combat.KINDS[Combat.COMMUTER].hp).size()
	check(zapped == 4, "Ana's shock jumps from enemy to enemy (4 hit)")

	# 12. build 15: the save remembers the furthest level, and music folders that are empty stay silent
	var keep_save := Save.read()
	Save.write({"furthest": 0, "mute": false})
	check(Save.reach(1).furthest == 1, "clearing Cubbon opens Mumbai on the title screen")
	check(Save.reach(0).furthest == 1, "replaying Cubbon does not lock Mumbai again")
	check(Save.reach(9).furthest == Combat.LEVELS.size() - 1, "the save never points past the last level")
	Save.set_mute(true)
	check(Save.read().mute and Save.read().furthest == Combat.LEVELS.size() - 1, "music off is remembered with the progress")
	Save.write(keep_save)
	var mu := Music.new()
	check(mu.tracks("no_such_scene").is_empty(), "a scene with no music folder is silent, not an error")
	mu.free()


	# 13. build 16: Manali and Hampi, puzzles, the injured chapter, new weapons and powers, the escape and the choice
	check(Combat.LEVELS.size() == 4 and Combat.wave_kinds({Combat.WOLF: 2, Combat.BEAR: 1, "pin": true}).size() == 3,
		"four levels; dictionary waves list their kinds")
	var bad_kinds := 0
	for l in 4:
		for st in Combat.LEVELS[l].stages:
			for w in st.waves:
				for kind in Combat.wave_kinds(w):
					bad_kinds += int(kind < 0 or kind >= Combat.KINDS.size())
	check(bad_kinds == 0 and Combat.KINDS.size() == 21 and Combat.KIND_NAMES.size() == 21, "every wave's kinds exist (21 kinds)")
	# a puzzle wave ends only when Ana has solved it; a wrong key starts the lock again
	c = fresh()
	c.start_level(2)
	c.setup([Vector2(33, 0), Vector2(-33, 0)], [Vector2(-0.7, 4), Vector2(0.7, 4)], {}, 30.0)
	c.puzzle_at = Vector2(0, -8)
	c.wave = 0
	c.timer = 0.0
	c.step(0.05)
	check(c.wave == 1 and not c.puzzle.is_empty() and c.puzzle.kind == "ice", "Manali stage 1 wave 2 opens the ice puzzle")
	c.to_spawn.clear()
	c.enemies.clear()
	c.step(0.05)
	check(c.state == "fight" and c.wave_live, "the wave stays open while the puzzle is unsolved")
	c.puzzle_key(1, c.puzzle.seq[0])
	check(c.puzzle.at == 0, "keys only count when Ana stands at the puzzle")
	c.set_hero_pos(1, c.puzzle.pos)
	c.puzzle_key(1, (c.puzzle.seq[0] + 1) % 4)
	check(c.puzzle.at == 0, "a wrong key resets the lock")
	var locks := 0
	for n in 40:
		if c.puzzle.is_empty():
			break
		var before_done: int = c.puzzle.done
		c.puzzle_key(1, c.puzzle.seq[c.puzzle.at])
		if c.puzzle.is_empty() or c.puzzle.done > before_done:
			locks += 1
	check(c.puzzle.is_empty() and locks == Combat.PUZZLE_LOCKS, "three locks open the puzzle")
	c.step(0.05)
	check(not c.wave_live, "the wave ends once the puzzle is solved and the field is clear")
	# the injured chapter: Ana is always pinned for two waves (even when she did more), can't move or attack, takes half damage
	c = fresh()
	c.start_level(2)
	c.setup([Vector2(33, 0), Vector2(-33, 0)], [Vector2(-0.7, 4), Vector2(0.7, 4)], {}, 30.0)
	c.stage = 1
	c.start_stage(true)
	c.contribution = [120.0, 500.0]
	c.timer = 0.0
	c.step(0.05)
	check(c.pinned == Combat.ANA, "Manali stage 2: Ana is pinned in the cave, even with the bigger share")
	var pp: Vector2 = c.heroes[1].pos
	c.set_hero_pos(1, pp + Vector2(3, 0))
	c.heroes[1].cool = 0.0
	var nshots: int = c.shots.size()
	c.act(1, "cards", Vector2(1, 0))
	check(c.heroes[1].pos == pp and c.shots.size() == nshots, "a pinned hero can't move or attack")
	c._hurt(1, 20.0)
	check(is_equal_approx(c.heroes[1].hp, Combat.HERO_HP[1] - 10.0), "a pinned hero takes half damage")
	c.to_spawn.clear()
	c.enemies.clear()
	for n in 2:
		c.wave_live = true
		c.step(0.05)
		c.timer = 0.0
		c.step(0.05)
		c.to_spawn.clear()
		c.enemies.clear()
	check(c.pinned == -1 and c.wave == 2, "the reunion: free again when the third wave starts")
	# stone skin: cards barely scratch a guardian, the stick and a rocket hit it properly
	c = fresh()
	c.start_level(3)
	c.timer = 99.0
	c.wave_live = true
	var gid := c.spawn(Combat.GUARDIAN, c.heroes[1].pos + Vector2(0, -4))
	c._damage(gid, 100.0, 1, Vector2.ZERO, 0.0, true, false, "cards")
	var after_cards: float = c.enemies[gid].hp
	c._damage(gid, 100.0, 0, Vector2.ZERO, 0.0, true, false, "stick")
	check(is_equal_approx(after_cards, 260.0 - 35.0) and is_equal_approx(c.enemies[gid].hp, after_cards - 100.0), "stone skin: 35% from cards, full from the stick")
	# new weapons: fire cone, ice fan that slows, rocket blast, gun; each only from its level
	c = fresh()
	c.timer = 99.0
	c.wave_live = true
	c.heroes[0].cool = 0.0
	c.act(0, "fire", Vector2(0, -1))
	check(c.heroes[0].cool == 0.0, "the fire is locked before Manali")
	c.start_level(2)
	var fid := c.spawn(Combat.TREKKER, c.heroes[0].pos + Vector2(0, -3))
	c.enemies[fid].wp = false
	c.act(0, "fire", Vector2(0, -1))
	check(c.enemies[fid].hp < Combat.KINDS[Combat.TREKKER].hp, "the fire burns what is in front")
	c.heroes[1].cool = 0.0
	var iid := c.spawn(Combat.WOLF, c.heroes[1].pos + Vector2(0, -4))
	c.enemies[iid].wp = false
	c.act(1, "ice", Vector2(0, -1))
	check(c.shots.size() == 3, "the ice throws a fan of three shards")
	for n in 10:
		c._move_shots(0.05)
	check(not c.enemies.has(iid) or c.enemies[iid].slow > 0.0, "an ice shard slows what it hits")
	c.start_level(3)
	c.enemies.clear()
	c.shots.clear()
	var r1 := c.spawn(Combat.MONK, c.heroes[0].pos + Vector2(0, -6))
	var r2 := c.spawn(Combat.MONK, c.heroes[0].pos + Vector2(1.5, -6.5))
	c.enemies[r1].wp = false
	c.enemies[r2].wp = false
	c.heroes[0].cool = 0.0
	c.act(0, "rocket", Vector2(0, -1))
	for n in 20:
		c._move_shots(0.05)
	check((not c.enemies.has(r1) or c.enemies[r1].hp < 85.0) and (not c.enemies.has(r2) or c.enemies[r2].hp < 85.0), "a rocket's blast hits the enemy next to the one it struck")
	c.heroes[1].cool = 0.0
	c.act(1, "gun", Vector2(0, -1))
	check(c.shots.size() == 1 and c.heroes[1].cool > 0.0, "the gun fires")
	# every level's powers work (and cost meter)
	for l in 4:
		c = fresh()
		c.start_level(l)
		c.setup([Vector2(33, 0), Vector2(-33, 0)], [Vector2(-0.7, 4), Vector2(0.7, 4)], {}, 30.0)
		c.timer = 99.0
		c.wave_live = true
		for i in 2:
			for slot in 2:
				c.enemies.clear()
				var pid := c.spawn(Combat.MONK, c.heroes[i].pos + Vector2(0, -3))
				c.enemies[pid].wp = false
				c.heroes[i].meter = Combat.METER_MAX
				c.heroes[i].cool = 0.0
				var key: String = Combat.powers_for(l, i)[slot]
				c.power(i, slot, Vector2(0, -3))
				for n in 40:
					c.step(0.05)
				check(c.heroes[i].meter < Combat.METER_MAX, "level %d power %s fires" % [l + 1, key])
	# the masked man escapes the Manali peak at 25%; the stage (and the level) then ends
	c = fresh()
	c.start_level(2)
	c.setup([Vector2(33, 0), Vector2(0, -33)], [Vector2(-0.7, 4), Vector2(0.7, 4)], {}, 30.0)
	c.stage = 2
	c.start_stage(true)
	c.wave = 1
	c.wave_live = true
	c.timer = 99.0
	var sid := c.spawn(Combat.SUIT, Vector2(0, -5))
	c.spawn(Combat.WRAITH, Vector2(5, -5))
	c._damage(sid, Combat.KINDS[Combat.SUIT].hp * 0.8, 0, Vector2.ZERO, 0.0)
	var esc := false
	for ev in c.events:
		esc = esc or ev[0] == "escape"
	c.step(0.05)
	check(esc and c.enemies.is_empty() and c.state in ["clear", "loot"], "the masked man escapes at 25% and Manali is clear")
	# the choice: matching "He stays" -> Ash lives, Ana's spirit; Ash finishes him -> good ending (build 24 meaning)
	var finals := {}
	for pair in [[0, 0], [0, 2], [2, 2], [3, 3]]:
		c = fresh()
		c.start_level(3)
		c.setup([Vector2(33, 0), Vector2(0, -33)], [Vector2(-0.7, 4), Vector2(0.7, 4)], {}, 30.0)
		c.stage = 2
		c.start_stage(true)
		c.wave = 1
		c.wave_live = true
		c.timer = 99.0
		var kid := c.spawn(Combat.GIANT, Vector2(0, -5))
		c.enemies[kid].wp = false
		c._damage(kid, Combat.KINDS[Combat.GIANT].hp * 0.95, 0, Vector2.ZERO, 0.0, true, false, "stick")
		check(c.state == "choice" and c.enemies.size() == 1, "at 10%% he stops and the choice appears (%s)" % str(pair))
		c.choose(0, pair[0])
		check(c.state == "choice", "one pick alone waits for the other")
		c.choose(1, pair[1])
		check(c.reveal_t > 0.0, "both answers are shown before anything happens")
		if pair[0] != pair[1]:  # build 20: different answers -> both see them, then choose again
			check(c.state == "choice" and c.picks == [-1, -1], "different answers: choose again")
			c.choose(0, 1)
			check(c.picks[0] == -1, "no new answer while both answers are still on screen")
			c.step(Combat.REVEAL_TIME + 0.1)
			c.choose(0, 2)
			c.choose(1, 2)
		c.reveal_t = 0.0
		if pair == [0, 0]:
			check(c.state == "fight" and c.heroes[1].spirit and not c.heroes[0].spirit and c.finale, "He stays: Ana gives her life and becomes a spirit, the fight goes on")
			c._hurt(1, 50.0)
			check(c.heroes[1].hp == Combat.HERO_HP[1], "a spirit can't be hurt")
			c._damage(kid, 5000.0, 0, Vector2.ZERO, 0.0, true, false, "stick")
		else:
			check(c.state == "villain" and not c.villain.is_empty(), "%s: play as him" % str(pair))
			var e: Dictionary = c.enemies[kid]
			if c.villain.goal == "potion":
				for n in 200:
					c.villain_move((Combat.POTION_AT - e.pos).normalized() if e.pos.distance_to(Combat.POTION_AT) > 0.5 else Vector2.ZERO)
					c.step(0.05)
			elif c.villain.goal == "puppet":
				for n in 200:
					for i in 2:
						c.set_hero_pos(i, e.pos + Vector2(1.0 if i == 0 else -1.0, 0.5))
					c.step(0.05)
			else:
				for n in 20:
					e.pos = c.heroes[n % 2].pos + Vector2(0, -1.5)
					c.villain.cd.slam = 0.0
					c.villain_power("slam")
					for m in 5:
						c.step(0.05)
		finals[str(pair)] = c.ending
	print("  endings: %s" % str(finals))
	check(finals.get("[0, 0]") == "good_ana" and finals.get("[0, 2]") == "villain_puppet" and finals.get("[2, 2]") == "villain_puppet"
		and finals.get("[3, 3]") == "villain_kill", "every ending can be reached, and different answers choose again")

	# build 17: his kit, and the heroes the game plays must be beatable
	c = fresh()
	c.start_level(3)
	c.setup([Vector2(33, 0), Vector2(0, -33)], [Vector2(-0.7, 4), Vector2(0.7, 4)], {}, 30.0)
	c.stage = 2
	c.start_stage(true)
	var vid := c.spawn(Combat.GIANT, Vector2(0, -5))
	c.enemies[vid].wp = false
	c._damage(vid, Combat.KINDS[Combat.GIANT].hp * 0.95, 0, Vector2.ZERO, 0.0, true, false, "stick")
	c.choose(0, 3)
	c.choose(1, 3)
	c.reveal_t = 0.0
	var vg: Dictionary = c.enemies[vid]
	var k17_hp0: float = vg.hp
	c._damage(vid, 100.0, 0, Vector2.ZERO, 0.0, true, false, "rocket")
	check(absf(k17_hp0 - vg.hp - 100.0 * Combat.VILLAIN_TAKEN) < 0.01, "the game's heroes hurt him less (%.0f)" % (k17_hp0 - vg.hp))
	for key in c.villain.cd:
		c.villain.cd[key] = 0.0
	c.villain_power("skin")
	k17_hp0 = vg.hp
	c._damage(vid, 100.0, 0, Vector2.ZERO, 0.0, true, false, "rocket")
	check(vg.hp == k17_hp0, "stone skin: nothing gets through")
	c.villain.skin_t = 0.0
	vg.pos = c.heroes[0].pos + Vector2(0, -2.0)
	var k17_ash_hp: float = c.heroes[0].hp
	var k17_ash_at: Vector2 = c.heroes[0].pos
	c.villain_power("slam")
	check(c.heroes[0].hp < k17_ash_hp and c.heroes[0].pos.distance_to(vg.pos) > k17_ash_at.distance_to(vg.pos), "the slam hurts and throws back")
	c.villain_power("puppets")
	check(c.enemies.size() == 1 + int(Combat.VILLAIN_KIT.puppets.n), "puppet call: his puppets join him")
	check(c.villain.cd.slam > 0.0, "a move waits for its cooldown")
	# a simple player as him: walk at the nearest hero, slam, charge, hurl; he should win in under 90 s
	var k17_won := -1.0
	for h in c.heroes:  # build 18: a fair start, both heroes at full health
		h.hp = h.max
	for n in 1800:
		if c.state != "villain":
			k17_won = n * 0.05
			break
		var k17_near := 0 if not c.heroes[0].down else 1
		var k17_to: Vector2 = c.heroes[k17_near].pos - vg.pos
		c.villain_move(k17_to.normalized() if k17_to.length() > 2.0 else Vector2.ZERO)
		c.villain_fire(c.heroes[k17_near].pos)
		if k17_to.length() < 4.0:
			c.villain_power("slam")
		elif k17_to.length() < 8.0:
			c.villain_power("charge")
		c.villain_power("puppets")
		if vg.hp < Combat.VILLAIN_HP * 0.6:
			c.villain_power("skin")
		c.step(0.05)
	print("  as him, both heroes down after %.1f s, his health %.0f%%" % [k17_won, vg.hp / Combat.VILLAIN_HP * 100.0])
	check(c.ending == "villain_kill" and k17_won > 6.0 and k17_won < 40.0, "playing him is winnable (easier since build 18), and not instant")
	# the boss's weapon drops: walk over yours k17_to pick it up, then the campfire
	c = fresh()
	c.setup([Vector2(33, 0), Vector2(0, -33)], [Vector2(-0.7, 4), Vector2(0.7, 4)], {}, 30.0)
	c.dev("loot")
	check(c.state == "loot" and c.loot.size() == 2 and c.loot[0].weapon == "laser" and c.loot[1].weapon == "shock", "after Cubbon's boss: a laser for Ash, a shock for Ana")
	c.set_hero_pos(0, c.loot[0].pos)
	c.step(0.05)
	check(c.loot[0].taken and not c.loot[1].taken and c.state == "loot", "Ash picks up his; Ana's still waits")
	c.set_hero_pos(1, c.loot[1].pos)
	c.step(0.05)
	check(c.state == "clear", "both picked up: on to the campfire")
	# build 19: a rocket bursts where you aim (not always at its full range)
	c = fresh()
	c.start_level(3)
	c.heroes[0].pos = Vector2(0, 0)
	c.act(0, "rocket", Vector2(6, 0))
	var r19: Dictionary = c.shots.back() if not c.shots.is_empty() else {}
	check(not r19.is_empty() and absf(r19.left - 6.0) < 0.01, "a rocket aimed 6 m away flies 6 m, not its full %d m" % int(Combat.WEAPONS.rocket.range))
	c.heroes[0].cool = 0.0
	c.act(0, "rocket", Vector2(40, 0))
	check(absf(c.shots.back().left - Combat.WEAPONS.rocket.range) < 0.01, "aimed past its range: it stops at the range")
	# build 19: "Play another ending" goes straight back to the final choice
	c.state = "ending"
	c.ending = "puppet"
	c.heroes[0].down = true
	c.heroes[1].down = true
	c.dev("rechoice")
	check(c.state == "choice" and c.ending == "" and not c.heroes[0].down and not c.heroes[1].down and c.picks == [-1, -1],
		"from an ending, another ending starts at the final choice, both heroes up")

	print("combat tests: %s" % ("ALL PASS" if fails == 0 else "%d FAILED" % fails))
	quit(1 if fails else 0)
