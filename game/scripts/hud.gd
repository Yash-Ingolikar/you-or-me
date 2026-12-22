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
	["Manali", "manali"], ["Hampi", "hampi"], ["Final choice", "choice"], ["Solve puzzle", "puzzle"],
	["Cave trap", "trap"], ["Boss drops", "loot"]]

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
const CREAM := Color(0.99, 0.96, 0.89, 0.97)  # build 18: story-card panels (room, title, pause)
const INK := Color(0.33, 0.22, 0.14)          # brown text on cream
const INK_DIM := Color(0.5, 0.4, 0.31)
const BRASS := Color(0.8, 0.62, 0.32)         # their gold borders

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
var tips_hid_pack := false
var banner: Label
var banner_t := 0.0
var slots_box: HBoxContainer
var fps_label: Label
var vignette: ColorRect
var hurt_t := 0.0
var code_edit: LineEdit
var lobby_status: Label
var colors: Array
var fight_ui: Array = []     # hidden at the campfire
var fight_bar: Control       # build 24: the weapon and power bar (hidden for a ghost)
var ghost_on := false
var ghost_card: PanelContainer
var ghost_name: Label
var ghost_line: Label
var camp_label: Label
var dev_panel: PanelContainer
var names: Array
var share_bar: ProgressBar  # this level's team share: Ash's part fills from the left, Ana's is the rest
var share_label: Label
var share_v := 0.5
var title: Control
var title_pick := 0
var hero_pick := 0           # build 18: who this player will be (Ash 0, Ana 1), picked on the title or room screen
var pick_cards: Array = []
var bubbles: Array = []
var loadout_sub: Label
var host_body: Label
var room_host_btn: Button
var room_join_btn: Button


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
	var pill := _story_panel(18)  # build 18: the cream story-card look of Yash's reference pictures
	root.add_child(pill)
	pill.anchor_left = 0.5
	pill.anchor_right = 0.5
	pill.offset_top = 14.0
	pill.grow_horizontal = Control.GROW_DIRECTION_BOTH
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 0)
	pill.add_child(pv)
	stage_label = _label(pv, 12, Color(0.62, 0.38, 0.12))
	stage_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wave_label = _label(pv, 17, INK)
	wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	share_bar = _bar(colors[0], colors[1])
	share_bar.custom_minimum_size = Vector2(250, 5)
	share_bar.value = 0.5
	pv.add_child(share_bar)
	share_label = _label(pv, 11, INK_DIM)
	share_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# mini-boss health, under the pill
	boss_box = VBoxContainer.new()
	root.add_child(boss_box)
	boss_box.anchor_left = 0.5
	boss_box.anchor_right = 0.5
	boss_box.offset_top = 120.0  # under the pill (stage, wave, team share)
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
	fight_bar = bottom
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
	meter_row = mrow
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
	var tray := _story_panel(18)  # build 18: the slots sit on a cream tray
	tray.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bottom.add_child(tray)
	slots_box = HBoxContainer.new()
	tray.add_child(slots_box)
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
	var tb := Storybook.box(Color(1.0, 0.97, 0.9, 0.97), 18, Color(0.8, 0.62, 0.36), 2)  # build 20: a storybook page
	for k in [SIDE_LEFT, SIDE_RIGHT]:
		tb.set_content_margin(k, 22)
	for k in [SIDE_TOP, SIDE_BOTTOM]:
		tb.set_content_margin(k, 14)
	tb.shadow_color = Color(0, 0, 0, 0.35)
	tb.shadow_size = 14
	tips.add_theme_stylebox_override("panel", tb)
	root.add_child(tips)
	tips.anchor_left = 1.0
	tips.anchor_right = 1.0
	tips.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	tips.grow_vertical = Control.GROW_DIRECTION_END
	tips.offset_right = -14.0
	tips.offset_top = 126.0  # build 19: under Ana's card, growing down, clear of the weapon tray
	tips_box = VBoxContainer.new()
	tips_box.add_theme_constant_override("separation", 5)
	tips.add_child(tips_box)
	tips.visible = false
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
	_build_loadout()
	_build_bubbles()
	_build_choice()
	_build_cards()
	_build_room()
	_build_pause()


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
	# build 19: the story card is a cream page with a brass edge, a terracotta title and a gold rule under it
	var stb := _box(Color(CREAM, 0.95), 18, Color(BRASS, 0.9))
	stb.content_margin_left = 30
	stb.content_margin_right = 30
	stb.content_margin_top = 14
	stb.content_margin_bottom = 16
	stb.shadow_color = Color(0, 0, 0, 0.35)
	stb.shadow_size = 12
	story.add_theme_stylebox_override("panel", stb)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 8)
	story.add_child(sv)
	story_title = _label(sv, 29, Color(0.6, 0.24, 0.1))
	story_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var rule := Gradient.new()
	rule.colors = PackedColorArray([Color(BRASS, 0.0), BRASS, Color(BRASS, 0.0)])
	rule.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	var rt := GradientTexture2D.new()
	rt.gradient = rule
	rt.width = 128
	rt.height = 2
	var rr := TextureRect.new()
	rr.texture = rt
	rr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rr.stretch_mode = TextureRect.STRETCH_SCALE
	rr.custom_minimum_size = Vector2(260, 2)
	rr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sv.add_child(rr)
	story_text = _label(sv, 18, INK)
	story_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	story_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story_text.custom_minimum_size = Vector2(620, 0)
	puzzle_box = _center_panel(Color(0.05, 0.08, 0.1, 0.85), 0.72)
	puzzle_box.add_theme_stylebox_override("panel", _box(Color(CREAM, 0.94), 16, Color(0.3, 0.75, 0.5, 0.9)))
	puzzle_label = _label(puzzle_box, 20, INK)
	puzzle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	goal_label = _label(root, 20, GOLD)
	goal_label.anchor_left = 0.5
	goal_label.anchor_right = 0.5
	goal_label.offset_top = 168.0  # under the boss bar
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
	var subs := ["Ana gives her life", "Ash gives his life", "Neither of us dies", "We both go"]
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
func show_story(head: String, body: String, t := 6.0, y := 0.36) -> void:
	if ribbon_t > 0.3 and head != "":  # build 19: one card at a time; the ribbon comes back after the story
		ribbon_next = [ribbon_args[0], ribbon_args[1], ribbon_t, ribbon_args[2]]
		ribbon_t = 0.0
	story.anchor_top = y  # build 18: lower down when the boss bar and goal line are showing
	story.anchor_bottom = y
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
		choice_ui.visible = false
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
	_tick_cut(delta)
	_tick_reveal(delta)
	_tick_cards(delta)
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


func _story_panel(radius: int) -> PanelContainer:
	var p := PanelContainer.new()
	var b := _box(Color(CREAM, 0.9), radius, Color(BRASS, 0.8))
	b.shadow_color = Color(0, 0, 0, 0.22)
	b.shadow_size = 6
	p.add_theme_stylebox_override("panel", b)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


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
	l.add_theme_constant_override("outline_size", 5 if c.get_luminance() > 0.45 else 0)  # dark ink on cream: no outline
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
	var card := _story_panel(16)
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
	var name_l := _label(top, 18, INK)
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var hp_l := _label(top, 14, INK_DIM)
	var stack := Control.new()
	stack.custom_minimum_size = Vector2(230, 14)
	info.add_child(stack)
	var ghost := _bar(Color(1, 0.95, 0.8, 0.95), Color(0.3, 0.2, 0.12, 0.28))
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
	return {"panel": card, "portrait": portrait, "mat": mat, "bar": bar, "ghost": ghost, "hp": hp_l, "name": name_l,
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
	villain_tiles.clear()
	meter_row.visible = true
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
	line.color = Color(BRASS, 0.45)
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
	var l := _label(v, 12, INK if on else INK_DIM)
	l.text = title
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return {"root": v, "frame": frame, "img": img, "count": count, "label": l, "accent": accent, "holder": holder}


func _slot_box(on: bool, accent: Color) -> StyleBoxFlat:
	var b := _box(Color(1, 1, 1, 0.95) if on else Color(0.96, 0.92, 0.84, 0.9), 14, accent if on else Color(BRASS, 0.35))
	if on:
		b.set_border_width_all(3)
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
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	tips_box.add_child(head)
	Storybook.label(head, "Controls and tips", 26, Storybook.INK, Storybook.serif())
	var who := Storybook.label(head, "playing as %s" % names[hero], 17, colors[hero].darkened(0.25), Storybook.serif(false, true))
	who.size_flags_vertical = Control.SIZE_SHRINK_END
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	Storybook.keycap(head, "H", 12, false)
	Storybook.label(head, "close", 14, Storybook.INK_DIM).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var rows := [[["W", "A", "S", "D"], "Move"], [["Mouse"], "Aim"], [["LMB"], "Attack with the chosen weapon"]]
	var pw: Array = Combat.powers_for(level, hero)
	var power_rows := [[["R"], "%s: %s" % [Combat.POWERS[pw[0]].name, POWER_TIPS.get(pw[0], "")]],
		[["F"], "%s: %s" % [Combat.POWERS[pw[1]].name, POWER_TIPS.get(pw[1], "")]]]
	if hero == 0:
		rows += [[["1-3", "Wheel"], "Switch weapon (a new one joins in every place)"],
			[["LMB"], "Keep clicking the stick: swing, backhand, then a wide heavy SMASH"],
			[["RMB"], "Hold to guard (3 s): half damage, pulls enemies off Ana"]]
		rows += power_rows
		rows += [[["B"], "Rage (once per level, when Ana is under 20%): hit harder, run faster"],
			[[], "Only Ana drinks potions; they heal you both"]]
	else:
		rows += [[["1-3", "Wheel"], "Switch weapon (a new one joins in every place)"],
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
		[["F1"], "Quality"], [["Esc"], "Pause: resume, room, main menu or quit"]]
	# build 19: two columns (keys on the left, the rules on the right), so it fits a 720p screen too
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 26)
	cols.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tips_box.add_child(cols)
	var col_keys := VBoxContainer.new()
	var col_rules := VBoxContainer.new()
	for col in [col_keys, col_rules]:
		col.add_theme_constant_override("separation", 5)
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cols.add_child(col)
		Storybook.divider(col, "KEYS" if col == col_keys else "GOOD TO KNOW", 330)
	for r in rows:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		(col_keys if not r[0].is_empty() else col_rules).add_child(row)
		var keys := HBoxContainer.new()
		keys.custom_minimum_size = Vector2(112 if not r[0].is_empty() else 10, 0)
		keys.add_theme_constant_override("separation", 4)
		keys.alignment = BoxContainer.ALIGNMENT_END
		keys.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(keys)
		for k in r[0]:
			keys.add_child(_key(k))
		if r[0].is_empty():
			var dot := _label(keys, 14, Color(0.78, 0.45, 0.2))
			dot.text = "•"
		var l := _label(row, 13, Storybook.INK if not r[0].is_empty() else Storybook.INK_DIM)
		l.text = r[1] if not r[0].is_empty() else _wrap(r[1], 44)


