class_name Hud
extends CanvasLayer
## The on-screen display: both heroes' portraits and health, the wave, your weapon and potion slots,
## banners, a red screen edge when you are hit, and the Host / Join box.

signal host_pressed
signal join_pressed(code: String)
signal dev_pressed(cmd: String)
signal start_pressed(level: int)
signal choose_pressed(pick: int)

## Dev mode buttons (F3), for testing: label, command.
const DEV_BUTTONS := [["Stage 1", "stage1"], ["Stage 2", "stage2"], ["Stage 3", "stage3"], ["Boss fight", "boss"],
	["Campfire", "camp"], ["Clear wave", "wave"], ["God mode", "god"], ["Full power", "power"],
	["+3 potions", "potions"], ["Refill revive", "revive"], ["Cubbon Park", "cubbon"], ["Mumbai", "mumbai"],
	["Manali", "manali"], ["Hampi", "hampi"], ["Final choice", "choice"], ["Solve puzzle", "puzzle"]]

const ICONS := {"stick": "res://assets/ui/stick.svg", "stones": "res://assets/ui/stones.svg",
	"cards": "res://assets/ui/cards.svg", "potion": "res://assets/ui/potion.svg",
	"laser": "res://assets/ui/laser.svg", "shock": "res://assets/ui/shock.svg",
	"guard": "res://assets/ui/guard.svg", "heal": "res://assets/ui/heal.svg",
	"slam": "res://assets/ui/slam.svg", "volley": "res://assets/ui/volley.svg",
	"vines": "res://assets/ui/vines.svg", "bloom": "res://assets/ui/bloom.svg",
	"rage": "res://assets/ui/rage.svg", "shell": "res://assets/ui/shell.svg",
	"fire": "res://assets/ui/fire.svg", "ice": "res://assets/ui/ice.svg", "rocket": "res://assets/ui/rocket.svg",
	"gun": "res://assets/ui/gun.svg", "dash": "res://assets/ui/dash.svg", "sweep": "res://assets/ui/sweep.svg",
	"decoy": "res://assets/ui/decoy.svg", "emp": "res://assets/ui/emp.svg", "firewave": "res://assets/ui/firewave.svg",
	"avalanche": "res://assets/ui/avalanche.svg", "icewall": "res://assets/ui/icewall.svg", "star": "res://assets/ui/star.svg",
	"barrage": "res://assets/ui/barrage.svg", "boulder": "res://assets/ui/boulder.svg", "slowtime": "res://assets/ui/slowtime.svg",
	"spirit": "res://assets/ui/spirit.svg"}
## The quick-phrase wheel (hold T, press 1-6), like the old radio messages.
const PHRASES := ["Help!", "Behind you!", "Heal me", "Follow me", "Wait here", "<3"]
const ARROWS := ["↑", "→", "↓", "←"]
## bond power per hero: icon, name, colour (B, once per level, when the partner is under 20%)
const BOND := [["rage", "Rage", Color(1.0, 0.45, 0.2)], ["shell", "Diamond shell", Color(0.6, 0.92, 1.0)]]
## right-click ability per hero: icon, name, slot colour
const ABILITY := [["guard", "Guard", Color(0.45, 0.72, 1.0)], ["heal", "Heal Ash", Color(0.4, 1.0, 0.6)]]
const PANEL := Color(0.07, 0.08, 0.11, 0.72)
const TEXT := Color(0.96, 0.95, 0.92)
const DIM := Color(0.75, 0.76, 0.8)
const GOLD := Color(1.0, 0.82, 0.42)

