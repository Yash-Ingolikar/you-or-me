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
const ENEMY_PATHS := ["res://assets/characters/zombie_jogger.glb", "res://assets/characters/thief.glb",
	"res://assets/characters/dog.gltf", "res://assets/characters/brute.gltf", "res://assets/characters/zombie_commuter.glb",
	"res://assets/characters/drone.gltf", "res://assets/characters/ninja.glb", "res://assets/characters/riot_brute.glb",
	"res://assets/characters/it_manager.glb"]
## Mumbai's neon lights: position, colour, energy, range
const MUMBAI_LIGHTS := [
	[Vector3(-27.5, 4.0, -15.0), Color(1.0, 0.55, 0.2), 2.2, 13.0],   # chai and market, west
	[Vector3(-28.0, 4.0, 2.0), Color(0.2, 0.9, 1.0), 1.8, 11.0],      # mobile repair
	[Vector3(27.5, 4.0, -14.0), Color(0.35, 1.0, 0.45), 2.0, 13.0],   # vada pav, east
	[Vector3(28.0, 4.0, 4.0), Color(0.65, 0.3, 1.0), 2.0, 11.0],      # cyber cafe
	[Vector3(0.0, 5.0, -29.0), Color(1.0, 0.3, 0.7), 2.4, 15.0],      # station neon
	[Vector3(18.0, 6.0, -48.0), Color(0.5, 0.85, 1.0), 3.0, 16.0],    # IT tower lobby
	[Vector3(0.0, 9.0, -6.0), Color(0.55, 0.6, 1.0), 1.2, 18.0],      # city glow over the forecourt
]
const ARENAS := ["res://assets/places/cubbon.glb", "res://assets/places/mumbai.glb"]
const ENEMY_Y := [0.0, 0.0, 0.0, 0.0, 0.0, 1.1, 0.0, 0.0, 0.0]  # drones hover
## per kind, clips for the anim codes: run, attack wind-up, hit, idle, charge (brute)
const ENEMY_CLIPS := [["Jog_Fwd", "Zombie_Scratch", "Hit_Chest", "Zombie_Idle", "Jog_Fwd"],
	["Sprint", "Punch_Jab", "Hit_Chest", "Idle", "Sprint"],
	["Run", "Attack", "HitReact_Left", "Idle", "Run"],
	["Walk", "Idle_Attack", "HitReact", "Idle", "Run"],
	["Zombie_Walk_Fwd", "Zombie_Scratch", "Hit_Chest", "Zombie_Idle", "Zombie_Walk_Fwd"],
	["Run", "Shoot", "Idle", "Idle", "Run"],
	["Sprint", "Punch_Cross", "Hit_Chest", "Idle", "Sprint"],
	["Zombie_Walk_Fwd", "Zombie_Scratch", "Hit_Chest", "Zombie_Idle", "Zombie_Walk_Fwd"],
	["Walk", "OverhandThrow", "Hit_Chest", "Idle", "Walk"]]
const ENEMY_DEATH := ["Death01", "Death01", "Death", "Death", "Death01", "Dead", "Death01", "Death01", "Death01"]
## per kind: model scale, tint, health bar height (before scale), how many to keep ready
const ENEMY_LOOK := [[1.0, Color(1, 1, 1), 2.1, 12], [1.0, Color(1, 1, 1), 2.1, 10],
	[1.0, Color(0.66, 0.74, 0.58), 1.35, 14], [1.6, Color(0.78, 0.92, 0.66), 2.0, 1],
	[1.0, Color(1, 1, 1), 2.1, 16], [1.0, Color(1, 1, 1), 1.4, 6],
	[1.0, Color(1, 1, 1), 2.1, 8], [1.25, Color(1, 1, 1), 2.2, 4], [1.5, Color(1, 1, 1), 2.1, 1]]
