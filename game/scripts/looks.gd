class_name Looks
extends Node3D
## Build 21: Yash's graphics list, on top of the four existing maps (nothing in the play area moves or blocks).
## Made again for each map and each quality (F1). "high" is the default on a graphics card, "low" on built-in
## graphics (the partner's laptop), so the costly parts (volumetric light, the ice mirror, parallax, flowing drifts,
## soft sun shadows) are high only; the cheap ones (fractal trees, alpha-masked leaves and grass, noise detail on the
## ground, particles, stronger glow) are on both, with fewer trees and particles on low.
##
##   displacement mapping  parallax depth on the ground materials (pavers, asphalt, granite, snow, lawns)
##   fractal trees         recursive branching trees and pines round the edge of each map (one MultiMesh per kind)
##   alpha masking         their leaves, needles and the grass under them are cut-out cards (alpha scissor)
##   procedural textures   leaf, needle, blade and flow textures drawn in code; noise detail on the ground
##   soft shadows          the sun's shadow softens with distance (PCSS: light angular size + soft filter)
##   ambient occlusion     SSAO, tuned per map
##   planar reflections    Manali's frozen puddles mirror the world (a second camera under the ice)
##   flow map              snow (Manali) and sand (Hampi) drifting across the ground along a flow field
##   particle system       pollen (Cubbon), city dust (Mumbai), snow gusts (Manali), dust and torch embers (Hampi)
##   volumetric lighting   light shafts and lamp halos in the fog
##   emissive + bloom      lamps, torches and neon bloom more

const TREE_COUNT := [36, 10, 34, 22]   # per map, on high (half on low)
const GRASS_COUNT := [700, 0, 260, 420]
const VOL_FOG := [0.0035, 0.006, 0.008, 0.0045]  # volumetric fog density per map (build 22: a third, Yash found it too hazy)
const VOL_ALBEDO := [Color(1.0, 0.96, 0.88), Color(0.85, 0.82, 0.9), Color(0.92, 0.95, 1.0), Color(1.0, 0.86, 0.7)]
const GROUND_ALBEDO_HEIGHT := ["MI_Ground_Park", "MI_Asphalt", "MI_Concrete", "MI_Hampi_Ground_In",
	"MI_Hampi_Ground_Out", "MI_Granite", "MI_Stone", "MI_Ground_Outer"]
const GROUND_NOISE_HEIGHT := ["MI_Snow", "MI_Cliff"]

var game: Node3D
var level := -1
var quality := "low"
var play := 30.0
var root: Node3D            # what this script made for the current map (freed with it)
var mirror: SubViewport     # planar reflection of Manali's ice
var mirror_cam: Camera3D
var mirror_y := 0.0
var mirror_frame := 0
var ice_mats: Array = []
var ground_mats: Array = []  # [material, how] kept so a quality switch can undo parallax
static var _cache := {}


func setup(g: Node3D) -> void:
	game = g


## Called after a map loads and when the quality changes.
func dress(arena: Node3D, l: int, play_size: float, q: String) -> void:
	level = l
	quality = q
	play = play_size
	if root:
		root.queue_free()
	root = Node3D.new()
	root.name = "Looks"
	arena.add_child(root)
	_drop_mirror()
	var hi := q == "high"
	_light(hi)
	_ground(arena, hi)
	var blocked := _blocked(arena)
	_trees(blocked, hi)
	_particles(hi)
	if hi and l == 2 and not "--no-mirror" in OS.get_cmdline_user_args():
		_ice_mirror(arena)
	if hi and (l == 2 or l == 3):
		_drift(l)


func _process(_delta: float) -> void:
	if mirror_cam == null or game.cam == null:
		return
	var c: Camera3D = game.cam
	var m := Basis(Vector3(1, 0, 0), Vector3(0, -1, 0), Vector3(0, 0, 1))  # reflect across the ice's plane
	var b := c.global_transform.basis
	mirror_cam.global_transform = Transform3D(Basis(m * b.x, -(m * b.y), m * b.z),
		Vector3(c.global_position.x, 2.0 * mirror_y - c.global_position.y, c.global_position.z))
	mirror_cam.fov = c.fov
	mirror_cam.near = c.near
	mirror_cam.far = c.far
	var vs := get_viewport().get_visible_rect().size
	var want := Vector2i(maxi(int(vs.x * 0.4), 64), maxi(int(vs.y * 0.4), 64))
	if mirror.size != want:
		mirror.size = want
	mirror_frame += 1  # the mirror redraws every other frame: half the cost, still smooth on ice
	mirror.render_target_update_mode = SubViewport.UPDATE_ONCE if mirror_frame % 2 == 0 else SubViewport.UPDATE_DISABLED


