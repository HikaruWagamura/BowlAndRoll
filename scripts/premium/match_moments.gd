extends CanvasLayer

## The three moments a match is remembered for: your last bowl of a deciding
## end, the metres falling as it runs, and the tape when it is too close.

const Kit := preload("res://scripts/premium/premium_kit.gd")
const CLOSE_CALL := 0.05
const COUNT_Y := 118.0

var lawn
var _root: Control
var _banner: Control
var _counter: Control
var _metres: Label
var _under: Label
var _tape: Tape
var _tags: Array = []
var _watching := false
var _wait := 0
var measuring := false


## Two tapes, pulled from the jack to each side's nearest bowl.
class Tape extends Control:
	var ends: Array = []
	var from := Vector2.ZERO
	var pulled := 0.0

	func _draw() -> void:
		for i in ends.size():
			var to: Vector2 = from.lerp(ends[i], pulled)
			var run := to - from
			var tall := run.length()
			if tall < 4.0:
				continue
			var along := run / tall
			var across := along.orthogonal()
			draw_line(from + Vector2(3, 5), to + Vector2(3, 5), Color(0, 0, 0, 0.4), 15.0, true)
			draw_line(from, to, Color("#8A5A05"), 15.0, true)
			draw_line(from, to, Color("#FFD24A"), 12.0, true)
			draw_line(from - across * 3.5, to - across * 3.5, Color(1, 0.97, 0.78, 0.75), 2.0, true)
			var at := 7.0
			var n := 0
			while at < tall - 3.0:
				var deep := 6.0 if n % 5 == 0 else 3.4
				var mark := from + along * at + across * 6.0
				draw_line(mark, mark - across * deep, Color("#3A2503"), 1.6, true)
				at += 7.0
				n += 1
			draw_circle(to, 8.5, Color("#5B6478"))
			draw_circle(to, 6.0, Color("#E8EDF8"))
		draw_circle(from, 9.0, Color("#8A5A05"))
		draw_circle(from, 6.5, Color("#FFF1BF"))


func setup(match_node) -> void:
	lawn = match_node
	layer = 30
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)


func clear() -> void:
	_wait += 1
	measuring = false
	_watching = false
	_banner = null
	_counter = null
	_tape = null
	_tags = []
	for child in _root.get_children():
		_root.remove_child(child)
		child.queue_free()


func _column() -> Control:
	var view := get_viewport().get_visible_rect().size / Kit.S
	return Kit.area(_root, (view.x - 390.0) * 0.5, 0, 390, view.y)


func _tall() -> float:
	return get_viewport().get_visible_rect().size.y / Kit.S


## Safe area at the bottom, in design points.
func _foot() -> float:
	if DisplayServer.get_name() == "headless":
		return 0.0
	var window := Vector2(DisplayServer.window_get_size())
	var safe := DisplayServer.get_display_safe_area()
	if window.y <= 0.0 or safe.size.y <= 0:
		return 0.0
	var gap := maxf(0.0, window.y - float(safe.position.y + safe.size.y))
	return clampf(gap / window.y * _tall(), 0.0, 60.0)


