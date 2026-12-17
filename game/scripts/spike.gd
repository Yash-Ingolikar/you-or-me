extends Node3D
## Gate G1 spike: Cubbon Park with Ash, Ana and up to 32 enemies, the three looks, two quality
## presets and a built-in fps benchmark that writes bench_<gpu name>.txt next to the game.
## Keys: WASD move your hero, 1/2/3 look, E enemies 0/16/32, Q quality, B benchmark, Esc quit.
## Online: Host gives a room code; the partner types it and presses Join (host plays Ash, partner Ana).

const ASH := "res://assets/characters/ash.glb"
const ANA := "res://assets/characters/ana.glb"
const ENEMIES := [["res://assets/characters/zombie_jogger.glb", "Jog_Fwd"], ["res://assets/characters/thief.glb", "Sprint"]]
const LOOK_NAMES := {0.0: "morning", 0.5: "dusk", 1.0: "cursed"}
const CAM_OFFSET := Vector3(0, 10.5, 9.5)
const BENCH_WARMUP := 1.0
const BENCH_SECONDS := 4.0

var env: Environment
var sun: DirectionalLight3D
var cam: Camera3D
var hud: Label
var lamp_mats: Array = []
var ash: Node3D
var ana: Node3D
var ash_anim: AnimationPlayer
var ana_anim: AnimationPlayer
var enemies: Array = []
var curse := 0.0
var quality := "low"
var spawn := Vector3(0, 0, 24)
var fps_window := PackedFloat32Array()
var last_usec := 0
var bench_queue: Array = []
var bench_run := {}
var bench_frames := PackedFloat32Array()
var bench_lines: PackedStringArray = []
var bench_done_text := ""
var rng := RandomNumberGenerator.new()
var net: Net
var lobby_status: Label
var code_edit: LineEdit
var partner_target := {}   # latest network state of the other hero: pos, rot, anim
var send_timer := 0.0
var states_received := 0
var auto_quit := -1.0


func _ready() -> void:
	rng.seed = 7
	_build_world()
	_load_arena()
	_spawn_heroes()
	_build_hud()
	net = Net.new()
	net.name = "Net"
	add_child(net)
	net.status_changed.connect(func(t): lobby_status.text = t; _auto_code(t))
	_build_lobby()
	set_quality("low")
	set_curse(0.0)
	set_enemy_count(16)
	if "--bench" in OS.get_cmdline_user_args():
		get_window().mode = Window.MODE_MAXIMIZED
		start_bench()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			_shoot(arg.trim_prefix("--shot="))
		if arg == "--auto-host":
			net.host()
		if arg.begins_with("--auto-join-file="):
			_auto_join(arg.trim_prefix("--auto-join-file="))
		if arg.begins_with("--quit-after="):
			auto_quit = float(arg.trim_prefix("--quit-after="))


# ---------------------------------------------------------------- online (spike)

func me() -> Node3D:
	return ana if (net.online or net.code != "") and not net.is_host and net.rtc != null else ash


func partner() -> Node3D:
	return ash if me() == ana else ana


@rpc("any_peer", "unreliable_ordered")
func _hero_state(pos: Vector3, rot: float, anim: String) -> void:
	partner_target = {"pos": pos, "rot": rot, "anim": anim}
	states_received += 1


func _send_state(delta: float) -> void:
	send_timer += delta
	if not net.online or send_timer < 0.05:
		return
	send_timer = 0.0
	var h := me()
	var ap: AnimationPlayer = ash_anim if h == ash else ana_anim
	_hero_state.rpc(h.position, h.rotation.y, ap.current_animation)


func _build_lobby() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var box := HBoxContainer.new()
	box.position = Vector2(16, 120)
	layer.add_child(box)
	var host_btn := Button.new()
	host_btn.text = "Host"
	host_btn.pressed.connect(func(): net.host(); host_btn.release_focus())
	box.add_child(host_btn)
	code_edit = LineEdit.new()
	code_edit.placeholder_text = "room code"
	code_edit.custom_minimum_size = Vector2(130, 0)
	box.add_child(code_edit)
	var join_btn := Button.new()
	join_btn.text = "Join"
	join_btn.pressed.connect(func(): net.join(code_edit.text); join_btn.release_focus(); code_edit.release_focus())
	box.add_child(join_btn)
	lobby_status = Label.new()
	lobby_status.text = "Play solo, or Host / Join to test online"
	lobby_status.add_theme_color_override("font_outline_color", Color.BLACK)
	lobby_status.add_theme_constant_override("outline_size", 6)
	box.add_child(lobby_status)


func _auto_code(text: String) -> void:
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


## --shot=out.png [--curse=0.5] [--enemies=32]: save one frame and quit (for checking looks)
func _shoot(path: String) -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--curse="):
			set_curse(float(arg.trim_prefix("--curse=")))
		if arg.begins_with("--enemies="):
			set_enemy_count(int(arg.trim_prefix("--enemies=")))
		if arg == "--high":
			set_quality("high")
	hud.visible = false
	for i in 30:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit()


# ---------------------------------------------------------------- world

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