const LOOPED := ["Run", "Walk", "Idle"]
const STICK_CLIPS := ["Sword_Attack", "Punch_Cross", "OverhandThrow"]  # swing, backhand, overhead smash
const ATTACK_CLIPS := ["Sword_Attack", "OverhandThrow", "Spell_Simple_Shoot", "Punch_Cross", "Pistol_Shoot"]
const POWER_CLIPS := {"slam": "Sword_Attack", "volley": "OverhandThrow", "vines": "Spell_Simple_Shoot", "bloom": "Spell_Simple_Shoot"}  # the zombie kit clips come in without looping
const ALL_WEAPONS := [["stick", "stones", "laser"], ["cards", "shock"]]  # Mumbai's tech joins from level 2
const WEAPON_NAMES := {"stick": "Stick", "stones": "Stones", "cards": "Playing cards", "laser": "Laser pistol", "shock": "Shock chain"}
const WEAPON_CLIPS := {"stick": "Sword_Attack", "stones": "OverhandThrow", "cards": "Spell_Simple_Shoot",
	"laser": "Pistol_Shoot", "shock": "Spell_Simple_Shoot"}
const CLIP_SPEED := {"Sword_Attack": 2.2, "OverhandThrow": 2.4, "Spell_Simple_Shoot": 1.6, "Hit_Chest": 1.6,
	"Zombie_Scratch": 1.2, "Punch_Jab": 1.0, "Interact": 1.0, "Attack": 2.2, "Idle_Attack": 1.25, "HitReact": 1.4,
	"HitReact_Left": 1.4, "Death": 0.8}
const HERO_SPEED := 4.5
const LEASH := 15.0
const SIM_DT := 1.0 / 30.0
const CAM_DIST := 14.16        # the shared high camera: 48 degrees down by default
const NAMES := ["Ash", "Ana"]
const CAMP_AT := Vector3(700, 0, 0)            # far from the park: the camera's far plane hides one from the other
const CAMP_SEATS := [Vector3(-0.3, 0, 2.3), Vector3(0.3, 0, 2.3)]
## The Cubbon constellation: a leaf on its stem (9 stars = 9 lanterns), and its lines.
const LEAF := [Vector2(0, 0), Vector2(0, 1.5), Vector2(-1.8, 3.0), Vector2(-2.0, 5.0), Vector2(-1.1, 6.8),
	Vector2(0, 8.0), Vector2(1.1, 6.8), Vector2(2.0, 5.0), Vector2(1.8, 3.0)]
const LEAF_LINES := [0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 1, 1, 5]
## Mumbai's constellation: the Sea Link, a cable-stayed bridge (deck, two pylons and their cables).
const SEA_LINK := [Vector2(-4.5, 0), Vector2(-2.8, 0), Vector2(-1, 0), Vector2(1, 0), Vector2(2.8, 0), Vector2(4.5, 0),
	Vector2(-1, 6), Vector2(1, 6), Vector2(0, 7.4)]
const SEA_LINK_LINES := [0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 2, 6, 3, 7, 6, 8, 8, 7, 6, 0, 6, 1, 7, 4, 7, 5]
const CONSTELLATIONS := [{"name": "THE CUBBON LEAF", "pts": LEAF, "lines": LEAF_LINES},
	{"name": "THE SEA LINK", "pts": SEA_LINK, "lines": SEA_LINK_LINES}]
