class_name Storybook
extends RefCounted
## Build 20: the storybook look from Yash's reference pictures, shared by the title, the room, pause, tips,
## the final choice and the credits: a serif for titles (the PC's own Georgia, so no font file ships),
## gradient title words, keycaps, key-hint bars, and small drawn ornaments (blossom sprigs, sparkles,
## the two rings, a lantern, a paper plane, a leaf, a map pin).

const INK := Color(0.29, 0.2, 0.13)
const INK_DIM := Color(0.45, 0.36, 0.27)
const CREAM := Color(1.0, 0.97, 0.9, 0.97)
const BRASS := Color(0.78, 0.6, 0.34)
const GOLD := Color(0.96, 0.78, 0.38)
const BLUE := Color(0.42, 0.68, 0.96)
const PINK := Color(0.95, 0.5, 0.62)
const SERIFS := ["Georgia", "Cambria", "Constantia", "Palatino Linotype", "Book Antiqua", "Times New Roman",
	"DejaVu Serif", "Liberation Serif", "serif"]

static var _fonts := {}


## The title serif: Windows' Georgia (or the nearest serif the PC has).
static func serif(bold := true, italic := false) -> Font:
	var k := "%s%s" % [bold, italic]
	if not _fonts.has(k):
		var f := SystemFont.new()
		f.font_names = PackedStringArray(SERIFS)
		f.font_weight = 700 if bold else 400
		f.font_italic = italic
		f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
		_fonts[k] = f
	return _fonts[k]