var root: Control
var cards: Array = []        # per hero: {portrait, bar, ghost, hp_label, name_label, shown, ghost_v, ghost_wait}
var wave_label: Label
var stage_label: Label
var boss_box: VBoxContainer
var boss_name: Label
var boss_bar: ProgressBar
var boss_ghost: ProgressBar
var boss_ghost_v := 1.0
var ability := {}            # the right-click slot: {root, frame, img, count, label}
var ability_held := false
var potion := {}
var powers: Array = []       # the R and F tiles
var meter_bar: ProgressBar
var meter_word: Label
var guard_bar: ProgressBar    # the right-click ability's energy (guard or heal)
var bond_tile := {}
var hero_i := 0
var tips: PanelContainer
var tips_box: VBoxContainer
var tips_word: Label
var banner: Label
var banner_t := 0.0
var slots_box: HBoxContainer
var fps_label: Label
var vignette: ColorRect
var hurt_t := 0.0
var code_edit: LineEdit
var lobby: PanelContainer
var lobby_status: Label
var colors: Array
var fight_ui: Array = []     # hidden at the campfire
var camp_label: Label
var dev_panel: PanelContainer
var names: Array
var share_bar: ProgressBar  # this level's team share: Ash's part fills from the left, Ana's is the rest
var share_label: Label
var share_v := 0.5
var title: Control
var title_pick := 0
var title_btns: Array = []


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
	# stage and wave, top centre
	var pill := _panel(Color(0.07, 0.08, 0.11, 0.6), 18)
	root.add_child(pill)
	pill.anchor_left = 0.5
	pill.anchor_right = 0.5
	pill.offset_top = 14.0
	pill.grow_horizontal = Control.GROW_DIRECTION_BOTH
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 0)
	pill.add_child(pv)
	stage_label = _label(pv, 12, GOLD)
	stage_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wave_label = _label(pv, 17, TEXT)
	wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	share_bar = _bar(colors[0], colors[1])
	share_bar.custom_minimum_size = Vector2(250, 5)
	share_bar.value = 0.5
	pv.add_child(share_bar)
	share_label = _label(pv, 11, DIM)
	share_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# mini-boss health, under the pill
	boss_box = VBoxContainer.new()
	root.add_child(boss_box)
	boss_box.anchor_left = 0.5
	boss_box.anchor_right = 0.5
	boss_box.offset_top = 82.0
	boss_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_name = _label(boss_box, 15, Color(1.0, 0.78, 0.72))
	boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var bstack := Control.new()
	bstack.custom_minimum_size = Vector2(460, 16)
	bstack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_box.add_child(bstack)
	boss_ghost = _bar(Color(1, 0.92, 0.85, 0.85), Color(0, 0, 0, 0.6))
	boss_bar = _bar(Color(0.86, 0.2, 0.32), Color(0, 0, 0, 0))
	for b in [boss_ghost, boss_bar]:
		b.custom_minimum_size = Vector2(460, 16)
		bstack.add_child(b)
	boss_box.visible = false
	fight_ui.append(pill)
	# campfire prompt, lower middle
	camp_label = _label(root, 21, TEXT)
	camp_label.anchor_right = 1.0
	camp_label.anchor_top = 0.83
	camp_label.anchor_bottom = 0.83
	camp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	camp_label.add_theme_constant_override("outline_size", 8)
	camp_label.visible = false
	_build_dev()
	# banner, upper middle
	banner = _label(root, 34, TEXT)
	banner.anchor_right = 1.0
	banner.anchor_top = 0.3
	banner.anchor_bottom = 0.3
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.add_theme_constant_override("outline_size", 10)
	# power meter above the weapon, ability, power and potion slots, bottom centre
	var bottom := VBoxContainer.new()
	root.add_child(bottom)
	bottom.anchor_left = 0.5
	bottom.anchor_right = 0.5
	bottom.anchor_top = 1.0
	bottom.anchor_bottom = 1.0
	bottom.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.offset_bottom = -14.0
	bottom.add_theme_constant_override("separation", 22)
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fight_ui.append(bottom)
	var mrow := HBoxContainer.new()
	mrow.alignment = BoxContainer.ALIGNMENT_CENTER
	mrow.add_theme_constant_override("separation", 10)
	mrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(mrow)
	meter_word = _label(mrow, 12, GOLD)
	meter_word.custom_minimum_size = Vector2(96, 0)
	meter_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var mstack := Control.new()
	mstack.custom_minimum_size = Vector2(320, 10)
	mstack.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mstack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mrow.add_child(mstack)
	meter_bar = _bar(Color(1.0, 0.76, 0.28), Color(0, 0, 0, 0.6))
	meter_bar.custom_minimum_size = Vector2(320, 10)
	mstack.add_child(meter_bar)
	var tick := ColorRect.new()  # half full = one power
	tick.color = Color(1, 1, 1, 0.55)
	tick.position = Vector2(159, -2)
	tick.size = Vector2(2, 14)
	tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mstack.add_child(tick)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(96, 0)
	mrow.add_child(spacer)
	slots_box = HBoxContainer.new()
	bottom.add_child(slots_box)
	slots_box.alignment = BoxContainer.ALIGNMENT_CENTER
	slots_box.add_theme_constant_override("separation", 14)
	slots_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# tips: a small "H Tips" chip, bottom right; the panel opens above it
	var chip := _panel(PANEL, 10)
	root.add_child(chip)
	chip.anchor_left = 1.0
	chip.anchor_right = 1.0
	chip.anchor_top = 1.0
	chip.anchor_bottom = 1.0
	chip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	chip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	chip.offset_right = -14.0
	chip.offset_bottom = -34.0
	var crow := HBoxContainer.new()
	crow.add_theme_constant_override("separation", 8)
	chip.add_child(crow)
	crow.add_child(_key("H"))
	tips_word = _label(crow, 14, TEXT)
	tips_word.text = "Tips"
	tips = _panel(Color(0.06, 0.07, 0.1, 0.88), 14)
	root.add_child(tips)
	tips.anchor_left = 1.0
	tips.anchor_right = 1.0
	tips.anchor_top = 1.0
	tips.anchor_bottom = 1.0
	tips.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	tips.grow_vertical = Control.GROW_DIRECTION_BEGIN
	tips.offset_right = -14.0
	tips.offset_bottom = -78.0
	tips_box = VBoxContainer.new()
	tips_box.add_theme_constant_override("separation", 5)
	tips.add_child(tips_box)
	tips.visible = false
	# lobby, bottom left
	lobby = _panel(PANEL, 12)
	root.add_child(lobby)
	lobby.anchor_top = 1.0
	lobby.anchor_bottom = 1.0
	lobby.offset_left = 16.0
	lobby.offset_bottom = -124.0  # above the weapon bar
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
	_build_extras()


