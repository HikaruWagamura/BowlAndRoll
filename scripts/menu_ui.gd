extends RefCounted

## The club's menu parts: glass, gold, sliding switches, small turning bowls
## and drawn icons. Gold means "this starts something". Lit blue means "this is the one you picked".

const INK := Color("#2B1700")
const CREAM := Color("#FFFFFF")
const MUTED := Color("#C6D6FF")
const GOLD := Color("#FFD350")
const GOLD_LOW := Color("#F3A71B")
## Picked. Buttons and switches with this fill get the lit plate.
const LIT := Color("#2F73F5")
const LIT_LOW := Color("#1B4FD0")
const LIT_RIM := Color(0.86, 0.93, 1.0, 0.8)
const RED := Color("#E5303B")
const BLUE := Color("#2E78FF")
const GREEN := Color("#35C46E")
## Panels, and the raised navy buttons that stand on them.
const GLASS := Color(0.066, 0.115, 0.290, 0.93)
const GLASS_LIFT := Color(0.128, 0.215, 0.470, 0.98)
const HAIR := Color(0.55, 0.69, 1.0, 0.24)

const BLACK := preload("res://assets/fonts/Inter-Black.otf")
const PLATE_SHADER := preload("res://shaders/ui_plate.gdshader")
const ORB_SHADER := preload("res://shaders/ui_orb.gdshader")

static var _display: FontVariation


## The heavy face the premium pages use, set a touch tight.
static func display() -> Font:
	if _display == null:
		_display = FontVariation.new()
		_display.base_font = BLACK
		_display.spacing_glyph = -1
		_display.spacing_space = 3
	return _display


## Lives in a class so the parts below can reach it too.
class Coat:
	static func is_gold(color: Color) -> bool:
		return color.r > 0.85 and color.g > 0.62 and color.g < 0.86 and color.b < 0.42 and color.a > 0.9


	static func box(fill: Color, border: Color, width: int, radius: int, side: int) -> StyleBoxFlat:
		var style := StyleBoxFlat.new()
		# Old plates all wore a gold wire. Keep gold for things you press to go.
		if is_gold(border) and not is_gold(fill):
			border = HAIR
			width = 1
		style.bg_color = fill
		style.border_color = border
		style.set_border_width_all(width)
		style.set_corner_radius_all(radius)
		style.corner_detail = 12
		style.content_margin_left = side
		style.content_margin_right = side
		style.content_margin_top = 6
		style.content_margin_bottom = 6
		return style


static func box(fill: Color, border: Color, width: int, radius: int, side: int) -> StyleBoxFlat:
	return Coat.box(fill, border, width, radius, side)


static func glass(radius: int = 24, side: int = 0) -> StyleBoxFlat:
	var style := box(GLASS, HAIR, 1, radius, side)
	style.shadow_color = Color(0.0, 0.01, 0.04, 0.30)
	style.shadow_size = 14
	style.shadow_offset = Vector2(0, 6)
	return style


static func paint(button: Button, fill: Color, border: Color, font_color: Color, radius: int, side: int, width: int = 1) -> void:
	var gold := Coat.is_gold(fill)
	var plate := button.get_node_or_null("Plate") as Plate
	var picked := fill == LIT
	var navy := fill == GLASS_LIFT
	var card := fill == GLASS
	if gold or picked or navy or card:
		if plate == null:
			plate = Plate.new()
			plate.name = "Plate"
			plate.show_behind_parent = true
			plate.set_anchors_preset(Control.PRESET_FULL_RECT)
			button.add_child(plate, false, Node.INTERNAL_MODE_FRONT)
		plate.visible = true
		if picked:
			plate.dress(Color("#7DB6FF"), LIT_LOW, float(radius), LIT_RIM).stand(LIT, Color("#0D2C80"))
			font_color = CREAM
		elif navy:
			plate.dress(Color("#3B5BAE"), Color("#182C6C"), float(radius), Color(1, 1, 1, 0.34)).stand(Color("#20397F"), Color("#081333"))
		elif card:
			plate.dress(Color("#22397F"), Color("#0D1840"), float(radius), Color(0.62, 0.75, 1.0, 0.34)).stand(Color("#142356"), Color("#081333"), 0.0)
		else:
			plate.dress(Color("#FFF3BD"), GOLD_LOW, float(radius), Color(1, 1, 1, 0.9), 0.30 if button.has_meta("cta") else 0.0).stand(GOLD, Color("#8A4B00"))
			font_color = INK
		var clear := box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, radius, side)
		if picked:
			clear.bg_color = Color(0.25, 0.49, 1.0, 0.02)
			clear.shadow_color = Color(0.25, 0.49, 1.0, 0.34)
			clear.shadow_size = 9
			clear.shadow_offset = Vector2(0, 2)
		if not card:
			clear.content_margin_bottom += 5
		if button.has_meta("cta"):
			clear.bg_color = Color(1.0, 0.70, 0.18, 0.02)
			clear.shadow_color = Color(1.0, 0.62, 0.12, 0.30)
			clear.shadow_size = 18
			clear.shadow_offset = Vector2(0, 5)
		for state in ["normal", "hover", "pressed", "disabled"]:
			button.add_theme_stylebox_override(state, clear)
	else:
		if plate != null:
			plate.visible = false
		button.add_theme_stylebox_override("normal", box(fill, border, width, radius, side))
		button.add_theme_stylebox_override("hover", box(fill, border, width, radius, side))
		button.add_theme_stylebox_override("pressed", box(fill.lightened(0.10), border, width, radius, side))
		button.add_theme_stylebox_override("disabled", box(fill, border, width, radius, side))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color", "font_hover_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, font_color)