# ---------------------------------------------------------------- light: soft shadows, AO, volumetric, bloom

func _light(hi: bool) -> void:
	var env: Environment = game.env
	var sun: DirectionalLight3D = game.sun
	RenderingServer.directional_soft_shadow_filter_set_quality(
		RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM if hi else RenderingServer.SHADOW_QUALITY_SOFT_LOW)
	RenderingServer.positional_soft_shadow_filter_set_quality(
		RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM if hi else RenderingServer.SHADOW_QUALITY_SOFT_LOW)
	sun.light_angular_distance = 1.1 if hi else 0.0  # PCSS: contact-hard, soft further away
	sun.shadow_blur = 1.4 if hi else 1.0
	env.ssao_enabled = hi
	env.ssao_radius = 1.4
	env.ssao_intensity = 2.4 if level != 2 else 1.6  # snow is bright: less, or it looks dirty
	env.ssao_power = 1.6
	env.ssao_detail = 0.6
	env.volumetric_fog_enabled = hi
	if hi:
		env.volumetric_fog_density = VOL_FOG[level]
		env.volumetric_fog_albedo = VOL_ALBEDO[level]
		env.volumetric_fog_anisotropy = 0.3
		env.volumetric_fog_length = 70.0
		env.volumetric_fog_sky_affect = 0.08
		sun.light_volumetric_fog_energy = 0.5
	for o in game.arena.find_children("*", "OmniLight3D", true, false):
		(o as OmniLight3D).light_volumetric_fog_energy = 0.5  # a faint halo round lamps and torches
	env.glow_bloom = 0.012 if hi else 0.0  # build 22: bloom only on the brightest lights
	env.glow_strength = 1.0
	for mat in game.lamp_mats:
		if mat is BaseMaterial3D:
			(mat as BaseMaterial3D).emission_energy_multiplier = maxf((mat as BaseMaterial3D).emission_energy_multiplier, 2.2)


# ---------------------------------------------------------------- ground: parallax depth + noise detail

func _ground(arena: Node3D, hi: bool) -> void:
	ground_mats.clear()
	var seen := {}
	for n in arena.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (n as MeshInstance3D).mesh
		if mesh == null:
			continue
		for i in mesh.get_surface_count():
			var mat := mesh.surface_get_material(i) as StandardMaterial3D
			if mat == null or seen.has(mat):
				continue
			var nm := mat.resource_name.get_slice(".", 0)
			var by_albedo := nm in GROUND_ALBEDO_HEIGHT
			var by_noise := nm in GROUND_NOISE_HEIGHT
			if not (by_albedo or by_noise):
				continue
			seen[mat] = true
			# procedural detail: a soft noise multiplies the ground colour, so the big texture never looks flat
			mat.detail_enabled = true
			mat.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
			mat.detail_uv_layer = BaseMaterial3D.DETAIL_UV_1
			mat.detail_albedo = _noise_tex("detail_snow", 0.12) if by_noise else _noise_tex("detail", 0.35)  # snow stays white
			mat.detail_mask = null
			# displacement: parallax occlusion from the texture's own light and dark (pavers stand up, joints sink)
			mat.heightmap_enabled = hi
			if hi:
				mat.heightmap_texture = mat.albedo_texture if by_albedo and mat.albedo_texture else _noise_tex("height", 1.0)
				mat.heightmap_scale = 1.6 if by_albedo else 2.4
				mat.heightmap_deep_parallax = true
				mat.heightmap_min_layers = 6
				mat.heightmap_max_layers = 16
			ground_mats.append(mat)