func toggle_tips() -> void:
	tips.visible = not tips.visible
	if tips.visible:  # build 19: tips sit on top of everything; the campfire's pack list steps aside meanwhile
		tips.move_to_front()
	if loadout_box.visible or tips_hid_pack:
		loadout_box.visible = not tips.visible
		tips_hid_pack = tips.visible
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
	boss_box.visible = frac >= 0.0 and not choice_ui.visible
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
	camp_label.visible = false  # build 19: the campfire card (set_camp_card) instead of a plain line
	camp_label.text = text
	if on:
		boss_box.visible = false
	else:
		camp_card.visible = false


func _old_say(text: String, t: float) -> void:  # build 19: say() is the cream note now (see the end of the file)
	banner.text = text
	banner_t = t


func hurt() -> void:
	hurt_t = 0.45


func update(snap: Array, me: int, max_hp: Array, delta: float, quality: String) -> void:
	if ghost_on and fight_bar != null and fight_bar.visible:  # build 24: other screens turn the bar back on; a ghost keeps it off
		fight_bar.visible = false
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


## The title screen: play solo, or play together (the room screen). A new story starts in Cubbon Park.
func build_title(furthest: int, level_names: Array) -> void:
	# Build 20: the storybook title from Yash's reference picture: a lighter veil over the park, the title
	# in gradient serif words with blossom sprigs, the hero card, and key hints along the bottom.
	title = Control.new()
	title.set_anchors_preset(Control.PRESET_FULL_RECT)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(title)
	root.move_child(title, room.get_index())  # under the room and pause screens, over the rest
	_grad_rect(title, [Color(0.05, 0.04, 0.1, 0.42), Color(0.05, 0.04, 0.1, 0.08), Color(0.05, 0.04, 0.1, 0.08), Color(0.04, 0.03, 0.06, 0.5)],
		[0.0, 0.3, 0.62, 1.0])
	_vertical(title.get_child(title.get_child_count() - 1))
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 10)
	box.offset_top = -40.0
	title.add_child(box)
	box.add_child(_title_words(118))
	var sub := Storybook.label(box, "Ash and Ana, together to the end", 26, Color(1, 0.98, 0.95), Storybook.serif(false))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	sub.add_theme_constant_override("shadow_outline_size", 6)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 14)
	box.add_child(gap)
	title_pick = 0  # a new story always starts in Cubbon Park (dev mode, F3, can jump to any level)
	var cv := _ornate_card(box, Vector2(660, 0))
	var who := Storybook.label(cv, "Who will you be?", 26, Storybook.INK, Storybook.serif())
	who.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hero_picker(cv)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	cv.add_child(row)
	_icon_pill(row, "Play solo", func(): start_pressed.emit(0), 290.0, Color(0.97, 0.8, 0.4), "leaf")
	_icon_pill(row, "Play together", func(): room_pressed.emit(), 290.0, Color(0.5, 0.74, 0.96), "rings")
	_refresh_picks()
	var hints := Storybook.key_hints(title, [["Esc", "Pause"], ["M", "Music"], ["H", "Controls"]])
	hints.anchor_left = 0.5
	hints.anchor_right = 0.5
	hints.anchor_top = 1.0
	hints.anchor_bottom = 1.0
	hints.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hints.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hints.offset_bottom = -34.0
	for n in fight_ui:
		n.visible = false
	for c in cards:  # the hero cards and the tips chip wait for the game to start
		c.panel.visible = false
	tips_word.get_parent().get_parent().visible = false


## "You or Me?": two gradient words (blue for him, pink for her), a small gold "or", a sparkle and sprigs.
func _title_words(px: int) -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sprig_l := Storybook.ornament(row, "sprig", Vector2(px * 0.8, px * 0.8), true)
	sprig_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Storybook.gradient_word(row, "You", px, Color(0.93, 0.98, 1.0), Color(0.36, 0.62, 0.96), Storybook.serif())
	var mid := VBoxContainer.new()
	mid.add_theme_constant_override("separation", 0)
	mid.alignment = BoxContainer.ALIGNMENT_END
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(mid)
	var sp := Storybook.ornament(mid, "sparkle", Vector2(px * 0.26, px * 0.26))
	sp.size_flags_horizontal = Control.SIZE_SHRINK_END
	var orw := Storybook.gradient_word(mid, "or", int(px * 0.5), Color(1.0, 0.9, 0.55), Color(0.86, 0.6, 0.2), Storybook.serif(true, true),
		Color(1, 1, 1, 0.85), 7)
	orw.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var pad := Control.new()
	pad.custom_minimum_size = Vector2(0, px * 0.12)
	mid.add_child(pad)
	Storybook.gradient_word(row, "Me?", px, Color(1.0, 0.92, 0.95), Color(0.93, 0.44, 0.6), Storybook.serif())
	var sprig_r := Storybook.ornament(row, "sprig", Vector2(px * 0.8, px * 0.8))
	sprig_r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return row


## A cream card with a brass double edge and blossom sprigs on two corners. Returns its content box.
func _ornate_card(parent: Node, min_size: Vector2, sep := 14, corners := true, arch := 22) -> VBoxContainer:
	var holder := MarginContainer.new()
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(holder)
	var outer := PanelContainer.new()
	var ob := Storybook.box(Color(1.0, 0.97, 0.9, 0.97), 22, Color(0.8, 0.62, 0.36), 2)
	ob.corner_radius_top_left = arch  # a big radius makes the arched top of the room card
	ob.corner_radius_top_right = arch
	ob.corner_detail = 16
	for k in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		ob.set_content_margin(k, 7)
	ob.shadow_color = Color(0, 0, 0, 0.35)
	ob.shadow_size = 22
	ob.shadow_offset = Vector2(0, 6)
	outer.add_theme_stylebox_override("panel", ob)
	outer.custom_minimum_size = min_size
	holder.add_child(outer)
	var inner := PanelContainer.new()
	var ib := Storybook.box(Color(1, 1, 1, 0), 17, Color(0.8, 0.62, 0.36, 0.5), 1)
	ib.corner_radius_top_left = maxi(17, arch - 6)
	ib.corner_radius_top_right = maxi(17, arch - 6)
	ib.corner_detail = 16
	for k in [SIDE_LEFT, SIDE_RIGHT]:
		ib.set_content_margin(k, 24)
	for k in [SIDE_TOP, SIDE_BOTTOM]:
		ib.set_content_margin(k, 18)
	inner.add_theme_stylebox_override("panel", ib)
	outer.add_child(inner)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	inner.add_child(v)
	if corners:
		var deco := Control.new()  # sprigs over the top-left and bottom-right corners
		deco.mouse_filter = Control.MOUSE_FILTER_IGNORE
		deco.set_anchors_preset(Control.PRESET_FULL_RECT)
		holder.add_child(deco)
		var a := Storybook.ornament(deco, "sprig", Vector2(70, 70), true)
		a.position = Vector2(-26, -30)
		a.rotation = -0.5
		var b := Storybook.ornament(deco, "sprig", Vector2(70, 70))
		b.anchor_left = 1.0
		b.anchor_top = 1.0
		b.anchor_right = 1.0
		b.anchor_bottom = 1.0
		b.offset_left = -44.0
		b.offset_top = -44.0
		b.offset_right = 26.0
		b.offset_bottom = 26.0
		b.rotation = 2.6
		b.pivot_offset = Vector2(35, 35)
	return v


## A story-card pill with a small drawn icon before its words.
func _icon_pill(parent: Node, text: String, cb: Callable, w: float, c: Color, icon: String, h := 58.0, fs := 24) -> Button:
	var b := _pill(parent, text, cb, w, c)
	b.custom_minimum_size.y = h
	b.add_theme_font_size_override("font_size", fs)
	for st in ["normal", "hover", "pressed", "disabled"]:
		var bx: StyleBoxFlat = b.get_theme_stylebox(st).duplicate()
		bx.set_corner_radius_all(int(h * 0.5))
		bx.border_color = c.darkened(0.25)
		bx.border_width_bottom = 3
		bx.shadow_color = Color(c.darkened(0.4), 0.35)
		bx.shadow_size = 6
		bx.shadow_offset = Vector2(0, 3)
		b.add_theme_stylebox_override(st, bx)
	var isz := Vector2(30, 22) if icon == "rings" else (Vector2(28, 22) if icon == "plane" else Vector2(22, 22))
	var o := Storybook.ornament(b, icon, isz)
	o.anchor_left = 0.5
	o.anchor_right = 0.5
	o.anchor_top = 0.5
	o.anchor_bottom = 0.5
	b.set_meta("icon", o)
	_place_icon(b)
	return b


## Keeps a pill's icon just before its words (call again after the words change).
func _place_icon(b: Button) -> void:
	if not b.has_meta("icon"):
		return
	var o: Control = b.get_meta("icon")
	var isz := o.custom_minimum_size
	var tw := b.get_theme_font("font").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x
	o.offset_left = -tw * 0.5 - isz.x - 10.0
	o.offset_top = -isz.y * 0.5
	o.offset_right = o.offset_left + isz.x
	o.offset_bottom = o.offset_top + isz.y


func hide_title() -> void:
	if title != null:
		title.queue_free()
		title = null
		for n in fight_ui:
			n.visible = true
		for c in cards:
			c.panel.visible = true
		tips_word.get_parent().get_parent().visible = true


func over_lobby(pos: Vector2) -> bool:
	if room.visible or pause_box.visible or (choice_ui.visible and choice_ui.modulate.a > 0.0):
		return true
	for c in [dev_panel, loadout_box, tips]:
		if c.visible and c.get_global_rect().grow(6).has_point(pos):
			return true
	return false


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


## Build 24 (Yash): a ghost can't fight, so its weapons and powers give way to a small card: rest in peace.
func set_ghost(on: bool, who: String, partner: String) -> void:
	ghost_on = on
	if on and ghost_card == null:
		ghost_card = _story_panel(16)
		root.add_child(ghost_card)
		ghost_card.anchor_left = 0.5
		ghost_card.anchor_right = 0.5
		ghost_card.anchor_top = 1.0
		ghost_card.anchor_bottom = 1.0
		ghost_card.grow_horizontal = Control.GROW_DIRECTION_BOTH
		ghost_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
		ghost_card.offset_bottom = -22.0
		ghost_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 2)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ghost_card.add_child(box)
		Storybook.ornament(box, "stars", Vector2(64, 22)).size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var rip := _label(box, 14, BRASS)
		rip.text = "R . I . P"
		_spaced(rip, 6)
		ghost_name = Storybook.label(box, "", 30, INK, Storybook.serif())
		ghost_line = _label(box, 15, INK_DIM)
		for l in [rip, ghost_name, ghost_line]:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if ghost_card != null:
		ghost_card.visible = on
		if on:
			ghost_name.text = who
			ghost_line.text = "Your light stays beside %s. Float with W A S D and watch over %s." % [partner,
				"her" if partner == "Ana" else "him"]
	if fight_bar != null:
		fight_bar.visible = not on