const CAMP_LOOK := {
	"sun_color": Color("8fa6ff"), "sun": 0.3, "sun_elev": 35.0, "sun_azim": 160.0,
	"sky_top": Color("05071a"), "sky_horizon": Color("1d2244"), "ground": Color("0a0c12"),
	"fog": Color("12172c"), "fog_near": 14.0, "fog_far": 60.0, "fog_amount": 0.8,
	"ambient": 0.35, "exposure": 1.15, "saturation": 0.95, "glow": 0.9, "lamps": 0.0,
}
const COLORS := [Color(0.35, 0.62, 0.95), Color(0.93, 0.36, 0.42)]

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
var pools := [[], [], [], [], [], [], [], [], []]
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
var hold_on := false
var curse := -1.0
var auto_replay_t := 0.0
var quality := "low"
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
	if "--bench" in OS.get_cmdline_user_args() or "--spike" in OS.get_cmdline_user_args():
		get_tree().change_scene_to_file.call_deferred("res://scenes/spike.tscn")
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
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
	for k in ENEMY_PATHS.size():
		for i in ENEMY_LOOK[k][3]:
			_pool_add(k)
	combat.setup(markers.gates, spawns, markers.colliders, markers.play, 7)
	hud = Hud.new()
	add_child(hud)
	hud.setup(NAMES, COLORS, HERO_PATHS)
	net = Net.new()
	net.name = "Net"
	add_child(net)
	hud.host_pressed.connect(func(): net.host())
	hud.join_pressed.connect(func(c): net.join(c))
	hud.dev_pressed.connect(func(c): _send_act("dev_" + c))
	net.status_changed.connect(func(t): hud.lobby_status.text = t; _auto_code())
	_update_slots()
	net.partner_connected.connect(_on_partner)
	music = Music.new()
	music.name = "Music"
	add_child(music)
	saved = Save.read()
	music.set_muted(saved.mute)
	title_on = OS.get_cmdline_user_args().is_empty() or "--title" in OS.get_cmdline_user_args()
	if title_on:
		hud.build_title(saved.furthest, Combat.LEVELS.map(func(lv): return lv.name))
		hud.start_pressed.connect(_start_from_title)
	net.partner_left.connect(func(): _say("Your partner left", 3.0))
	set_quality("low")
	for arg in OS.get_cmdline_user_args():
		if arg == "--auto-host":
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
		elif arg == "--camp":  # test hook: go straight to the campfire
			combat.start_campfire.call_deferred()
		elif arg.begins_with("--speed="):  # test hook: run the game faster
			Engine.time_scale = float(arg.trim_prefix("--speed="))
		elif arg.begins_with("--shot="):
			_shoot(arg.trim_prefix("--shot="))
	if not title_on:
		_say("Stage 1: %s" % combat.stages[0].name, 3.0)


## Play solo from the title screen, at the level picked there.
func _start_from_title(l: int) -> void:
	if is_client():
		return
	_leave_title()
	if l != arena_level:
		_go_level(l)
	combat.reset()
	_say("%s  ·  Stage 1: %s" % [Combat.LEVELS[l].name, _stages()[0].name], 3.0)


func _leave_title() -> void:
	if not title_on:
		return
	title_on = false
	hud.hide_title()
	cam_yaw = 0.0


# ---------------------------------------------------------------- who is who

func is_client() -> bool:
	return net != null and net.rtc != null and not net.is_host


func me() -> int:
	if view_as >= 0:  # test pictures only
		return view_as
	return Combat.ANA if is_client() else Combat.ASH


func other() -> int:
	return 1 - me()


func _on_partner() -> void:
	var pick: int = hud.title_pick
	var from_title := title_on
	_leave_title()
	if not is_client():
		if from_title and pick != arena_level:  # the host's title pick decides where you start together
			_go_level(pick)
		combat.reset()  # start the stage together
		if "--camp" in OS.get_cmdline_user_args():  # test hook: meet at the campfire
			combat.start_campfire()
		for arg in OS.get_cmdline_user_args():  # test hook: meet at stage N
			if arg.begins_with("--stage="):
				combat.dev("stage" + arg.trim_prefix("--stage="))
	_say("Connected! You are %s" % NAMES[me()], 3.0)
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
	_apply_act(Combat.ANA, kind, Vector2(dx, dz))


@rpc("authority", "unreliable_ordered")
func _snap(data: Array) -> void:
	snap = data
	stats.snaps += 1