# ---------------------------------------------------------------- build 16: story, puzzle, choice, ending, loadout, phrases

var story: PanelContainer
var story_title: Label
var story_text: Label
var story_t := 0.0
var puzzle_box: PanelContainer
var puzzle_label: Label
var choice_box: PanelContainer
var choice_label: Label
var choice_btns: Array = []
var ending_box: PanelContainer
var ending_title: Label
var ending_text: Label
var loadout_label: Label
var phrase_box: PanelContainer
var goal_label: Label


func _center_panel(c: Color, top: float) -> PanelContainer:
	var p := _panel(c, 16)
	root.add_child(p)
	p.anchor_left = 0.5
	p.anchor_right = 0.5
	p.anchor_top = top
	p.anchor_bottom = top
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	p.visible = false
	return p


func _build_extras() -> void:
	story = _center_panel(Color(0.04, 0.04, 0.07, 0.8), 0.3)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 8)
	story.add_child(sv)
	story_title = _label(sv, 30, GOLD)
	story_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	story_text = _label(sv, 17, TEXT)
	story_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	story_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story_text.custom_minimum_size = Vector2(620, 0)
	puzzle_box = _center_panel(Color(0.05, 0.08, 0.1, 0.85), 0.72)
	puzzle_label = _label(puzzle_box, 20, TEXT)
	puzzle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	goal_label = _label(root, 20, GOLD)
	goal_label.anchor_left = 0.5
	goal_label.anchor_right = 0.5
	goal_label.anchor_top = 0.14
	goal_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	goal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	goal_label.visible = false
	choice_box = _center_panel(Color(0.05, 0.03, 0.06, 0.9), 0.5)
	choice_box.mouse_filter = Control.MOUSE_FILTER_STOP
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 12)
	choice_box.add_child(cv)
	var ct := _label(cv, 34, GOLD)
	ct.text = "You or Me?"
	ct.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	choice_label = _label(cv, 16, TEXT)
	choice_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	choice_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	choice_label.custom_minimum_size = Vector2(560, 0)
	var row := GridContainer.new()
	row.columns = 2
	row.add_theme_constant_override("h_separation", 12)
	row.add_theme_constant_override("v_separation", 10)
	cv.add_child(row)
	var subs := ["Ash gives his life", "Ana gives her life", "Neither of us dies", "We both go"]
	for k in Combat.PICKS.size():
		var b := Button.new()
		b.text = "%d.  %s\n%s" % [k + 1, Combat.PICKS[k], subs[k]]
		b.custom_minimum_size = Vector2(270, 64)
		b.focus_mode = Control.FOCUS_NONE
		var pk := k
		b.pressed.connect(func(): choose_pressed.emit(pk))
		row.add_child(b)
		choice_btns.append(b)
	ending_box = _center_panel(Color(0.02, 0.02, 0.04, 0.92), 0.5)
	var ev := VBoxContainer.new()
	ev.add_theme_constant_override("separation", 12)
	ending_box.add_child(ev)
	ending_title = _label(ev, 40, GOLD)
	ending_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ending_text = _label(ev, 16, TEXT)
	ending_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ending_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ending_text.custom_minimum_size = Vector2(680, 0)
	loadout_label = _label(root, 16, TEXT)
	loadout_label.anchor_left = 0.5
	loadout_label.anchor_right = 0.5
	loadout_label.anchor_top = 0.62
	loadout_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	loadout_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loadout_label.visible = false
	phrase_box = _center_panel(Color(0.05, 0.06, 0.09, 0.85), 0.6)
	var pl := _label(phrase_box, 18, TEXT)
	var lines := []
	for k in PHRASES.size():
		lines.append("%d  %s" % [k + 1, PHRASES[k]])
	pl.text = "QUICK PHRASE (keep T held)\n" + "\n".join(lines)


