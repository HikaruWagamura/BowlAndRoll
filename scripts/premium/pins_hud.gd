extends CanvasLayer

## Everything drawn over a game of Pins.

signal leave_requested
signal again
signal hand_picked(to: float)

const Kit := preload("res://scripts/premium/premium_kit.gd")
const Pause := preload("res://scripts/premium/pause_sheet.gd")
const GoButton := preload("res://scripts/premium/go_button.gd")

var game
var root: Control
var W := 390.0
var H := 844.0
var T := 0.0
var B := 0.0
var _top: Control
var _low: Control
var _call: Control
var _sheet: Control
var _power: Control
var _score: Label
var _rack := 1
var _total := 3
var _busy := false
var _hint: Label


func _ready() -> void:
	layer = 5
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_measure()
	get_viewport().size_changed.connect(func() -> void:
		_measure()
		_draw_all()
	)
	_draw_all()


func profile():
	return get_tree().root.get_meta("flickdisc_profile") if get_tree().root.has_meta("flickdisc_profile") else null


func _measure() -> void:
	var view := get_viewport().get_visible_rect().size
	W = maxf(390.0, view.x / Kit.S)
	H = view.y / Kit.S
	T = 10.0
	if OS.has_feature("mobile"):
		var safe := DisplayServer.get_display_safe_area()
		var real := DisplayServer.window_get_size()
		if real.y > 0:
			T = clampf(float(safe.position.y) / real.y * H, 10.0, 48.0)
			B = clampf(float(real.y - safe.end.y) / real.y * H, 0.0, 30.0)


func blocks(at: Vector2) -> bool:
	return _sheet != null and _sheet.visible or at.y < (T + 120.0) * Kit.S


func _wipe(node: Control) -> void:
	if node != null and is_instance_valid(node):
		node.queue_free()


func _draw_all() -> void:
	_draw_top()
	_draw_low()


