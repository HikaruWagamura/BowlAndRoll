extends Control

## A few words across the green in a live game. You send the ones you own, and
## you can switch the other player's off.

const Kit := preload("res://scripts/premium/premium_kit.gd")
const Money := preload("res://scripts/economy.gd")
const WAIT := 4.0

var ui
var net
var profile
var _key: Button
var _tray: Control
var _bubbles := [null, null]
var _last := -99.0
var _muted := false


func wear(owner_ui, live_net, keeper) -> void:
	ui = owner_ui
	net = live_net
	profile = keeper
	name = "Reactions"
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)
	ui.add_child(self)
	_key = Kit.button(self, "key", 12, 200, 48, 48, _toggle, "Say something")
	var mark := Kit.area(_key.face, 11, 11, 26, 24)
	mark.draw.connect(func() -> void:
		var s := mark.size
		var box := StyleBoxFlat.new()
		box.bg_color = Color.WHITE
		box.set_corner_radius_all(9)
		mark.draw_style_box(box, Rect2(Vector2.ZERO, Vector2(s.x, s.y * 0.76)))
		mark.draw_colored_polygon(PackedVector2Array([Vector2(s.x * 0.22, s.y * 0.7), Vector2(s.x * 0.52, s.y * 0.7), Vector2(s.x * 0.24, s.y)]), Color.WHITE)
		for i in 3:
			mark.draw_circle(Vector2(s.x * (0.27 + 0.23 * i), s.y * 0.38), s.x * 0.065, Color("#173A9C"), true, -1.0, true)
	)
	if net != null:
		net.reacted.connect(func(ident: String) -> void:
			if not _muted:
				say(1, ident)
		)


func _process(_delta: float) -> void:
	if ui == null or _key == null:
		return
	# Under your bowls, and out of the way while you draw one back.
	_key.position = ui.overview_button.position + Vector2(0, 122.0) * Kit.S
	_key.visible = not ui.skin.pulling and not ui.summary.visible
	if not _key.visible:
		_shut()


static func line_of(ident: String) -> String:
	for row in Money.EMOJIS:
		if str(row["id"]) == ident:
			return str(row["name"])
	return ""


func _mine() -> Array:
	var out: Array = []
	for row in Money.EMOJIS:
		if profile == null or "emoji_%s" % row["id"] in profile.purse()["owned"]:
			out.append(row)
	return out


func _shut() -> void:
	if _tray != null:
		_tray.queue_free()
		_tray = null


func _toggle() -> void:
	if _tray != null:
		_shut()
		return
	var words := _mine()
	var rows := ceili(words.size() / 2.0)
	var tall := 24.0 + rows * 50.0 + 46.0
	_tray = Kit.area(self, 0, 0, 308, tall)
	_tray.position = _key.position + Vector2(56.0, -40.0) * Kit.S
	_tray.mouse_filter = MOUSE_FILTER_STOP
	Kit.plate(_tray, "card", 0, 0, 308, tall)
	for i in words.size():
		var ident := str(words[i]["id"])
		Kit.big_button(_tray, str(words[i]["name"]), 12.0 + 144.0 * (i % 2), 12.0 + 50.0 * floorf(i / 2.0), 140, 44, _send.bind(ident), "navy", 13.5)
	Kit.big_button(_tray, "Show theirs" if _muted else "Hide theirs", 12, 16.0 + rows * 50.0, 284, 38, func() -> void:
		_muted = not _muted
		_shut()
	, "key", 13)


func _send(ident: String) -> void:
	_shut()
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last < WAIT:
		return
	_last = now
	if net != null:
		net.send_reaction(ident)
	say(0, ident)


## side 0 is you, on the left of the score. side 1 is them.
func say(side: int, ident: String) -> void:
	var words := line_of(ident)
	if words == "":
		return
	if _bubbles[side] != null and is_instance_valid(_bubbles[side]):
		_bubbles[side].queue_free()
	var w := Kit.width_of(words, 16.0) + 34.0
	var hold := Kit.area(self, 0, 0, w, 42)
	_bubbles[side] = hold
	var board: Control = ui.board
	var x := board.position.x if side == 0 else board.position.x + board.size.x - w * Kit.S
	hold.position = Vector2(x, board.position.y + board.size.y + 10.0 * Kit.S)
	Kit.plate(hold, "sky" if side == 0 else "goldcard", 0, 0, w, 42)
	Kit.text(hold, words, 0, 0, w, 41, 16, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
	hold.pivot_offset = Vector2(w * 0.5, 0) * Kit.S
	hold.scale = Vector2(0.3, 0.3)
	var run := hold.create_tween()
	run.tween_property(hold, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	run.tween_interval(2.4)
	run.tween_property(hold, "modulate:a", 0.0, 0.3)
	run.tween_callback(hold.queue_free)


func covers(screen: Vector2) -> bool:
	for node in [_key, _tray]:
		if node != null and is_instance_valid(node) and node.visible and node.get_global_rect().grow(5.0).has_point(screen):
			return true
	return false
