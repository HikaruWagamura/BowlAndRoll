extends CanvasLayer

## Everything drawn over a game of Pins.

signal leave_requested
signal again
signal more
signal hand_picked(to: float)

const Kit := preload("res://scripts/premium/premium_kit.gd")
const Pause := preload("res://scripts/premium/pause_sheet.gd")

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
var _left := 3
var _bowls := 5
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
	Kit.text(_top, "Rack %d" % _rack, 95, T + 55.0, 200, 22, 16, Kit.WHITE, "extra", HORIZONTAL_ALIGNMENT_CENTER)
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
	if _busy:
		return
	var your := "royal"
	var who = profile()
	if who != null:
		your = who.bowl_ident()
	var each := minf(31.0, 196.0 / maxf(1.0, float(_bowls)))
	var wide := each * float(_bowls) + 20.0
	Kit.plate(_low, "pill", 195.0 - wide * 0.5, 24, wide, 44)
	for i in _bowls:
		Kit.bowl(_low, your, 195.0 - wide * 0.5 + 10.0 + each * i, 46.0 - each * 0.5, each)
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


func show_rack(rack: int, total: int) -> void:
	_rack = rack
	_total = total
	_left = total
	_draw_top()
	shout("Rack %d" % rack, "%d pins" % total if rack > 1 else "Knock them all down", "steel", 1.3)
	if rack == 1:
		_wipe(_hint)
		_hint = Kit.text(root, "Pull back and let go", W * 0.5 - 180.0, H * 0.63, 360, 30, 19, Kit.WHITE, "extra", HORIZONTAL_ALIGNMENT_CENTER)


func show_bowls(many: int) -> void:
	_bowls = many
	_draw_low()


func rolling(on: bool) -> void:
	_busy = on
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


func show_shot(fell: int, left: int, strike: bool, clear: bool, gold: int, back: int) -> void:
	_left = left
	_draw_top()
	if _score != null:
		_score.pivot_offset = _score.size * 0.5
		_score.scale = Vector2.ONE * 1.35
		create_tween().tween_property(_score, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var line := ""
	if back > 0:
		line = "+%d bowls" % back
	if gold > 0:
		line += ("  " if line != "" else "") + "+%d gold" % gold
	if strike:
		shout("Strike!", line, "gold", 1.7)
	elif clear:
		shout("Cleared!", line, "gold", 1.6)
	elif fell > 0:
		shout(str(fell), line if line != "" else "%d left" % left, "steel", 1.15)
	else:
		shout("Missed", "", "steel", 1.1)


func shout(big: String, small: String, metal: String, secs: float) -> void:
	_wipe(_call)
	_call = Kit.area(root, (W - 390.0) * 0.5, H * 0.24, 390, 130)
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


func show_end(score: int, rack: int, gold: int, price: int) -> void:
	_cover()
	_busy = true
	_draw_low()
	Kit.fade(_sheet, 0, 0, W, H, Color(0.01, 0.02, 0.07, 0.30), Color(0.01, 0.02, 0.07, 0.94))
	var who = profile()
	var best := int(who.best_pins) if who != null else score
	var record: bool = score >= best and score > 0
	var page := Kit.area(_sheet, (W - 390.0) * 0.5, H - B - 480.0, 390, 480)
	Kit.foil(Kit.text(page, "New best" if record else "Out of bowls", 0, 0, 390, 50, 36, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER), "steel")
	var big := Kit.foil(Kit.text(page, str(score), 0, 44, 390, 110, 96, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER))
	big.pivot_offset = big.size * 0.5
	big.scale = Vector2.ONE * 0.4
	create_tween().tween_property(big, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var facts := [["Rack", str(rack)], ["Best", str(maxi(best, score))], ["Gold", "+%d" % gold]]
	for i in 3:
		var x := 14.0 + 122.0 * i
		Kit.plate(page, "card", x, 166, 118, 70)
		Kit.text(page, facts[i][0], x, 177, 118, 18, 13, Kit.SOFT, "bold", HORIZONTAL_ALIGNMENT_CENTER)
		Kit.text(page, facts[i][1], x, 195, 118, 32, 24, Kit.GOLD if i == 2 else Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
	var rich: bool = who != null and who.gold() >= price
	var go_on := Kit.button(page, "goldcard", 14, 250, 362, 74, func() -> void: more.emit(), "3 more bowls for %d gold" % price)
	if not rich:
		go_on.face.modulate = Color(0.62, 0.62, 0.70)
		go_on.disabled = true
	var mine := "royal" if who == null else str(who.bowl_ident())
	for i in 3:
		Kit.bowl(go_on.face, mine, 14.0 + 26.0 * i, 16, 40)
	Kit.text(go_on.face, "Keep this rack going", 118, 13, 160, 24, 15)
	Kit.text(go_on.face, "3 more bowls", 118, 36, 160, 20, 13, Kit.GOLD_SOFT, "bold")
	Kit.coin(go_on.face, 284, 25, 22)
	Kit.text(go_on.face, str(price), 310, 0, 50, 72, 19, Kit.GOLD)
	Kit.big_button(page, "Play again", 14, 338, 362, 60, func() -> void: again.emit(), "gold", 23)
	Kit.big_button(page, "Done", 14, 410, 362, 48, func() -> void: leave_requested.emit(), "navy", 16)