func _draw_top() -> void:
	_wipe(_top)
	_top = Kit.area(root, (W - 390.0) * 0.5, 0, 390, T + 150.0)
	var shade := Kit.fade(_top, (390.0 - W) * 0.5, 0, W, T + 130.0, Color(0.01, 0.02, 0.07, 0.85), Color(0.01, 0.02, 0.07, 0))
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hit := Kit.button(_top, "navy", 14, T + 8.0, 46, 46, _pause, "Pause")
	for i in 2:
		var line := ColorRect.new()
		line.color = Color.WHITE
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		Kit.put(hit.face, line, 16.0 + 9.0 * i, 14, 5, 17)
	_score = Kit.text(_top, str(game.score if game != null else 0), 95, T, 200, 58, 50, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
	Kit.foil(_score)
	Kit.text(_top, "End %d of 7" % _rack, 95, T + 55.0, 200, 22, 16, Kit.WHITE, "extra", HORIZONTAL_ALIGNMENT_CENTER)
	if game != null and game.times > 1 and not game.over:
		var tag := Kit.area(_top, 72, T + 14.0, 52, 32)
		Kit.plate(tag, "goldcard", 0, 0, 52, 32)
		Kit.text(tag, "x%d" % game.times, 0, 0, 52, 31, 19, Kit.GOLD, "black", HORIZONTAL_ALIGNMENT_CENTER)
	# The rack from above. Pins go out as they fall.
	var rows := 1
	while rows * (rows + 1) / 2 < _total:
		rows += 1
	var map := Kit.area(_top, 292, T + 6.0, 84, 84)
	Kit.plate(map, "card", 0, 0, 84, 84)
	var up: Array = []
	if game != null:
		for pin in game.pins:
			up.append([not pin.get_meta("out"), pin.get_meta("gold")])
	var dots := Kit.area(map, 8, 6, 68, 68)
	dots.draw.connect(func() -> void:
		var step := dots.size.x / float(rows)
		var n := 0
		for row in rows:
			for i in row + 1:
				var at := Vector2(dots.size.x * 0.5 + (float(i) - float(row) * 0.5) * step, dots.size.y - step * (float(row) + 0.5))
				var on: bool = n < up.size() and up[n][0]
				var tint := Color(1.0, 0.78, 0.25) if on and up[n][1] else (Color.WHITE if on else Color(1, 1, 1, 0.14))
				dots.draw_circle(at, step * 0.36, tint, true, -1.0, true)
				n += 1
	)


func _draw_low() -> void:
	_wipe(_low)
	_low = Kit.area(root, (W - 390.0) * 0.5, H - B - 84.0, 390, 84)
	if game == null or game.over:
		return
	_ends(_low, 84, 20, 222, 50, 13)
	if _busy:
		return
	for side in 2:
		var to := 1.0 if side == 0 else -1.0
		var on: bool = game != null and game.hand == to
		var hit := Kit.button(_low, "sky" if on else "navy", 12.0 if side == 0 else 320.0, 18, 58, 56, func() -> void:
			hand_picked.emit(to)
			_draw_low()
		, "Curve left" if side == 0 else "Curve right")
		var bend := Kit.area(hit.face, 13, 9, 32, 34)
		bend.draw.connect(func() -> void:
			var s := bend.size
			var flip := func(p: Vector2) -> Vector2: return Vector2(p.x if side == 0 else 1.0 - p.x, p.y) * s
			var line := PackedVector2Array()
			for k in 13:
				var t := float(k) / 12.0
				line.append(flip.call(Vector2(0.62, 1.0).lerp(Vector2(0.95, 0.45), t).lerp(Vector2(0.95, 0.45).lerp(Vector2(0.25, 0.14), t), t)))
			bend.draw_polyline(line, Color.WHITE, 5.0, true)
			bend.draw_colored_polygon(PackedVector2Array([flip.call(Vector2(0.0, 0.05)), flip.call(Vector2(0.42, -0.06)), flip.call(Vector2(0.28, 0.36))]), Color.WHITE)
		)


## The card: seven ends, what each was worth, gold for a strike.
func _ends(onto: Control, x: float, y: float, wide: float, tall: float, size: int) -> void:
	var each := wide / 7.0
	for i in 7:
		var cell := Kit.area(onto, x + each * i, y, each - 2.0, tall)
		var done: bool = i < game.card.size()
		var strike: bool = done and game.card[i]["strike"]
		var now: bool = i == game.card.size() and not game.over
		var back := Panel.new()
		var skin := StyleBoxFlat.new()
		skin.bg_color = Color("#F5B120") if strike else Color(0.03, 0.06, 0.20, 0.88)
		skin.border_color = Color.WHITE if now else (Color("#FFE39A") if strike else Color(0.42, 0.55, 1.0, 0.45))
		skin.set_border_width_all(3 if now else 2)
		skin.set_corner_radius_all(12)
		back.add_theme_stylebox_override("panel", skin)
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		Kit.put(cell, back, 0, 0, each - 2.0, tall)
		var ink := Color("#2A1700") if strike else Kit.WHITE
		Kit.text(cell, str(i + 1), 0, 4, each - 2.0, 14, 10, Color(ink, 0.75), "bold", HORIZONTAL_ALIGNMENT_CENTER)
		if done:
			Kit.text(cell, str(game.card[i]["points"]), 0, 17, each - 2.0, tall - 20.0, size, ink, "black", HORIZONTAL_ALIGNMENT_CENTER)


func show_rack(rack: int, total: int) -> void:
	_rack = rack
	_total = total
	_draw_top()
	var worth := "%d pins" % total
	if game.times > 1:
		worth += "  worth %d each" % game.times
	shout("Last end" if rack == 7 else "End %d" % rack, worth if rack > 1 else "One bowl. Get them all.", "steel", 1.3)
	if rack == 1:
		_wipe(_hint)
		_hint = Kit.text(root, "Pull back and let go", W * 0.5 - 180.0, H * 0.63, 360, 30, 19, Kit.WHITE, "extra", HORIZONTAL_ALIGNMENT_CENTER)


func rolling(on: bool) -> void:
	_busy = on
	if on:
		_wipe(_hint)
		_hint = null
	_draw_low()


func power(amount: float) -> void:
	if is_instance_valid(_hint):
		_hint.visible = amount <= 0.0
	if amount <= 0.0:
		_wipe(_power)
		_power = null
		return
	if _power == null:
		_power = Kit.area(root, W - 40.0, H * 0.40, 20, 220)
		var well := Panel.new()
		var skin := StyleBoxFlat.new()
		skin.bg_color = Color(0.02, 0.04, 0.13, 0.85)
		skin.border_color = Color(0.45, 0.58, 1.0, 0.7)
		skin.set_border_width_all(2)
		skin.set_corner_radius_all(14)
		well.add_theme_stylebox_override("panel", skin)
		well.mouse_filter = Control.MOUSE_FILTER_IGNORE
		Kit.put(_power, well, 0, 0, 20, 220)
		var fill := ColorRect.new()
		fill.name = "Fill"
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_power.add_child(fill)
	var bar: ColorRect = _power.get_node("Fill")
	var tall := 208.0 * amount
	bar.position = Vector2(6, 214.0 - tall) * Kit.S
	bar.size = Vector2(8, tall) * Kit.S
	bar.color = Color("#FFD23C").lerp(Color("#FF3D3D"), clampf(amount * 1.5 - 0.5, 0.0, 1.0))


func show_shot(fell: int, points: int, worth: int, strike: bool, extra: int, last: bool) -> void:
	_draw_all()
	if _score != null:
		_score.pivot_offset = _score.size * 0.5
		_score.scale = Vector2.ONE * 1.35
		create_tween().tween_property(_score, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var won := "Gold pin +%d" % (extra * worth) if extra > 0 else ""
	if strike:
		shout("Strike!", won if last else "Next end worth x%d" % (worth + 1), "gold", 1.9)
	elif fell > 0:
		var sum := "%d x %d" % [fell, worth] if worth > 1 else ("%d pin" % fell if fell == 1 else "%d pins" % fell)
		shout("+%d" % points, sum + ("   " + won if won != "" else ""), "steel", 1.5)
	else:
		shout("Gutter" if game._in_trough else "Missed", "", "steel", 1.3)


func shout(big: String, small: String, metal: String, secs: float) -> void:
	_wipe(_call)
	_call = Kit.area(root, (W - 390.0) * 0.5, H * 0.17, 390, 130)
	var word := Kit.foil(Kit.text(_call, big, 0, 0, 390, 84, 68 if big.length() < 9 else 56, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER), metal)
	word.pivot_offset = word.size * 0.5
	word.scale = Vector2.ONE * 2.2
	word.modulate.a = 0.0
	var under := Kit.text(_call, small, 0, 80, 390, 32, 23, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
	under.modulate.a = 0.0
	var move := _call.create_tween()
	move.tween_property(word, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	move.parallel().tween_property(word, "modulate:a", 1.0, 0.10)
	move.tween_property(under, "modulate:a", 1.0, 0.14)
	move.tween_interval(secs - 0.7)
	move.tween_property(_call, "modulate:a", 0.0, 0.25)


func shut() -> void:
	_wipe(_sheet)
	_sheet = null
	_busy = false


func _pause() -> void:
	_cover()
	Pause.fill(_sheet, [
		["Carry on", "gold", shut],
		["Start again", "navy", func() -> void: again.emit()],
		["Leave", "navy", func() -> void: leave_requested.emit()],
	])


func _cover() -> void:
	shut()
	_sheet = Control.new()
	_sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(_sheet)


func show_end(score: int, strikes: int, gold: int) -> void:
	_cover()
	_busy = true
	_draw_low()
	Kit.fade(_sheet, 0, 0, W, H, Color(0.01, 0.02, 0.07, 0.30), Color(0.01, 0.02, 0.07, 0.94))
	var who = profile()
	var best := int(who.best_pins) if who != null else score
	var record: bool = score >= best and score > 0
	var page := Kit.area(_sheet, (W - 390.0) * 0.5, H - B - 480.0, 390, 480)
	Kit.foil(Kit.text(page, "New best" if record else "Final score", 0, 0, 390, 50, 36, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER), "steel")
	var big := Kit.foil(Kit.text(page, str(score), 0, 44, 390, 110, 96, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER))
	big.pivot_offset = big.size * 0.5
	big.scale = Vector2.ONE * 0.4
	create_tween().tween_property(big, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var facts := [["Strikes", str(strikes)], ["Best", str(maxi(best, score))], ["Gold", "+%d" % gold]]
	for i in 3:
		var x := 14.0 + 122.0 * i
		Kit.plate(page, "card", x, 166, 118, 70)
		Kit.text(page, facts[i][0], x, 177, 118, 18, 13, Kit.SOFT, "bold", HORIZONTAL_ALIGNMENT_CENTER)
		Kit.text(page, facts[i][1], x, 195, 118, 32, 24, Kit.GOLD if i == 2 else Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
	_ends(page, 14, 250, 364, 66, 20)
	var event: Dictionary = game.event
	if str(event.get("kind", "")) == "set":
		Kit.big_button(page, "Send it to %s" % event["to"], 14, 334, 362, 60, func() -> void:
			game.event_over.emit(event, score)
			leave_requested.emit()
		, "gold", 20)
		Kit.big_button(page, "Play another", 14, 406, 362, 48, func() -> void: again.emit(), "navy", 16)
		return
	if str(event.get("kind", "")) == "dare":
		var beat: bool = score > int(event["beat"])
		Kit.big_button(page, "You beat %s!" % event["who"] if beat else "%s keeps it with %d" % [event["who"], int(event["beat"])], 14, 334, 362, 60, func() -> void: leave_requested.emit(), "gold", 19)
		return
	GoButton.put(page, 334, "pins", func() -> void: again.emit())
	Kit.big_button(page, "Done", 14, 406, 362, 48, func() -> void: leave_requested.emit(), "navy", 16)