func _noise_tex(kind: String, contrast: float) -> Texture2D:
	var key := "noise_" + kind
	if _cache.has(key):
		return _cache[key]
	var nt := NoiseTexture2D.new()
	nt.width = 256
	nt.height = 256
	nt.seamless = true
	var fn := FastNoiseLite.new()
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn.frequency = 0.02 if kind.begins_with("detail") else 0.035
	fn.fractal_octaves = 4
	nt.noise = fn
	var g := Gradient.new()  # detail: 0.75..1.15 grey around white (MUL keeps the colour); height: full range
	if kind.begins_with("detail"):
		g.set_color(0, Color(1.0 - 0.25 * contrast, 1.0 - 0.2 * contrast, 1.0 - 0.1 * contrast))
		g.set_color(1, Color(1, 1, 1))
	nt.color_ramp = g
	_cache[key] = nt
	return nt


# ---------------------------------------------------------------- fractal trees (+ alpha-masked leaves, grass)

## XZ rectangles of everything standing on the map (so no tree grows through a building, a tent or a rock).
func _blocked(arena: Node3D) -> Array:
	var out: Array = []
	for n in arena.find_children("*", "GeometryInstance3D", true, false):
		var gi := n as GeometryInstance3D
		if gi == root or root.is_ancestor_of(gi):
			continue
		var boxes: Array = []
		if gi is MeshInstance3D and (gi as MeshInstance3D).mesh:
			boxes.append(gi.global_transform * (gi as MeshInstance3D).mesh.get_aabb())
		elif gi is MultiMeshInstance3D and (gi as MultiMeshInstance3D).multimesh and (gi as MultiMeshInstance3D).multimesh.mesh:
			var mm := (gi as MultiMeshInstance3D).multimesh
			var a := mm.mesh.get_aabb()
			for k in mm.instance_count:
				boxes.append(gi.global_transform * mm.get_instance_transform(k) * a)
		for bx in boxes:
			var b: AABB = bx
			if b.size.y < 0.4 or b.size.x > 60.0 or b.size.z > 60.0:
				continue  # ground, roads, decals: trees may stand on them
			out.append(Rect2(b.position.x - 1.2, b.position.z - 1.2, b.size.x + 2.4, b.size.z + 2.4))
	return out


func _trees(blocked: Array, hi: bool) -> void:
	var kinds: Array = [["rain", "rain_pink"], ["gulmohar"], ["pine", "pine_tall"], ["dry", "dry_crooked"]][level]
	var want: int = TREE_COUNT[level] if hi else TREE_COUNT[level] / 2
	var rng := RandomNumberGenerator.new()
	rng.seed = 2100 + level
	var spots: Array = []
	var tries := 0
	while spots.size() < want and tries < want * 60:
		tries += 1
		var p := Vector2(rng.randf_range(-play - 18.0, play + 18.0), rng.randf_range(-play - 18.0, play + 18.0))
		var edge := maxf(absf(p.x), absf(p.y))
		if edge < play + 2.5 or edge > play + 17.0:
			continue  # only round the edge: the play area stays as it is
		if blocked.any(func(r: Rect2) -> bool: return r.has_point(p)):
			continue
		if spots.any(func(q: Vector2) -> bool: return q.distance_to(p) < 4.2):
			continue
		spots.append(p)
	var per := {}
	for i in spots.size():
		var k: String = kinds[i % kinds.size()]
		if not per.has(k):
			per[k] = []
		per[k].append(spots[i])
	for k in per:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _tree_mesh(k)
		mm.instance_count = per[k].size()
		for i in mm.instance_count:
			var p: Vector2 = per[k][i]
			var s := rng.randf_range(0.8, 1.25)
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s)),
				Vector3(p.x, 0.0, p.y)))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		root.add_child(mi)
	_grass(spots, rng, hi)
	print("looks: map %d, %s, %d fractal trees round the edge" % [level, quality, spots.size()])


func _grass(spots: Array, rng: RandomNumberGenerator, hi: bool) -> void:
	var n: int = GRASS_COUNT[level] if hi else GRASS_COUNT[level] / 3
	if n == 0 or spots.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _grass_mesh()
	mm.instance_count = n
	for i in n:
		var c: Vector2 = spots[rng.randi() % spots.size()]
		var p := c + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.3, 4.0)
		var s := rng.randf_range(0.6, 1.3)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s)),
			Vector3(p.x, 0.0, p.y)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