func toggle_dev() -> void:
	dev_panel.visible = not dev_panel.visible


## Build 23 (Yash): F3 asks for the dev password first. Enter tries it, Esc closes.
signal dev_password(word: String)
var dev_ask: PanelContainer
var dev_field: LineEdit

func ask_dev_password() -> void:
	if dev_ask == null:
		dev_ask = _story_panel(14)
		root.add_child(dev_ask)
		dev_ask.set_anchors_preset(Control.PRESET_CENTER)
		dev_ask.custom_minimum_size = Vector2(340, 0)
		dev_ask.position = Vector2(-170, -60)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 10)
		dev_ask.add_child(box)
		var t := _label(box, 20, INK)
		t.text = "Dev password"
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dev_field = LineEdit.new()
		dev_field.secret = true
		dev_field.alignment = HORIZONTAL_ALIGNMENT_CENTER
		dev_field.add_theme_font_size_override("font_size", 22)
		box.add_child(dev_field)
		var foot := _label(box, 13, INK_DIM)
		foot.text = "Enter to unlock    ·    Esc to close"
		foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dev_field.text_submitted.connect(func(w: String) -> void:
			close_dev_password()
			dev_password.emit(w))
		dev_field.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
				close_dev_password()
				dev_field.accept_event())
	dev_field.text = ""
	dev_ask.visible = true
	dev_field.grab_focus()


func close_dev_password() -> void:
	if dev_ask != null:
		dev_ask.visible = false
		dev_field.release_focus()


func dev_typing() -> bool:
	return dev_ask != null and dev_ask.visible


# ---------------------------------------------------------------- build 17: pause, room, campfire loadout, choice, Kylian

signal resume_pressed
signal menu_pressed
signal quit_pressed
signal room_pressed
signal room_closed
signal loadout_toggled(weapon: String)

const CHOICE_SUBS := ["Ana gives her life", "Ash gives his life", "Neither of us dies", "We both go"]
const CHOICE_ICON := [[0, 1], [0, 1], [0, 1], [0, 1]]   # build 24: both faces on every card; the one who would die is grey
const CHOICE_DIES := [[1], [0], [], [0, 1]]   # build 24 (Yash): "He stays" = Ana dies, "She stays" = Ash dies
const VILLAIN_ICONS := {"hurl": "boulder", "slam": "slam", "charge": "dash", "puppets": "decoy", "skin": "shell"}

var pause_box: Control
var pause_note: Label
var room: Control
var room_code: Label
var room_copy: Button
var loadout_box: PanelContainer
var loadout_row: VBoxContainer
var loadout_head: Label
var choice_ui: Control
var choice_cards: Array = []
var choice_chips: Array = []
var choice_bars: Array = []
var choice_title: Control
var choice_sub: Label
var reveal_box: PanelContainer
var reveal_row: HBoxContainer
var reveal_head: Label
var reveal_t := 0.0
var choice_t := 0.0
var my_pick := -1
var villain_tiles: Array = []
var meter_row: HBoxContainer


func _shade(a: float) -> ColorRect:
	var s := ColorRect.new()
	s.set_anchors_preset(Control.PRESET_FULL_RECT)
	s.color = Color(0.02, 0.02, 0.05, a)
	s.mouse_filter = Control.MOUSE_FILTER_STOP
	return s


func _full() -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.visible = false
	root.add_child(c)
	return c


func _centered(parent: Control, c: Color, border := Color(0, 0, 0, 0)) -> PanelContainer:
	var p := PanelContainer.new()
	var b := _box(c, 18, border)
	for side in [SIDE_LEFT, SIDE_RIGHT]:
		b.set_content_margin(side, 34)
	for side in [SIDE_TOP, SIDE_BOTTOM]:
		b.set_content_margin(side, 24)
	b.shadow_color = Color(0, 0, 0, 0.5)
	b.shadow_size = 18
	p.add_theme_stylebox_override("panel", b)
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	parent.add_child(p)
	return p