## A story card in the middle of the screen (it does not stop the game).
func show_story(head: String, body: String, t := 6.0) -> void:
	story_title.text = head
	story_text.text = body
	story_t = t
	story.visible = true


func show_puzzle(text: String) -> void:
	puzzle_box.visible = text != ""
	puzzle_label.text = text


func show_choice(on: bool, text := "", locked := false) -> void:
	choice_box.visible = on
	choice_label.text = text
	for b in choice_btns:
		b.disabled = locked


func show_ending(head: String, body: String) -> void:
	ending_box.visible = head != ""
	ending_title.text = head
	ending_text.text = body
	if head != "":
		story.visible = false
		choice_box.visible = false
		puzzle_box.visible = false


func show_goal(text: String) -> void:
	goal_label.visible = text != ""
	goal_label.text = text


func show_loadout(text: String) -> void:
	loadout_label.visible = text != ""
	loadout_label.text = text


func show_phrases(on: bool) -> void:
	phrase_box.visible = on


func _tick_extras(delta: float) -> void:
	if story_t > 0.0:
		story_t -= delta
		story.modulate.a = clampf(story_t / 0.6, 0.0, 1.0)
		if story_t <= 0.0:
			story.visible = false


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

func set_slots(weapons: Array, active: int, labels: Dictionary, hero: int, level := 0) -> void:
	for c in slots_box.get_children():
		c.queue_free()
	for j in weapons.size():
		var s := _slot(ICONS[weapons[j]], str(j + 1), labels[weapons[j]], j == active, colors[hero])
		slots_box.add_child(s.root)
	_divider()
	var ab: Array = ABILITY[hero]
	ability = _slot(ICONS[ab[0]], "RMB", ab[1] + " (hold)", false, ab[2])
	ability_held = false
	slots_box.add_child(ability.root)
	hero_i = hero
	guard_bar = _bar(ab[2], Color(0, 0, 0, 0.65))  # the guard's or heal's energy, under its icon
	guard_bar.custom_minimum_size = Vector2(46, 5)
	ability.holder.add_child(guard_bar)
	guard_bar.position = Vector2(4, 50)
	powers.clear()
	for j in 2:
		var key: String = Combat.powers_for(level, hero)[j]
		var p := _slot(ICONS[key], "RF"[j], Combat.POWERS[key].name, false, GOLD)
		p["ready"] = false
		p.img.modulate.a = 0.35
		slots_box.add_child(p.root)
		powers.append(p)
	var bd: Array = BOND[hero]
	bond_tile = _slot(ICONS[bd[0]], "B", bd[1], false, bd[2])
	bond_tile["state"] = ""
	bond_tile.img.modulate.a = 0.3
	slots_box.add_child(bond_tile.root)
	_divider()
	potion = _slot(ICONS.potion, "Q" if hero == 1 else "", "Potion" if hero == 1 else "Potions (Ana)", false, GOLD)
	slots_box.add_child(potion.root)
	_tips(hero, level)