## A tree grown by the same rule over and over: every branch ends in two or three smaller branches.
func _tree_mesh(kind: String) -> ArrayMesh:
	if _cache.has("tree_" + kind):
		return _cache["tree_" + kind]
	var rng := RandomNumberGenerator.new()
	rng.seed = kind.hash()
	var bark := SurfaceTool.new()
	bark.begin(Mesh.PRIMITIVE_TRIANGLES)
	var leaf := SurfaceTool.new()
	leaf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pine := kind.begins_with("pine")
	if pine:
		var h := 9.0 if kind == "pine_tall" else 7.0
		_limb(bark, Vector3.ZERO, Vector3.UP, h, 0.28, 0.05)
		var whorls := 9
		for w in whorls:
			var t := 0.18 + 0.78 * float(w) / whorls
			var reach := (1.0 - t) * 3.0 + 0.5
			for b in 5:
				var a := float(b) / 5.0 * TAU + w * 0.7
				var dir := Vector3(cos(a), -0.35, sin(a)).normalized()
				var at := Vector3(0, h * t, 0)
				_limb(bark, at, dir, reach, 0.07, 0.02)
				_leaf_card(leaf, at + dir * reach * 0.55, reach * 1.25, a, true)
		_leaf_card(leaf, Vector3(0, h, 0), 1.4, 0.0, true)
	else:
		var spread: float = {"rain": 0.75, "rain_pink": 0.8, "gulmohar": 0.85, "dry": 0.6, "dry_crooked": 0.9}.get(kind, 0.7)
		_branch(bark, leaf, rng, Vector3.ZERO, Vector3.UP, 3.0, 0.32, 5, spread, kind.begins_with("dry"))
	var am := ArrayMesh.new()
	bark.generate_normals()
	bark.commit(am)
	am.surface_set_material(0, _bark_mat(kind))
	leaf.commit(am)
	am.surface_set_material(1, _leaf_mat(kind))
	_cache["tree_" + kind] = am
	return am


func _branch(bark: SurfaceTool, leaf: SurfaceTool, rng: RandomNumberGenerator, at: Vector3, dir: Vector3,
		length: float, r: float, depth: int, spread: float, sparse: bool) -> void:
	var tip := at + dir * length
	_limb(bark, at, dir, length, r, r * 0.68)
	if depth == 0:
		if not sparse or rng.randf() < 0.55:
			_leaf_card(leaf, tip, 2.2 if not sparse else 1.4, rng.randf() * TAU, false)
		return
	var n := 2 if rng.randf() < 0.6 else 3
	var side := dir.cross(Vector3.RIGHT if absf(dir.x) < 0.9 else Vector3.FORWARD).normalized()
	var turn := rng.randf() * TAU
	for k in n:
		var axis := side.rotated(dir, turn + float(k) / n * TAU)
		var nd := dir.rotated(axis, spread * rng.randf_range(0.7, 1.15)).normalized()
		nd = (nd + Vector3(0, 0.25, 0)).normalized()  # branches reach a little for the light
		_branch(bark, leaf, rng, tip, nd, length * rng.randf_range(0.66, 0.8), r * 0.66, depth - 1, spread, sparse)


## A tapered six-sided limb from a along dir.
func _limb(st: SurfaceTool, a: Vector3, dir: Vector3, length: float, r0: float, r1: float) -> void:
	var b := a + dir * length
	var u := dir.cross(Vector3.RIGHT if absf(dir.x) < 0.9 else Vector3.FORWARD).normalized()
	var v := dir.cross(u).normalized()
	const SIDES := 6
	for s in SIDES:
		var a0 := float(s) / SIDES * TAU
		var a1 := float(s + 1) / SIDES * TAU
		var d0 := u * cos(a0) + v * sin(a0)
		var d1 := u * cos(a1) + v * sin(a1)
		var p := [a + d0 * r0, a + d1 * r0, b + d1 * r1, b + d0 * r1]
		var uv := [Vector2(float(s) / SIDES, 0), Vector2(float(s + 1) / SIDES, 0), Vector2(float(s + 1) / SIDES, 1),
			Vector2(float(s) / SIDES, 1)]
		for i in [0, 1, 2, 0, 2, 3]:
			st.set_uv(uv[i])
			st.add_vertex(p[i])