## Buttons give under the thumb and spring back.
static func springy(button: BaseButton) -> void:
	if button.has_meta("springy"):
		return
	button.set_meta("springy", true)
	button.button_down.connect(func() -> void: _squash(button, 0.955, 0.07))
	button.button_up.connect(func() -> void: _squash(button, 1.0, 0.32))


static func _squash(button: BaseButton, to: float, secs: float) -> void:
	if not button.is_inside_tree():
		return
	button.pivot_offset = button.size * 0.5
	var tween := button.create_tween()
	tween.tween_property(button, "scale", Vector2(to, to), secs).set_trans(Tween.TRANS_BACK if to >= 1.0 else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Some names still arrive in capitals. The pages are set in plain case.
static func plain(text: String) -> String:
	var bits := text.split(" ")
	for i in bits.size():
		if i > 0 and bits[i] == "TO":
			bits[i] = "to"
		# Words only. A tally such as 50W-10L stays as it is.
		if bits[i].length() > 2 and bits[i].is_valid_identifier() and bits[i] == bits[i].to_upper():
			bits[i] = bits[i].capitalize()
	return " ".join(bits)


static func label(text: String, size: int, color: Color, font: Font) -> Label:
	var out := Label.new()
	out.text = text
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	out.add_theme_font_override("font", font)
	out.add_theme_font_size_override("font_size", size)
	out.add_theme_color_override("font_color", color)
	return out


class Plate extends ColorRect:
	var _mat: ShaderMaterial

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		color = Color.WHITE
		_mat = ShaderMaterial.new()
		_mat.shader = PLATE_SHADER
		_mat.set_shader_parameter("phase", randf())
		material = _mat
		resized.connect(_fit)

	func _fit() -> void:
		_mat.set_shader_parameter("box", size)

	func dress(from: Color, to: Color, radius: float, line: Color = HAIR, sheen: float = 0.0, slant: float = 0.0) -> Plate:
		_mat.set_shader_parameter("from", from)
		_mat.set_shader_parameter("to", to)
		_mat.set_shader_parameter("radius", radius)
		_mat.set_shader_parameter("line", line)
		_mat.set_shader_parameter("sheen", sheen)
		_mat.set_shader_parameter("slant", slant)
		_mat.set_shader_parameter("core", Color(0, 0, 0, 0))
		_mat.set_shader_parameter("lip_px", 0.0)
		_fit()
		return self

	## A colour through the middle and a dark edge underneath, so the button
	## stands off the page.
	func stand(core: Color, lip: Color, deep: float = 5.0) -> Plate:
		_mat.set_shader_parameter("core", core)
		_mat.set_shader_parameter("lip", lip)
		_mat.set_shader_parameter("lip_px", deep)
		return self


class Orb extends ColorRect:
	var _mat: ShaderMaterial

	func _init(fill: Color = RED, turn: float = 0.35, marks: bool = true) -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		color = Color.WHITE
		_mat = ShaderMaterial.new()
		_mat.shader = ORB_SHADER
		material = _mat
		_mat.set_shader_parameter("turn", turn)
		_mat.set_shader_parameter("phase", randf() * TAU)
		_mat.set_shader_parameter("marks", 1.0 if marks else 0.0)
		set_fill(fill)

	func set_fill(fill: Color) -> void:
		_mat.set_shader_parameter("fill", fill)
		var pale := fill.get_luminance() > 0.62
		_mat.set_shader_parameter("band", Color("#23406F") if pale else Color("#FBF3E6"))


## A row of choices with one lit thumb that slides to the pick.
class Segment extends Control:
	signal picked(index: int)
	var current := 0
	var _track: Panel
	var _thumb: Panel
	var _glow: Plate
	var _chips: Array[Button] = []
	var _tween: Tween
	var _font: Font
	var _px := 14
	var _names := PackedStringArray()

	func _init(captions: PackedStringArray, font: Font, px: int = 14) -> void:
		_font = font
		_px = px
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(0, 44)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_track = Panel.new()
		_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_track.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(_track)
		_thumb = Panel.new()
		_thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_thumb)
		_glow = Plate.new()
		_glow.set_anchors_preset(Control.PRESET_FULL_RECT)
		_thumb.add_child(_glow)
		resized.connect(_fit)
		set_names(captions)

	func set_names(captions: PackedStringArray) -> void:
		if captions == _names:
			return
		_names = captions
		for chip in _chips:
			remove_child(chip)
			chip.queue_free()
		_chips.clear()
		for i in captions.size():
			var chip := Button.new()
			chip.text = captions[i]
			chip.focus_mode = Control.FOCUS_NONE
			chip.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
			chip.clip_text = true
			chip.add_theme_font_override("font", _font)
			chip.add_theme_font_size_override("font_size", _px)
			for state in ["normal", "hover", "pressed", "disabled", "focus"]:
				chip.add_theme_stylebox_override(state, StyleBoxEmpty.new())
			chip.pressed.connect(func() -> void: picked.emit(i))
			add_child(chip)
			_chips.append(chip)
		current = clampi(current, 0, maxi(0, captions.size() - 1))
		_fit()

	func set_current(index: int) -> void:
		var moved := index != current
		current = clampi(index, 0, maxi(0, _chips.size() - 1))
		_ink()
		if _tween != null:
			_tween.kill()
		var goal := _slot(current)
		if not moved or not is_visible_in_tree():
			_thumb.position = goal.position
			_thumb.size = goal.size
			return
		_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_tween.tween_property(_thumb, "position", goal.position, 0.28)
		_tween.tween_property(_thumb, "size", goal.size, 0.28)

	func _slot(index: int) -> Rect2:
		var wide := (size.x - 6.0) / float(maxi(1, _chips.size()))
		return Rect2(3.0 + wide * float(index), 3.0, wide, size.y - 6.0)

	func _ink() -> void:
		for i in _chips.size():
			var col := Color.WHITE if i == current else MUTED
			for state in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
				_chips[i].add_theme_color_override(state, col)

	func _fit() -> void:
		var rad := int(minf(size.y * 0.5, 17.0))
		_track.add_theme_stylebox_override("panel", Coat.box(Color(0.022, 0.048, 0.135, 0.94), Color(0.36, 0.5, 0.92, 0.34), 1, rad, 0))
		var lift := Coat.box(Color(0.25, 0.49, 1.0, 0.02), Color(0, 0, 0, 0), 0, maxi(2, rad - 3), 0)
		lift.shadow_color = Color(0.25, 0.49, 1.0, 0.45)
		lift.shadow_size = 9
		lift.shadow_offset = Vector2(0, 1)
		_glow.dress(Color("#7DB6FF"), LIT_LOW, float(maxi(2, rad - 3)), LIT_RIM).stand(LIT, Color("#0D2C80"), 3.0)
		_thumb.add_theme_stylebox_override("panel", lift)
		for i in _chips.size():
			var slot := _slot(i)
			_chips[i].position = slot.position
			_chips[i].size = slot.size
		if _tween != null:
			_tween.kill()
		var goal := _slot(current)
		_thumb.position = goal.position
		_thumb.size = goal.size
		_ink()