static func label(parent: Node, text: String, size: int, c: Color, font: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	if font != null:
		l.add_theme_font_override("font", font)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


static func box(c: Color, r: int, border := Color(0, 0, 0, 0), bw := 2) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = c
	b.set_corner_radius_all(r)
	if border.a > 0.0:
		b.border_color = border
		b.set_border_width_all(bw)
	b.anti_aliasing = true
	return b


## A word filled with a top-to-bottom gradient, with a soft outline and shadow behind it.
static func gradient_word(parent: Node, text: String, size: int, top: Color, bottom: Color, font: Font,
		outline := Color(1, 1, 1, 0.9), outline_px := 10) -> Control:
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(holder)
	var back := label(holder, text, size, Color(0, 0, 0, 0), font)  # outline + shadow only
	back.add_theme_constant_override("outline_size", outline_px)
	back.add_theme_color_override("font_outline_color", outline)
	back.add_theme_color_override("font_shadow_color", Color(0.12, 0.06, 0.1, 0.45))
	back.add_theme_constant_override("shadow_offset_x", 0)
	back.add_theme_constant_override("shadow_offset_y", 5)
	back.add_theme_constant_override("shadow_outline_size", outline_px + 6)
	var front := label(holder, text, size, Color.WHITE, font)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/text_gradient.gdshader")
	m.set_shader_parameter("top", top)
	m.set_shader_parameter("bottom", bottom)
	front.material = m
	var fit := func() -> void:
		holder.custom_minimum_size = front.get_combined_minimum_size()
		m.set_shader_parameter("height", maxf(1.0, front.size.y))
	front.resized.connect(fit)
	fit.call()
	return holder


## A dark keycap with its key's name.
static func keycap(parent: Node, key: String, size := 14, light := false) -> PanelContainer:
	var p := PanelContainer.new()
	var b := box(Color(1, 0.98, 0.93, 0.95) if light else Color(0.2, 0.15, 0.12, 0.92), 6,
		Color(0.55, 0.45, 0.32, 0.7) if light else Color(0.06, 0.04, 0.03, 0.9), 1)
	b.border_width_bottom = 3
	b.content_margin_left = 8
	b.content_margin_right = 8
	b.content_margin_top = 2
	b.content_margin_bottom = 3
	p.add_theme_stylebox_override("panel", b)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(p)
	label(p, key, size, INK if light else Color(1.0, 0.92, 0.78))
	return p


## A see-through pill of key hints: [["Esc", "Pause"], ["M", "Music"], ["H", "Controls"]].
static func key_hints(parent: Node, pairs: Array) -> PanelContainer:
	var p := PanelContainer.new()
	var b := box(Color(0.1, 0.09, 0.08, 0.45), 22, Color(1, 1, 1, 0.22), 1)
	b.content_margin_left = 16
	b.content_margin_right = 16
	b.content_margin_top = 6
	b.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", b)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(row)
	for k in pairs.size():
		if k > 0:
			label(row, "·", 16, Color(1, 1, 1, 0.55))
		keycap(row, pairs[k][0], 13, true)
		label(row, pairs[k][1], 15, Color(1, 0.98, 0.94))
	return p


## A thin rule with words in the middle: ──── 1 · WHO WILL YOU BE? ────
static func divider(parent: Node, text: String, w := 520.0) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	var lw := maxf(30.0, (w - text.length() * 9.0) * 0.5 - 12.0)
	for k in 3:
		if k == 1:
			var l := label(row, text, 12, Color(0.62, 0.42, 0.18))
			var fv := FontVariation.new()
			fv.base_font = ThemeDB.fallback_font
			fv.spacing_glyph = 2
			l.add_theme_font_override("font", fv)
			continue
		var line := ColorRect.new()
		line.color = Color(BRASS, 0.55)
		line.custom_minimum_size = Vector2(lw, 1)
		line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(line)
	return row


## A small drawn ornament. kind: "sprig" (blossoms on a twig), "sparkle", "rings", "lantern", "plane",
## "leaf", "pin", "hill" (the credits' horizon with a tent), "dot".
static func ornament(parent: Node, kind: String, sz: Vector2, flip := false) -> Control:
	var o := Ornament.new()
	o.kind = kind
	o.custom_minimum_size = sz
	o.size = sz
	o.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if flip:
		o.scale.x = -1.0
		o.pivot_offset = sz * 0.5
	parent.add_child(o)
	return o


class Ornament extends Control:
	var kind := "sprig"
	var t := 0.0

	func _process(delta: float) -> void:
		if kind in ["sparkle", "lantern", "dot", "stars"]:
			t += delta
			queue_redraw()

	func _flower(c: Vector2, r: float, petal: Color) -> void:
		for k in 5:
			var a := TAU * k / 5.0 - PI / 2.0
			draw_circle(c + Vector2(cos(a), sin(a)) * r * 0.62, r * 0.5, petal)
		draw_circle(c, r * 0.32, Color(1.0, 0.86, 0.45))

	func _leaf(a: Vector2, dir: Vector2, l: float, c: Color) -> void:
		var n := dir.orthogonal().normalized() * l * 0.32
		var pts := PackedVector2Array()
		for k in 9:
			var f := k / 8.0
			pts.append(a + dir * l * f + n * sin(f * PI))
		for k in range(7, 0, -1):
			var f := k / 8.0
			pts.append(a + dir * l * f - n * sin(f * PI))
		draw_colored_polygon(pts, c)

	func _draw() -> void:
		var s := size
		match kind:
			"sprig":  # a curved twig with leaves and pink blossoms, rising from the bottom left
				var pts := PackedVector2Array()
				for k in 12:
					var f := k / 11.0
					pts.append(Vector2(s.x * (0.08 + 0.75 * f), s.y * (0.95 - 0.8 * f) + sin(f * PI) * s.y * 0.12))
				draw_polyline(pts, Color(0.55, 0.42, 0.28), maxf(1.5, s.x * 0.025), true)
				for k in [2, 5, 8]:
					var p: Vector2 = pts[k]
					_leaf(p, Vector2(0.7, -0.2 if k % 2 else 0.5).normalized(), s.x * 0.22, Color(0.45, 0.62, 0.34, 0.95))
				_flower(pts[11], s.x * 0.12, Color(0.98, 0.72, 0.8))
				_flower(pts[6] + Vector2(-s.x * 0.06, -s.y * 0.1), s.x * 0.09, Color(0.97, 0.66, 0.76))
				_flower(pts[3] + Vector2(s.x * 0.05, s.y * 0.04), s.x * 0.07, Color(1.0, 0.8, 0.86))
			"sparkle":
				var c := s * 0.5
				var r := s.x * 0.5 * (0.85 + 0.15 * sin(t * 3.0))
				var st := PackedVector2Array()
				for k in 8:
					var a := TAU * k / 8.0 - PI / 2.0
					st.append(c + Vector2(cos(a), sin(a)) * (r if k % 2 == 0 else r * 0.22))
				draw_colored_polygon(st, Color(1.0, 0.86, 0.45))
			"rings":
				var r := s.y * 0.36
				draw_arc(Vector2(s.x * 0.5 - r * 0.55, s.y * 0.5), r, 0, TAU, 40, BLUE, maxf(2.5, r * 0.22), true)
				draw_arc(Vector2(s.x * 0.5 + r * 0.55, s.y * 0.5), r, 0, TAU, 40, PINK, maxf(2.5, r * 0.22), true)
				draw_arc(Vector2(s.x * 0.5 - r * 0.55, s.y * 0.5), r, -0.6, 0.6, 12, BLUE, maxf(2.5, r * 0.22), true)
			"lantern":
				var c := Vector2(s.x * 0.5, s.y * 0.58)
				draw_circle(c, s.x * 0.48 * (0.9 + 0.1 * sin(t * 2.6)), Color(1.0, 0.78, 0.35, 0.22))
				draw_rect(Rect2(c.x - s.x * 0.2, c.y - s.y * 0.26, s.x * 0.4, s.y * 0.46), Color(1.0, 0.82, 0.42))
				for k in [-1.0, 1.0]:
					draw_line(Vector2(c.x + k * s.x * 0.2, c.y - s.y * 0.26), Vector2(c.x + k * s.x * 0.2, c.y + s.y * 0.2), Color(0.45, 0.3, 0.16), 2.0)
				draw_rect(Rect2(c.x - s.x * 0.26, c.y - s.y * 0.34, s.x * 0.52, s.y * 0.09), Color(0.45, 0.3, 0.16))
				draw_rect(Rect2(c.x - s.x * 0.26, c.y + s.y * 0.2, s.x * 0.52, s.y * 0.08), Color(0.45, 0.3, 0.16))
				draw_arc(Vector2(c.x, c.y - s.y * 0.38), s.x * 0.1, PI, TAU, 10, Color(0.45, 0.3, 0.16), 2.0)
				draw_circle(c, s.x * 0.08, Color(1.0, 0.96, 0.8))
			"plane":
				var a := Vector2(s.x * 0.05, s.y * 0.55)
				var b := Vector2(s.x * 0.95, s.y * 0.15)
				var c := Vector2(s.x * 0.42, s.y * 0.92)
				var m := Vector2(s.x * 0.45, s.y * 0.58)
				draw_colored_polygon(PackedVector2Array([a, b, m]), Color(1, 1, 1, 0.95))
				draw_colored_polygon(PackedVector2Array([m, b, c]), Color(0.86, 0.9, 0.96))
				draw_polyline(PackedVector2Array([a, b, c, m, a]), Color(0.36, 0.48, 0.62), 1.5, true)
				var h := Vector2(s.x * 0.72, s.y * 0.72)  # a little heart on the letter
				draw_circle(h + Vector2(-s.x * 0.035, 0), s.x * 0.05, PINK)
				draw_circle(h + Vector2(s.x * 0.035, 0), s.x * 0.05, PINK)
				draw_colored_polygon(PackedVector2Array([h + Vector2(-s.x * 0.08, s.y * 0.01), h + Vector2(s.x * 0.08, s.y * 0.01), h + Vector2(0, s.y * 0.1)]), PINK)
			"leaf":
				_leaf(Vector2(s.x * 0.1, s.y * 0.9), Vector2(0.75, -0.66).normalized(), s.x * 0.95, Color(0.5, 0.42, 0.12))
			"pin":
				draw_circle(Vector2(s.x * 0.5, s.y * 0.38), s.x * 0.34, Color(0.85, 0.55, 0.2))
				draw_colored_polygon(PackedVector2Array([Vector2(s.x * 0.2, s.y * 0.5), Vector2(s.x * 0.8, s.y * 0.5), Vector2(s.x * 0.5, s.y)]), Color(0.85, 0.55, 0.2))
				draw_circle(Vector2(s.x * 0.5, s.y * 0.38), s.x * 0.13, Color(1, 0.97, 0.9))
			"dot":
				draw_circle(s * 0.5, s.x * 0.5 * (0.8 + 0.2 * sin(t * 4.0)), Color(0.95, 0.72, 0.3))
			"stars":  # the credits' night sky: small twinkling stars, thinning toward the horizon
				var r := RandomNumberGenerator.new()
				r.seed = 7
				for k in 150:
					var p := Vector2(r.randf() * s.x, pow(r.randf(), 1.6) * s.y * 0.8)
					var a := 0.35 + 0.65 * (0.5 + 0.5 * sin(t * r.randf_range(0.6, 2.2) + k))
					draw_circle(p, r.randf_range(0.8, 2.2), Color(1, 0.97, 0.9, a * (1.0 - p.y / s.y)))
			"hill":  # the credits' horizon: a dark hill with a little tent glowing
				var pts := PackedVector2Array([Vector2(0, s.y)])
				for k in 41:
					var f := k / 40.0
					pts.append(Vector2(s.x * f, s.y * (0.55 - 0.18 * sin(f * PI * 1.3 + 0.4) - 0.06 * sin(f * 9.0))))
				pts.append(Vector2(s.x, s.y))
				draw_colored_polygon(pts, Color(0.12, 0.08, 0.14))
				var tx := s.x * 0.78
				var ty := s.y * 0.33
				draw_colored_polygon(PackedVector2Array([Vector2(tx - 40, ty + 34), Vector2(tx, ty - 6), Vector2(tx + 40, ty + 34)]), Color(0.2, 0.13, 0.18))
				draw_colored_polygon(PackedVector2Array([Vector2(tx - 8, ty + 34), Vector2(tx, ty + 14), Vector2(tx + 8, ty + 34)]), Color(1.0, 0.72, 0.38, 0.9))