## Three crossed cut-out cards (alpha masking) make a clump of leaves or a fan of needles.
func _leaf_card(st: SurfaceTool, at: Vector3, size: float, yaw: float, flat: bool) -> void:
	for c in 3:
		var a := yaw + float(c) / 3.0 * PI
		var right := Vector3(cos(a), 0, sin(a)) * size * 0.5
		var up := Vector3(0, size * (0.35 if flat else 0.5), 0)
		if c == 2 and not flat:
			up = Vector3(-sin(a), 0, cos(a)) * size * 0.5  # one lying flat, so it reads from the high camera
		var p := [at - right - up, at + right - up, at + right + up, at - right + up]
		var uv := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
		var nrm := (right.cross(up)).normalized()
		if nrm.y < 0:
			nrm = -nrm
		for i in [0, 1, 2, 0, 2, 3]:
			st.set_normal((nrm + Vector3(0, 0.6, 0)).normalized())
			st.set_uv(uv[i])
			st.add_vertex(p[i])


func _grass_mesh() -> ArrayMesh:
	var key := "grass_%d" % level
	if _cache.has(key):
		return _cache[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c in 2:
		var a := float(c) * PI * 0.5
		var right := Vector3(cos(a), 0, sin(a)) * 0.45
		var p := [-right, right, right + Vector3(0, 0.6, 0), -right + Vector3(0, 0.6, 0)]
		var uv := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
		for i in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.UP)
			st.set_uv(uv[i])
			st.add_vertex(p[i])
	var am := st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_texture = _cut_tex("blades")
	m.albedo_color = [Color(0.55, 0.85, 0.4), Color(0.6, 0.6, 0.5), Color(0.75, 0.82, 0.7), Color(0.85, 0.72, 0.45)][level]
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.9
	am.surface_set_material(0, m)
	_cache[key] = am
	return am


func _bark_mat(kind: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.36, 0.26, 0.2) if not kind.begins_with("dry") else Color(0.45, 0.38, 0.32)
	if kind.begins_with("pine"):
		m.albedo_color = Color(0.3, 0.22, 0.17)
	m.albedo_texture = _noise_tex("detail", 1.0)
	m.uv1_scale = Vector3(1, 3, 1)
	m.roughness = 0.95
	return m