@rpc("authority", "reliable")
func _events(evs: Array) -> void:
	stats.events += evs.size()
	for ev in evs:
		_fx(ev)


## Host: switch level. Load its arena, then the rules start its stage 1; the revive carries over (one per game).
func _go_level(l: int) -> void:
	var keep: int = combat.revives_left
	combat.start_level(l)
	var mk := _load_arena(l)
	combat.setup(mk.gates, spawns, mk.colliders, mk.play, 7 + l)
	combat.revives_left = keep
	curse = -1.0


## Client: make sure the arena matches the host's level.
func _ensure_arena(l: int) -> void:
	if l != arena_level:
		_load_arena(l)
		curse = -1.0


func _apply_act(i: int, kind: String, dir: Vector2) -> void:
	if kind == "dev_mumbai" or kind == "dev_cubbon":
		_go_level(1 if kind == "dev_mumbai" else 0)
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
	elif not camp_on:
		_local_hero(delta)
		_partner_hero(delta)
	if not is_client():
		if not title_on:
			sim_acc += delta
		while sim_acc >= SIM_DT:
			sim_acc -= SIM_DT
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
		snap_timer += delta
		if net.online:
			if not evs.is_empty():
				_events.rpc(evs)
			if snap_timer >= 1.0 / 15.0:
				snap_timer = 0.0
				_snap.rpc(snap)
	_draw_stage(delta)
	_draw_aim()
	_draw_fx(delta)
	_send_state(delta)
	if not camp_on and snap.size() > 28 and snap[0] == "campfire":
		_enter_camp()  # joined during the campfire
	if is_client() and snap.size() > 31 and int(snap[31]) != arena_level:
		_ensure_arena(int(snap[31]))
	if camp_on:
		_camp_frame(delta)
	else:
		_camera(delta)
	hud.update(snap, me(), Combat.HERO_HP, delta, quality)
	music.play(_music_scene())
	hud.set_ability(heal_on or guard_on)
	if snap.size() > 7 and _down(Combat.ASH) and float(snap[7]) > 0.0:
		hud.say("Reviving Ash... %d%%" % int(float(snap[7]) * 100.0), 0.2)
	if auto_quit > 0.0:
		auto_quit -= delta
		if auto_quit <= 0.0:
			print("g2 result: role=%s online=%s state=%s lanterns=%s wave=%s kills=%s hp=%s/%s potions=%s snaps=%d states=%d events=%d enemies_drawn=%d" % [
				NAMES[me()], net.online, snap[0] if snap.size() else "-", snap[28] if snap.size() > 28 else "-", snap[1] if snap.size() else "-",
				snap[10] if snap.size() else "-", snap[3] if snap.size() else "-", snap[4] if snap.size() else "-",
				snap[2] if snap.size() else "-", stats.snaps, stats.states, stats.events, enemy_views.size()])
			get_tree().quit()


func _stages() -> Array:
	return Combat.LEVELS[arena_level].stages


## Which playlist fits right now (see Music.SCENES and assets/music/README.md).
const MUSIC_BY_STAGE := [["cubbon", "cubbon", "cubbon_boss"], ["mumbai", "mumbai_chaos", "mumbai_chaos"]]

