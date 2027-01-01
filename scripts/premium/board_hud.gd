extends Control

## Everything written over the Crock and Hole table. crokinole_ui still owns
## the rules, the pause sheet, and the count at the end of a round.

const Kit := preload("res://scripts/premium/premium_kit.gd")

const TableDisc := preload("res://scripts/premium/table_disc.gd")

signal pause_wanted
signal rules_wanted
signal board_wanted(on: bool)

var _col: Control
var _score: Label
var _round: Label
var _say: Label
var _more: Label
var _left: Label
var _card: Control
var _bar: Control
var _fill: Control
var _mark: Control
var _power := 0.0
var _whole := false
var _pulling := false
var _view: Control
var _shown := {"you": 0, "them": 0, "round": 1, "say": "", "more": "", "left": 8}
var _tall := 844.0
var _pad := Vector2(14, 20)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	resized.connect(_draw_up)
	_draw_up()


func _safe() -> Vector2:
	if DisplayServer.get_name() == "headless":
		return Vector2(14, 18)
	var window := Vector2(DisplayServer.window_get_size())
	var safe := DisplayServer.get_display_safe_area()
	if window.y <= 0.0 or safe.size.y <= 0:
		return Vector2(14, 18)
	var top := float(safe.position.y) / window.y * _tall
	var low := (window.y - float(safe.position.y + safe.size.y)) / window.y * _tall
	return Vector2(clampf(top + 8.0, 14.0, 70.0), clampf(low + 10.0, 18.0, 60.0))