func _leaf_mat(kind: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = _cut_tex("needles" if kind.begins_with("pine") else "leaves")
	m.albedo_color = {"rain": Color(0.42, 0.68, 0.3), "rain_pink": Color(0.95, 0.6, 0.78), "gulmohar": Color(0.95, 0.38, 0.2),
		"pine": Color(0.85, 0.92, 0.95), "pine_tall": Color(0.85, 0.92, 0.95), "dry": Color(0.62, 0.6, 0.3),
		"dry_crooked": Color(0.55, 0.5, 0.28)}.get(kind, Color.WHITE)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.45
	m.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.8
	m.backlight_enabled = true  # sun shining through the leaves
	m.backlight = Color(0.35, 0.4, 0.2)
	return m


## Cut-out textures drawn in code: leaves (a clump of ovals), needles (snow-tipped strokes), blades (grass).
func _cut_tex(kind: String) -> Texture2D:
	if _cache.has("cut_" + kind):
		return _cache["cut_" + kind]
	const S := 128
	var img := Image.create(S, S, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = kind.hash()
	if kind == "leaves":
		for k in 46:
			var c := Vector2(rng.randf_range(14, S - 14), rng.randf_range(14, S - 14))
			if c.distance_to(Vector2(S, S) * 0.5) > S * 0.47:
				continue
			var a := rng.randf() * TAU
			var shade := rng.randf_range(0.7, 1.0)
			_oval(img, c, 9.0, 4.2, a, Color(shade, shade, shade))
	elif kind == "needles":
		for k in 70:
			var y := rng.randf_range(6, S - 6)
			var x0 := S * 0.5 + rng.randf_range(-4, 4)
			var ln := (1.0 - absf(y - S * 0.5) / (S * 0.5)) * S * 0.48 + 6.0
			var dirx := 1.0 if k % 2 == 0 else -1.0
			for t in int(ln):
				var px := int(x0 + dirx * t)
				var py := int(y + t * 0.35)
				if px >= 0 and px < S and py >= 0 and py < S:
					var snow := t > ln * 0.55 and rng.randf() < 0.6
					img.set_pixel(px, py, Color(1, 1, 1) if snow else Color(0.18, 0.36, 0.24))
					if py + 1 < S:
						img.set_pixel(px, py + 1, Color(0.14, 0.3, 0.2))
	else:  # blades
		for k in 22:
			var x := rng.randf_range(8, S - 8)
			var h := rng.randf_range(S * 0.45, S * 0.95)
			var lean := rng.randf_range(-0.35, 0.35)
			for t in int(h):
				var w := 2.6 * (1.0 - float(t) / h) + 0.6
				for dx in range(-int(w), int(w) + 1):
					var px := int(x + lean * t + dx)
					var py := S - 1 - t
					if px >= 0 and px < S and py >= 0:
						var g := 0.65 + 0.35 * float(t) / h
						img.set_pixel(px, py, Color(g, g, g))
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_cache["cut_" + kind] = tex
	return tex


func _oval(img: Image, c: Vector2, ra: float, rb: float, a: float, col: Color) -> void:
	var ca := cos(a)
	var sa := sin(a)
	for y in range(int(c.y - ra), int(c.y + ra) + 1):
		for x in range(int(c.x - ra), int(c.x + ra) + 1):
			if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
				continue
			var d := Vector2(x, y) - c
			var u := (d.x * ca + d.y * sa) / ra
			var v := (-d.x * sa + d.y * ca) / rb
			if u * u + v * v <= 1.0:
				var vein := 0.88 if absf(v) < 0.12 else 1.0
				img.set_pixel(x, y, Color(col.r * vein, col.g * vein, col.b * vein, 1.0))


# ---------------------------------------------------------------- particles

func _particles(hi: bool) -> void:
	var f := 1.0 if hi else 0.45
	match level:
		0: _motes(int(260 * f), Color(1.4, 1.3, 0.8, 0.8), 0.06, Vector3(0.15, 0.08, 0.05), 9.0, 8.0)   # pollen in the sun
		1: _motes(int(320 * f), Color(0.9, 0.85, 0.8, 0.45), 0.08, Vector3(0.5, 0.05, 0.2), 7.0, 10.0)  # city dust and smog
		2: _motes(int(420 * f), Color(1.6, 1.7, 1.9, 0.7), 0.07, Vector3(5.0, 0.0, 1.5), 2.2, 2.5)     # snow gusts low over the ground
		3:
			_motes(int(260 * f), Color(1.2, 0.95, 0.7, 0.5), 0.07, Vector3(1.6, 0.1, 0.6), 4.0, 5.0)    # dust in the dusk
			var lights: Array = game.LEVEL_LIGHTS
			if lights.size() > 3:
				for li in lights[3]:  # embers rising from every torch
					_embers(li[0], int(36 * f))


func _quad_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_color = c
	m.albedo_texture = _dot_tex()
	return m


func _dot_tex() -> Texture2D:
	if _cache.has("dot"):
		return _cache["dot"]
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 32
	t.height = 32
	_cache["dot"] = t
	return t


func _motes(n: int, c: Color, size: float, drift: Vector3, height: float, life: float) -> void:
	if n <= 0:
		return
	var p := GPUParticles3D.new()
	p.amount = n
	p.lifetime = life
	p.preprocess = life
	p.visibility_aabb = AABB(Vector3(-60, -2, -60), Vector3(120, 30, 120))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(play + 6.0, height * 0.5, play + 6.0)
	pm.direction = drift.normalized() if drift.length() > 0.01 else Vector3.UP
	pm.spread = 25.0
	pm.initial_velocity_min = drift.length() * 0.6
	pm.initial_velocity_max = drift.length() * 1.2 + 0.05
	pm.gravity = Vector3(0, 0.02, 0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	pm.turbulence_noise_scale = 3.0
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.2, 0.8, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var ft := GradientTexture1D.new()
	ft.gradient = fade
	pm.color_ramp = ft
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	q.material = _quad_mat(c)
	p.draw_pass_1 = q
	p.position = Vector3(0, height * 0.5 + 0.1, 0)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(p)


func _embers(at: Vector3, n: int) -> void:
	if n <= 0:
		return
	var p := GPUParticles3D.new()
	p.amount = n
	p.lifetime = 2.2
	p.preprocess = 2.0
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.35
	pm.direction = Vector3.UP
	pm.spread = 18.0
	pm.initial_velocity_min = 0.8
	pm.initial_velocity_max = 1.8
	pm.gravity = Vector3(0, 0.3, 0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 1.2
	pm.scale_min = 0.6
	pm.scale_max = 1.3
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 0.5, 0.2, 0)])
	var ft := GradientTexture1D.new()
	ft.gradient = fade
	pm.color_ramp = ft
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.07, 0.07)
	q.material = _quad_mat(Color(3.0, 1.5, 0.5, 1.0))
	p.draw_pass_1 = q
	p.position = at - Vector3(0, 0.6, 0)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(p)