func _big_button(parent: Node, text: String, cb: Callable, w := 260.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(w, 46)
	b.add_theme_font_size_override("font_size", 19)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


## Esc: the game stops (for both players when you play together) and this menu opens.
func _build_pause() -> void:
	# Build 20: the storybook card (Yash's reference for this screen did not arrive; same look as the title and room).
	pause_box = _full()
	pause_box.add_child(_shade(0.45))
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pause_box.add_child(center)
	var v := _ornate_card(center, Vector2(480, 0), 10, true, 60)
	var rings := Storybook.ornament(v, "rings", Vector2(52, 30))
	rings.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var t := Storybook.label(v, "Paused", 52, Storybook.INK, Storybook.serif())
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_note = Storybook.label(v, "", 17, Storybook.INK_DIM, Storybook.serif(false, true))
	pause_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pause_note.custom_minimum_size = Vector2(400, 0)
	Storybook.divider(v, "THE STORY WAITS FOR YOU", 400)
	for b in [["Resume", func(): resume_pressed.emit(), Color(0.97, 0.8, 0.4), "dot"],
			["Play together", func(): room_pressed.emit(), Color(0.5, 0.74, 0.96), "rings"],
			["Controls and tips", func(): toggle_tips(), Color(1, 1, 1, 0.85), "leaf"],
			["Main menu", func(): menu_pressed.emit(), Color(1, 1, 1, 0.85), "pin"],
			["Quit game", func(): quit_pressed.emit(), Color(0.98, 0.78, 0.8), "sparkle"]]:
		var pb := _icon_pill(v, b[0], b[1], 380.0, b[2], b[3], 50.0, 21)
		pb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var hints := Storybook.key_hints(pause_box, [["Esc", "Resume"], ["H", "Controls"], ["M", "Music"]])
	hints.anchor_left = 0.5
	hints.anchor_right = 0.5
	hints.anchor_top = 1.0
	hints.anchor_bottom = 1.0
	hints.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hints.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hints.offset_bottom = -34.0


func show_pause(on: bool, note := "") -> void:
	pause_box.visible = on
	pause_note.text = note


## Play together: one of you lights a lantern (hosts, plays Ash), the other follows its light (joins, plays Ana).
func _build_room() -> void:
	# Build 20: "Walk together" after Yash's reference picture: an arched storybook card, the two rings,
	# step 1 (who you are) and step 2 (a lantern card to start a room, a paper-plane card to join).
	room = _full()
	room.add_child(_shade(0.32))
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	room.add_child(center)
	var v := _ornate_card(center, Vector2(860, 0), 6, true, 110)
	var rings := Storybook.ornament(v, "rings", Vector2(56, 32))
	rings.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var t := Storybook.label(v, "Walk together", 44, Storybook.INK, Storybook.serif())
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var s := Storybook.label(v, "Miles apart, side by side. One of you lights a lantern,\nthe other follows its light.", 17,
		Storybook.INK_DIM, Storybook.serif(false, true))
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Storybook.divider(v, "1  ·  WHO WILL YOU BE?", 760)
	_hero_picker(v)
	var hint := Storybook.label(v, "Host picks first  ·  your partner automatically becomes the other hero", 14, Storybook.INK_DIM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Storybook.divider(v, "2  ·  START A ROOM, OR JOIN YOUR PARTNER'S", 760)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	for side in 2:
		var card := PanelContainer.new()
		var cb := Storybook.box(Color(1.0, 0.95, 0.83, 0.95) if side == 0 else Color(0.87, 0.93, 1.0, 0.95), 16,
			Color(0.82, 0.64, 0.36, 0.8) if side == 0 else Color(0.55, 0.7, 0.88, 0.8), 2)
		for k in [SIDE_LEFT, SIDE_RIGHT]:
			cb.set_content_margin(k, 20)
		for k in [SIDE_TOP, SIDE_BOTTOM]:
			cb.set_content_margin(k, 10)
		card.add_theme_stylebox_override("panel", cb)
		card.custom_minimum_size = Vector2(390, 0)
		row.add_child(card)
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 6)
		card.add_child(cv)
		var icon := Storybook.ornament(cv, "lantern" if side == 0 else "plane", Vector2(34, 38) if side == 0 else Vector2(46, 34))
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var ht := Storybook.label(cv, "Light a lantern" if side == 0 else "Follow the light", 25, Storybook.INK, Storybook.serif())
		ht.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var body := _label(cv, 14, INK_DIM)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.custom_minimum_size = Vector2(350, 38)
		body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if side == 0:
			host_body = body
			var cr := HBoxContainer.new()
			cr.add_theme_constant_override("separation", 0)
			cv.add_child(cr)
			var field := PanelContainer.new()
			var fb := Storybook.box(Color(1, 1, 1, 0.75), 10, Color(0.82, 0.64, 0.36, 0.7), 1)
			fb.corner_radius_top_right = 0
			fb.corner_radius_bottom_right = 0
			field.add_theme_stylebox_override("panel", fb)
			field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			field.custom_minimum_size = Vector2(0, 46)
			cr.add_child(field)
			room_code = _label(field, 30, Color(0.62, 0.38, 0.12))
			room_code.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			room_code.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			room_code.text = "·  ·  ·  ·  ·"
			room_copy = _pill(cr, "Copy", func(): DisplayServer.clipboard_set(room_code.text); room_copy.text = "Copied!", 104.0, Color(1, 1, 1, 0.9))
			room_copy.custom_minimum_size.y = 46
			for st in ["normal", "hover", "pressed", "disabled"]:
				var bx: StyleBoxFlat = room_copy.get_theme_stylebox(st).duplicate()
				bx.set_corner_radius_all(10)
				bx.corner_radius_top_left = 0
				bx.corner_radius_bottom_left = 0
				room_copy.add_theme_stylebox_override(st, bx)
			room_copy.disabled = true
			room_host_btn = _icon_pill(cv, "Create room", func(): host_pressed.emit(), 350.0, Color(0.97, 0.8, 0.4), "dot", 50.0, 21)
		else:
			body.text = "Type the code your partner sent you. You will be the hero they did not pick."
			code_edit = LineEdit.new()
			code_edit.placeholder_text = "Enter code..."
			code_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
			code_edit.add_theme_font_size_override("font_size", 26)
			code_edit.add_theme_color_override("font_color", INK)
			code_edit.add_theme_color_override("font_placeholder_color", Color(INK_DIM, 0.6))
			code_edit.add_theme_stylebox_override("normal", Storybook.box(Color(1, 1, 1, 0.9), 10, Color(0.55, 0.7, 0.88, 0.8), 1))
			code_edit.add_theme_stylebox_override("focus", Storybook.box(Color(1, 1, 1, 1), 10, Color(0.3, 0.55, 0.9), 2))
			code_edit.custom_minimum_size = Vector2(350, 46)
			code_edit.max_length = 8
			code_edit.text_submitted.connect(func(c): join_pressed.emit(c); code_edit.release_focus())
			cv.add_child(code_edit)
			room_join_btn = _icon_pill(cv, "Join", func(): join_pressed.emit(code_edit.text); code_edit.release_focus(), 350.0,
				Color(0.5, 0.74, 0.96), "plane", 50.0, 21)
	var st_row := HBoxContainer.new()
	st_row.alignment = BoxContainer.ALIGNMENT_CENTER
	st_row.add_theme_constant_override("separation", 8)
	v.add_child(st_row)
	Storybook.ornament(st_row, "dot", Vector2(10, 10)).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lobby_status = _label(st_row, 16, INK)
	lobby_status.text = "Playing solo  ·  The game waits while this is open."
	var close := _pill(v, "Back  (Esc)", func(): room_closed.emit(), 200.0, Color(1, 1, 1, 0.75))
	close.custom_minimum_size.y = 40
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_refresh_picks()


## Two portrait cards, Ash and Ana: click one to be that hero (the title screen has one too).
func _hero_picker(parent: Node) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	parent.add_child(row)
	for i in 2:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(250, 78)
		b.toggle_mode = true
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.set_anchors_preset(Control.PRESET_FULL_RECT)
		hb.offset_left = 12
		b.add_child(hb)
		var face := TextureRect.new()
		face.custom_minimum_size = Vector2(60, 60)
		face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		face.texture = cards[i].portrait.texture
		face.material = cards[i].mat
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(face)
		var tv := VBoxContainer.new()
		tv.alignment = BoxContainer.ALIGNMENT_CENTER
		tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(tv)
		var n := _label(tv, 22, INK)
		n.text = "I'll be " + ["Ash", "Ana"][i]
		var r := _label(tv, 13, INK_DIM)
		r.text = ["Protector and Attacker", "Healer and Strategist"][i]
		b.pressed.connect(func(): hero_pick = i; _refresh_picks())
		row.add_child(b)
		pick_cards.append(b)


func _refresh_picks() -> void:
	for i in pick_cards.size():
		var b: Button = pick_cards[i]
		if not is_instance_valid(b):
			continue
		var on: bool = (i % 2) == hero_pick
		b.set_pressed_no_signal(on)
		var c: Color = colors[i % 2]
		for st in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			var sel: bool = on or st == "hover"
			var bx := _box(Color(c, 0.3) if on else Color(1, 1, 1, 0.7 if st == "hover" else 0.45), 14,
				Color(c, 0.95) if sel else Color(BRASS, 0.4))
			if on:
				bx.set_border_width_all(3)
			b.add_theme_stylebox_override(st, bx)
		b.modulate.a = 1.0 if on else 0.8
	if host_body != null:
		host_body.text = "Make a room as %s and send the code to your partner. They will be %s." % [["Ash", "Ana"][hero_pick], ["Ana", "Ash"][hero_pick]]
		room_host_btn.text = "Create room as %s" % ["Ash", "Ana"][hero_pick]
		_place_icon(room_host_btn)


## Build 18: lock the pick once a room is made (or you are together); unlock it for a new try.
func lock_room(locked: bool) -> void:
	for b in pick_cards:
		if is_instance_valid(b):
			b.disabled = locked
	if room_join_btn != null:
		room_join_btn.disabled = locked
		room_host_btn.disabled = locked


## A soft rounded button in the story-card style.
func _pill(parent: Node, text: String, cb: Callable, w: float, c: Color) -> Button:
	var b := _big_button(parent, text, cb, w)
	for st in ["normal", "hover", "pressed", "disabled"]:
		var k: Color = c.lightened(0.12) if st == "hover" else (c.darkened(0.1) if st == "pressed" else c)
		if st == "disabled":
			k = Color(c, 0.35)
		var bx := _box(k, 22, Color(BRASS, 0.55))
		b.add_theme_stylebox_override(st, bx)
	for fc in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(fc, INK)
	b.add_theme_color_override("font_disabled_color", Color(INK, 0.45))
	return b


func show_room(on: bool) -> void:
	room.visible = on
	if not on and code_edit.has_focus():
		code_edit.release_focus()


func set_room_code(code: String) -> void:
	if code == "":  # build 18: a joiner (or a new try) shows no old code
		room_code.text = "·  ·  ·  ·  ·"
		room_copy.disabled = true
		room_copy.text = "Copy"
	elif room_code.text != code:
		room_code.text = code
		room_copy.disabled = false
		room_copy.text = "Copy"


## The campfire's weapon pick: every weapon you own for the next place; click (or 1-5) to take it or leave it.
func _build_loadout() -> void:
	# Build 18: a slim panel on the right edge, so the campfire stays in full view.
	loadout_box = PanelContainer.new()
	var b := _box(Color(CREAM, 0.93), 16, BRASS)
	for k in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		b.set_content_margin(k, 14)
	loadout_box.add_theme_stylebox_override("panel", b)
	root.add_child(loadout_box)
	loadout_box.anchor_left = 1.0
	loadout_box.anchor_right = 1.0
	loadout_box.anchor_top = 0.5
	loadout_box.anchor_bottom = 0.5
	loadout_box.offset_right = -22.0
	loadout_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	loadout_box.grow_vertical = Control.GROW_DIRECTION_BOTH
	loadout_box.custom_minimum_size = Vector2(270, 0)
	loadout_box.mouse_filter = Control.MOUSE_FILTER_STOP
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	loadout_box.add_child(v)
	loadout_head = _label(v, 18, INK)
	loadout_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loadout_sub = _label(v, 13, INK_DIM)
	loadout_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loadout_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	loadout_sub.custom_minimum_size = Vector2(240, 0)
	loadout_row = VBoxContainer.new()
	loadout_row.add_theme_constant_override("separation", 6)
	v.add_child(loadout_row)
	loadout_box.visible = false


## The campfire's weapon pick: every weapon you own for the next place; click (or 1-5) to take it or leave it.
func show_weapon_pick(weapons: Array, on: Array, fresh: Array, labels: Dictionary, hero: int, head: String, sub := "") -> void:
	loadout_box.visible = not weapons.is_empty() and not tips.visible
	tips_hid_pack = not weapons.is_empty() and tips.visible
	if weapons.is_empty():
		return
	loadout_head.text = head
	loadout_sub.text = sub
	for c in loadout_row.get_children():
		c.queue_free()
	for j in weapons.size():
		var w: String = weapons[j]
		var taken: bool = w in on
		var accent: Color = Color(0.85, 0.55, 0.1) if w in fresh else colors[hero]
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(242, 54)
		for st in ["normal", "hover", "pressed"]:
			var bx := _box(Color(accent, 0.22) if taken else Color(1, 1, 1, 0.5 if st != "hover" else 0.8), 12,
				Color(accent, 0.95) if taken or st == "hover" else Color(BRASS, 0.35))
			if taken:
				bx.set_border_width_all(2)
			b.add_theme_stylebox_override(st, bx)
		b.pressed.connect(func(): loadout_toggled.emit(w))
		loadout_row.add_child(b)
		var hb := HBoxContainer.new()
		hb.set_anchors_preset(Control.PRESET_FULL_RECT)
		hb.offset_left = 10
		hb.add_theme_constant_override("separation", 10)
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(hb)
		var key := _label(hb, 15, INK)
		key.text = str(j + 1)
		key.custom_minimum_size = Vector2(14, 0)
		key.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var img := TextureRect.new()
		img.texture = load(ICONS[w])
		img.custom_minimum_size = Vector2(40, 40)
		img.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		img.modulate.a = 1.0 if taken else 0.35
		img.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(img)
		var tv := VBoxContainer.new()
		tv.alignment = BoxContainer.ALIGNMENT_CENTER
		tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(tv)
		var l := _label(tv, 15, INK if taken else INK_DIM)
		l.text = labels[w]
		var tags := HBoxContainer.new()  # build 20: clear chips instead of faint small text
		tags.add_theme_constant_override("separation", 6)
		tags.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tv.add_child(tags)
		if w in fresh:
			_chip(tags, "NEW", Color(0.86, 0.5, 0.06), Color(1, 1, 1))
		if taken:
			_chip(tags, "Coming along", Color(0.16, 0.5, 0.26), Color(1, 1, 1))
		else:
			_chip(tags, "Stays by the fire", Color(0.42, 0.36, 0.3, 0.55), Color(1, 0.97, 0.92))


## Build 18: the campfire talk as speech bubbles over the two heroes (one line at a time).
func _build_bubbles() -> void:
	for i in 3:  # Ash, Ana, and (build 19) the boss who is talking
		var boss := i == 2
		var fill: Color = Color(0.13, 0.06, 0.16, 0.95) if boss else Color(CREAM, 0.96)
		var edge: Color = Color(0.72, 0.42, 1.0, 0.95) if boss else Color(colors[i], 0.9)
		var p := PanelContainer.new()
		var bx := _box(fill, 16, edge)
		bx.set_border_width_all(2)
		for k in [SIDE_LEFT, SIDE_RIGHT]:
			bx.set_content_margin(k, 14)
		for k in [SIDE_TOP, SIDE_BOTTOM]:
			bx.set_content_margin(k, 9)
		bx.shadow_color = Color(0, 0, 0, 0.35)
		bx.shadow_size = 8
		p.add_theme_stylebox_override("panel", bx)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.visible = false
		root.add_child(p)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 1)
		p.add_child(v)
		var who := _label(v, 13, Color(0.85, 0.62, 1.0) if boss else colors[i].darkened(0.25))
		who.text = ["Ash", "Ana", ""][i]
		var l := _label(v, 18, TEXT if boss else INK)
		var tail := ColorRect.new()  # a little diamond under the bubble, pointing at the speaker
		tail.color = fill
		tail.size = Vector2(16, 16)
		tail.rotation = PI / 4.0
		tail.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(tail)
		tail.visible = false
		bubbles.append({"panel": p, "label": l, "tail": tail, "who": who})


func speech(i: int, text: String, at: Vector2, a: float, who := "") -> void:
	var bb: Dictionary = bubbles[i]
	var p: PanelContainer = bb.panel
	if who != "" and bb.who.text != who:
		bb.who.text = who
	var wrapped := _wrap(text, 34)
	if bb.label.text != wrapped:
		bb.label.text = wrapped
		p.reset_size()
	p.visible = a > 0.01
	bb.tail.visible = p.visible
	p.modulate.a = a
	bb.tail.modulate.a = a
	var sz := p.get_combined_minimum_size()
	var vp := root.get_viewport().get_visible_rect().size
	var left := 12.0 if not dev_panel.visible else dev_panel.position.x + dev_panel.size.x + 12.0  # build 24: never over the dev panel
	var x := clampf(at.x - sz.x * 0.5, left, maxf(left, vp.x - sz.x - 12.0))
	var y := clampf(at.y - sz.y - 22.0, 182.0 if i == 2 else 90.0, vp.y - sz.y - 120.0)  # the boss's: under his bar
	p.position = Vector2(x, y)
	bb.tail.position = Vector2(clampf(at.x, x + 18.0, x + sz.x - 18.0), y + sz.y - 12.0)


