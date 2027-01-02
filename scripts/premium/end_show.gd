extends Control

## The end of an end, and the end of a match. The bowls that count light up
## one at a time, the shots land on the score, and a win gets the big finish.
## It sits over the green and under the button, and a tap hurries it along.

signal landed

const Kit := preload("res://scripts/premium/premium_kit.gd")
const YOURS := Color("#FFC24A")
const THEIRS := Color("#5CB8FF")

var lawn
var ui
var skin
var playing := false
var _token := 0
var _hurry := false
var _tags: Array = []
var _rays: Control
var _photos: Array = []


func wear(owner_lawn) -> void:
	lawn = owner_lawn
	ui = lawn.ui
	skin = ui.skin
	name = "EndShow"
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)
	z_index = 26
	ui.add_child(self)
	ui.next_button.z_index = 28
	# The old card only keeps the words now.
	ui.summary.modulate.a = 0.0
	# Have it all in hand before the first end, so nothing loads mid-show.
	for art in ["rays", "wave", "laurel", "stud_on", "stud_blue", "stud_off"]:
		Kit.tex("ui/%s.webp" % art)
	for plate in ["hero", "hero_steel", "key", "key_on"]:
		Kit.box(plate)
	if lawn.feel != null:
		for sound in ["end_count", "end_yours", "end_theirs", "end_stud", "match_won", "match_lost"]:
			lawn.feel.ready_special(sound)
	for side in 2:
		skin.photo_of(side, 0)
	skin._camera().taken.connect(func(_key: String) -> void: _hang())


func clear() -> void:
	_token += 1
	playing = false
	_hurry = false
	_tags.clear()
	_photos.clear()
	_rays = null
	if ui != null:
		ui.held_score = Vector2i(-1, -1)
		ui.next_button.modulate.a = 1.0
		ui.next_button.scale = Vector2.ONE
	for child in get_children():
		remove_child(child)
		child.queue_free()


func _input(event: InputEvent) -> void:
	if playing and (event is InputEventMouseButton or event is InputEventScreenTouch) and event.pressed:
		_hurry = true


func _wait(secs: float) -> void:
	var left := secs
	while left > 0.0:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		left -= get_process_delta_time() * (5.0 if _hurry else 1.0)


func _say(kind: String, db: float = 0.0, pitch: float = 1.0) -> void:
	if lawn.feel != null:
		lawn.feel.special(kind, db, pitch)


func _tall() -> float:
	return get_viewport_rect().size.y / Kit.S


func _wide() -> float:
	return get_viewport_rect().size.x / Kit.S


func _top() -> float:
	return (ui.board.position.y + ui.board.size.y) / Kit.S


## Where the button starts, so nothing is laid under it.
func _floor() -> float:
	return _tall() - ui._safe_pad().y / Kit.S - 74.0


func _page() -> Control:
	return Kit.area(self, (_wide() - 390.0) * 0.5, 0, 390, _tall())


func _pop(node: Control, from: float, secs: float, late: float = 0.0) -> Tween:
	node.pivot_offset = node.size * 0.5
	node.scale = Vector2(from, from)
	node.modulate.a = 0.0
	var run := node.create_tween()
	if late > 0.0:
		run.tween_interval(late)
	run.tween_property(node, "modulate:a", 1.0, secs * 0.35)
	run.parallel().tween_property(node, "scale", Vector2.ONE, secs).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return run


## On the dark it adds light. Over the green it is laid on, or gold goes lemon.
func _glow(parent: Node, art: String, mid: Vector2, side: float, tint: Color, add_light: bool = false) -> TextureRect:
	var node := Kit.art(parent, Kit.tex("ui/%s.webp" % art), mid.x - side * 0.5, mid.y - side * 0.5, side, side, "fill")
	if add_light:
		var add := CanvasItemMaterial.new()
		add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		node.material = add
	node.modulate = tint
	node.pivot_offset = node.size * 0.5
	return node


func _wave(parent: Node, mid: Vector2, side: float, tint: Color, secs: float = 0.6) -> void:
	var ring := _glow(parent, "wave", mid, side, tint)
	ring.scale = Vector2(0.15, 0.15)
	var run := ring.create_tween().set_parallel(true)
	run.tween_property(ring, "scale", Vector2.ONE, secs).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	run.tween_property(ring, "modulate:a", 0.0, secs).set_ease(Tween.EASE_IN)
	run.chain().tween_callback(ring.queue_free)