func last_bowl(line: String, under: String) -> void:
	clear()
	_banner = _column()
	Kit.plate(_banner, "goldcard", 24, COUNT_Y - 14.0, 318, 132)
	var title := Kit.text(_banner, "Last bowl", 24, COUNT_Y - 8.0, 318, 62, 52, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
	Kit.foil(title)
	var size := 18.0
	while size > 12.0 and Kit.width_of(line, size) > 290.0:
		size -= 1.0
	Kit.text(_banner, line, 32, COUNT_Y + 54.0, 302, 26, size, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
	Kit.text(_banner, under, 32, COUNT_Y + 80.0, 302, 22, 14, Kit.GOLD_SOFT, "extra", HORIZONTAL_ALIGNMENT_CENTER)
	title.pivot_offset = title.size * 0.5
	title.scale = Vector2(1.6, 1.6)
	_banner.modulate.a = 0.0
	var pop := create_tween().set_parallel(true)
	pop.tween_property(title, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop.tween_property(_banner, "modulate:a", 1.0, 0.2)
	pop.chain().tween_interval(2.6)
	pop.chain().tween_property(_banner, "modulate:a", 0.0, 0.5)


## The bowl is away. Count it down to the jack.
func away() -> void:
	clear()
	_watching = true
	_counter = _column()
	Kit.plate(_counter, "card", 70, COUNT_Y - 14.0, 226, 112)
	_metres = Kit.text(_counter, "", 60, COUNT_Y - 9.0, 246, 66, 50, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
	Kit.foil(_metres)
	_under = Kit.text(_counter, "to the jack", 60, COUNT_Y + 56.0, 246, 24, 17, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)


func rest(metres: float, dead: bool, touched: bool) -> void:
	if not _watching or _metres == null:
		return
	_watching = false
	if dead:
		_metres.text = "Ditch"
		_under.text = "Dead bowl"
	else:
		_metres.text = "%.2f m" % metres
		_under.text = "Toucher" if touched else "from the jack"
	var token := _wait
	await get_tree().create_timer(1.5).timeout
	if token == _wait:
		clear()


func _process(_delta: float) -> void:
	if lawn == null:
		return
	if _watching and _metres != null and lawn.jack != null:
		var gap: float = lawn._distance(lawn.disc.global_position, lawn.jack.global_position)
		_metres.text = ("%.2f m" if gap < 2.0 else "%.1f m") % gap
	if measuring:
		_aim_tape()


## Is it close enough to need the tape?
static func too_close(count: Dictionary) -> bool:
	var near: Array = count.get("nearest", [-1.0, -1.0])
	return float(near[0]) >= 0.0 and float(near[1]) >= 0.0 and absf(float(near[0]) - float(near[1])) <= CLOSE_CALL


## near holds each side's nearest bowl in metres, bodies the bowls themselves.
func measure(count: Dictionary, yours: int, rival: String, after: String, caption: String, on_done: Callable) -> void:
	clear()
	measuring = true
	var token := _wait
	var near: Array = count["nearest"]
	var holder := int(count["side"])
	_tape = Tape.new()
	_tape.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tape.set_meta("bodies", count["bodies"])
	_root.add_child(_tape)
	var tall := _tall()
	var page := _column()
	Kit.fade(page, -200, 0, 790, 230, Color(0.01, 0.02, 0.08, 0.88), Color(0.01, 0.02, 0.08, 0))
	Kit.fade(page, -200, tall - 300.0, 790, 300, Color(0.01, 0.02, 0.08, 0), Color(0.01, 0.02, 0.08, 0.9))
	Kit.foil(Kit.text(page, "Too close to call", 4, 62, 382, 52, 42, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER))
	Kit.text(page, "Out comes the tape", 10, 112, 370, 24, 17, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
	for side in 2:
		var tag := Control.new()
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_root.add_child(tag)
		var gold := side == holder
		Kit.plate(tag, "gold" if gold else "navy", 0, 0, 92, 36)
		var words := Kit.text(tag, "%.2f m" % float(near[side]), 0, 0, 92, 34, 18, Color("#3A2200") if gold else Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
		if gold:
			words.remove_theme_color_override("font_shadow_color")
		tag.size = Vector2(92, 36) * Kit.S
		tag.modulate.a = 0.0
		_tags.append(tag)
	_aim_tape()
	var pull := create_tween()
	pull.tween_interval(0.7)
	pull.tween_method(_pull, 0.0, 1.0, 1.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await pull.finished
	if token != _wait:
		return
	var show_tags := create_tween().set_parallel(true)
	for tag in _tags:
		show_tags.tween_property(tag, "modulate:a", 1.0, 0.25)
	await get_tree().create_timer(0.6).timeout
	if token != _wait:
		return
	var gap := maxi(1, int(round(absf(float(near[0]) - float(near[1])) * 100.0)))
	var said := "Dead level"
	if holder >= 0:
		said = "Yours by %d cm" % gap if holder == yours else "%s by %d cm" % [rival, gap]
	var low := tall - _foot() - 22.0 - 60.0
	var card := Kit.area(page, 14, low - 119.0, 362, 104)
	Kit.plate(card, "goldcard" if holder == yours else "card", 0, 0, 362, 104)
	Kit.bowl(card, str(lawn._green_ident(count["bodies"][maxi(holder, 0)])), 4, -4, 104)
	var size := 27.0
	while size > 16.0 and Kit.width_of(said, size) > 236.0:
		size -= 1.0
	Kit.text(card, said, 116, 20, 238, 36, size)
	Kit.text(card, after, 116, 54, 238, 24, 16, Kit.GOLD_SOFT if holder == yours else Kit.SOFT, "bold")
	var button := Kit.big_button(page, caption, 14, low, 362, 60, on_done, "gold", 22)
	card.modulate.a = 0.0
	button.modulate.a = 0.0
	var arrive := create_tween().set_parallel(true)
	arrive.tween_property(card, "modulate:a", 1.0, 0.25)
	arrive.tween_property(button, "modulate:a", 1.0, 0.25)
	if lawn.feel != null and holder == yours:
		lawn.feel.good()


func _pull(part: float) -> void:
	if _tape != null:
		_tape.pulled = part


func _aim_tape() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or _tape == null or lawn.jack == null:
		return
	var bodies: Array = _tape.get_meta("bodies")
	var from := camera.unproject_position(lawn.jack.global_position)
	var ends: Array = []
	for i in bodies.size():
		if bodies[i] == null or not is_instance_valid(bodies[i]):
			return
		ends.append(camera.unproject_position(bodies[i].global_position))
	_tape.from = from
	_tape.ends = ends
	_tape.queue_redraw()
	for i in mini(_tags.size(), ends.size()):
		# Outside the bowl, on the far side from the jack.
		var out: Vector2 = (ends[i] - from).normalized() if ends[i].distance_to(from) > 1.0 else Vector2.UP
		var rim := camera.unproject_position(bodies[i].global_position + camera.global_basis.x * float(bodies[i].radius)).distance_to(ends[i])
		var half: Vector2 = _tags[i].size * 0.5
		var spot: Vector2 = ends[i] + out * (rim + 10.0 + absf(out.x) * half.x + absf(out.y) * half.y) - half
		var view := get_viewport().get_visible_rect().size
		_tags[i].position = Vector2(clampf(spot.x, 8.0, view.x - _tags[i].size.x - 8.0), clampf(spot.y, 190.0, view.y - 380.0))