func _divider() -> void:
	var line := ColorRect.new()
	line.color = Color(1, 1, 1, 0.16)
	line.custom_minimum_size = Vector2(2, 52)
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slots_box.add_child(line)


## A slot: a rounded tile with the icon, its key on a keycap in the corner, and a small name below.
func _slot(icon: String, key: String, title: String, on: bool, accent: Color) -> Dictionary:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", _slot_box(on, accent))
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(frame)
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(54, 54)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(holder)
	var img := TextureRect.new()
	img.texture = load(icon)
	img.set_anchors_preset(Control.PRESET_FULL_RECT)
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img.modulate = Color(1, 1, 1, 1.0 if on else 0.7)
	img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(img)
	if key != "":
		var k := _key(key)
		holder.add_child(k)
		k.position = Vector2(-14, -16)
	var count := _label(holder, 15, GOLD)
	count.anchor_left = 1.0
	count.anchor_right = 1.0
	count.anchor_top = 1.0
	count.anchor_bottom = 1.0
	count.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	count.grow_vertical = Control.GROW_DIRECTION_BEGIN
	count.offset_right = 6.0
	count.offset_bottom = 6.0
	var l := _label(v, 12, TEXT if on else DIM)
	l.text = title
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return {"root": v, "frame": frame, "img": img, "count": count, "label": l, "accent": accent, "holder": holder}


func _slot_box(on: bool, accent: Color) -> StyleBoxFlat:
	var b := _box(Color(0.07, 0.08, 0.11, 0.86 if on else 0.6), 14, accent if on else Color(1, 1, 1, 0.12))
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		b.set_content_margin(side, 5)
	if on:
		b.shadow_color = Color(accent, 0.35)
		b.shadow_size = 8
	return b


## A key drawn as a little light keycap.
func _key(text: String) -> PanelContainer:
	var p := PanelContainer.new()
	var b := _box(Color(0.93, 0.93, 0.9, 0.96), 5)
	b.content_margin_left = 6
	b.content_margin_right = 6
	b.content_margin_top = 0
	b.content_margin_bottom = 1
	b.border_color = Color(0.5, 0.5, 0.56)
	b.border_width_bottom = 3
	p.add_theme_stylebox_override("panel", b)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", Color(0.1, 0.1, 0.13))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(l)
	return p


## The tips panel (H): every control and rule for this hero, as keycaps and short lines.
const POWER_TIPS := {"slam": "knocks down everyone near you", "volley": "7 stones rain on where you aim",
	"vines": "holds enemies stunned where you aim (no damage)", "bloom": "a flower circle that heals you both",
	"dash": "charge through everything in your way", "sweep": "a wide arc of laser light in front of you",
	"decoy": "a hologram the enemies chase instead of you", "emp": "a shock wave: drones, shields and suits take double",
	"firewave": "a ring of curse fire all round Ash", "avalanche": "a snowball that bursts where you aim",
	"icewall": "a wall of ice across your aim: blocks them and freezes what touches it", "star": "a shooting star falls where you aim",
	"barrage": "a rain of rockets where you aim", "boulder": "a boulder rolls down a long lane",
	"slowtime": "a bubble where enemies slow right down", "spirit": "a shield that soaks most damage for you both, and a little heal"}