# ---------------------------------------------------------------- planar reflection on Manali's ice

func _ice_mirror(arena: Node3D) -> void:
	ice_mats.clear()
	var top := -INF
	for m in arena.find_children("Ice_*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		top = maxf(top, (mi.global_transform * mi.mesh.get_aabb()).end.y)
		if mi.material_override is ShaderMaterial:
			ice_mats.append(mi.material_override)
	if ice_mats.is_empty():
		return
	mirror_y = top
	mirror = SubViewport.new()
	mirror.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	mirror.size = Vector2i(640, 360)
	mirror.msaa_3d = Viewport.MSAA_DISABLED
	mirror.positional_shadow_atlas_size = 0  # no lamp shadows in the reflection
	mirror_cam = Camera3D.new()
	var e: Environment = game.env.duplicate()
	e.ssao_enabled = false
	e.volumetric_fog_enabled = false
	e.ssr_enabled = false
	mirror_cam.environment = e
	mirror.add_child(mirror_cam)
	add_child(mirror)
	mirror_cam.current = true
	for sm in ice_mats:
		(sm as ShaderMaterial).set_shader_parameter("reflection_tex", mirror.get_texture())
		(sm as ShaderMaterial).set_shader_parameter("reflect_amount", 0.55)


func _drop_mirror() -> void:
	for sm in ice_mats:
		(sm as ShaderMaterial).set_shader_parameter("reflect_amount", 0.0)
	ice_mats.clear()
	if mirror:
		mirror.queue_free()
	mirror = null
	mirror_cam = null


# ---------------------------------------------------------------- flow map: drifting snow and sand

func _drift(l: int) -> void:
	var plane := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2((play + 8.0) * 2.0, (play + 8.0) * 2.0)
	plane.mesh = pm
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/drift.gdshader")
	m.set_shader_parameter("flow_tex", _flow_tex())
	m.set_shader_parameter("streak_tex", _streak_tex())
	m.set_shader_parameter("tint", Color(0.97, 0.99, 1.0) if l == 2 else Color(0.86, 0.7, 0.48))
	m.set_shader_parameter("strength", 0.42 if l == 2 else 0.32)
	m.set_shader_parameter("speed", 0.55 if l == 2 else 0.35)
	plane.material_override = m
	plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plane.position = Vector3(0, 0.035, 0)
	root.add_child(plane)


## The flow map: a wind from the west that bends round in slow eddies (RG = direction, drawn in code).
func _flow_tex() -> Texture2D:
	if _cache.has("flow"):
		return _cache["flow"]
	const S := 64
	var fn := FastNoiseLite.new()
	fn.frequency = 0.05
	fn.seed = 7
	var img := Image.create(S, S, false, Image.FORMAT_RGB8)
	for y in S:
		for x in S:
			var a := fn.get_noise_2d(x, y) * 1.6  # swirl angle round the main wind
			var d := Vector2(1.0, 0.25).normalized().rotated(a)
			img.set_pixel(x, y, Color(d.x * 0.5 + 0.5, d.y * 0.5 + 0.5, 0.0))
	var tex := ImageTexture.create_from_image(img)
	_cache["flow"] = tex
	return tex


func _streak_tex() -> Texture2D:
	if _cache.has("streak"):
		return _cache["streak"]
	var nt := NoiseTexture2D.new()
	nt.width = 256
	nt.height = 256
	nt.seamless = true
	var fn := FastNoiseLite.new()
	fn.noise_type = FastNoiseLite.TYPE_CELLULAR
	fn.frequency = 0.03
	fn.fractal_type = FastNoiseLite.FRACTAL_FBM
	fn.fractal_octaves = 3
	nt.noise = fn
	_cache["streak"] = nt
	return nt