func _photo(parent: Node, side: int, x: float, y: float, size_by: float) -> TextureRect:
	Kit.art(parent, Kit.tex("ui/shadow.png"), x + size_by * 0.06, y + size_by * 0.82, size_by * 0.9, size_by * 0.24, "fill")
	var node := Kit.art(parent, skin.photo_of(side, 0), x, y, size_by, size_by)
	_photos.append([node, side])
	return node


func _hang() -> void:
	for row in _photos:
		if is_instance_valid(row[0]) and row[0].texture == null:
			row[0].texture = skin.photo_of(row[1], 0)


func _process(_delta: float) -> void:
	if _rays != null and is_instance_valid(_rays):
		_rays.rotation = fmod(Time.get_ticks_msec() * 0.00016, TAU)
	if _tags.is_empty() or lawn == null or lawn.rink == null:
		return
	var cam: Camera3D = lawn.rink.view_camera()
	for row in _tags:
		if not is_instance_valid(row[0]) or not is_instance_valid(row[1]) or row[2]:
			continue
		var at: Vector3 = row[1].global_position + Vector3(0.0, 0.52, 0.0)
		if row.size() > 3:
			at = row[1].global_position
		row[0].position = cam.unproject_position(at) - row[0].size * 0.5 - Vector2(0.0, row[3] if row.size() > 3 else 0.0)


# ---- The end ----------------------------------------------------------------

## what: shots, side (0 yours, 1 theirs, -1 level), bowls (nearest first),
## before and after as Vector2i(yours, theirs), closest, over, won.
func play(what: Dictionary) -> void:
	clear()
	var token := _token
	playing = true
	var shots := int(what["shots"])
	var mine: bool = int(what["side"]) == 0
	var tint := YOURS if mine else THEIRS
	var button: Button = ui.next_button
	button.modulate.a = 0.0
	button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hold(what["before"])
	for body in what["bowls"]:
		body.set_scoring(false)
	await _wait(0.75)
	if token != _token:
		return
	# Count them, one bowl at a time.
	var gap := 0.46 if shots < 4 else 0.36
	for i in shots:
		var body = what["bowls"][i]
		if is_instance_valid(body):
			body.set_scoring(true, tint)
			body.flare()
			_tag(body, i + 1, mine)
		_say("end_count", -3.0, pow(2.0, float(i * 2) / 12.0))
		if lawn.feel != null:
			lawn.feel._vibrate(14)
		await _wait(gap)
		if token != _token:
			return
	await _wait(0.22)
	if token != _token:
		return
	var banner := _banner(what, mine, shots)
	landed.emit()
	if shots > 0:
		_say("end_yours" if mine else "end_theirs", -1.0)
		if lawn.feel != null:
			lawn.feel._vibrate(45)
		if lawn.rink != null:
			lawn.rink.kick(0.35)
		if mine and lawn.rink != null:
			lawn.rink.cheer(0.75, 2.2)
		_gather(banner.get_meta("mid"))
	await _wait(1.15)
	if token != _token:
		return
	if shots > 0:
		await _fly_up(banner, mine, shots, token)
		if token != _token:
			return
	_hold(Vector2i(-1, -1))
	if bool(what["over"]):
		await _wait(0.55)
		if token != _token:
			return
		await _finish(what, token)
		return
	await _tally(what, token)
	if token != _token:
		return
	_raise_button()
	playing = false


## Keep the board where it was while the tape is out.
func hold(score: Vector2i) -> void:
	_hold(score)


func _hold(score: Vector2i) -> void:
	ui.held_score = score
	lawn._paint_scoreboard()
	skin.score()


func _tag(body, number: int, mine: bool) -> void:
	var tag := Kit.area(self, 0, 0, 46, 46)
	Kit.art(tag, Kit.tex("ui/stud_on.webp" if mine else "ui/stud_blue.webp"), 0, 0, 46, 46)
	var words := Kit.text(tag, str(number), 0, -1, 46, 46, 24, Kit.GOLD_INK if mine else Color("#031238"), "black", HORIZONTAL_ALIGNMENT_CENTER)
	words.remove_theme_color_override("font_shadow_color")
	_tags.append([tag, body, false])
	_process(0.0)
	_pop(tag, 2.2, 0.34)