func _tips(hero: int, level := 0) -> void:
	for c in tips_box.get_children():
		c.queue_free()
	var title := _label(tips_box, 16, GOLD)
	title.text = "Playing as %s" % names[hero]
	var rows := [[["W", "A", "S", "D"], "Move"], [["Mouse"], "Aim"], [["LMB"], "Attack with the chosen weapon"]]
	var pw: Array = Combat.powers_for(level, hero)
	var power_rows := [[["R"], "%s: %s" % [Combat.POWERS[pw[0]].name, POWER_TIPS.get(pw[0], "")]],
		[["F"], "%s: %s" % [Combat.POWERS[pw[1]].name, POWER_TIPS.get(pw[1], "")]]]
	if hero == 0:
		rows += [[["1-4", "Wheel"], "Switch weapon (a new one joins in every place)"],
			[["LMB"], "Keep clicking the stick: swing, backhand, then a wide heavy SMASH"],
			[["RMB"], "Hold to guard (3 s): half damage, pulls enemies off Ana"]]
		rows += power_rows
		rows += [[["B"], "Rage (once per level, when Ana is under 20%): hit harder, run faster"],
			[[], "Only Ana drinks potions; they heal you both"]]
	else:
		rows += [[["1-4", "Wheel"], "Switch weapon (a new one joins in every place)"],
			[["RMB"], "Hold near Ash to heal him (4 s, then it refills)"],
			[["Q"], "Drink a healing potion: +%d health for you AND Ash" % int(Combat.POTION_HEAL)],
			[["E"], "Hold beside Ash to revive him: ONE revive per game"],
			[["Arrows"], "Puzzles: stand in the glowing ring and press the arrows shown"]]
		rows += power_rows
		rows += [[["B"], "Diamond shell (once per level, when Ash is under 20%): heals him full"]]
	rows += [[[], "Hits, combos and kills fill the power meter; a power costs half"],
		[[], "Left and right click don't work together"],
		[[], "Bottle over an enemy: it drops a potion for either of you"],
		[[], "Red marks on the ground: an attack is coming. Step out!"],
		[[], "If Ana falls, the stage restarts"],
		[[], "If Ash falls with no revive left: game over, the level starts again"],
		[["Space"], "At the campfire: hold together to hold hands"],
		[[], "Stone skin (statues): only the stick, stones, rockets and the laser crack it"],
		[["T", "1-6"], "Hold T and press a number: a quick phrase to your partner"],
		[["1-4"], "The final choice: answer in secret (you both must pick the same)"],
		[["M", "N", "G"], "Music on/off, sound effects on/off, gore on/off"],
		[["MMB", "Z", "X"], "Turn the camera (drag the middle mouse button); V resets it"],
		[["F1"], "Quality"], [["F3"], "Dev mode: jump to any stage, the boss, the campfire"], [["Esc"], "Quit"]]
	for r in rows:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tips_box.add_child(row)
		var keys := HBoxContainer.new()
		keys.custom_minimum_size = Vector2(112, 0)
		keys.add_theme_constant_override("separation", 4)
		keys.alignment = BoxContainer.ALIGNMENT_END
		keys.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(keys)
		for k in r[0]:
			keys.add_child(_key(k))
		if r[0].is_empty():
			var dot := _label(keys, 14, GOLD)
			dot.text = "•"
		var l := _label(row, 13, TEXT if not r[0].is_empty() else DIM)
		l.text = r[1]


func toggle_tips() -> void:
	tips.visible = not tips.visible
	tips_word.text = "Hide tips" if tips.visible else "Tips"