static func _wrap(text: String, width: int) -> String:
	var out := ""
	var line := ""
	for w in text.split(" "):
		if line.length() + w.length() + 1 > width and line != "":
			out += line + "\n"
			line = w
		else:
			line = w if line == "" else line + " " + w
	return out + line


func hide_speech() -> void:
	for bb in bubbles:
		bb.panel.visible = false
		bb.tail.visible = false


## The final choice: the world holds its breath. Black bars, the question, four cards with your faces,
## and two little lights that tell you when the other one has chosen (never what).
func _build_choice() -> void:
	choice_ui = _full()
	for top in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color(0, 0, 0, 0.92)
		bar.anchor_right = 1.0
		bar.anchor_top = 0.0 if top else 1.0
		bar.anchor_bottom = 0.0 if top else 1.0
		bar.grow_vertical = Control.GROW_DIRECTION_END if top else Control.GROW_DIRECTION_BEGIN
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		choice_ui.add_child(bar)
		choice_bars.append(bar)
	var tbox := CenterContainer.new()  # build 20: the title as on the title screen, in its gradient words
	tbox.anchor_right = 1.0
	tbox.offset_top = 6.0
	tbox.offset_bottom = 150.0
	tbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	choice_ui.add_child(tbox)
	choice_title = _title_words(92)
	tbox.add_child(choice_title)
	choice_sub = Storybook.label(choice_ui, "", 20, Color(1, 0.96, 0.9), Storybook.serif(false, true))
	choice_sub.anchor_right = 1.0
	choice_sub.offset_top = 150.0
	choice_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	row.anchor_left = 0.5
	row.anchor_right = 0.5
	row.anchor_top = 1.0
	row.anchor_bottom = 1.0
	row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	row.offset_bottom = -30.0
	choice_ui.add_child(row)
	for k in Combat.PICKS.size():
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(230, 150)
		var pk := k
		b.pressed.connect(func(): choose_pressed.emit(pk))
		row.add_child(b)
		var bv := VBoxContainer.new()
		bv.set_anchors_preset(Control.PRESET_FULL_RECT)
		bv.alignment = BoxContainer.ALIGNMENT_CENTER
		bv.add_theme_constant_override("separation", 4)
		bv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(bv)
		var faces := HBoxContainer.new()
		faces.alignment = BoxContainer.ALIGNMENT_CENTER
		faces.custom_minimum_size = Vector2(0, 62)
		faces.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bv.add_child(faces)
		for i in CHOICE_ICON[k]:
			var f := TextureRect.new()
			f.custom_minimum_size = Vector2(58, 58)
			f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			f.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			f.texture = cards[i].portrait.texture
			var fm := ShaderMaterial.new()
			fm.shader = load("res://shaders/portrait.gdshader")
			fm.set_shader_parameter("ring_color", colors[i])
			fm.set_shader_parameter("grey", 1.0 if i in CHOICE_DIES[k] else 0.0)  # whoever gives their life is grey
			f.material = fm
			f.mouse_filter = Control.MOUSE_FILTER_IGNORE
			faces.add_child(f)
		var tr := HBoxContainer.new()
		tr.alignment = BoxContainer.ALIGNMENT_CENTER
		tr.add_theme_constant_override("separation", 8)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bv.add_child(tr)
		Storybook.keycap(tr, str(k + 1), 13, false)
		Storybook.label(tr, Combat.PICKS[k], 25, Storybook.INK, Storybook.serif())
		var s := _label(bv, 13, Storybook.INK_DIM)
		s.text = CHOICE_SUBS[k]
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		choice_cards.append(b)
	var chips := HBoxContainer.new()
	chips.alignment = BoxContainer.ALIGNMENT_CENTER
	chips.add_theme_constant_override("separation", 40)
	chips.anchor_right = 1.0
	chips.anchor_top = 1.0
	chips.anchor_bottom = 1.0
	chips.grow_vertical = Control.GROW_DIRECTION_BEGIN
	chips.offset_bottom = -200.0
	chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	choice_ui.add_child(chips)
	for i in 2:
		var l := _label(chips, 17, colors[i].lightened(0.4))
		choice_chips.append(l)
	# the reveal: both answers side by side, then what they mean
	reveal_box = _center_panel(Color(0.03, 0.02, 0.05, 0.93), 0.42)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 14)
	reveal_box.add_child(rv)
	reveal_row = HBoxContainer.new()
	reveal_row.alignment = BoxContainer.ALIGNMENT_CENTER
	reveal_row.add_theme_constant_override("separation", 60)
	rv.add_child(reveal_row)
	reveal_head = _label(rv, 30, GOLD)
	reveal_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _card_style(state: String) -> StyleBoxFlat:
	# build 20: storybook cards (cream pages) over the grey, rain-slowed scene
	var c: Color = {"idle": Color(1.0, 0.97, 0.9, 0.9), "hover": Color(1.0, 0.98, 0.93, 0.98), "mine": Color(1.0, 0.9, 0.62, 0.98),
		"off": Color(0.92, 0.9, 0.86, 0.45)}[state]
	var b := _box(c, 18, Color(0.86, 0.6, 0.2) if state == "mine" else (Color(0.95, 0.75, 0.4) if state == "hover" else Color(0.8, 0.62, 0.36, 0.6)))
	b.set_border_width_all(4 if state == "mine" else 2)
	if state in ["mine", "hover"]:
		b.shadow_color = Color(GOLD, 0.6 if state == "mine" else 0.35)
		b.shadow_size = 22 if state == "mine" else 12
	return b


## st: the choice state, picked: [Ash has, Ana has], me: which hero you are. Call every frame.
func choice_frame(on: bool, picked: Array, me: int, line: String, solo: bool, delta: float) -> void:
	if on and not choice_ui.visible:
		choice_t = 0.0
		my_pick = -1
		choice_box.visible = false
	if on != choice_ui.visible:  # the fight HUD steps aside for the choice
		for n in fight_ui + cards.map(func(c): return c.panel):
			n.visible = not on
		if on:
			boss_box.visible = false
	choice_ui.visible = on
	if not on:
		return
	choice_t += delta
	var k: float = ease(clampf(choice_t / 1.2, 0.0, 1.0), 0.4)
	for b in choice_bars:
		b.offset_top = 0.0
		b.offset_bottom = 0.0
	choice_bars[0].offset_bottom = 96.0 * k
	choice_bars[1].offset_top = -96.0 * k
	var fade := clampf((choice_t - 0.6) / 1.0, 0.0, 1.0)
	choice_title.modulate.a = fade
	choice_title.pivot_offset = choice_title.size * 0.5
	choice_title.scale = Vector2.ONE * (1.0 + 0.025 * sin(choice_t * 2.0))  # a slow heartbeat
	choice_sub.modulate.a = fade
	choice_sub.text = line
	var locked: bool = bool(picked[me])
	for j in choice_cards.size():
		var b: Button = choice_cards[j]
		b.modulate.a = clampf((choice_t - 1.2 - j * 0.15) / 0.5, 0.0, 1.0)
		var st := "mine" if j == my_pick else ("off" if locked else "idle")
		b.add_theme_stylebox_override("normal", _card_style(st))
		b.add_theme_stylebox_override("hover", _card_style(st if locked else "hover"))
		b.add_theme_stylebox_override("pressed", _card_style("mine"))
		b.add_theme_stylebox_override("disabled", _card_style(st))
		b.disabled = locked
	for i in 2:
		var pulse := 0.6 + 0.4 * sin(choice_t * 5.0 + i)
		var l: Label = choice_chips[i]
		if solo and i != me:
			l.text = ""
			continue
		l.text = ("%s  has chosen" if bool(picked[i]) else "%s  is choosing...") % names[i]
		l.modulate.a = 1.0 if bool(picked[i]) else pulse


func mark_pick(k: int) -> void:
	my_pick = k


## Both answers, face to face. same: they match.
func show_reveal(a: int, b: int) -> void:
	for c in reveal_row.get_children():
		c.queue_free()
	for i in 2:
		var col := VBoxContainer.new()
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		reveal_row.add_child(col)
		var f := TextureRect.new()
		f.custom_minimum_size = Vector2(110, 110)
		f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		f.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		f.texture = cards[i].portrait.texture
		f.material = cards[i].mat
		f.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(f)
		var n := _label(col, 16, colors[i].lightened(0.4))
		n.text = "%s chose" % names[i]
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var p := _label(col, 28, TEXT)
		p.text = Combat.PICKS[[a, b][i]]
		p.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reveal_head.text = "The same answer." if a == b else "Different answers... look at each other, and choose again."
	reveal_head.add_theme_color_override("font_color", GOLD if a == b else Color(1.0, 0.45, 0.45))
	reveal_box.visible = true
	reveal_box.modulate.a = 1.0
	reveal_t = Combat.REVEAL_TIME
	story.visible = false
	banner_t = 0.0


func _tick_reveal(delta: float) -> void:
	if reveal_t > 0.0:
		reveal_t -= delta
		reveal_box.modulate.a = clampf(reveal_t / 0.5, 0.0, 1.0)
		if reveal_t <= 0.0:
			reveal_box.visible = false


## A villain ending: the bottom bar shows his moves instead of a hero's. role: "attack", "move" or "both".
func set_villain_slots(role: String) -> void:
	for c in slots_box.get_children():
		c.queue_free()
	villain_tiles.clear()
	powers.clear()
	bond_tile = {}
	potion = {}
	guard_bar = null
	var keys := {"hurl": "LMB", "slam": "RMB", "charge": "R", "puppets": "F", "skin": "B"}
	for k in Combat.VILLAIN_KEYS:
		var mine: bool = role == "both" or (role == "attack") == (k in ["hurl", "slam"])
		if not mine:
			continue
		var t := _slot(ICONS[VILLAIN_ICONS[k]], keys[k], Combat.VILLAIN_KIT[k].name, false, Color(0.55, 0.9, 0.45))
		t["key"] = k
		t["ready"] = null
		slots_box.add_child(t.root)
		villain_tiles.append(t)
	if role != "both":
		var other := _label(slots_box, 13, INK_DIM)
		other.text = "Your partner: %s" % ("walks him (WASD) and his R F B moves" if role == "attack" else "his attacks (mouse)")
		other.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	meter_row.visible = false  # he has no power meter


func clear_villain_slots() -> void:
	villain_tiles.clear()


func update_villain(cds: PackedFloat32Array) -> void:
	for t in villain_tiles:
		if not is_instance_valid(t.frame):
			continue
		var f: float = cds[Combat.VILLAIN_KEYS.find(t.key)]
		var ready := f <= 0.0
		if ready != t.ready:
			t.ready = ready
			t.frame.add_theme_stylebox_override("panel", _slot_box(ready, t.accent))
		t.img.modulate.a = 1.0 if ready else 0.3
		t.count.text = "" if ready else "%d%%" % int((1.0 - f) * 100.0)


# ---------------------------------------------------------------- build 19: designed cards instead of plain text

signal another_ending
signal ending_menu

