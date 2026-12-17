class_name Hud
extends CanvasLayer
## The on-screen display: both heroes' portraits and health, the wave, your weapon and potion slots,
## banners, a red screen edge when you are hit, and the Host / Join box.

signal host_pressed
signal join_pressed(code: String)

const ICONS := {"stick": "res://assets/ui/stick.svg", "stones": "res://assets/ui/stones.svg",
	"cards": "res://assets/ui/cards.svg", "potion": "res://assets/ui/potion.svg"}
const PANEL := Color(0.07, 0.08, 0.11, 0.72)
const TEXT := Color(0.96, 0.95, 0.92)
const DIM := Color(0.75, 0.76, 0.8)
const GOLD := Color(1.0, 0.82, 0.42)

var root: Control
var cards: Array = []        # per hero: {portrait, bar, ghost, hp_label, name_label, shown, ghost_v, ghost_wait}
var wave_label: Label
var banner: Label
var banner_t := 0.0
var slots_box: HBoxContainer
var slot_panels: Array = []
var potion_count: Label
var potion_panel: PanelContainer
var potion_word := ""
var hint: Label
var fps_label: Label
var vignette: ColorRect
var hurt_t := 0.0
var code_edit: LineEdit
var lobby: PanelContainer
var lobby_status: Label
var colors: Array
var names: Array