func _music_scene() -> String:
	if title_on:
		return "menu"
	if snap.size() < 15:
		return music.scene
	var st := String(snap[0])
	if st == "gameover":
		return "gameover"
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
	var typing := hud != null and hud.code_edit.has_focus()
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
		dir = Vector3.ZERO
		fire = false
	if i == Combat.ANA and snap.size() > 22 and bool(snap[22]):
		dir = Vector3.ZERO  # inside the diamond shell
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
	elif moving:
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
	if ai.power >= 0 and combat.heroes[i].meter >= Combat.POWERS[Combat.HERO_POWERS[i][ai.power]].cost:
		anims[i].act(POWER_CLIPS[Combat.HERO_POWERS[i][ai.power]])
		face_t[i] = 0.45
		combat.power(i, ai.power, ai.aim)
	var w: String = _weapons(i)[-1] if i == Combat.ANA else _weapons(i)[0 if ai.close else _weapons(i).size() - 1]
	if ai.fire and ai.aim.length() > 0.1 and heroes[i].get_meta("cool", 0.0) <= 0.0:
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
		"heal": false, "guard": false, "revive": false, "drink": false, "power": -1}
	var want_w := (0 if best < 2.3 else _weapons(i).size() - 1) if i == Combat.ASH else _weapons(i).size() - 1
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
	var key: String = Combat.HERO_POWERS[i][slot]
	if power_cd > 0.0 or _down(i) or _meter(i) < Combat.POWERS[key].cost or heal_on or guard_on:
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
	if arena_level == 1:
		# Mumbai: hazy evening into dusk across its first stage; the neon night waits for its later stages
		target_curse = clampf(done / 3.0, 0.0, 1.0) if snap[0] != "clear" else 0.4
	if absf(target_curse - curse) > 0.002 and not camp_on:
		curse = target_curse if curse < 0.0 else move_toward(curse, target_curse, delta * 0.05)
		Look.apply(Look.at(Look.PLACES[arena_level], curse), env, sun, lamp_mats)
	# the stick is only in Ash's hand while it is the chosen weapon (or the partner is Ash)
	stick.visible = me() != Combat.ASH or _weapons(0)[weapon_i] == "stick"