const ACCENT := {"": GOLD, "warn": Color(0.92, 0.32, 0.3), "good": Color(0.42, 0.8, 0.5), "dev": Color(0.6, 0.64, 0.74),
	"boss": Color(0.78, 0.5, 1.0)}
const CREDIT_STORY := 9.0     # the ending's own words stay this long over the scene, then the roll starts
const CREDIT_SPEED := 58.0    # pixels per second (hold Space: faster)
## The credits roll: [kind, text]. Kinds: title, head, line, small, gap.
const CREDITS := [
	["title", "You or Me?"], ["small", "a story for two"], ["gap"],
	["head", "Story, ideas and every playtest"], ["line", "Yash"],
	["head", "Code, models, levels and art"], ["line", "Claude (Anthropic), building with Yash"],
	["head", "Starring"], ["line", "Ash and Ana"], ["small", "and the masked man, Kylian"], ["gap"],
	["head", "Made with"], ["line", "Godot Engine 4.8  (MIT licence)"], ["line", "Godot WebRTC  (MIT licence)"],
	["line", "Blender, driven by our own Python scripts"], ["line", "Cloudflare Workers, where your two PCs meet"], ["gap"],
	["head", "Characters, animations and props  (CC0)"], ["line", "Quaternius"],
	["small", "Universal Base Characters  ·  Modular Character Outfits  ·  Universal Animation Library 1 and 2"],
	["small", "Downtown City  ·  Sci-Fi Essentials  ·  Fantasy Props  ·  Cyberpunk  ·  Zombie Apocalypse"],
	["small", "Ultimate Animated Animals  ·  Ultimate Monsters  ·  Modular Ruins  ·  Train Pack  ·  Stylized Nature"],
	["small", "Every landmark, outfit, the masked man and the IT manager: our own designs"], ["gap"],
	["head", "Music  (CC-BY, with thanks)"],
	["line", "Battle in the Winter  ·  jobromedia  (CC-BY 3.0)"], ["line", "Power of Karma  ·  Jotabot  (CC-BY 4.0)"],
	["line", "Sons of the Storm  ·  Patrick Maney  (CC-BY 3.0)"],
	["line", "Soliloquy  ·  Heroic Demise  ·  Matthew Pablo  (CC-BY 3.0)"],
	["head", "Music  (CC0, with thanks)"],
	["small", "Meadow Thoughts  Écrivain  ·  The Field of Dreams  pauliuw  ·  Zombies' March  yd"],
	["small", "Electronic Indian tabla tune  obscure music  ·  T&T Free Cyberpunk Pack  tricksntraps"],
	["small", "Next to You and Eye of the Storm  Joth  ·  First Light Particles  Yoiyami  ·  Morning Sky  Centurion_of_war"],
	["small", "Snowfall  Kistol  ·  Mystical Enigmatic and No Hope  CleytonKauffman  ·  A Newcomer  Emmntt"],
	["small", "Epic Boss Battle  Juhani Junkala  ·  Final Hour  isaiah658  ·  A Blizzard For Two  Tsorthan Grove"],
	["head", "Sounds  (CC0 unless noted, with thanks)"],
	["small", "Zombies Sound Pack  ·  Bear Growls  ·  Wolf Monster Sound  ·  Dog sounds  ·  Rain and Long Thunder"],
	["small", "37 hits/punches (independent.nu)  ·  Swishes Sound Pack  ·  63 Digital sound effects  ·  50 CC0 Sci-Fi SFX"],
	["small", "100 CC0 SFX  ·  Female Hurt Grunts (Nocturnal_Vanguard)  ·  Male Grunts (HaelDB)"],
	["small", "Fireplace Sound Loop (PagDev)  ·  Electricity Game Sound Pack (faxcorp)  ·  Ice breaking (IgnasD)"],
	["small", "Kenney: Sci-Fi Sounds, Interface Sounds  ·  Snow steps (qubodup)"],
	["line", "Ice and electricity spells  ·  qubodup  (CC-BY 3.0)"],
	["small", "Full list with links: CREDITS.md in the game folder"], ["gap"], ["gap"],
	["title", "Thank you for playing"], ["line", "together"],
]

var toast: PanelContainer
var toast_box: StyleBoxFlat
var toast_label: Label
var toast_t := 0.0
var toast_len := 1.0
var ribbon: Control
var ribbon_kicker: Label
var ribbon_title: Label
var ribbon_lines: Array = []
var ribbon_t := 0.0
var ribbon_len := 1.0
var camp_card: PanelContainer
var camp_key_box: PanelContainer
var camp_key: Label
var camp_kicker: Label
var camp_title: Label
var camp_sub: Label
var credits: Control
var credits_dark: Control
var credits_sky: Control
var credits_found: Label
var credits_speed := 1.0
var credits_top: HBoxContainer
var credits_speed_btn: Button
var credits_story: VBoxContainer
var credits_head: Label
var credits_body: Label
var credits_roll: VBoxContainer
var credits_btns: HBoxContainer
var credits_t := -1.0
var card_clock := 0.0


func _grad_rect(parent: Node, cols: Array, offs: Array) -> TextureRect:
	var g := Gradient.new()
	g.colors = PackedColorArray(cols)
	g.offsets = PackedFloat32Array(offs)
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 256
	gt.height = 4
	var r := TextureRect.new()
	r.texture = gt
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	return r


## Build 20: a full-screen gradient running top to bottom.
func _vertical(r: TextureRect) -> void:
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var gt: GradientTexture2D = r.texture
	gt.width = 4
	gt.height = 256
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)


func _rule(parent: Node, w: float, c: Color) -> void:
	var line := _grad_rect(parent, [Color(c, 0.0), c, Color(c, 0.0)], [0.0, 0.5, 1.0])
	line.custom_minimum_size = Vector2(w, 2)
	line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER


func _spaced(l: Label, px: int) -> void:
	var fv := FontVariation.new()
	fv.base_font = l.get_theme_font("font")
	fv.spacing_glyph = px
	l.add_theme_font_override("font", fv)


func _build_cards() -> void:
	# a small cream note under the stage pill, with a coloured edge (gold news, red danger, green good news)
	toast = PanelContainer.new()
	toast_box = _box(Color(CREAM, 0.95), 12)
	toast_box.border_width_left = 7
	toast_box.content_margin_left = 18
	toast_box.content_margin_right = 20
	toast_box.content_margin_top = 8
	toast_box.content_margin_bottom = 9
	toast_box.shadow_color = Color(0, 0, 0, 0.3)
	toast_box.shadow_size = 6
	toast.add_theme_stylebox_override("panel", toast_box)
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(toast)
	toast.anchor_left = 0.5
	toast.anchor_right = 0.5
	toast.anchor_top = 0.205
	toast.anchor_bottom = 0.205
	toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toast_label = _label(toast, 18, INK)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.visible = false
	# the big moments (a stage, a wave, stage clear, game over): a dark ribbon across the upper middle,
	# fading out at both ends, with thin gold lines above and below
	ribbon = Control.new()
	ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(ribbon)
	ribbon.anchor_right = 1.0
	ribbon.anchor_top = 0.31
	ribbon.anchor_bottom = 0.31
	ribbon.offset_top = -50.0
	ribbon.offset_bottom = 50.0
	var dark := Color(0.04, 0.03, 0.06, 0.8)
	var bg := _grad_rect(ribbon, [Color(dark, 0.0), dark, dark, Color(dark, 0.0)], [0.16, 0.36, 0.64, 0.84])
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	for y in [0.0, 1.0]:
		var ln := _grad_rect(ribbon, [Color(1, 1, 1, 0), Color(1, 1, 1, 0.95), Color(1, 1, 1, 0)], [0.24, 0.5, 0.76])
		ln.anchor_right = 1.0
		ln.anchor_top = y
		ln.anchor_bottom = y
		ln.offset_top = -1.0
		ln.offset_bottom = 1.0
		ribbon_lines.append(ln)
	var rv := VBoxContainer.new()
	rv.set_anchors_preset(Control.PRESET_FULL_RECT)
	rv.alignment = BoxContainer.ALIGNMENT_CENTER
	rv.add_theme_constant_override("separation", -2)
	rv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ribbon.add_child(rv)
	ribbon_kicker = _label(rv, 15, GOLD)
	ribbon_kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_spaced(ribbon_kicker, 4)
	ribbon_title = _label(rv, 36, TEXT)
	ribbon_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ribbon.visible = false
	# the campfire's prompt: a cream card at the bottom with a big keycap ("Enter: the next adventure")
	camp_card = PanelContainer.new()
	var cb := _box(Color(CREAM, 0.94), 20, Color(BRASS, 0.85))
	cb.content_margin_left = 14
	cb.content_margin_right = 24
	cb.content_margin_top = 10
	cb.content_margin_bottom = 11
	cb.shadow_color = Color(0, 0, 0, 0.35)
	cb.shadow_size = 10
	camp_card.add_theme_stylebox_override("panel", cb)
	camp_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(camp_card)
	camp_card.anchor_left = 0.5
	camp_card.anchor_right = 0.5
	camp_card.anchor_top = 1.0
	camp_card.anchor_bottom = 1.0
	camp_card.offset_bottom = -40.0
	camp_card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	camp_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var ch := HBoxContainer.new()
	ch.add_theme_constant_override("separation", 16)
	ch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camp_card.add_child(ch)
	camp_key_box = PanelContainer.new()
	var kb := _box(Color(0.24, 0.16, 0.1, 0.96), 9)
	kb.border_color = Color(0.1, 0.06, 0.03)
	kb.border_width_bottom = 4
	kb.content_margin_left = 14
	kb.content_margin_right = 14
	kb.content_margin_top = 7
	kb.content_margin_bottom = 8
	camp_key_box.add_theme_stylebox_override("panel", kb)
	camp_key_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	camp_key_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ch.add_child(camp_key_box)
	camp_key = _label(camp_key_box, 18, Color(1.0, 0.9, 0.7))
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", -1)
	cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ch.add_child(cv)
	camp_kicker = _label(cv, 12, Color(0.66, 0.4, 0.12))
	_spaced(camp_kicker, 3)
	camp_title = _label(cv, 23, INK)
	camp_sub = _label(cv, 13, INK_DIM)
	camp_card.visible = false
	_build_credits()
	_build_cut()