func setup(hero_names: Array, hero_colors: Array, hero_paths: Array) -> void:
	names = hero_names
	colors = hero_colors
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = _theme()
	add_child(root)
	vignette = ColorRect.new()
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette.material = ShaderMaterial.new()
	vignette.material.shader = load("res://shaders/vignette.gdshader")
	root.add_child(vignette)
	for i in 2:
		cards.append(_hero_card(i, hero_paths[i]))
	# wave, top centre
	var pill := _panel(Color(0.07, 0.08, 0.11, 0.6), 18)
	root.add_child(pill)
	pill.anchor_left = 0.5
	pill.anchor_right = 0.5
	pill.offset_top = 16.0
	pill.grow_horizontal = Control.GROW_DIRECTION_BOTH
	wave_label = _label(pill, 17, TEXT)
	wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# banner, upper middle
	banner = _label(root, 34, TEXT)
	banner.anchor_right = 1.0
	banner.anchor_top = 0.3
	banner.anchor_bottom = 0.3
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.add_theme_constant_override("outline_size", 10)
	# weapon and potion slots, bottom centre
	var bottom := VBoxContainer.new()
	root.add_child(bottom)
	bottom.anchor_left = 0.5
	bottom.anchor_right = 0.5
	bottom.anchor_top = 1.0
	bottom.anchor_bottom = 1.0
	bottom.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.offset_bottom = -14.0
	bottom.alignment = BoxContainer.ALIGNMENT_END
	bottom.add_theme_constant_override("separation", 6)
	slots_box = HBoxContainer.new()
	slots_box.alignment = BoxContainer.ALIGNMENT_CENTER
	slots_box.add_theme_constant_override("separation", 10)
	bottom.add_child(slots_box)
	hint = _label(bottom, 14, DIM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_constant_override("outline_size", 4)
	# lobby, bottom left
	lobby = _panel(PANEL, 12)
	root.add_child(lobby)
	lobby.anchor_top = 1.0
	lobby.anchor_bottom = 1.0
	lobby.offset_left = 16.0
	lobby.offset_bottom = -16.0
	lobby.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var lv := VBoxContainer.new()
	lobby.add_child(lv)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	lv.add_child(row)
	var host := Button.new()
	host.text = "Host"
	host.pressed.connect(func(): host_pressed.emit(); host.release_focus())
	row.add_child(host)
	code_edit = LineEdit.new()
	code_edit.placeholder_text = "room code"
	code_edit.custom_minimum_size = Vector2(120, 0)
	row.add_child(code_edit)
	var join := Button.new()
	join.text = "Join"
	join.pressed.connect(func(): join_pressed.emit(code_edit.text); join.release_focus(); code_edit.release_focus())
	row.add_child(join)
	lobby_status = _label(lv, 13, DIM)
	lobby_status.text = "Playing solo. Host or Join to play together"
	fps_label = _label(root, 12, Color(1, 1, 1, 0.55))
	fps_label.anchor_left = 1.0
	fps_label.anchor_right = 1.0
	fps_label.anchor_top = 1.0
	fps_label.anchor_bottom = 1.0
	fps_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	fps_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	fps_label.offset_right = -14.0
	fps_label.offset_bottom = -10.0


# ---------------------------------------------------------------- building blocks

func _theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 16
	var normal := _box(Color(0.16, 0.18, 0.24, 0.9), 8)
	var hover := _box(Color(0.24, 0.27, 0.36, 0.95), 8)
	var pressed := _box(Color(0.32, 0.36, 0.48, 1.0), 8)
	for k in ["normal", "focus"]:
		t.set_stylebox(k, "Button", normal)
	t.set_stylebox("hover", "Button", hover)
	t.set_stylebox("pressed", "Button", pressed)
	t.set_stylebox("normal", "LineEdit", _box(Color(0.04, 0.05, 0.07, 0.85), 8))
	t.set_stylebox("focus", "LineEdit", _box(Color(0.04, 0.05, 0.07, 0.95), 8, GOLD))
	return t


func _box(c: Color, radius: int, border := Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = c
	b.set_corner_radius_all(radius)
	b.content_margin_left = 12
	b.content_margin_right = 12
	b.content_margin_top = 6
	b.content_margin_bottom = 6
	if border.a > 0.0:
		b.border_color = border
		b.set_border_width_all(2)
	return b


func _panel(c: Color, radius: int) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _box(c, radius))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func _label(parent: Node, size: int, c: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 5)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _bar(fill: Color, bg: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.max_value = 1.0
	b.step = 0.0
	b.value = 1.0
	b.custom_minimum_size = Vector2(230, 14)
	b.add_theme_stylebox_override("background", _box(bg, 7))
	b.add_theme_stylebox_override("fill", _box(fill, 7))
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


## A hero's card: round portrait, name, a health bar with a fading "ghost" of recent damage.
func _hero_card(i: int, path: String) -> Dictionary:
	var right := i == 1
	var card := _panel(PANEL, 16)
	root.add_child(card)
	card.offset_top = 14.0
	if right:
		card.anchor_left = 1.0
		card.anchor_right = 1.0
		card.offset_right = -16.0
		card.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	else:
		card.offset_left = 16.0
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)
	var portrait := TextureRect.new()
	portrait.custom_minimum_size = Vector2(64, 64)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait.texture = _portrait(path)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/portrait.gdshader")
	mat.set_shader_parameter("ring_color", colors[i])
	portrait.material = mat
	var info := VBoxContainer.new()
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	var top := HBoxContainer.new()
	info.add_child(top)
	var name_l := _label(top, 18, TEXT)
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var hp_l := _label(top, 14, DIM)
	var stack := Control.new()
	stack.custom_minimum_size = Vector2(230, 14)
	info.add_child(stack)
	var ghost := _bar(Color(1, 0.92, 0.85, 0.85), Color(0, 0, 0, 0.55))
	var bar := _bar(colors[i], Color(0, 0, 0, 0))
	stack.add_child(ghost)
	stack.add_child(bar)
	if right:
		row.add_child(info)
		row.add_child(portrait)
		bar.fill_mode = ProgressBar.FILL_END_TO_BEGIN
		ghost.fill_mode = ProgressBar.FILL_END_TO_BEGIN
	else:
		row.add_child(portrait)
		row.add_child(info)
	return {"portrait": portrait, "mat": mat, "bar": bar, "ghost": ghost, "hp": hp_l, "name": name_l,
		"shown": 1.0, "ghost_v": 1.0, "ghost_wait": 0.0}


## Render the hero's face once into a small texture (no portrait art needed).
func _portrait(path: String) -> Texture2D:
	var vp := SubViewport.new()
	vp.size = Vector2i(160, 160)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var hero: Node3D = load(path).instantiate()
	vp.add_child(hero)
	var ap: AnimationPlayer = hero.find_child("AnimationPlayer", true, false)
	ap.play("Idle")
	var sk: Skeleton3D = hero.find_child("Skeleton3D", true, false)
	var head := Vector3(0, 1.3, 0)
	var b := sk.find_bone("Head")
	if b >= 0:
		head = sk.global_transform * sk.get_bone_global_rest(b).origin + Vector3(0, 0.1, 0)
	var cam := Camera3D.new()
	cam.fov = 26.0
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.75, 0.8)
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	cam.environment = env
	vp.add_child(cam)
	cam.position = head + Vector3(0.12, 0.02, 0.62)
	cam.look_at(head, Vector3.UP)
	var light := DirectionalLight3D.new()
	light.light_energy = 1.3
	vp.add_child(light)
	light.look_at_from_position(head + Vector3(1, 1.5, 2), head, Vector3.UP)
	_freeze(vp)
	return vp.get_texture()