func _fx(ev: Array) -> void:
	if ev[0] in ["wave", "clear", "failed", "reset", "down", "revived", "stage_clear", "boss", "gameover", "campfire", "constellation"]:
		print("event %s: %s" % [NAMES[me()], ev])
	match ev[0]:
		"shot":
			var m := MeshInstance3D.new()
			var laser: bool = ev[2] == "laser"
			if laser:  # a red-hot bolt, long and thin along its flight
				var cap := CapsuleMesh.new()
				cap.radius = 0.07
				cap.height = 1.1
				m.mesh = cap
				m.material_override = laser_mat
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			else:
				m.mesh = meshes.card
			add_child(m)
			m.position = Vector3(ev[3], 1.2, ev[4])
			if laser:
				m.basis = Basis.looking_at(Vector3(ev[5], 0, ev[6]), Vector3.UP) * Basis(Vector3.RIGHT, PI / 2.0)
			var w: Dictionary = Combat.WEAPONS[ev[2]]
			shot_views[ev[1]] = {"node": m, "lob": false, "dir": Vector3(ev[5], 0, ev[6]), "left": float(w.range), "speed": float(w.speed),
				"spin": not laser}
		"lob":
			var m := MeshInstance3D.new()
			m.mesh = meshes.stone
			add_child(m)
			var from := Vector3(ev[2], 0, ev[3])
			m.position = _arc_point(from, Vector3(ev[4], 0, ev[5]), 0.0)
			shot_views[ev[1]] = {"node": m, "lob": true, "from": from, "to": Vector3(ev[4], 0, ev[5]), "t": 0.0, "dur": float(ev[6])}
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
			if str(ev[2]) == "The IT manager":
				_say("The IT manager! Step out of the red circles where his laptops land", 3.5)
			else:
				_say("The gardener brute! Watch for his slam and his charge", 3.5)
		"laptop":  # a laptop flies from his hand to a red circle on the ground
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
			var lap := _laptop()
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
		"line":  # the IT manager talks
			bubble.text = str(ev[2])
			bubble_t = 2.8
			bubble_id = ev[1]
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
			if sv.is_empty() or sv.kind == Combat.BRUTE:
				_say("The gardener whistles... his dogs come running!", 2.0)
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
		"strike", "cancel":
			var v: Dictionary = enemy_views.get(ev[1], {})
			if not v.is_empty():
				v.wind_t = 0.0
				v.marker.visible = false
		"die":
			# turned humans bleed; the thieves and the dogs go up in curse dust
			var big: bool = Combat.KINDS[ev[2]].get("boss", false) or ev[2] == Combat.RIOT
			var c := Color(0.45, 0.05, 0.05) if ev[2] in [Combat.JOGGER, Combat.BRUTE, Combat.COMMUTER, Combat.RIOT, Combat.MANAGER] \
				else Color(0.55, 0.3, 0.85)
			_puff(Vector3(ev[3], 0.9, ev[4]), c, 60 if big else 28, 0.9 if big else 0.7)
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
			if ev[1] == Combat.ASH and snap.size() > 27 and int(snap[27]) > 0:
				_say("Ash is down!  Ana: hold E beside him (the one revive of this game)", 3.5)
			elif ev[1] == Combat.ANA:
				_say("Ana is down!", 3.0)
		"revived":
			_say("Ash is back on his feet.  No revive left: don't fall again!", 3.0)
		"gameover":
			shake = 0.35
			_say("GAME OVER  ·  Ash fell with no revive left.  Back to the start of Cubbon Park", 6.0)
		"campfire":
			_enter_camp()
			saved = Save.reach(arena_level + 1)  # this level is cleared: the next one opens on the title screen
			_say("Campfire.  You are both healed", 3.0)
		"dev":
			_say("DEV: " + String(ev[1]), 2.0)
		"level":
			_exit_camp()
			_ensure_arena(int(ev[1]))
			_say("Level %d: %s" % [int(ev[1]) + 1, ev[2]], 3.5)
		"bolt":
			if enemy_views.has(ev[1]):
				_puff(enemy_views[ev[1]].node.position + Vector3(0, 1.5, 0), Color(0.4, 1.6, 2.0), 6, 0.25)
		"constellation":
			_say("A new constellation:  %s" % camp_shape.name, 5.0)
		"pickup":
			_say("+1 potion", 1.0)
		"drink":
			for h in heroes:
				_puff(h.position + Vector3(0, 1.0, 0), Color(1, 0.4, 0.6), 14, 0.5)
				_number(h.position + Vector3(0, 2.1, 0), int(Combat.POTION_HEAL), Color(0.45, 1.0, 0.55))
		"wave":
			_say("Wave %d of %d" % [ev[1], ev[2]], 2.0)
		"stage_clear":
			advancing = true
			_say("Stage clear!  Next: %s" % ev[2], 4.5)
		"clear":
			_say("%s is safe... for now" % Combat.LEVELS[arena_level].name, 4.0)
		"failed":
			_say("Ana fell. Restarting the stage...", 3.5)
		"reset":
			_exit_camp()
			bond_hint = false
			if not advancing:  # a new level or a failed stage starts at the gate; the next stage goes on from here
				var i := me()
				heroes[i].position = Vector3(spawns[i].x, 0, spawns[i].y)
				if not net.online and not is_client():
					heroes[other()].position = Vector3(spawns[other()].x, 0, spawns[other()].y)
				anims[i].set_base("Idle")
			advancing = false
			_say("Stage %d of %d: %s" % [int(ev[1]) + 1, _stages().size(), ev[2]], 3.0)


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
	aim.ring = _marker(Color(1, 1, 1, 0.85), -1.0, 0.14)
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
	for k in ["cone", "ring", "heal", "revive", "line", "pull", "shock"]:
		add_child(aim[k])
		aim[k].visible = false
	for k in 4:
		var t := _marker(Color(1, 1, 1, 0.9), -1.0, 0.2)
		add_child(t)
		t.visible = false
		aim_targets.append(t)
	laser_mat = _glow_mat(Color(2.6, 0.35, 0.3), false)


