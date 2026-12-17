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
	# 1. a whole stage with both heroes standing and fighting back
	var c := fresh()
	var waves_seen := 0
	var far_hits := 0
	var drops := 0
	for f in 30 * 400:
		for i in 2:
			var d := nearest(c, c.heroes[i].pos)
			if d != Vector2.ZERO:
				c.act(i, ("stick" if d.length() < 2.0 else "stones") if i == 0 else "cards", d)
		c.set_heal(1, c.heroes[0].hp < 120)
		c.set_revive(1, c.heroes[0].down)
		if c.heroes[1].hp < 50:
			c.drink(1)
		c.step(1.0 / 30.0)
		for ev in c.events:
			if ev[0] == "wave":
				waves_seen += 1
			if ev[0] == "drop":
				drops += 1
			if ev[0] == "hurt":
				var close := false
				for e in c.enemies.values():
					if e.pos.distance_to(c.heroes[ev[1]].pos) < Combat.KINDS[e.kind].reach + Combat.HERO_RADIUS + 0.3:
						close = true
				if not close:
					far_hits += 1
		c.events.clear()
		if c.state != "fight":
			break
	var total := 0
	for w in Combat.WAVES:
		total += w[0] + w[1]
	print("  stage: state=%s waves=%d kills=%d/%d hp=%.0f/%.0f potions=%d contribution=%s" % [
		c.state, waves_seen, c.kills, total, c.heroes[0].hp, c.heroes[1].hp, c.potions, c.contribution])
	for e in c.enemies.values():
		print("  left: ", e.kind, " ", e.pos, " wp=", e.wp, " stun=", e.stun, " anim=", e.anim)
	check(c.state == "clear", "a stage with both heroes fighting back gets cleared")
	check(waves_seen == Combat.WAVES.size() and c.kills == total, "every wave spawns and every enemy can be killed")
	check(drops >= Combat.WAVES.size() and drops <= Combat.WAVES.size() + 1, "about one potion per wave (%d dropped)" % drops)
	check(far_hits == 0, "heroes only take damage from an enemy in reach (%d far hits)" % far_hits)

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
	check(c.potions == 0 and c.heroes[0].hp == 90.0 and c.heroes[1].hp == 90.0, "Ana's potion heals both heroes")

	# 5. weapons belong to their hero, and the colliders push out
	c = fresh()
	c.enemies[99] = {"kind": 0, "pos": c.heroes[1].pos + Vector2(0, -1.5), "hp": 60.0, "cool": 1.0, "rot": 0.0, "anim": 0, "stun": 0.0, "wind": 0.0, "wdir": Vector2.ZERO, "side": 0.0, "side_dir": Vector2.ZERO, "wp": false, "waypoint": Vector2.ZERO}
	c.act(1, "stick", Vector2(0, -1))
	check(c.enemies[99].hp == 60.0, "Ana cannot swing Ash's stick")
	var p := Combat.resolve(Vector2(0.5, 0.2), 0.4, [], [[0, 0, 1.7, 1.1, 0]], 30.0)
	check(absf(p.y) >= 1.5 - 0.001 or absf(p.x) >= 2.1 - 0.001, "the statue pedestal pushes heroes out")
	check(Combat.resolve(Vector2(40, 0), 0.4, [], [], 30.0).x <= 29.6 + 0.001, "the play area keeps heroes in")

	# 6. enemy hits telegraph: standing still gets you hit, stepping out dodges, a stagger cancels
	for case in ["stay", "dodge", "stagger"]:
		c = fresh()
		var hp0: float = c.heroes[0].hp
		c.enemies[50] = {"kind": 0, "pos": c.heroes[0].pos + Vector2(0, -1.2), "hp": 600.0, "cool": 0.0, "rot": 0.0, "anim": 0, "stun": 0.0, "wind": 0.0, "wdir": Vector2.ZERO, "side": 0.0, "side_dir": Vector2.ZERO, "wp": false, "waypoint": Vector2.ZERO}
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
		c.enemies[60 + n] = {"kind": 1, "pos": at + Vector2(n * 0.6 - 0.6, 0), "hp": 35.0, "cool": 9.0, "rot": 0.0, "anim": 0, "stun": 5.0, "wind": 0.0, "wdir": Vector2.ZERO, "side": 0.0, "side_dir": Vector2.ZERO, "wp": false, "waypoint": Vector2.ZERO}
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