## ON and OFF, as a switch that travels.
class Toggle extends Control:
	var on := true
	var _at := 1.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(56, 32)

	func set_on(value: bool) -> void:
		var goal := 1.0 if value else 0.0
		if on == value and is_equal_approx(_at, goal):
			return
		on = value
		if not is_visible_in_tree():
			_move(goal)
			return
		create_tween().tween_method(_move, _at, goal, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	func _move(at: float) -> void:
		_at = at
		queue_redraw()

	func _draw() -> void:
		var r := size.y * 0.5
		var track := Color(1, 1, 1, 0.16).lerp(GREEN, _at)
		draw_circle(Vector2(r, r), r, track, true, -1.0, true)
		draw_circle(Vector2(size.x - r, r), r, track, true, -1.0, true)
		draw_rect(Rect2(r, 0, size.x - r * 2.0, size.y), track)
		draw_circle(Vector2(lerpf(r, size.x - r, _at), r), r - 3.5, CREAM, true, -1.0, true)


## One drawn icon family. Same weight, same corners.
class Icon extends Control:
	var kind := "home"
	var ink := CREAM:
		set(value):
			ink = value
			queue_redraw()

	func _init(what: String = "home", color: Color = CREAM) -> void:
		kind = what
		ink = color
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var u := minf(size.x, size.y) / 24.0
		draw_set_transform(size * 0.5, 0.0, Vector2(u, u))
		var w := 2.2
		match kind:
			"home":
				_path([Vector2(-9, 0), Vector2(0, -8.5), Vector2(9, 0)], w)
				_path([Vector2(-6.4, -1.6), Vector2(-6.4, 8.4), Vector2(6.4, 8.4), Vector2(6.4, -1.6)], w)
				_path([Vector2(0, 8.2), Vector2(0, 3.2)], w)
			"profile":
				draw_arc(Vector2(0, -4.2), 4.2, 0, TAU, 28, ink, w, true)
				draw_arc(Vector2(0, 10.6), 8.4, PI * 1.06, PI * 1.94, 24, ink, w, true)
			"customise":
				draw_arc(Vector2.ZERO, 8.8, 0, TAU, 40, ink, w, true)
				draw_arc(Vector2.ZERO, 4.6, 0, TAU, 28, ink, w * 0.8, true)
				draw_circle(Vector2.ZERO, 1.5, ink, true, -1.0, true)
			"shop":
				_path([Vector2(-7.4, -3.6), Vector2(7.4, -3.6), Vector2(8.4, 8.4), Vector2(-8.4, 8.4), Vector2(-7.4, -3.6)], w)
				draw_arc(Vector2(0, -3.6), 4.0, PI, TAU, 18, ink, w, true)
			"settings":
				for row in [[-6.0, 3.2], [0.0, -3.6], [6.0, 1.4]]:
					_path([Vector2(-9, row[0]), Vector2(9, row[0])], w)
					draw_circle(Vector2(row[1], row[0]), 2.9, ink, true, -1.0, true)
			"back":
				_path([Vector2(3.4, -7), Vector2(-3.6, 0), Vector2(3.4, 7)], w * 1.2)
			"next":
				_path([Vector2(-3.4, -7), Vector2(3.6, 0), Vector2(-3.4, 7)], w * 1.2)
			"play":
				draw_colored_polygon(PackedVector2Array([Vector2(-5, -8), Vector2(8.4, 0), Vector2(-5, 8)]), ink)
			"lock":
				draw_rect(Rect2(-6.6, -1.4, 13.2, 9.8), ink)
				draw_arc(Vector2(0, -1.8), 4.4, PI, TAU, 18, ink, w, true)
			"friend":
				draw_arc(Vector2(-3, -4), 3.6, 0, TAU, 24, ink, w, true)
				draw_arc(Vector2(-3, 9.4), 7.0, PI * 1.08, PI * 1.92, 20, ink, w, true)
				_path([Vector2(8, -6), Vector2(8, 2)], w)
				_path([Vector2(4, -2), Vector2(12, -2)], w)
		draw_set_transform(Vector2.ZERO)

	func _path(points: Array, w: float) -> void:
		var line := PackedVector2Array(points)
		draw_polyline(line, ink, w, true)
		for p in points:
			draw_circle(p, w * 0.5, ink, true, -1.0, true)


## The little moving scene on each home tile.
class ModeArt extends Control:
	var kind := "live"
	var _t := 0.0
	var _a: Orb
	var _b: Orb

	func _init(what: String) -> void:
		kind = what
		_t = randf() * 3.0
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		if kind == "live" or kind == "solo" or kind == "range":
			_a = Orb.new(RED, 0.45)
			add_child(_a)
		if kind == "live":
			_b = Orb.new(BLUE, -0.45)
			add_child(_b)
		elif kind == "solo":
			_b = Orb.new(Color("#FBF6EA"), 0.0, false)
			add_child(_b)

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		_t += delta
		_step()
		queue_redraw()

	func _seat(orb: Orb, at: Vector2, d: float) -> void:
		orb.size = Vector2(d, d)
		orb.position = at - orb.size * 0.5

	func _step() -> void:
		var h := size.y
		var c := size * 0.5
		match kind:
			"live":
				# They roll in, kiss, and part.
				var beat := fmod(_t, 2.6) / 2.6
				var near := 1.0 - absf(beat * 2.0 - 1.0)
				near = near * near * (3.0 - 2.0 * near)
				var gap := lerpf(h * 0.78, h * 0.36, near)
				_seat(_a, c + Vector2(-gap, 0), h * 0.70)
				_seat(_b, c + Vector2(gap, 0), h * 0.70)
			"solo":
				var run := clampf(fmod(_t, 3.4) / 2.0, 0.0, 1.0)
				var ease_out := 1.0 - pow(1.0 - run, 3.0)
				_seat(_b, c + Vector2(h * 0.20, h * 0.04), h * 0.20)
				_seat(_a, c + Vector2(lerpf(-size.x * 0.62, -h * 0.07, ease_out), lerpf(h * 0.34, h * 0.08, ease_out)), h * 0.42)
				_a.modulate.a = clampf(fmod(_t, 3.4) * 5.0, 0.0, 1.0) * clampf((3.4 - fmod(_t, 3.4)) * 3.0, 0.0, 1.0)
			"range":
				var lap := fmod(_t, 2.4) / 2.4
				var side := sin(floorf(_t / 2.4) * 2.1) * 0.62
				var go := 1.0 - pow(1.0 - lap, 2.2)
				var foot := Vector2(c.x, h * 0.98)
				_seat(_a, foot + Vector2(sin(side) * h * 0.74 * go, -cos(side) * h * 0.74 * go), lerpf(h * 0.38, h * 0.20, go))

	func _oval(at: Vector2, r: float, color: Color, width: float = -1.0) -> void:
		draw_set_transform(at, 0.0, Vector2(1.0, 0.42))
		draw_circle(Vector2.ZERO, r, color, width < 0.0, width, true)
		draw_set_transform(Vector2.ZERO)

	func _draw() -> void:
		var h := size.y
		var c := size * 0.5
		match kind:
			"live":
				var beat := fmod(_t + 1.3, 2.6) / 2.6
				draw_circle(c, h * (0.10 + beat * 0.62), Color(1, 1, 1, 0.55 * (1.0 - beat)), false, 2.5, true)
			"solo":
				var at := c + Vector2(h * 0.14, h * 0.18)
				_oval(at, h * 0.66, Color(1, 1, 1, 0.16))
				_oval(at, h * 0.46, Color(1, 1, 1, 0.22))
				_oval(at, h * 0.25, Color(1.0, 0.78, 0.24, 0.55))
			"range":
				var foot := Vector2(c.x, h * 0.98)
				for i in 3:
					var lit := 0.5 + 0.5 * sin(_t * 2.6 - float(i) * 1.1)
					draw_arc(foot, h * (0.42 + float(i) * 0.21), -PI * 0.80, -PI * 0.20, 28, Color(1.0, 0.80, 0.28, 0.22 + 0.55 * lit), 3.5, true)
			"career":
				# The league ladder, with you on the way up.
				var step := h * 0.20
				for i in 4:
					var tall := h * (0.24 + 0.18 * float(i)) * (0.94 + 0.06 * sin(_t * 1.8 + float(i) * 0.9))
					var x := c.x + (float(i) - 1.5) * step * 1.15 - step * 0.45
					var top := GOLD if i == 3 else Color(1, 1, 1, 0.24 + 0.10 * float(i))
					draw_rect(Rect2(x, h * 0.96 - tall, step * 0.9, tall), top)
				var hop := c + Vector2(1.5 * step * 1.15, h * 0.46 - h * 0.80 - absf(sin(_t * 2.2)) * h * 0.05 + h * 0.12)
				_star(hop, h * 0.13, CREAM)

	func _star(at: Vector2, r: float, color: Color) -> void:
		var pts := PackedVector2Array()
		for i in 10:
			var a := float(i) * TAU / 10.0 - PI * 0.5 + sin(_t) * 0.1
			pts.append(at + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.45))
		draw_colored_polygon(pts, color)