func _load_arena() -> void:
	var arena: Node3D = load("res://assets/places/cubbon.glb").instantiate()
	Instancing.merge(arena)
	add_child(arena)
	var m := arena.find_child("SPAWN_Ash", true, false)
	if m is Node3D:
		spawn = (m as Node3D).global_position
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


func _character(path: String) -> Node3D:
	var c: Node3D = load(path).instantiate()
	add_child(c)
	return c


func _spawn_heroes() -> void:
	ash = _character(ASH)
	ana = _character(ANA)
	ash.position = spawn + Vector3(-0.7, 0, 0)
	ana.position = spawn + Vector3(0.7, 0, 0)
	ash.rotation.y = PI
	ana.rotation.y = PI
	ash_anim = ash.find_child("AnimationPlayer", true, false)
	ana_anim = ana.find_child("AnimationPlayer", true, false)
	ash_anim.play("Idle")
	ana_anim.play("Idle")


func set_enemy_count(n: int) -> void:
	while enemies.size() > n:
		var e: Dictionary = enemies.pop_back()
		(e.node as Node).queue_free()
	while enemies.size() < n:
		var kind: Array = ENEMIES[enemies.size() % ENEMIES.size()]
		var node := _character(kind[0])
		var anim: AnimationPlayer = node.find_child("AnimationPlayer", true, false)
		anim.play(kind[1])
		anim.seek(rng.randf() * anim.current_animation_length, true)
		enemies.append({"node": node, "r": rng.randf_range(5.0, 13.0), "a": rng.randf() * TAU,
			"speed": rng.randf_range(2.5, 4.0), "dir": 1.0 if rng.randf() < 0.5 else -1.0})


func set_curse(c: float) -> void:
	curse = c
	Look.apply(Look.at(Look.CUBBON, c), env, sun, lamp_mats)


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


# ---------------------------------------------------------------- per frame

func _process(delta: float) -> void:
	var now := Time.get_ticks_usec()
	var frame := (now - last_usec) / 1000000.0 if last_usec > 0 else delta
	last_usec = now
	fps_window.append(frame)
	if fps_window.size() > 120:
		fps_window.remove_at(0)
	_move_heroes(delta)
	_move_enemies(delta)
	var target := (ash.position + ana.position) * 0.5
	cam.position = target + CAM_OFFSET
	cam.look_at(target + Vector3(0, 1.0, 0), Vector3.UP)
	_bench_step(frame)
	_send_state(delta)
	_update_hud()
	if auto_quit > 0.0:
		auto_quit -= delta
		if auto_quit <= 0.0:
			print("net result: online=%s host=%s code=%s states_received=%d partner_pos=%s" % [
				net.online, net.is_host, net.code, states_received, partner().position])
			get_tree().quit()


func _move_heroes(delta: float) -> void:
	var h := me()
	var h_anim: AnimationPlayer = ash_anim if h == ash else ana_anim
	var p := partner()
	var p_anim: AnimationPlayer = ana_anim if h == ash else ash_anim
	var dir := Vector3.ZERO
	if bench_run.is_empty() and not (code_edit and code_edit.has_focus()):
		if Input.is_key_pressed(KEY_W): dir.z -= 1
		if Input.is_key_pressed(KEY_S): dir.z += 1
		if Input.is_key_pressed(KEY_A): dir.x -= 1
		if Input.is_key_pressed(KEY_D): dir.x += 1
	if auto_quit > 0.0 and dir == Vector3.ZERO:
		dir = Vector3(sin(Time.get_ticks_msec() / 900.0), 0, cos(Time.get_ticks_msec() / 900.0))  # test runs walk in circles
	if dir != Vector3.ZERO:
		dir = dir.normalized()
		h.position += dir * 4.5 * delta
		h.rotation.y = atan2(dir.x, dir.z)
		_play(h_anim, "Jog_Fwd")
	else:
		_play(h_anim, "Idle")
	if net.online and not partner_target.is_empty():
		# the partner's hero follows what their PC sends, smoothed
		p.position = p.position.lerp(partner_target.pos, minf(1.0, 12.0 * delta))
		p.rotation.y = lerp_angle(p.rotation.y, partner_target.rot, minf(1.0, 12.0 * delta))
		if partner_target.anim != "":
			_play(p_anim, partner_target.anim)
		return
	# solo: the other hero follows a step to the side
	var goal := h.position + h.basis.x * (-1.2 if h == ash else 1.2)
	var to_goal := goal - p.position
	to_goal.y = 0
	if to_goal.length() > 0.3:
		var step := to_goal.normalized() * minf(4.5 * delta, to_goal.length())
		p.position += step
		p.rotation.y = atan2(step.x, step.z)
		_play(p_anim, "Jog_Fwd" if to_goal.length() > 1.5 else "Walk")
	else:
		_play(p_anim, "Idle")


func _play(ap: AnimationPlayer, clip: String) -> void:
	if ap.current_animation != clip:
		ap.play(clip, 0.2)