## Light up the right-click slot while it is held.
func set_ability(on: bool) -> void:
	if ability.is_empty() or on == ability_held:
		return
	ability_held = on
	ability.frame.add_theme_stylebox_override("panel", _slot_box(on, ability.accent))
	ability.img.modulate.a = 1.0 if on else 0.7


var boss_title := "THE GARDENER BRUTE"


## The mini-boss bar: frac < 0 hides it.
func set_boss(frac: float, delta: float) -> void:
	boss_box.visible = frac >= 0.0
	if frac < 0.0:
		boss_ghost_v = 1.0
		return
	boss_bar.value = frac
	boss_ghost_v = move_toward(boss_ghost_v, frac, delta * 0.25) if boss_ghost_v > frac else frac
	boss_ghost.value = boss_ghost_v
	boss_name.text = boss_title + ("   ENRAGED" if frac < 0.4 else "")


## The campfire hides the fight HUD and shows one prompt line instead.
func set_camp(on: bool, text := "") -> void:
	for n in fight_ui:
		n.visible = not on
	camp_label.visible = on
	camp_label.text = text
	if on:
		boss_box.visible = false


func say(text: String, t: float) -> void:
	banner.text = text
	banner_t = t


func hurt() -> void:
	hurt_t = 0.45


func update(snap: Array, me: int, max_hp: Array, delta: float, quality: String) -> void:
	_tick_extras(delta)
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
		if i == 0 and snap.size() > 27:
			c.name.text += "   ·  %s" % ("1 revive" if int(snap[27]) > 0 else "no revive")
		c.mat.set_shader_parameter("grey", 1.0 if down else 0.0)
	var st: int = int(snap[13]) if snap.size() > 14 else 0
	var waves: int = int(snap[14]) if snap.size() > 14 else 1
	var sts: Array = Combat.LEVELS[int(snap[31]) if snap.size() > 31 else 0].stages
	st = mini(st, sts.size() - 1)
	stage_label.text = "STAGE %d / %d  ·  %s" % [st + 1, sts.size(), String(sts[st].name).to_upper()]
	wave_label.text = "Wave %d / %d  ·  %d defeated" % [clampi(int(snap[1]) + 1, 1, waves), waves, int(snap[10])]
	var total := float(snap[11]) + float(snap[12])
	share_v = lerpf(share_v, float(snap[11]) / total if total > 1.0 else 0.5, minf(1.0, delta * 3.0))
	share_bar.value = share_v
	share_label.text = "TEAM SHARE   %s %d%%  ·  %s %d%%" % [names[0], roundi(share_v * 100.0), names[1], 100 - roundi(share_v * 100.0)]
	var m: float = float(snap[17 + me]) if snap.size() > 18 else 0.0
	meter_bar.value = m / Combat.METER_MAX
	meter_word.text = "POWER  READY" if m >= 50.0 else "POWER"
	for p in powers:
		var ready := m >= 50.0
		if ready != p.ready:
			p.ready = ready
			p.frame.add_theme_stylebox_override("panel", _slot_box(ready, p.accent))
			p.img.modulate.a = 1.0 if ready else 0.35
	if guard_bar and snap.size() > 26:
		var k := 19 if me == 0 else 25
		guard_bar.value = float(snap[k])
		guard_bar.modulate = Color(1, 0.45, 0.4) if bool(snap[k + 1]) else Color.WHITE
	if not bond_tile.is_empty() and snap.size() > 24:
		var mate_hp := float(snap[3 + (1 - me)])
		var bst: String = "used" if bool(snap[23 + me]) else ("ready" if mate_hp < max_hp[1 - me] * Combat.BOND_BELOW \
			and not bool(snap[5 + me]) and not bool(snap[6 - me]) else "wait")
		if bst != bond_tile.state:
			bond_tile.state = bst
			bond_tile.frame.add_theme_stylebox_override("panel", _slot_box(bst == "ready", bond_tile.accent))
			bond_tile.label.text = "Used" if bst == "used" else BOND[me][1]
		bond_tile.img.modulate.a = (0.75 + 0.25 * sin(Time.get_ticks_msec() / 120.0)) if bst == "ready" else (0.15 if bst == "used" else 0.3)
	if not potion.is_empty():
		var n := int(snap[2])
		potion.count.text = "x%d" % n
		potion.img.modulate.a = 1.0 if n > 0 else 0.35