func _draw_aim() -> void:
	if camp_on:
		for k in aim:
			aim[k].visible = false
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
	aim.line.visible = alive and w != "stick"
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
		_ribbon(im, pts, dir, 0.05, 0.85)
	elif w == "cards" and alive:
		var pts := PackedVector3Array()
		for k in 2:
			var d: float = lerpf(0.6, Combat.WEAPONS.cards.range, k)
			pts.append(Vector3(hp.x + dir.x * d, 0.07, hp.y + dir.y * d))
		_ribbon(im, pts, dir, 0.06, 0.7)
	for t in aim_targets:
		t.visible = false
	aim.shock.visible = false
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


## Healing (link, rising + signs, numbers) and the power zones on the ground.
func _draw_fx(delta: float) -> void:
	_draw_bolts()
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
	if bubble_t > 0.0:
		bubble_t -= delta
		var bv: Dictionary = enemy_views.get(bubble_id, {})
		bubble.visible = bubble_t > 0.0 and not bv.is_empty()
		if bubble.visible:
			bubble.global_position = bv.node.position + Vector3(0, 3.0, 0)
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
	var a: Vector3 = heroes[0].position
	var b: Vector3 = heroes[1].position
	var target := (a + b) * 0.5
	var zoom := clampf(1.0 + (a.distance_to(b) - 6.0) / 20.0, 1.0, 1.45) * (1.0 - 0.14 * ease(punch, 0.6))
	var off := Vector3(sin(cam_yaw) * cos(cam_pitch), sin(cam_pitch), cos(cam_yaw) * cos(cam_pitch)) * CAM_DIST * zoom
	var want := target + off
	cam.position = cam.position.lerp(want, minf(1.0, 6.0 * delta)) if cam.position != Vector3.ZERO else want
	shake = maxf(0.0, shake - delta)
	var jitter := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * shake * 0.6
	cam.look_at(cam.position - off + Vector3(0, 1.0, 0) + jitter, Vector3.UP)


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
	if event is InputEventMouseButton and event.pressed:
		var n: int = _weapons(me()).size()
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			weapon_i = (weapon_i + 1) % n
			_update_slots()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			weapon_i = (weapon_i + n - 1) % n
			_update_slots()
	if not (event is InputEventKey and event.pressed and not event.echo):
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
		KEY_H: hud.toggle_tips()
		KEY_M:
			music.set_muted(not music.muted)
			Save.set_mute(music.muted)
			_say("Music off" if music.muted else "Music on", 1.5)
		KEY_B:
			if _bond_ready(me()):
				_send_act("bond")
			else:
				_say("Bond power: when %s is under 20%% health, once per level" % NAMES[other()], 2.0)
		KEY_R: _use_power(0, aim_vec)
		KEY_F: _use_power(1, aim_vec)
		KEY_F1: set_quality("high" if quality == "low" else "low")
		KEY_F3: hud.toggle_dev()
		KEY_V:
			cam_yaw = 0.0
			cam_pitch = deg_to_rad(48.0)
		KEY_F2:
			curse = fmod(curse + 0.5, 1.5)
			Look.apply(Look.at(Look.CUBBON, curse), env, sun, lamp_mats)
		KEY_ESCAPE: get_tree().quit()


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
	camp_t = 0.0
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
	partner_target = {}


func _exit_camp() -> void:
	if not camp_on:
		return
	camp_on = false
	camp.visible = false
	hold_on = false
	cam.fov = 50.0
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
	var typing := hud.code_edit.has_focus()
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
	if lit >= Combat.LANTERNS:
		hud.set_camp(true, "Enter: on to Mumbai" if arena_level == 0 else "Enter: play Mumbai again   ·   Manali comes next")
	else:
		hud.set_camp(true, "Hold SPACE together to hold hands        %s %s     %s %s        Lanterns  %d / %d" % [
			NAMES[0], "holding" if holding[0] else "...", NAMES[1], "holding" if holding[1] else "...", lit, Combat.LANTERNS])
	_camp_camera(delta)


