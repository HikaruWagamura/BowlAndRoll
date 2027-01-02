extends Control

## Everything written on the glass at the Range: your score, the signs over
## the targets, the big numbers when you land one, and the card at the end.

signal again
signal home

const Kit := preload("res://scripts/premium/premium_kit.gd")
const GoButton := preload("res://scripts/premium/go_button.gd")
const Layout := preload("res://scripts/range_layout.gd")
const ClubEconomy := preload("res://scripts/economy.gd")

var ui
var green
var pulling := false
var rolling := false
var reach := 0.0
var show_signs := true
var _score: Label
var _best: Label
var _card: Control
var _dots: Control
var _shown := 0.0
var _want := 0
var bowls_max := Layout.BOWLS
## For a round that is for something: its own words and its own buttons.
var heading := ""
var note := ""
var choices: Array = []
var _left := Layout.BOWLS
var _gold_next := false
var _signs: Control
var _pop: Control
var _end: Control
var _boxes := {}
var _taken := {}
var _reach_tag: Label
var _step := {}


func wear(owner_ui) -> void:
	ui = owner_ui
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)
	ui.add_child(self)
	ui.move_child(self, 0)
	_signs = Control.new()
	_signs.mouse_filter = MOUSE_FILTER_IGNORE
	_signs.set_anchors_preset(PRESET_FULL_RECT)
	_signs.draw.connect(_draw_signs)
	add_child(_signs)
	_card = Kit.area(self, 69, 0, 252, 60)
	Kit.plate(_card, "card", 0, 0, 252, 60)
	Kit.text(_card, "Range", 16, 0, 70, 59, 16)
	_score = Kit.text(_card, "0", 66, -1, 120, 60, 29, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
	Kit.foil(_score)
	Kit.text(_card, "Best", 176, 10, 62, 18, 12, Kit.SOFT, "bold", HORIZONTAL_ALIGNMENT_RIGHT)
	_best = Kit.text(_card, "0", 158, 27, 80, 22, 16, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_RIGHT)
	_reach_tag = Kit.text(self, "", 0, 0, 90, 26, 18)
	_reach_tag.visible = false
	_dots = Control.new()
	_dots.mouse_filter = MOUSE_FILTER_IGNORE
	_dots.draw.connect(_draw_dots)
	ui.skin._card.add_child(_dots)
	_dots.position = Vector2(14, 45) * Kit.S


func best(points: int) -> void:
	_best.text = Kit.thousands(points) if points > 0 else "None"


func score(points: int, at_once: bool = false) -> void:
	_want = points
	if at_once:
		_shown = points


func bowls(left: int, gold_bowl: bool) -> void:
	_left = left
	_gold_next = gold_bowl
	_dots.queue_redraw()


func _process(delta: float) -> void:
	if ui == null:
		return
	# The match bar does the work. Its middle and its wind dial make way.
	ui.board.visible = false
	ui.weather_box.visible = false
	_card.position = ui.board.position + Vector2(-3.0, 0.0) * Kit.S
	var view := get_viewport_rect().size
	ui.overview_button.position = Vector2(view.x - 60.0 * Kit.S, ui.menu_button.position.y)
	ui.overview_button.size = Vector2(48, 48) * Kit.S
	if absf(_shown - _want) > 0.5:
		_shown = lerpf(_shown, _want, 1.0 - exp(-delta * 9.0))
		if absf(_shown - _want) < 1.0:
			_shown = _want
	var said := ("-" if _shown < -0.5 else "") + Kit.thousands(absi(int(round(_shown))))
	if _score.text != said:
		_score.text = said
	_reach_tag.visible = pulling
	if pulling:
		_reach_tag.text = "%d m" % int(round(reach))
		_reach_tag.position = ui.power_track.position + Vector2(ui.power_track.size.x + 9.0, ui.power_track.size.y * (1.0 - clampf(reach / Layout.REACH, 0.0, 1.0)) - 18.0)
	# The pull bar goes while the bowl is away, and in the fly-in.
	var here: bool = green != null and is_instance_valid(green)
	var ready: bool = here and green.chase and not green.flying() and not rolling and _end == null
	ui.power_track.modulate.a = move_toward(ui.power_track.modulate.a, 1.0 if ready else 0.0, delta * 6.0)
	ui.skin._card.visible = here and not green.flying() and not rolling and _end == null
	# The signs step back while a big number is up.
	var said_now: bool = _pop != null and is_instance_valid(_pop) and not pulling
	_signs.modulate.a = move_toward(_signs.modulate.a, 0.30 if said_now else 1.0, delta * 4.0)
	_signs.queue_redraw()


func _draw_dots() -> void:
	for i in bowls_max:
		var c := Vector2(8.0 + i * 24.0, 0.0)
		var spare := i < _left
		var gold := i == 0
		if spare:
			_dots.draw_circle(c, 8.5, Color("#FFB41E") if gold else Color("#2F6BFF"))
			_dots.draw_circle(c, 5.6, Color("#FFE7A6") if gold else Color("#A9C4FF"))
			_dots.draw_circle(c, 3.4, Color("#FFB41E") if gold else Color("#2F6BFF"))
		else:
			_dots.draw_arc(c, 7.4, 0.0, TAU, 24, Color(0.65, 0.74, 1.0, 0.45), 2.0, true)


func _box(tint: Color) -> StyleBoxFlat:
	if not _boxes.has(tint):
		var made := StyleBoxFlat.new()
		made.bg_color = tint.darkened(0.16)
		made.border_color = tint.lerp(Color.WHITE, 0.55)
		made.set_border_width_all(2)
		made.set_corner_radius_all(13)
		made.shadow_color = Color(0, 0.01, 0.08, 0.45)
		made.shadow_size = 5
		made.shadow_offset = Vector2(0, 3)
		made.anti_aliasing_size = 1.0
		_boxes[tint] = made
	return _boxes[tint]


func _draw_signs() -> void:
	if green == null or not is_instance_valid(green) or not show_signs:
		return
	var cam: Camera3D = green.view_camera()
	if cam == null:
		return
	var rows: Array = []
	for i in green.targets.size():
		var t: Dictionary = green.targets[i]
		rows.append([green.sign_at(i), ("-" if int(t["gold"]) < 0 else "") + Kit.thousands(absi(int(t["gold"]))), t["color"]])
	for i in green.gates.size():
		rows.append([green.gate_sign(i), "x%d" % int(green.gates[i]["times"]), green.gates[i]["color"]])
	for i in rows.size():
		(rows[i] as Array).append(i)
	# Nearest first. One that would sit on a nearer sign steps up above it.
	rows.sort_custom(func(a: Array, b: Array) -> bool: return (a[0] as Vector3).z > (b[0] as Vector3).z)
	var eye := cam.global_position
	var wide := get_viewport_rect().size
	var placed: Array[Rect2] = []
	var ease_by := 1.0 - exp(-get_process_delta_time() * 12.0)
	for row in rows:
		var at: Vector3 = row[0]
		if cam.is_position_behind(at):
			continue
		var far := eye.distance_to(at)
		if far < 3.0:
			continue
		var px := cam.unproject_position(at)
		if px.x < -60.0 or px.x > wide.x + 60.0 or px.y < 120.0 or px.y > wide.y:
			continue
		var size := clampf(520.0 / far, 15.0, 27.0)
		if str(row[1]).length() > 4:
			size = maxf(size, 19.0)
		var w: float = Kit.BLACK.get_string_size(row[1], HORIZONTAL_ALIGNMENT_LEFT, -1, int(size)).x
		var pad := size * 0.48
		var h := size * 1.36
		var spot := Rect2(px.x - w * 0.5 - pad, px.y - h, w + pad * 2.0, h)
		var up := 0.0
		for other in placed:
			if Rect2(spot.position - Vector2(0.0, up), spot.size).grow(2.0).intersects(other):
				up = spot.end.y - other.position.y + 3.0
		up = lerpf(float(_step.get(row[3], up)), up, ease_by)
		_step[row[3]] = up
		spot.position.y -= up
		placed.append(spot)
		row.append_array([spot, size, w])
	rows.reverse()
	for row in rows:
		if row.size() < 7:
			continue
		var tint: Color = row[2]
		var spot: Rect2 = row[4]
		var size: float = row[5]
		_signs.draw_style_box(_box(tint), spot)
		var ink := Color("#3A1F00") if tint.get_luminance() > 0.62 else Color.WHITE
		_signs.draw_string(Kit.BLACK, Vector2(spot.get_center().x - float(row[6]) * 0.5, spot.get_center().y + size * 0.36), row[1], HORIZONTAL_ALIGNMENT_LEFT, -1, int(size), ink)


# ---- The big numbers --------------------------------------------------------

func pop(big: String, small: String, metal: String = "gold", hold: float = 1.5) -> void:
	if _pop != null and is_instance_valid(_pop):
		_pop.queue_free()
	var view := get_viewport_rect().size
	_pop = Kit.area(self, 0, 0, 390, 130)
	_pop.position = Vector2((view.x - 390.0 * Kit.S) * 0.5, view.y * 0.205)
	_pop.pivot_offset = Vector2(195, 50) * Kit.S
	var title := Kit.text(_pop, big, 0, 0, 390, 84, 66 if big.length() < 7 else 54, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
	if metal == "gold":
		Kit.foil(title)
	else:
		title.add_theme_color_override("font_color", Kit.DOWN if metal == "bad" else Color(metal))
	if small != "":
		var w := Kit.width_of(small, 17.0) + 34.0
		Kit.plate(_pop, "card", 195.0 - w * 0.5, 82, w, 36)
		Kit.text(_pop, small, 0, 82, 390, 35, 17, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
	_pop.scale = Vector2(0.4, 0.4)
	_pop.modulate.a = 0.0
	var run := _pop.create_tween()
	run.set_parallel(true)
	run.tween_property(_pop, "scale", Vector2.ONE, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	run.tween_property(_pop, "modulate:a", 1.0, 0.12)
	run.chain().tween_interval(hold)
	run.chain().tween_property(_pop, "modulate:a", 0.0, 0.25)
	run.chain().tween_callback(_pop.queue_free)


# ---- The end of a round -----------------------------------------------------

func finish(rows: Array, total: int, old_best: int, gold: int) -> void:
	clear_finish()
	show_signs = false
	var view := get_viewport_rect().size
	var tall := view.y / Kit.S
	var wide := view.x / Kit.S
	_end = Control.new()
	_end.mouse_filter = MOUSE_FILTER_STOP
	_end.set_anchors_preset(PRESET_FULL_RECT)
	_end.z_index = 30
	ui.add_child(_end)
	Kit.fade(_end, 0, 0, wide, tall * 0.45, Color(Kit.NIGHT, 0.94), Color(Kit.NIGHT, 0.74))
	Kit.fade(_end, 0, tall * 0.45, wide, tall * 0.55, Color(Kit.NIGHT, 0.74), Kit.NIGHT)
	var col := Kit.area(_end, (wide - 390.0) * 0.5, 0, 390, tall)
	var pad: Vector2 = ui._safe_pad() / Kit.S
	var row_h := clampf((tall - 430.0 - pad.x - pad.y) / maxf(rows.size(), 1.0), 34.0, 47.0)
	var need := 156.0 + rows.size() * row_h + 20.0 + 158.0
	var y := pad.x + maxf(14.0, (tall - pad.x - pad.y - need) * 0.42)
	var record := total > old_best and total > 0
	Kit.text(col, heading if heading != "" else ("New best!" if record else "Round over"), 0, y, 390, 30, 24, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
	var number := Kit.text(col, "0", 0, y + 24.0, 390, 92, 80, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
	Kit.foil(number)
	var under := "%s up on your last best" % Kit.thousands(total - old_best) if record and old_best > 0 else ("Your first score on the board" if record else ("Your best is %s" % Kit.thousands(old_best) if old_best > 0 else "Blue rings are the easy ones"))
	Kit.text(col, note if note != "" else under, 0, y + 122.0, 390, 22, 15, Kit.SOFT, "bold", HORIZONTAL_ALIGNMENT_CENTER)
	y += 156.0
	var box := rows.size() * row_h + 20.0
	Kit.plate(col, "card", 14, y, 362, box)
	for i in rows.size():
		var row: Dictionary = rows[i]
		var at := y + 10.0 + i * row_h
		if i > 0:
			var rule := ColorRect.new()
			rule.color = Color(0.62, 0.72, 1.0, 0.16)
			rule.mouse_filter = MOUSE_FILTER_IGNORE
			Kit.put(col, rule, 32, at, 326, 0.8)
		_disc(col, 34, at + row_h * 0.5 - 12.0, 24, row.get("color", Color("#55648F")))
		var extra := str(row.get("extra", ""))
		Kit.text(col, str(row["label"]), 70, at + (3.0 if extra != "" else 0.0), 190, row_h * (0.56 if extra != "" else 1.0), 16, Kit.WHITE, "extra")
		if extra != "":
			Kit.text(col, extra, 70, at + row_h * 0.52, 200, row_h * 0.38, 11.5, Color("#FFD765"), "bold")
		var points := int(row["points"])
		Kit.text(col, ("-" if points < 0 else "") + Kit.thousands(absi(points)), 250, at, 108, row_h, 19, Kit.DOWN if points < 0 else (Kit.GOLD if points > 0 else Kit.SOFT), "black", HORIZONTAL_ALIGNMENT_RIGHT)
	y += box + 12.0
	if gold > 0:
		var won := "%s gold won" % Kit.thousands(gold)
		var w := Kit.width_of(won, 17.0) + 28.0
		Kit.coin(col, 195.0 - w * 0.5, y + 1.0, 22)
		Kit.text(col, won, 195.0 - w * 0.5 + 28.0, y, w, 24, 17, Kit.GOLD)
	elif choices.is_empty():
		var none := "You have won all of today's gold here" if total >= ClubEconomy.RANGE_POINTS else "Score %d or more to win gold" % ClubEconomy.RANGE_POINTS
		Kit.text(col, none, 0, y, 390, 24, 14, Kit.SOFT, "black", HORIZONTAL_ALIGNMENT_CENTER)
	var low := tall - pad.y - 132.0
	if choices.is_empty():
		GoButton.put(col, low, "range", again.emit)
		Kit.big_button(col, "Home", 14, low + 72.0, 362, 52, home.emit, "navy", 18)
	for i in choices.size():
		Kit.big_button(col, str(choices[i][0]), 14, low + 72.0 * i, 362, 60 if i == 0 else 52, choices[i][2], str(choices[i][1]), 20 if i == 0 else 18)
	_end.modulate.a = 0.0
	var show := _end.create_tween()
	show.tween_property(_end, "modulate:a", 1.0, 0.25)
	show.tween_method(func(v: float) -> void:
		number.text = ("-" if v < -0.5 else "") + Kit.thousands(absi(int(round(v))))
	, 0.0, float(total), 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func clear_finish() -> void:
	show_signs = true
	if _end != null and is_instance_valid(_end):
		_end.queue_free()
	_end = null


static func _disc(parent: Node, x: float, y: float, side: float, tint: Color) -> void:
	var node := Kit.area(parent, x, y, side, side)
	node.draw.connect(func() -> void:
		var c := node.size * 0.5
		var r := node.size.x * 0.5
		node.draw_circle(c, r, tint)
		node.draw_circle(c, r * 0.68, Color("#F4F1EA"))
		node.draw_circle(c, r * 0.46, tint)
	)