func _move_enemies(delta: float) -> void:
	for e in enemies:
		e.a += e.dir * e.speed / e.r * delta
		var n: Node3D = e.node
		n.position = Vector3(cos(e.a) * e.r, 0, sin(e.a) * e.r)
		var t: Vector3 = Vector3(-sin(e.a), 0, cos(e.a)) * e.dir
		n.rotation.y = atan2(t.x, t.z)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.keycode:
		KEY_1: set_curse(0.0)
		KEY_2: set_curse(0.5)
		KEY_3: set_curse(1.0)
		KEY_E: set_enemy_count({0: 16, 16: 32}.get(enemies.size(), 0))
		KEY_Q: set_quality("high" if quality == "low" else "low")
		KEY_B: start_bench()
		KEY_ESCAPE: get_tree().quit()


# ---------------------------------------------------------------- benchmark

func start_bench() -> void:
	bench_queue.clear()
	bench_lines = PackedStringArray()
	bench_done_text = ""
	# Warm-up pass (not measured): the first frames of each look and quality compile
	# shaders, which made the first measured run look slow on both GPUs.
	for q in ["low", "high"]:
		for c in [0.0, 0.5, 1.0]:
			bench_queue.append({"q": q, "n": 32, "c": c, "warm": true})
	for q in ["low", "high"]:
		for n in [16, 32]:
			for c in [0.0, 0.5, 1.0]:
				bench_queue.append({"q": q, "n": n, "c": c})
	_next_bench()


func _next_bench() -> void:
	if bench_queue.is_empty():
		bench_run = {}
		_finish_bench()
		return
	bench_run = bench_queue.pop_front()
	set_quality(bench_run.q)
	set_enemy_count(bench_run.n)
	set_curse(bench_run.c)
	ash.position = spawn + Vector3(-0.7, 0, 0)
	bench_run["t"] = 0.0
	bench_frames = PackedFloat32Array()


func _bench_step(frame: float) -> void:
	if bench_run.is_empty():
		return
	bench_run.t += frame
	if bench_run.get("warm", false):
		if bench_run.t >= BENCH_WARMUP:
			_next_bench()
		return
	if bench_run.t > BENCH_WARMUP:
		bench_frames.append(frame)
	if bench_run.t >= BENCH_WARMUP + BENCH_SECONDS:
		var f := bench_frames
		var total := 0.0
		for x in f:
			total += x
		var sorted := f.duplicate()
		sorted.sort()
		var p95: float = sorted[int(sorted.size() * 0.95)] if sorted.size() > 0 else 1.0
		bench_lines.append("%-5s %2d enemies  %-8s  avg %5.1f fps   slowest 5%% %5.1f fps" % [
			bench_run.q, bench_run.n, LOOK_NAMES.get(bench_run.c, str(bench_run.c)),
			f.size() / maxf(total, 0.001), 1.0 / maxf(p95, 0.0001)])
		_next_bench()


func _finish_bench() -> void:
	var vp_size := get_viewport().get_visible_rect().size
	var head := PackedStringArray([
		"You or Me? Godot spike benchmark  %s" % Time.get_datetime_string_from_system(),
		"GPU: %s (%s)  driver: %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_vendor(),
			RenderingServer.get_current_rendering_driver_name()],
		"Window: %dx%d  Godot %s" % [vp_size.x, vp_size.y, Engine.get_version_info().string],
		"low = FSR at 75% resolution, no SSAO, 2k shadows; high = full resolution, SSAO, 4k shadows", ""])
	bench_done_text = "\n".join(head + bench_lines)
	print(bench_done_text)
	var dir := OS.get_executable_path().get_base_dir() if OS.has_feature("template") else ProjectSettings.globalize_path("user://")
	var fname := "bench_%s.txt" % RenderingServer.get_video_adapter_name().validate_filename().replace(" ", "_")
	var file := FileAccess.open(dir.path_join(fname), FileAccess.WRITE)
	if file:
		file.store_string(bench_done_text + "\n")
		file.close()
	set_quality("low")
	set_enemy_count(16)
	set_curse(0.0)
	if "--quit-after-bench" in OS.get_cmdline_user_args():
		get_tree().quit()


# ---------------------------------------------------------------- HUD

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Label.new()
	hud.position = Vector2(16, 12)
	hud.add_theme_font_size_override("font_size", 18)
	hud.add_theme_color_override("font_outline_color", Color.BLACK)
	hud.add_theme_constant_override("outline_size", 6)
	layer.add_child(hud)


func _update_hud() -> void:
	var total := 0.0
	for x in fps_window:
		total += x
	var fps := fps_window.size() / maxf(total, 0.0001)
	var lines := PackedStringArray([
		"%d fps   %s   enemies %d   quality %s   look %s" % [round(fps), RenderingServer.get_video_adapter_name(),
			enemies.size(), quality, LOOK_NAMES.get(curse, "")],
		"WASD move   1/2/3 look   E enemies   Q quality   B benchmark   Esc quit"])
	if not bench_run.is_empty():
		lines.append("Benchmark running: %d runs left" % (bench_queue.size() + 1))
	elif bench_done_text != "":
		lines.append("")
		lines.append(bench_done_text)
		lines.append("Saved as a bench_*.txt file next to the game")
	hud.text = "\n".join(lines)