func _freeze(vp: SubViewport) -> void:
	for f in 6:
		await get_tree().process_frame
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED


# ---------------------------------------------------------------- updates

func set_slots(weapons: Array, active: int, labels: Dictionary, hero: int) -> void:
	for c in slots_box.get_children():
		c.queue_free()
	slot_panels.clear()
	for j in weapons.size():
		var on := j == active
		var p := _slot(ICONS[weapons[j]], "%d  %s" % [j + 1, labels[weapons[j]]], on, colors[hero])
		slots_box.add_child(p)
		slot_panels.append(p)
	potion_word = "Q  Healing potion" if hero == 1 else "Healing potion (Ana drinks)"
	potion_panel = _slot(ICONS.potion, potion_word, false, GOLD)
	slots_box.add_child(potion_panel)
	potion_count = potion_panel.get_child(0).get_child(1)
	potion_count.add_theme_color_override("font_color", GOLD)
	hint.text = "Enemies with a floating bottle always drop a healing potion. Either of you can pick it up."
	if hero == 1:
		hint.text += "\nQ: drink one, +40 health for you AND Ash.  Right click (hold) near Ash: heal.  Ash down: hold E beside him."
	else:
		hint.text += "\nOnly Ana drinks them (heals you both).  Stick hits inside the cone; stones land on the circle."


func _slot(icon: String, text: String, on: bool, accent: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var bg := _box(Color(0.07, 0.08, 0.11, 0.82 if on else 0.6), 12, accent if on else Color(1, 1, 1, 0.12))
	p.add_theme_stylebox_override("panel", bg)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	p.add_child(v)
	var holder := CenterContainer.new()
	v.add_child(holder)
	var img := TextureRect.new()
	img.texture = load(icon)
	img.custom_minimum_size = Vector2(52, 52)
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img.modulate = Color(1, 1, 1, 1.0 if on else 0.75)
	holder.add_child(img)
	var l := _label(v, 13, TEXT if on else DIM)
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return p


func say(text: String, t: float) -> void:
	banner.text = text
	banner_t = t


func hurt() -> void:
	hurt_t = 0.45


func update(snap: Array, me: int, max_hp: Array, waves: int, delta: float, quality: String) -> void:
	banner_t -= delta
	banner.visible = banner_t > 0.0
	hurt_t = maxf(0.0, hurt_t - delta)
	vignette.material.set_shader_parameter("strength", hurt_t / 0.45 * 0.9)
	fps_label.text = "%d fps   %s quality (F1)" % [Engine.get_frames_per_second(), quality]
	if snap.size() < 11:
		return
	for i in 2:
		var c: Dictionary = cards[i]
		var hp := float(snap[3 + i])
		var frac := clampf(hp / max_hp[i], 0.0, 1.0)
		var down := bool(snap[5 + i])
		c.shown = move_toward(c.shown, frac, delta * 2.5) if frac < c.shown else lerpf(c.shown, frac, minf(1.0, delta * 6.0))
		if frac < c.ghost_v - 0.001:
			c.ghost_wait -= delta
			if c.ghost_wait <= 0.0:
				c.ghost_v = move_toward(c.ghost_v, frac, delta * 0.6)
		else:
			c.ghost_v = frac
			c.ghost_wait = 0.5
		c.bar.value = c.shown
		c.ghost.value = c.ghost_v
		c.hp.text = "DOWN" if down else "%d / %d" % [ceili(hp), max_hp[i]]
		c.name.text = names[i] + ("  (you)" if i == me else "")
		c.mat.set_shader_parameter("grey", 1.0 if down else 0.0)
	wave_label.text = "WAVE %d / %d     %d defeated" % [mini(int(snap[1]) + 1, waves), waves, int(snap[10])]
	if potion_count:
		potion_count.text = "%s  x%d" % [potion_word, int(snap[2])]


func over_lobby(pos: Vector2) -> bool:
	return lobby.get_global_rect().grow(6).has_point(pos)