## From overhead: how far each of the nearest bowls is from the jack.
func distances(bodies: Array) -> void:
	hide_distances()
	for row in bodies:
		var mine: bool = row[2]
		var tag := Kit.area(self, 0, 0, 58, 25)
		var plate := Panel.new()
		plate.mouse_filter = MOUSE_FILTER_IGNORE
		var box := StyleBoxFlat.new()
		box.bg_color = Color("#14296F")
		box.border_color = YOURS if mine else Color("#8CCBFF")
		box.set_border_width_all(2)
		box.set_corner_radius_all(17)
		box.shadow_color = Color(0, 0.01, 0.08, 0.5)
		box.shadow_size = 5
		box.shadow_offset = Vector2(0, 2)
		plate.add_theme_stylebox_override("panel", box)
		Kit.put(tag, plate, 0, 0, 58, 25)
		Kit.text(tag, "%.2f m" % float(row[1]), 0, 0, 58, 25, 13.5, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
		_tags.append([tag, row[0], false, 30.0 * Kit.S])
		_pop(tag, 0.5, 0.3)
	_process(0.0)


func hide_distances() -> void:
	if playing:
		return
	for row in _tags:
		if is_instance_valid(row[0]):
			row[0].queue_free()
	_tags.clear()


## The numbers over the bowls run together into the title.
func _gather(mid: Vector2) -> void:
	for row in _tags:
		row[2] = true
		var tag: Control = row[0]
		var run := tag.create_tween().set_parallel(true)
		run.tween_property(tag, "position", mid * Kit.S - tag.size * 0.5, 0.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		run.tween_property(tag, "modulate:a", 0.0, 0.10).set_delay(0.20)
		run.chain().tween_callback(tag.queue_free)
	_tags.clear()


func _banner(what: Dictionary, mine: bool, shots: int) -> Control:
	var page := _page()
	var y := _top() + 20.0
	var mid := Vector2(195.0, y + 62.0)
	page.set_meta("mid", mid + Vector2(page.position.x / Kit.S, 0))
	var tint := YOURS if mine else THEIRS
	Kit.fade(page, -200, 0, 790, y + 210.0, Color(Kit.NIGHT, 0.72), Color(Kit.NIGHT, 0.0))
	if shots <= 0:
		var level := Kit.area(page, 0, y, 390, 130)
		Kit.foil(Kit.text(level, "Level end", 0, 10, 390, 72, 56, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER), "steel")
		Kit.text(level, "Nobody scores", 0, 82, 390, 26, 18, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
		_pop(level, 0.6, 0.4)
		return page
	_rays = _glow(page, "rays", mid, 430, Color(tint, 0.62))
	_rays.scale = Vector2(0.2, 0.2)
	_rays.create_tween().tween_property(_rays, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_wave(page, mid, 520, Color(tint, 0.9))
	var big := Kit.text(page, "+%d" % shots, 60, y, 270, 124, 108, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
	Kit.foil(big, "gold" if mine else "steel")
	_pop(big, 2.6, 0.38)
	page.set_meta("big", big)
	var who: String = lawn._you_label() if mine else lawn._them_label()
	var line := "%s %s the end" % [who, "take" if who == "You" else "takes"]
	var size := 23.0
	while size > 15.0 and Kit.width_of(line, size) > 300.0:
		size -= 1.0
	var w := Kit.width_of(line, size) + 52.0
	var ribbon := Kit.area(page, 195.0 - w * 0.5, y + 122.0, w, 46)
	Kit.plate(ribbon, "hero" if mine else "hero_steel", 0, 0, w, 46)
	Kit.text(ribbon, line, 0, -1, w, 46, size, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
	_pop(ribbon, 0.5, 0.36, 0.14)
	page.set_meta("ribbon", ribbon)
	if mine:
		_spray(page, mid, 34, 300.0, 0.9)
	return page


## The number flies up into the scoreboard, which ticks over as it lands.
func _fly_up(page: Control, mine: bool, shots: int, token: int) -> void:
	var big: Control = page.get_meta("big")
	var spot: Vector2 = ui.board.position + ui.board.size * Vector2(0.38 if mine else 0.62, 0.38)
	var run := big.create_tween().set_parallel(true)
	run.tween_property(big, "position", spot - big.size * 0.5 - page.position, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	run.tween_property(big, "scale", Vector2(0.24, 0.24), 0.34).set_ease(Tween.EASE_IN)
	run.tween_property(big, "modulate:a", 0.0, 0.08).set_delay(0.30)
	if _rays != null:
		run.tween_property(_rays, "modulate:a", 0.0, 0.3)
	await _wait(0.34)
	if token != _token:
		return
	_wave(self, spot / Kit.S, 170, Color(YOURS if mine else THEIRS, 0.95), 0.5)
	var start: Vector2i = ui.held_score
	for i in shots:
		_hold(start + (Vector2i(i + 1, 0) if mine else Vector2i(0, i + 1)))
		_say("end_stud", -4.0, pow(2.0, float(i * 2) / 12.0))
		var label: Control = ui.board_score
		label.pivot_offset = label.size * 0.5
		label.scale = Vector2(1.34, 1.34)
		label.create_tween().tween_property(label, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		await _wait(0.13)
		if token != _token:
			return
	var left := page.create_tween()
	left.tween_property(page, "modulate:a", 0.0, 0.25)


## How the match stands, with a stud for every shot on the way to the win.
func _tally(what: Dictionary, token: int) -> void:
	var page := _page()
	var before: Vector2i = what["before"]
	var after: Vector2i = what["after"]
	var target := int(what["target"])
	var studs := target > 0 and target <= 11
	var h := 148.0 if studs else 118.0
	var y := _floor() - h - 10.0
	var card := Kit.area(page, 14, y, 362, h)
	Kit.plate(card, "hero", 0, 0, 362, h)
	var head := "End %d" % int(what["end"])
	if int(what["ends"]) > 0:
		head += " of %d" % maxi(int(what["ends"]), int(what["end"]))
	elif target > 0:
		head += "  ·  First to %d" % target
	Kit.text(card, head, 0, 9, 362, 20, 13.5, Kit.GOLD, "extra", HORIZONTAL_ALIGNMENT_CENTER)
	_photo(card, lawn._you_side(), 14, 34, 54)
	_photo(card, 1 - lawn._you_side(), 294, 34, 54)
	Kit.text(card, lawn._you_label(), 74, 36, 76, 24, 15, Kit.WHITE, "black")
	Kit.text(card, lawn._them_label(), 212, 36, 76, 24, 15, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_RIGHT)
	Kit.foil(Kit.text(card, "%d" % after.x, 104, 32, 66, 60, 46, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_RIGHT))
	Kit.text(card, "\u2013", 171, 33, 20, 60, 28, Color("#8FA6E4"), "black", HORIZONTAL_ALIGNMENT_CENTER)
	Kit.foil(Kit.text(card, "%d" % after.y, 192, 32, 66, 60, 46), "steel")
	var near := float(what["closest"])
	var far := "Closest bowl %.2f m, drag to look around" % near if near >= 0.0 else "No bowl on the green"
	Kit.text(card, far, 0, h - 28.0, 362, 20, 13, Kit.SOFT, "bold", HORIZONTAL_ALIGNMENT_CENTER)
	card.pivot_offset = card.size * 0.5
	var home := card.position
	card.position.y += 90.0 * Kit.S
	card.modulate.a = 0.0
	var run := card.create_tween().set_parallel(true)
	run.tween_property(card, "position", home, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	run.tween_property(card, "modulate:a", 1.0, 0.18)
	if studs:
		var lit: Array = []
		for side in 2:
			var was: int = before.x if side == 0 else before.y
			var now: int = after.x if side == 0 else after.y
			var size := minf(20.0, 158.0 / target)
			for i in target:
				var x := 16.0 + i * size if side == 0 else 346.0 - (i + 1) * size
				Kit.art(card, Kit.tex("ui/stud_off.webp"), x, 96, size, size)
				if i < now:
					var gem := Kit.art(card, Kit.tex("ui/stud_on.webp" if side == 0 else "ui/stud_blue.webp"), x, 96, size, size)
					if i >= was:
						gem.visible = false
						lit.append(gem)
		await _wait(0.34)
		for i in lit.size():
			if token != _token:
				return
			lit[i].visible = true
			_pop(lit[i], 2.4, 0.28)
			_say("end_stud", -5.0, 1.12 * pow(2.0, float(i * 2) / 12.0))
			await _wait(0.12)
	else:
		await _wait(0.3)


func _raise_button() -> void:
	var button: Button = ui.next_button
	button.visible = true
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.pivot_offset = button.size * 0.5
	button.scale = Vector2(0.86, 0.86)
	var run := button.create_tween().set_parallel(true)
	run.tween_property(button, "modulate:a", 1.0, 0.16)
	run.tween_property(button, "scale", Vector2.ONE, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# ---- The match --------------------------------------------------------------

func _finish(what: Dictionary, token: int) -> void:
	var won := bool(what["won"])
	var after: Vector2i = what["after"]
	var veil := Kit.fade(self, 0, 0, _wide(), _tall(), Color(0.012, 0.03, 0.12, 0.985), Color(0.02, 0.05, 0.17, 0.93))
	veil.modulate.a = 0.0
	veil.create_tween().tween_property(veil, "modulate:a", 1.0, 0.45)
	if won and lawn.rink != null:
		lawn.rink.cheer(1.0, 5.0)
	await _wait(0.42)
	if token != _token:
		return
	_say("match_won" if won else "match_lost", 0.0)
	if lawn.feel != null:
		lawn.feel._vibrate(90 if won else 30)
	var page := _page()
	var low := _floor()
	var ring := clampf(low - 400.0, 230.0, 330.0)
	var mid := Vector2(195.0, clampf((low - 236.0) * 0.5 + 20.0, ring * 0.5 + 26.0, 320.0))
	var tint := YOURS if won else Color("#7E9BE6")
	_rays = _glow(page, "rays", mid, 760 if won else 560, Color(tint, 0.70 if won else 0.26), true)
	_rays.scale = Vector2(0.15, 0.15)
	_rays.create_tween().tween_property(_rays, "scale", Vector2.ONE, 0.9).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	_wave(page, mid, 720, Color(tint, 0.95 if won else 0.4), 0.8)
	var bowl := Kit.area(page, mid.x - ring * 0.29, mid.y - ring * 0.31, ring * 0.58, ring * 0.58)
	_photo(bowl, lawn._you_side() if won else 1 - lawn._you_side(), 0, 0, ring * 0.58)
	_pop(bowl, 2.4, 0.5)
	var wreath := Kit.art(page, Kit.tex("ui/laurel.webp"), mid.x - ring * 0.5, mid.y - ring * 0.5, ring, ring)
	if not won:
		wreath.modulate = Color(0.62, 0.74, 1.0)
		wreath.material = _steel()
	_pop(wreath, 0.4, 0.6, 0.12)
	var y := mid.y + ring * 0.5 + 2.0
	var title := Kit.text(page, "Victory!" if won else "Beaten", 0, y, 390, 84, 70, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
	Kit.foil(title, "gold" if won else "steel")
	_pop(title, 2.2, 0.45, 0.25)
	if won:
		_confetti(page)
		_spray(page, mid, 60, 520.0, 1.3)
	await _wait(0.75)
	if token != _token:
		return
	var h := 96.0
	var card := Kit.area(page, 24, minf(y + 92.0, low - h - 14.0), 342, h)
	Kit.plate(card, "hero" if won else "hero_steel", 0, 0, 342, h)
	_photo(card, lawn._you_side(), 12, 16, 52)
	_photo(card, 1 - lawn._you_side(), 278, 16, 52)
	Kit.text(card, lawn._you_label(), 4, 70, 72, 20, 13, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
	Kit.text(card, lawn._them_label(), 268, 70, 72, 20, 13, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
	var left := Kit.text(card, "0", 72, 8, 82, 78, 62, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_RIGHT)
	Kit.text(card, "\u2013", 158, 8, 26, 78, 34, Color("#8FA6E4"), "black", HORIZONTAL_ALIGNMENT_CENTER)
	var right := Kit.text(card, "0", 188, 8, 82, 78, 62)
	Kit.foil(left, "gold" if won else "steel")
	Kit.foil(right, "steel" if won else "gold")
	_pop(card, 0.7, 0.34)
	await _wait(0.25)
	var most := maxi(after.x, after.y)
	for i in most:
		if token != _token:
			return
		left.text = str(mini(i + 1, after.x))
		right.text = str(mini(i + 1, after.y))
		_say("end_stud", -5.0, pow(2.0, float(mini(i, 12)) / 12.0))
		await _wait(clampf(0.9 / most, 0.05, 0.14))
	if token != _token:
		return
	var best := left if won else right
	best.pivot_offset = best.size * 0.5
	best.scale = Vector2(1.35, 1.35)
	best.create_tween().tween_property(best, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await _wait(0.35)
	if token != _token:
		return
	_raise_button()
	playing = false


## The match stopped early. One calm card.
func notice(title: String, line: String) -> void:
	clear()
	var page := _page()
	var y := _top() + 26.0
	var card := Kit.area(page, 24, y, 342, 128)
	Kit.plate(card, "hero", 0, 0, 342, 128)
	var size := 32.0
	while size > 18.0 and Kit.width_of(title, size) > 308.0:
		size -= 1.0
	Kit.foil(Kit.text(card, title, 10, 18, 322, 46, size, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER))
	Kit.text(card, line, 14, 70, 314, 30, 16, Kit.WHITE, "extra", HORIZONTAL_ALIGNMENT_CENTER)
	_pop(card, 0.7, 0.36)
	_raise_button()


static func _steel() -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/grey_art.gdshader")
	return paint


## Gold sparks thrown out from one spot.
func _spray(parent: Node, mid: Vector2, count: int, speed: float, secs: float) -> void:
	var made := CPUParticles2D.new()
	made.position = mid * Kit.S
	made.texture = preload("res://assets/premium/match/spark.webp")
	made.amount = count
	made.one_shot = true
	made.explosiveness = 1.0
	made.lifetime = secs
	made.direction = Vector2.UP
	made.spread = 180.0
	made.gravity = Vector2(0, 260)
	made.initial_velocity_min = speed * 0.4
	made.initial_velocity_max = speed
	made.damping_min = 120.0
	made.damping_max = 240.0
	var fit := 30.0 / maxf(made.texture.get_width(), 1.0)
	made.scale_amount_min = fit * 0.5
	made.scale_amount_max = fit * 1.5
	made.color = Color("#FFDD84")
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1, 0.75, 0.4, 0.0))
	made.color_ramp = fade
	parent.add_child(made)
	made.emitting = true


func _confetti(parent: Node) -> void:
	for side in [0.0, 1.0]:
		var made := CPUParticles2D.new()
		made.position = Vector2(lerpf(-10.0, 400.0, side), _tall() * 0.30) * Kit.S
		made.amount = 70
		made.one_shot = true
		made.explosiveness = 0.82
		made.lifetime = 4.2
		made.direction = Vector2(1.0 - side * 2.0, -1.5).normalized()
		made.spread = 32.0
		made.gravity = Vector2(0, 330)
		made.initial_velocity_min = 260.0
		made.initial_velocity_max = 720.0
		made.damping_min = 60.0
		made.damping_max = 130.0
		made.angular_velocity_min = -420.0
		made.angular_velocity_max = 420.0
		made.angle_max = 360.0
		made.scale_amount_min = 7.0
		made.scale_amount_max = 13.0
		var hues := Gradient.new()
		hues.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
		hues.offsets = PackedFloat32Array([0.0, 0.25, 0.45, 0.62, 0.8])
		hues.colors = PackedColorArray([Color("#FFC53A"), Color("#FF4D5E"), Color("#3D8BFF"), Color("#2BD576"), Color("#B45CFF")])
		made.color_initial_ramp = hues
		var fade := Gradient.new()
		fade.offsets = PackedFloat32Array([0.0, 0.8, 1.0])
		fade.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
		made.color_ramp = fade
		parent.add_child(made)
		made.emitting = true