func _build_credits() -> void:
	credits = Control.new()
	credits.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(credits)
	credits.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# build 20: a dusk sky (Yash's reference): deep blue at the top, plum, then a warm rose at the horizon
	credits_dark = _grad_rect(credits, [Color(0.11, 0.13, 0.27), Color(0.2, 0.15, 0.3), Color(0.42, 0.28, 0.36), Color(0.56, 0.38, 0.4)],
		[0.0, 0.45, 0.8, 1.0])
	_vertical(credits_dark)
	credits_sky = Control.new()
	credits_sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	credits.add_child(credits_sky)
	credits_sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Storybook.ornament(credits_sky, "stars", Vector2(1920, 1080)).set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dot := GradientTexture2D.new()  # a soft round dot for petals and fireflies
	dot.width = 32
	dot.height = 32
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(1.0, 0.5)
	var dg := Gradient.new()
	dg.set_color(0, Color(1, 1, 1, 1))
	dg.set_color(1, Color(1, 1, 1, 0))
	dot.gradient = dg
	for k in 2:  # petals drifting down, fireflies rising
		var pp := CPUParticles2D.new()
		pp.texture = dot
		pp.amount = 46 if k == 0 else 34
		pp.lifetime = 16.0 if k == 0 else 7.0
		pp.preprocess = pp.lifetime
		pp.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		pp.emission_rect_extents = Vector2(1100, 20) if k == 0 else Vector2(1000, 260)
		pp.position = Vector2(960, -30) if k == 0 else Vector2(960, 720)
		pp.direction = Vector2(0.35, 1) if k == 0 else Vector2(0, -1)
		pp.spread = 25.0 if k == 0 else 180.0
		pp.gravity = Vector2(6, 10) if k == 0 else Vector2(0, -3)
		pp.initial_velocity_min = 25.0 if k == 0 else 4.0
		pp.initial_velocity_max = 55.0 if k == 0 else 16.0
		pp.scale_amount_min = 0.28 if k == 0 else 0.14
		pp.scale_amount_max = 0.5 if k == 0 else 0.32
		pp.color = Color(0.98, 0.66, 0.78, 0.8) if k == 0 else Color(1.0, 0.82, 0.42, 1.0)
		var ramp := Gradient.new()
		ramp.set_color(0, Color(1, 1, 1, 0))
		ramp.set_color(1, Color(1, 1, 1, 0))
		ramp.add_point(0.15, Color(1, 1, 1, 1))
		ramp.add_point(0.8, Color(1, 1, 1, 1) if k == 0 else Color(1, 1, 1, 0.2))
		pp.color_ramp = ramp
		credits_sky.add_child(pp)
	var hill := Storybook.ornament(credits_sky, "hill", Vector2(1920, 170))
	hill.anchor_top = 1.0
	hill.anchor_bottom = 1.0
	hill.anchor_right = 1.0
	hill.offset_top = -170.0
	hill.offset_bottom = 0.0
	# the ending's own words, over the darkening scene
	credits_story = VBoxContainer.new()
	credits_story.add_theme_constant_override("separation", 14)
	credits_story.mouse_filter = Control.MOUSE_FILTER_IGNORE
	credits.add_child(credits_story)
	credits_story.anchor_left = 0.5
	credits_story.anchor_right = 0.5
	credits_story.anchor_top = 0.42
	credits_story.anchor_bottom = 0.42
	credits_story.grow_horizontal = Control.GROW_DIRECTION_BOTH
	credits_story.grow_vertical = Control.GROW_DIRECTION_BOTH
	credits_head = Storybook.label(credits_story, "", 54, GOLD, Storybook.serif())
	credits_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rule(credits_story, 360, Color(GOLD, 0.85))
	credits_body = Storybook.label(credits_story, "", 22, Color(1, 0.97, 0.92), Storybook.serif(false))
	credits_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	credits_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	credits_body.custom_minimum_size = Vector2(780, 0)
	# the roll
	credits_roll = VBoxContainer.new()
	credits_roll.add_theme_constant_override("separation", 5)
	credits_roll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	credits.add_child(credits_roll)
	credits_roll.anchor_left = 0.5
	credits_roll.anchor_right = 0.5
	credits_roll.grow_horizontal = Control.GROW_DIRECTION_BOTH
	var first_title := true
	for row in CREDITS:
		match row[0]:
			"gap":
				var gap := Control.new()
				gap.custom_minimum_size = Vector2(0, 46)
				credits_roll.add_child(gap)
			"title":
				if first_title:  # build 20: the title as on the title screen
					first_title = false
					var tw := _title_words(96)
					tw.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
					credits_roll.add_child(tw)
				else:  # the end card: the rings, "Thank you for playing / together", how many endings you've found
					var rings := Storybook.ornament(credits_roll, "rings", Vector2(70, 40))
					rings.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
					var t := Storybook.label(credits_roll, row[1], 64, Color(1.0, 0.94, 0.84), Storybook.serif())
					t.add_theme_color_override("font_shadow_color", Color(0.9, 0.6, 0.4, 0.35))
					t.add_theme_constant_override("shadow_outline_size", 14)
			"head":
				var sp := Control.new()
				sp.custom_minimum_size = Vector2(0, 18)
				credits_roll.add_child(sp)
				var h := _label(credits_roll, 15, Color(0.95, 0.72, 0.36))
				h.text = String(row[1]).to_upper()
				_spaced(h, 4)
			"line":
				Storybook.label(credits_roll, row[1], 28 if row[1] != "together" else 30,
					Color(1.0, 0.97, 0.92) if row[1] != "together" else Color(0.98, 0.7, 0.8), Storybook.serif(row[1] != "together", row[1] == "together"))
			"small":
				var s := _label(credits_roll, 16, Color(0.92, 0.86, 0.88, 0.82))
				s.text = row[1]
	var memo := _label(credits_roll, 16, Color(0.92, 0.86, 0.88, 0.8))
	memo.text = "Every ending is a different memory of Ash and Ana."
	var found := HBoxContainer.new()
	found.alignment = BoxContainer.ALIGNMENT_CENTER
	found.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	credits_roll.add_child(found)
	var fp := PanelContainer.new()
	var fb := Storybook.box(Color(1, 1, 1, 0.08), 16, Color(0.95, 0.75, 0.42, 0.6), 1)
	fb.content_margin_left = 14
	fb.content_margin_right = 14
	fb.content_margin_top = 3
	fb.content_margin_bottom = 4
	fp.add_theme_stylebox_override("panel", fb)
	found.add_child(fp)
	var fr := HBoxContainer.new()
	fr.add_theme_constant_override("separation", 8)
	fp.add_child(fr)
	Storybook.ornament(fr, "sparkle", Vector2(16, 16)).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	credits_found = _label(fr, 16, Color(1.0, 0.9, 0.7))
	_support_block()
	for c in credits_roll.get_children():
		if c is Label:
			c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for top in [true, false]:  # the roll fades in at the bottom (under the buttons) and out at the top
		var ink := Color(0.11, 0.13, 0.27) if top else Color(0.12, 0.08, 0.14)
		var fade := _grad_rect(credits, [ink, Color(ink, 0.0)] if top else [Color(ink, 0.0), ink, ink], [0.0, 1.0] if top else [0.0, 0.55, 1.0])
		fade.texture.fill_from = Vector2(0, 0)
		fade.texture.fill_to = Vector2(0, 1)
		fade.anchor_right = 1.0
		fade.anchor_top = 0.0 if top else 1.0
		fade.anchor_bottom = 0.0 if top else 1.0
		fade.offset_top = 0.0 if top else -150.0
		fade.offset_bottom = 210.0 if top else 0.0
		fade.name = "FadeTop" if top else "FadeBottom"
	credits_btns = HBoxContainer.new()
	credits_btns.add_theme_constant_override("separation", 18)
	credits.add_child(credits_btns)
	credits_btns.anchor_left = 0.5
	credits_btns.anchor_right = 0.5
	credits_btns.anchor_top = 1.0
	credits_btns.anchor_bottom = 1.0
	credits_btns.offset_bottom = -34.0
	credits_btns.grow_horizontal = Control.GROW_DIRECTION_BOTH
	credits_btns.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var again := _icon_pill(credits_btns, "Play another ending", func(): another_ending.emit(), 400.0, Color(0.97, 0.8, 0.4), "sparkle", 60.0, 23)
	var kc := Storybook.keycap(again, "Enter", 13, true)  # the Enter key, inside the button on the right
	kc.anchor_left = 1.0
	kc.anchor_right = 1.0
	kc.anchor_top = 0.5
	kc.anchor_bottom = 0.5
	kc.offset_left = -78.0
	kc.offset_right = -18.0
	kc.offset_top = -14.0
	kc.offset_bottom = 14.0
	_icon_pill(credits_btns, "Main menu", func(): ending_menu.emit(), 220.0, Color(0.72, 0.52, 0.58, 0.9), "pin", 60.0, 23)
	credits_top = HBoxContainer.new()  # top right: jump to the end card, speed, replay the roll
	credits_top.add_theme_constant_override("separation", 10)
	credits.add_child(credits_top)
	credits_top.anchor_left = 1.0
	credits_top.anchor_right = 1.0
	credits_top.offset_right = -24.0
	credits_top.offset_top = 22.0
	credits_top.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	for b in [["Jump to ending", func(): credits_t = maxf(credits_t, CREDIT_STORY + 0.6 + 60.0) ; _jump_credits()],
			["Speed: 1x", func(): credits_speed = 3.0 if credits_speed == 1.0 else 1.0; credits_speed_btn.text = "Speed: %dx" % int(credits_speed)],
			["Replay", func(): credits_t = CREDIT_STORY + 0.6]]:
		var tb := _pill(credits_top, b[0], b[1], 0.0, Color(1, 1, 1, 0.14))
		tb.custom_minimum_size = Vector2(0, 40)
		tb.add_theme_font_size_override("font_size", 16)
		for fc in ["font_color", "font_hover_color", "font_pressed_color"]:
			tb.add_theme_color_override(fc, Color(1, 0.97, 0.92))
		for st in ["normal", "hover", "pressed"]:
			var bx: StyleBoxFlat = tb.get_theme_stylebox(st).duplicate()
			bx.border_color = Color(1, 1, 1, 0.35)
			bx.content_margin_left = 16
			bx.content_margin_right = 16
			if st == "hover":
				bx.bg_color = Color(1, 1, 1, 0.26)
			tb.add_theme_stylebox_override(st, bx)
		if b[0].begins_with("Speed"):
			credits_speed_btn = tb
	credits.visible = false


## "Jump to ending": straight to the end card ("Thank you for playing").
func _jump_credits() -> void:
	var vp := root.get_viewport().get_visible_rect().size
	var h := credits_roll.get_combined_minimum_size().y
	var stop := vp.y - h - 150.0 if support_on else vp.y * 0.5 - h + 70.0
	credits_t = CREDIT_STORY + 0.6 + (vp.y + 10.0 - stop) / CREDIT_SPEED


## A short note (danger notes get a red edge, good news a green one). kind: "", warn, good, dev, boss.
func say(text: String, t: float, kind := "") -> void:
	if kind == "":
		kind = _kind_of(text)
	toast_label.text = text
	toast_box.border_color = ACCENT.get(kind, GOLD)
	toast.reset_size()
	toast_t = t
	toast_len = t


static func _kind_of(text: String) -> String:
	var low := text.to_lower()
	if low.begins_with("dev"):
		return "dev"
	for w in ["down", "danger", "fell", "game over", "don't", "pinned", "trap"]:
		if w in low:
			return "warn"
	for w in ["did it", "back on", "connected", "picked up", "+1", "you are ", "free", "open"]:
		if w in low:
			return "good"
	return ""