## Rings that travel out while the club is being searched.
class Pulse extends Control:
	var on := true
	var tint := GOLD
	var _t := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		if on and is_visible_in_tree():
			_t += delta
			queue_redraw()

	func _draw() -> void:
		if not on:
			return
		draw_set_transform(size * 0.5, 0.0, Vector2(1.0, 0.30))
		for i in 3:
			var k := fmod(_t * 0.55 + float(i) / 3.0, 1.0)
			draw_circle(Vector2.ZERO, size.x * (0.20 + 0.34 * k), Color(tint.r, tint.g, tint.b, (1.0 - k) * 0.8), false, 5.0, true)
		draw_set_transform(Vector2.ZERO)


## One line of the search log. It ticks when the thing has really happened.
class LogRow extends Control:
	var state := "wait"
	var _t := 0.0
	var _text: Label
	var _side: Label

	func _init(font: Font) -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(0, 34)
		_text = _line(font, 15, CREAM)
		_text.offset_left = 36.0
		_side = _line(font, 13, MUTED)
		_side.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	func _line(font: Font, px: int, color: Color) -> Label:
		var out := Label.new()
		out.set_anchors_preset(Control.PRESET_FULL_RECT)
		out.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		out.mouse_filter = Control.MOUSE_FILTER_IGNORE
		out.add_theme_font_override("font", font)
		out.add_theme_font_size_override("font_size", px)
		out.add_theme_color_override("font_color", color)
		add_child(out)
		return out

	func say(next: String, text: String, side: String = "") -> void:
		_side.text = side
		if next == state and text == _text.text:
			return
		var changed := next != state
		state = next
		_text.text = text
		_text.modulate.a = 0.5 if state == "wait" else 1.0
		if changed and is_visible_in_tree():
			_t = 0.0
			_text.modulate.a = 0.0
			create_tween().tween_property(_text, "modulate:a", 0.5 if state == "wait" else 1.0, 0.3)
		queue_redraw()

	func _process(delta: float) -> void:
		if is_visible_in_tree():
			_t += delta
			if state == "run" or _t < 0.6:
				queue_redraw()

	func _draw() -> void:
		var c := Vector2(14.0, size.y * 0.5)
		var pop := clampf(_t * 4.0, 0.0, 1.0)
		match state:
			"wait":
				draw_circle(c, 8.0, Color(1, 1, 1, 0.28), false, 2.0, true)
			"run":
				draw_circle(c, 8.0, Color(1, 1, 1, 0.18), false, 2.5, true)
				draw_arc(c, 8.0, _t * 5.0, _t * 5.0 + 1.9, 18, GOLD, 2.5, true)
			"done":
				draw_circle(c, 9.0 * (0.6 + 0.4 * pop), GREEN, true, -1.0, true)
				var tick := PackedVector2Array([c + Vector2(-4.2, 0.2), c + Vector2(-1.2, 3.2)])
				if pop > 0.4:
					tick.append(c + Vector2(-1.2, 3.2).lerp(Vector2(4.6, -3.4), (pop - 0.4) / 0.6))
				draw_polyline(tick, INK, 2.4, true)
			"miss":
				draw_circle(c, 9.0, GOLD_LOW, true, -1.0, true)
				draw_line(c + Vector2(-4, 0), c + Vector2(4, 0), INK, 2.4, true)


## Pull back on the bowl and this shows where it will go.
class PullCue extends Control:
	var from := Vector2.ZERO
	var pull := Vector2.ZERO

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func show_pull(at: Vector2, by: Vector2) -> void:
		from = at
		pull = by
		queue_redraw()

	func _draw() -> void:
		if pull.length() < 14.0:
			return
		var dir := -pull.normalized()
		var hot := clampf(pull.length() / 170.0, 0.0, 1.0)
		var ink := GOLD.lerp(RED, clampf(hot * 1.4 - 0.5, 0.0, 1.0))
		for i in int(3.0 + hot * 6.0):
			var at := from + dir * (46.0 + float(i) * 17.0)
			var side := dir.orthogonal() * (9.0 - float(i) * 0.5)
			var fade := Color(ink.r, ink.g, ink.b, 1.0 - float(i) * 0.09)
			draw_polyline(PackedVector2Array([at - side - dir * 7.0, at, at + side - dir * 7.0]), fade, 4.0, true)
