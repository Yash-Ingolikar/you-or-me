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
	var fails := 0
	var stages_cleared := 0
	var total := 0
	for st in Combat.STAGES:
		for w in st.waves:
			total += w[0] + w[1] + w[2] + w[3]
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
		for id in c.pickups.keys():  # bots collect potions instantly
			c.potions += 1
			c.pickups.erase(id)
		c.step(1.0 / 30.0)
		for ev in c.events:
			match ev[0]:
				"wave": waves_seen += 1
				"drop": drops += 1
				"failed": fails += 1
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
	print("  level: state=%s stage=%d waves=%d kills=%d/%d fails=%d hp=%.0f/%.0f potions=%d drops=%d" % [
		c.state, c.stage + 1, waves_seen, kills_total, total, fails, c.heroes[0].hp, c.heroes[1].hp, c.potions, drops])
	check(c.state == "clear" and stages_cleared == Combat.STAGES.size() - 1, "bots that dodge clear all 3 stages, brute included")
	check(fails > 0 or (waves_seen == wave_count and kills_total == total), "every wave spawns and every enemy can be killed")
	check(fails > 0 or (drops >= wave_count and drops <= wave_count + 2), "one potion per wave (%d dropped)" % drops)
	check(far_hits == 0, "heroes only take damage from an enemy in reach (%d far hits)" % far_hits)

	# 1c. the brute: slam hits everyone around him, staggers don't stop him, a guarding Ash takes less
	c = fresh()
	c.timer = 99.0
	c.wave_live = true
	var bp: Vector2 = c.heroes[0].pos + Vector2(0, -2.0)
	c.enemies[70] = {"kind": Combat.BRUTE, "pos": bp, "hp": 900.0, "cool": 0.0, "rot": 0.0, "anim": 0, "stun": 0.0, "wind": 0.0, "wdir": Vector2.ZERO, "carrier": false, "side": 0.0, "side_dir": Vector2.ZERO, "wp": false, "waypoint": Vector2.ZERO, "move": "", "dash": 0.0, "dash_hit": [], "charge_cool": 99.0}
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
	check(is_equal_approx(c.heroes[0].hp, Combat.HERO_HP[0] - 6.0), "guarding Ash takes 30% damage")
	c.act(0, "stick", Vector2(0, -1))
	check(c.heroes[0].cool == 0.0, "no attacking while guarding")
	c.set_guard(1, true)
	check(not c.heroes[1].guard, "only Ash can guard")
	c.set_heal(1, true)
	c.act(1, "cards", Vector2(0, -1))
	check(c.shots.is_empty(), "no attacking while Ana heals")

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
	check(not c.heroes[0].down and c.potions == 0 and is_equal_approx(c.heroes[0].hp, 75.0), "revive brings Ash back at half health for one potion")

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
	c.enemies[99] = {"kind": 0, "pos": c.heroes[1].pos + Vector2(0, -1.5), "hp": 60.0, "cool": 1.0, "rot": 0.0, "anim": 0, "stun": 0.0, "wind": 0.0, "wdir": Vector2.ZERO, "side": 0.0, "side_dir": Vector2.ZERO, "wp": false, "waypoint": Vector2.ZERO, "move": "", "dash": 0.0, "dash_hit": [], "charge_cool": 9.0, "carrier": false}
	c.act(1, "stick", Vector2(0, -1))
	check(c.enemies[99].hp == 60.0, "Ana cannot swing Ash's stick")
	var p := Combat.resolve(Vector2(0.5, 0.2), 0.4, [], [[0, 0, 1.7, 1.1, 0]], 30.0)
	check(absf(p.y) >= 1.5 - 0.001 or absf(p.x) >= 2.1 - 0.001, "the statue pedestal pushes heroes out")
	check(Combat.resolve(Vector2(40, 0), 0.4, [], [], 30.0).x <= 29.6 + 0.001, "the play area keeps heroes in")

	# 6. enemy hits telegraph: standing still gets you hit, stepping out dodges, a stagger cancels
	for case in ["stay", "dodge", "stagger"]:
		c = fresh()
		var hp0: float = c.heroes[0].hp
		c.enemies[50] = {"kind": 0, "pos": c.heroes[0].pos + Vector2(0, -1.2), "hp": 600.0, "cool": 0.0, "rot": 0.0, "anim": 0, "stun": 0.0, "wind": 0.0, "wdir": Vector2.ZERO, "side": 0.0, "side_dir": Vector2.ZERO, "wp": false, "waypoint": Vector2.ZERO, "move": "", "dash": 0.0, "dash_hit": [], "charge_cool": 9.0, "carrier": false}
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
		c.enemies[60 + n] = {"kind": 1, "pos": at + Vector2(n * 0.6 - 0.6, 0), "hp": 35.0, "cool": 9.0, "rot": 0.0, "anim": 0, "stun": 5.0, "wind": 0.0, "wdir": Vector2.ZERO, "side": 0.0, "side_dir": Vector2.ZERO, "wp": false, "waypoint": Vector2.ZERO, "move": "", "dash": 0.0, "dash_hit": [], "charge_cool": 9.0, "carrier": false}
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

	print("combat tests: %s" % ("ALL PASS" if fails == 0 else "%d FAILED" % fails))
	quit(1 if fails else 0)