func _camp_camera(_delta: float) -> void:
	var sway := sin(camp_t * 0.12) * 0.6
	cam.position = CAMP_AT + Vector3(1.4 + sway, 1.3, 5.9).rotated(Vector3.UP, cam_yaw)
	cam.look_at(CAMP_AT + Vector3(-0.3 + sway * 0.3, 3.9, -30.0).rotated(Vector3.UP, cam_yaw), Vector3.UP)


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
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 55.0
	add_child(sun)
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
	arena = load(ARENAS[l]).instantiate()
	Instancing.merge(arena)
	add_child(arena)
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
	if l == 1:  # Mumbai's neon spills onto the ground: a few coloured lights, no shadows (cheap on laptops)
		for li in MUMBAI_LIGHTS:
			var o := OmniLight3D.new()
			o.position = li[0]
			o.light_color = li[1]
			o.light_energy = li[2]
			o.omni_range = li[3]
			o.shadow_enabled = false
			arena.add_child(o)
	_update_slots()
	print("arena: %d gates, %d circle + %d box colliders, play %.0f" % [out.gates.size(),
		out.colliders.get("circles", []).size(), out.colliders.get("boxes", []).size(), out.play])
	return out


func _spawn_heroes() -> void:
	for i in 2:
		var h: Node3D = load(HERO_PATHS[i]).instantiate()
		add_child(h)
		h.position = Vector3(spawns[i].x, 0, spawns[i].y)
		h.rotation.y = PI
		heroes.append(h)
		var ap: AnimationPlayer = h.find_child("AnimationPlayer", true, false)
		hero_aps.append(ap)
		anims.append(HeroAnim.make(h))
		flash_mats.append(_flash_target(h))
	# Ash's stick, held in his right hand
	var sk: Skeleton3D = heroes[0].find_child("Skeleton3D", true, false)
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
	if look[1] != Color(1, 1, 1):
		_tint(n, look[1])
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
var tints := {}
func _tint(n: Node3D, c: Color) -> void:
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		for k in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(k)
			if not (src is BaseMaterial3D):
				continue
			var key := "%s/%s" % [src.get_instance_id(), c]
			if not tints.has(key):
				var t: BaseMaterial3D = src.duplicate()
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
func _weapons(i: int) -> Array:
	return ALL_WEAPONS[i].filter(func(w): return Combat.WEAPONS[w].get("level", 0) <= arena_level)


func _update_slots() -> void:
	if hud == null:
		return
	weapon_i = mini(weapon_i, _weapons(me()).size() - 1)
	hud.set_slots(_weapons(me()), weapon_i, WEAPON_NAMES, me())


func _say(text: String, t: float) -> void:
	hud.say(text, t)


# ---------------------------------------------------------------- test helpers

func _auto_code() -> void:
	for arg in OS.get_cmdline_user_args():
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
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot-after="):
			wait = float(arg.trim_prefix("--shot-after="))
	var args := OS.get_cmdline_user_args()
	if "--shot-boss" in args:  # wait for the brute first, then the usual wait
		while not enemy_views.values().any(func(v): return Combat.KINDS[v.kind].get("boss", false)):
			await get_tree().process_frame
	await get_tree().create_timer(wait).timeout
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
			var nid := combat.spawn(Combat.COMMUTER, hp + Vector2(0.4 * k + (1.2 if k == 2 else 0.0), -3.6 - 2.7 * k))
			combat.enemies[nid].wp = false
			combat.enemies[nid].stun = 99.0
		shot_aim = Vector2(0.12, -1.0)
		weapon_i = _weapons(me()).size() - 1
		_update_slots()
		await get_tree().create_timer(0.8).timeout
		combat.heroes[me()].cool = 0.0
		combat.act(me(), _weapons(me()).back(), shot_aim)
		await get_tree().create_timer(0.09).timeout
	if "--shot-windup" in OS.get_cmdline_user_args():  # show a long wind-up marker on the first enemy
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