## A big moment: the ribbon. kicker = small spaced capitals above, title_text = the big line.
var ribbon_next: Array = []  # a ribbon that waits for the story card to go
var ribbon_args: Array = ["", "", ""]


func announce(kicker: String, title_text: String, t := 3.0, kind := "") -> void:
	if story.visible and story_t > 0.4:  # one card at a time: it shows when the story card has gone
		ribbon_next = [kicker, title_text, t, kind]
		return
	ribbon_kicker.text = kicker.to_upper()
	ribbon_kicker.visible = kicker != ""
	ribbon_title.text = title_text
	ribbon_title.visible = title_text != ""
	var c: Color = ACCENT.get(kind, GOLD)
	ribbon_kicker.add_theme_color_override("font_color", c.lightened(0.2))
	for ln in ribbon_lines:
		ln.modulate = c
	ribbon_t = t
	ribbon_len = t
	ribbon_args = [kicker, title_text, kind]
	ribbon.visible = true
	toast_t = minf(toast_t, 0.0)  # one message at a time


## The campfire card. key = the keycap ("Enter", "Space"), then three lines.
func set_camp_card(on: bool, key := "", kicker := "", title_text := "", sub := "") -> void:
	camp_card.visible = on and not credits.visible
	if not on:
		return
	if camp_key.text != key or camp_title.text != title_text or camp_sub.text != sub or camp_kicker.text != kicker.to_upper():
		camp_key.text = key
		camp_kicker.text = kicker.to_upper()
		camp_title.text = title_text
		camp_sub.text = sub
		camp_sub.visible = sub != ""
		camp_card.reset_size()


## The end: the ending's words over the darkening scene, then the credits roll on black, with
## "Play another ending" (straight back to the final choice) and "Main menu" along the bottom.
## Build 23 (Yash): at the very end of the credits, a way to support the work by UPI. The ID and its QR code ship
## only beside the game (support.txt, support_qr.png), never in the public repo. No file, no block.
var support_on := false

func _support_block() -> void:
	var dir := OS.get_executable_path().get_base_dir()
	var f := dir.path_join("support.txt")
	if not FileAccess.file_exists(f):
		return
	var id := FileAccess.get_file_as_string(f).strip_edges().get_slice("\n", 0).strip_edges()
	var ok := RegEx.create_from_string("^[A-Za-z0-9._-]{2,64}@[A-Za-z0-9]{2,32}$")
	if ok.search(id) == null:
		return
	support_on = true
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 30)
	credits_roll.add_child(gap)
	var line := _label(credits_roll, 18, Color(1.0, 0.94, 0.84, 0.92))
	line.text = "If you would like to support this work, you can pay by UPI"
	var img := Image.load_from_file(dir.path_join("support_qr.png")) if FileAccess.file_exists(dir.path_join("support_qr.png")) else null
	if img != null and not img.is_empty() and img.get_width() <= 2048:
		var card := PanelContainer.new()
		var cb := Storybook.box(Color(1.0, 0.97, 0.92), 10, Color(0.95, 0.75, 0.42), 2)
		for side in ["left", "right", "top", "bottom"]:
			cb.set("content_margin_" + side, 8)
		card.add_theme_stylebox_override("panel", cb)
		card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		credits_roll.add_child(card)
		var qr := TextureRect.new()
		qr.texture = ImageTexture.create_from_image(img)
		qr.custom_minimum_size = Vector2(150, 150)
		qr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		qr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		qr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		card.add_child(qr)
	var idl := _label(credits_roll, 17, Color(0.95, 0.75, 0.42))
	idl.text = "UPI ID:  " + id


func show_credits(head: String, body: String, found := 1) -> void:
	credits_head.text = head
	credits_body.text = body
	credits_found.text = "%d / 4 endings discovered" % clampi(found, 0, 4)
	credits_speed = 1.0
	credits_speed_btn.text = "Speed: 1x"
	credits_t = 0.0
	credits.visible = true
	credits.move_to_front()
	credits_roll.visible = false
	for n in [story, choice_box, choice_ui, puzzle_box, toast, ribbon, boss_box, tips, loadout_box, camp_card, ending_box]:
		n.visible = false
	for n in fight_ui:
		n.visible = false
	for c in cards:
		c.panel.visible = false
	hide_speech()


func hide_credits() -> void:
	if not credits.visible:
		return
	credits.visible = false
	credits_t = -1.0
	for n in fight_ui:
		n.visible = true
	for c in cards:
		c.panel.visible = true


func _tick_cards(delta: float) -> void:
	card_clock += delta
	if toast_t > 0.0:
		toast_t -= delta
		var age := toast_len - toast_t
		var a := clampf(minf(age / 0.18, toast_t / 0.4), 0.0, 1.0)
		toast.modulate.a = a
		toast.offset_top = -10.0 * (1.0 - clampf(age / 0.18, 0.0, 1.0))
	toast.visible = toast_t > 0.0 and not credits.visible
	if ribbon_t > 0.0:
		ribbon_t -= delta
		var age := ribbon_len - ribbon_t
		var grow := clampf(age / 0.3, 0.0, 1.0)
		ribbon.modulate.a = clampf(minf(age / 0.22, ribbon_t / 0.6), 0.0, 1.0)
		ribbon.pivot_offset = ribbon.size * 0.5
		var s := 1.0 - 0.1 * pow(1.0 - grow, 3.0)
		ribbon.scale = Vector2(s, s)
	ribbon.visible = ribbon_t > 0.0 and not credits.visible
	if not ribbon_next.is_empty() and (not story.visible or story_t <= 0.4):
		var rn: Array = ribbon_next
		ribbon_next = []
		announce(rn[0], rn[1], minf(rn[2], 2.5), rn[3])
	if camp_card.visible and camp_key.text == "Enter":  # the keycap glows softly: press me
		var p := 0.5 + 0.5 * sin(card_clock * 3.5)
		camp_key_box.modulate = Color(1, 1, 1).lerp(Color(1.35, 1.2, 0.95), p)
	else:
		camp_key_box.modulate = Color.WHITE
	if credits_t < 0.0:
		return
	var fast := 4.0 if Input.is_key_pressed(KEY_SPACE) else 1.0
	credits_t += delta * (fast * credits_speed if credits_t > CREDIT_STORY else fast)
	var t := credits_t
	var vp := root.get_viewport().get_visible_rect().size
	credits_dark.modulate.a = clampf(t / 2.5, 0.0, 1.0) * 0.62 + clampf((t - CREDIT_STORY) / 1.5, 0.0, 1.0) * 0.38
	credits_sky.modulate.a = clampf((t - CREDIT_STORY) / 1.5, 0.0, 1.0)
	credits_top.modulate.a = clampf((t - CREDIT_STORY) / 1.5, 0.0, 1.0)
	credits_top.visible = t > CREDIT_STORY
	for f in ["FadeTop", "FadeBottom"]:
		credits.get_node(f).modulate.a = clampf((t - CREDIT_STORY) / 1.5, 0.0, 1.0)
	credits_story.modulate.a = clampf(minf((t - 0.8) / 1.2, (CREDIT_STORY + 0.6 - t) / 0.8), 0.0, 1.0)
	credits_btns.modulate.a = clampf((t - 3.0) / 1.0, 0.0, 1.0)
	var rt := t - CREDIT_STORY - 0.6
	credits_roll.visible = rt > 0.0
	if credits_roll.visible:
		var h := credits_roll.get_combined_minimum_size().y
		# it stops on "Thank you" (build 23: and with the UPI block, just above the buttons)
		var stop := vp.y - h - 150.0 if support_on else vp.y * 0.5 - h + 70.0
		credits_roll.position.y = maxf(vp.y + 10.0 - rt * CREDIT_SPEED, stop)


# ---------------------------------------------------------------- build 20: story cutscenes

signal cut_finished

var cut: Control
var cut_video: VideoStreamPlayer
var cut_note: Label
var cut_key: PanelContainer
var cut_a := 0.0      # how far the black has faded in
var cut_out := false  # fading away after the video


func _build_cut() -> void:
	cut = Control.new()
	cut.set_anchors_preset(Control.PRESET_FULL_RECT)
	cut.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(cut)
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cut.add_child(bg)
	var fit := AspectRatioContainer.new()  # 16:9, black bars on other screens
	fit.ratio = 16.0 / 9.0
	fit.set_anchors_preset(Control.PRESET_FULL_RECT)
	fit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cut.add_child(fit)
	cut_video = VideoStreamPlayer.new()
	cut_video.expand = true
	cut_video.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fit.add_child(cut_video)
	cut_video.finished.connect(func() -> void: cut_finished.emit())
	var row := HBoxContainer.new()  # the skip key, bottom right, faint so it doesn't sit on the film
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.anchor_left = 1.0
	row.anchor_right = 1.0
	row.anchor_top = 1.0
	row.anchor_bottom = 1.0
	row.offset_right = -26.0
	row.offset_bottom = -22.0
	row.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	row.modulate.a = 0.75
	cut.add_child(row)
	cut_note = _label(row, 15, Color(1.0, 0.92, 0.78))
	cut_note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cut_key = PanelContainer.new()
	var kb := _box(Color(0.24, 0.16, 0.1, 0.9), 8)
	kb.border_color = Color(0.1, 0.06, 0.03)
	kb.border_width_bottom = 3
	kb.content_margin_left = 11
	kb.content_margin_right = 11
	kb.content_margin_top = 5
	kb.content_margin_bottom = 6
	cut_key.add_theme_stylebox_override("panel", kb)
	cut_key.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(cut_key)
	_label(cut_key, 14, Color(1.0, 0.9, 0.7)).text = "Enter"
	var skip := _label(row, 15, Color(1.0, 0.92, 0.78))
	skip.text = "Skip"
	skip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cut.visible = false


func show_cutscene(stream: VideoStream) -> void:
	cut_video.stream = stream
	cut_note.text = ""
	cut_key.visible = true
	cut_a = 0.0
	cut_out = false
	cut.modulate.a = 0.0
	cut.visible = true
	cut.move_to_front()
	cut_video.play()


func hide_cutscene() -> void:
	cut_out = true


func set_cut_note(text: String) -> void:
	cut_note.text = text


func _tick_cut(delta: float) -> void:
	if cut == null or not cut.visible:
		return
	cut_a = clampf(cut_a + (-delta / 0.6 if cut_out else delta / 0.5), 0.0, 1.0)
	cut.modulate.a = cut_a
	if cut_out and cut_a <= 0.0:
		cut_video.stop()
		cut_video.stream = null
		cut.visible = false


## Build 20: a small solid label chip (weapon pick tags, "endings discovered").
func _chip(parent: Node, text: String, bg: Color, fg: Color, size := 11) -> PanelContainer:
	var p := PanelContainer.new()
	var b := _box(bg, 9)
	b.content_margin_left = 7
	b.content_margin_right = 7
	b.content_margin_top = 1
	b.content_margin_bottom = 2
	p.add_theme_stylebox_override("panel", b)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	var l := _label(p, size, fg)
	l.text = text
	return p