func _draw_up() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var view := get_viewport_rect().size / Kit.S
	_tall = view.y
	_pad = _safe()
	Kit.fade(self, 0, 0, view.x, _pad.x + 120.0, Color(0.02, 0.03, 0.09, 0.78), Color(0.02, 0.03, 0.09, 0.0))
	_col = Kit.area(self, (view.x - 390.0) * 0.5, 0, 390, view.y)
	var y := _pad.x
	var stop := Kit.button(_col, "navy", 12, y + 4.0, 48, 48, func() -> void: pause_wanted.emit(), "Pause")
	for x in [17.0, 26.0]:
		_slab(stop.face, Rect2(x, 15, 5.5, 18), Color.WHITE, 2.0)
	var asked := Kit.button(_col, "navy", 330, y + 4.0, 48, 48, func() -> void: rules_wanted.emit(), "Rules")
	Kit.text(asked.face, "?", 0, -1, 48, 48, 22, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
	Kit.plate(_col, "card", 69, y, 252, 60)
	for side in [[79.0, true], [285.0, false]]:
		_chip(side[0], y + 17.0, side[1])
	Kit.text(_col, "You", 110, y + 18.0, 42, 24, 14, Kit.WHITE, "extra")
	Kit.text(_col, "Them", 236, y + 18.0, 44, 24, 14, Kit.WHITE, "extra", HORIZONTAL_ALIGNMENT_RIGHT)
	_score = Kit.text(_col, "", 145, y + 5.0, 100, 32, 24, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
	Kit.foil(_score)
	_round = Kit.text(_col, "", 125, y + 35.0, 140, 18, 12, Kit.SOFT, "extra", HORIZONTAL_ALIGNMENT_CENTER)
	_view = Kit.button(_col, "navy", 12, y + 68.0, 118, 44, _swap_view, "See the whole board")
	Kit.text(_view.face, "Zoom in" if _whole else "Whole board", 0, 0, 118, 42, 14, Kit.WHITE, "extra", HORIZONTAL_ALIGNMENT_CENTER)
	var low := _tall - _pad.y
	_bar = Kit.area(_col, 14, low - 26.0, 362, 24)
	Kit.plate(_bar, "track", 0, 0, 362, 24)
	_fill = Control.new()
	_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fill.draw.connect(_paint_fill)
	Kit.put(_bar, _fill, 4, 4, 354, 16)
	_mark = _slab(_bar, Rect2(0, -4, 8, 32), Color.WHITE, 4.0)
	_card = Kit.area(_col, 14, low - 100.0, 362, 64)
	Kit.plate(_card, "card", 0, 0, 362, 64)
	_say = Kit.text(_card, "", 15, 9, 268, 25, 18)
	_more = Kit.text(_card, "", 15, 34, 268, 20, 14, Kit.SOFT, "bold")
	Kit.text(_card, "Discs left", 270, 9, 78, 20, 13, Kit.SOFT, "bold", HORIZONTAL_ALIGNMENT_RIGHT)
	_left = Kit.text(_card, "", 288, 26, 60, 30, 24, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_RIGHT)
	Kit.foil(_left)
	_refresh()
	power(_power)


func _swap_view() -> void:
	_whole = not _whole
	board_wanted.emit(_whole)
	(_view.face.get_child(_view.face.get_child_count() - 1) as Label).text = "Zoom in" if _whole else "Whole board"


func _slab(parent: Control, box: Rect2, tint: Color, round_off: float) -> Panel:
	var made := Panel.new()
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var skin := StyleBoxFlat.new()
	skin.bg_color = tint
	skin.set_corner_radius_all(int(round_off * Kit.S))
	skin.shadow_color = Color(0, 0, 0, 0.4)
	skin.shadow_size = 3
	made.add_theme_stylebox_override("panel", skin)
	Kit.put(parent, made, box.position.x, box.position.y, box.size.x, box.size.y)
	return made


func _chip(x: float, y: float, yours: bool) -> void:
	_button_of(_col, x, y, 26.0, yours)


## A little disc in the colour that side is playing.
func _button_of(parent: Control, x: float, y: float, side: float, yours: bool) -> void:
	var tint := TableDisc.tint(yours, FlickKit.from_meta(get_tree()))
	if tint == TableDisc.BLUE or tint == TableDisc.RED:
		Kit.art(parent, Kit.tex("match/disc_%s.webp" % ("b" if tint == TableDisc.BLUE else "r")), x, y, side, side)
		return
	_slab(parent, Rect2(x, y, side, side), tint, side * 0.5)
	_slab(parent, Rect2(x + side * 0.2, y + side * 0.2, side * 0.6, side * 0.6), Color("#FFEDE2"), side * 0.3)
	_slab(parent, Rect2(x + side * 0.29, y + side * 0.29, side * 0.42, side * 0.42), tint, side * 0.21)


func _paint_fill() -> void:
	var wide := _fill.size.x * _power
	if wide < 6.0:
		return
	var tall := _fill.size.y
	var steps := 48
	var hot := [Color("#2CB6F5"), Color("#5BE08C"), Color("#FFE27A"), Color("#FF5A4A")]
	var at := [0.0, 0.5, 0.8, 1.0]
	var skin := StyleBoxFlat.new()
	skin.set_corner_radius_all(int(tall * 0.5))
	skin.bg_color = hot[0]
	_fill.draw_style_box(skin, Rect2(0, 0, minf(wide, tall * 1.5), tall))
	for i in steps:
		var a := float(i) / float(steps)
		var b := float(i + 1) / float(steps)
		var x0 := maxf(a * _fill.size.x, tall * 0.5)
		var x1 := minf(b * _fill.size.x, wide)
		if x1 <= x0:
			continue
		var tint: Color = hot[3]
		for k in 3:
			if a >= at[k] and a < at[k + 1]:
				tint = hot[k].lerp(hot[k + 1], (a - at[k]) / (at[k + 1] - at[k]))
		_fill.draw_rect(Rect2(x0, 0, x1 - x0 + 0.6, tall), tint)


func _refresh() -> void:
	if _score == null:
		return
	_score.text = "%d – %d" % [int(_shown["you"]), int(_shown["them"])]
	_score.add_theme_font_size_override("font_size", int((24.0 if _score.text.length() < 7 else 20.0) * Kit.S))
	_round.text = "Round %d of 4" % int(_shown["round"]) if int(_shown["round"]) <= 4 else "Extra round"
	_say.text = str(_shown["say"])
	_more.text = str(_shown["more"])
	_left.text = str(_shown["left"])


## The points on the board now, with the rounds won in the small line.
func board(you: int, them: int, number: int, left: int, rounds_you: int, rounds_them: int) -> void:
	_shown["you"] = you
	_shown["them"] = them
	_shown["round"] = number
	_shown["left"] = left
	_refresh()
	if _round != null and rounds_you + rounds_them > 0:
		_round.text = "Game %d–%d, round %d" % [rounds_you, rounds_them, number]


func say(line: String, more: String = "") -> void:
	_shown["say"] = line
	_shown["more"] = more
	_refresh()


func power(ratio: float) -> void:
	_power = clampf(ratio, 0.0, 1.0)
	if _fill == null:
		return
	_fill.queue_redraw()
	_mark.visible = _power > 0.01
	_mark.position.x = (4.0 + 354.0 * _power - 4.0) * Kit.S


## While you pull, only the power bar stays under your disc.
func pulling(on: bool) -> void:
	_pulling = on


func _process(delta: float) -> void:
	if _card != null:
		_card.modulate.a = move_toward(_card.modulate.a, 0.0 if _pulling else 1.0, delta * 7.0)


func low_card(on: bool) -> void:
	if _card != null:
		_card.visible = on
		_bar.visible = on
		_view.visible = on


var _tally: Control
signal carry_on
signal play_again


func clear_tally() -> void:
	if _tally != null:
		_tally.queue_free()
		_tally = null


## The count after a round. items are what each disc is worth, best first.
func tally(number: int, yours: Array, theirs: Array, award: Array, game: Array, rounds: int, more: bool = false) -> void:
	clear_tally()
	low_card(false)
	_tally = Kit.area(self, (get_viewport_rect().size.x / Kit.S - 390.0) * 0.5, 0, 390, _tall)
	var page := _tally
	var done: bool = not more
	var top := _tall - _pad.y - 372.0
	Kit.plate(page, "card", 14, top, 362, 368)
	var head := "Round to you" if award[0] == 2 else ("Round to them" if award[1] == 2 else "Level round")
	if done:
		head = "You win the game" if game[0] > game[1] else ("They win the game" if game[1] > game[0] else "All square")
	var title := Kit.text(page, head, 14, top + 14.0, 362, 42, 30, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
	if award[0] == 2 or (done and game[0] > game[1]):
		Kit.foil(title)
	var small := "Round %d of %d" % [number, rounds] if number <= rounds else "Extra round"
	if more and number >= rounds:
		small = "Level. One more round"
	Kit.text(page, small, 14, top + 54.0, 362, 22, 14, Kit.SOFT, "bold", HORIZONTAL_ALIGNMENT_CENTER)
	var y := top + 86.0
	for side in [["You", yours, "b"], ["Them", theirs, "r"]]:
		Kit.plate(page, "well", 28, y, 334, 66)
		_button_of(page, 40, y + 19.0, 28.0, side[2] == "b")
		Kit.text(page, side[0], 76, y + 10.0, 60, 22, 16)
		var sum := 0
		var bits := PackedStringArray()
		for value in side[1]:
			sum += int(value)
			bits.append(str(int(value)))
		var line := " + ".join(bits) if bits.size() > 0 else "None on the board"
		var size := 14.0
		while size > 10.0 and Kit.width_of(line, size, "bold") > 196.0:
			size -= 0.5
		Kit.text(page, line, 76, y + 32.0, 200, 22, size, Kit.SOFT, "bold")
		var total := Kit.text(page, "0", 272, y + 12.0, 78, 42, 34, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_RIGHT)
		Kit.foil(total)
		var climb := create_tween()
		climb.tween_interval(0.25 if side[2] == "b" else 0.75)
		climb.tween_method(func(v: float) -> void:
			if is_instance_valid(total):
				total.text = str(int(round(v))), 0.0, float(sum), 0.45)
		y += 74.0
	Kit.text(page, "Game  %d – %d" % [game[0], game[1]], 14, y + 2.0, 362, 28, 18, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
	Kit.big_button(page, "New game" if done else "Next round", 120, top + 298.0, 242, 56, func() -> void: carry_on.emit(), "gold", 19)
	Kit.big_button(page, "Replay", 28, top + 298.0, 84, 56, func() -> void: play_again.emit(), "navy", 15)
	page.modulate.a = 0.0
	create_tween().tween_property(page, "modulate:a", 1.0, 0.25)


## The number that fills the screen when a disc drops.
func shout(big: String, small: String, seconds: float = 1.5) -> void:
	var page := Kit.area(self, 0, 0, get_viewport_rect().size.x / Kit.S, _tall)
	var wide := get_viewport_rect().size.x / Kit.S
	Kit.fade(page, 0, 0, wide, 330, Color(0.02, 0.03, 0.09, 0.8), Color(0.02, 0.03, 0.09, 0.0))
	var number := Kit.text(page, big, 0, _pad.x + 66.0, wide, 170, 158, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
	number.add_theme_color_override("font_shadow_color", Color("#6B3A00"))
	number.add_theme_constant_override("shadow_offset_y", 9)
	Kit.foil(number)
	Kit.text(page, small, 0, _pad.x + 236.0, wide, 34, 23, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
	number.pivot_offset = number.size * 0.5
	number.scale = Vector2(0.4, 0.4)
	page.modulate.a = 0.0
	var pop := create_tween()
	pop.set_parallel(true)
	pop.tween_property(number, "scale", Vector2.ONE, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop.tween_property(page, "modulate:a", 1.0, 0.12)
	pop.chain().tween_interval(seconds)
	pop.chain().tween_property(page, "modulate:a", 0.0, 0.3)
	pop.chain().tween_callback(page.queue_free)