## The title screen: pick where to start (levels open up as you clear them), then play solo, or Host / Join
## in the lobby box, which stays on top. With a partner, the host's pick decides.
func build_title(furthest: int, level_names: Array) -> void:
	title = Control.new()
	title.set_anchors_preset(Control.PRESET_FULL_RECT)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(title)
	root.move_child(title, lobby.get_index())  # under the lobby box, over the rest
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.03, 0.03, 0.07, 0.62)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_child(shade)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	title.add_child(box)
	var big := _label(box, 76, GOLD)
	big.text = "You or Me?"
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	big.add_theme_constant_override("outline_size", 14)
	big.add_theme_color_override("font_outline_color", Color(0.12, 0.05, 0.1))
	var sub := _label(box, 17, DIM)
	sub.text = "Ash and Ana, together to the end"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var pick := _label(box, 14, TEXT)
	pick.text = "WHERE TO START"
	pick.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	title_pick = furthest
	title_btns.clear()
	for l in level_names.size():
		var b := Button.new()
		b.text = ("%d.  %s" % [l + 1, level_names[l]]) if l <= furthest else "%d.  Locked" % (l + 1)
		b.disabled = l > furthest
		b.custom_minimum_size = Vector2(180, 44)
		b.pressed.connect(func(): title_pick = l; _title_marks())
		row.add_child(b)
		title_btns.append(b)
	_title_marks()
	var go := Button.new()
	go.text = "Play solo"
	go.custom_minimum_size = Vector2(200, 48)
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	go.add_theme_font_size_override("font_size", 20)
	go.pressed.connect(func(): start_pressed.emit(title_pick))
	box.add_child(go)
	var how := _label(box, 14, DIM)
	how.text = "Together: press Host (bottom left) and send the code to your partner, or type their code and Join.\nM turns the music on or off."
	how.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for n in fight_ui:
		n.visible = false


func _title_marks() -> void:
	for l in title_btns.size():
		var on: bool = l == title_pick
		title_btns[l].add_theme_stylebox_override("normal", _box(Color(0.55, 0.38, 0.12, 0.95) if on else Color(0.1, 0.11, 0.15, 0.9), 10,
			GOLD if on else Color(0, 0, 0, 0)))


func hide_title() -> void:
	if title != null:
		title.queue_free()
		title = null
		for n in fight_ui:
			n.visible = true


func over_lobby(pos: Vector2) -> bool:
	return lobby.get_global_rect().grow(6).has_point(pos) or (dev_panel.visible and dev_panel.get_global_rect().grow(6).has_point(pos))


## The dev panel: jump to any stage, the boss or the campfire, and a few cheats. F3 shows it.
func _build_dev() -> void:
	dev_panel = _panel(Color(0.12, 0.05, 0.08, 0.85), 12)
	root.add_child(dev_panel)
	dev_panel.offset_left = 16.0
	dev_panel.anchor_top = 0.18
	dev_panel.anchor_bottom = 0.18
	var box := VBoxContainer.new()
	dev_panel.add_child(box)
	var title := _label(box, 14, GOLD)
	title.text = "DEV MODE  (F3 to hide)\nstage buttons: the current level"
	var grid := GridContainer.new()
	grid.columns = 2
	box.add_child(grid)
	for b in DEV_BUTTONS:
		var btn := Button.new()
		btn.text = b[0]
		btn.focus_mode = Control.FOCUS_NONE  # Space must stay "hold hands", not press a button
		btn.custom_minimum_size = Vector2(118, 0)
		var cmd: String = b[1]
		btn.pressed.connect(func(): dev_pressed.emit(cmd))
		grid.add_child(btn)
	dev_panel.visible = false


func toggle_dev() -> void:
	dev_panel.visible = not dev_panel.visible
