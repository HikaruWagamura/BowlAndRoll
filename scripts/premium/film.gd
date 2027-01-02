extends "res://scripts/premium/match_shots.gd"
## Scratch: films each special bowl. --film=<id>

var _n := 0
var _what := ""


func run(owner_main) -> void:
	main = owner_main
	menu = main.menu
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--film="):
			_what = str(a).substr(7)
	await _size(720, 1560)
	_dress()
	DirAccess.make_dir_recursive_absolute("/tmp/film")
	if _what == "still":
		await _stills()
	else:
		await _film(_what)
	print("FILM done %s %d" % [_what, _n])
	get_tree().quit()


func _snap(name := "") -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if name == "":
		image.save_jpg("/tmp/film/f%04d.jpg" % _n, 0.93)
		_n += 1
		Engine.set_meta("film_n", _n)
	else:
		image.save_jpg("/tmp/film/%s.jpg" % name, 0.90)


func _roll(secs: float) -> void:
	for i in int(secs * 30.0):
		await get_tree().process_frame
		await _snap()


func _lawn_up(spots: Array):
	main._play({"rink": "lawn", "live": true, "live_host": true, "opponent": "ai", "rival": "Sable", "difficulty": 1, "ditch": true, "back": "home", "match_index": 1, "live_points": 11, "weather_mode": "off"})
	await _settle(8)
	var lawn = main.current
	_set_head(lawn, spots)
	lawn._begin_ready()
	await get_tree().create_timer(1.2).timeout
	return lawn


func _range_up():
	main._play({"rink": "range", "back": "home"})
	await get_tree().process_frame
	return main.current


## The aim and the pull that stop it here.
func _solve(game, want: Vector3) -> Dictionary:
	var d = game.disc
	var from := Vector3(game.place_x, 0.0, game.line_z)
	var along: float = from.z - want.z
	var line := want.x
	var p := clampf(along / 80.0, 0.05, 1.0)
	for i in 24:
		var aim := Vector3(line - from.x, 0.0, -along).normalized()
		var rest: Vector3 = d.predict_rest(from, aim, p, d.bias_ratio)
		if Vector2(rest.x - want.x, rest.z - want.z).length() < 0.05:
			break
		line -= (rest.x - want.x) * 0.9
		p = clampf(p + (along - (from.z - rest.z)) / 80.0 * 0.9, 0.02, 1.0)
	return {"aim": Vector3(line - from.x, 0.0, -along).normalized(), "power": p}


func _tug(game, aim: Vector3, power: float) -> void:
	game.gesture.phase = "pull"
	game.gesture._raw_aim = aim
	game.gesture._raw_power = power
	game.gesture.direct_aim = aim
	game.gesture.direct_power = power
	game.gesture.direct_hold = Vector3(game.place_x, 0.0, game.line_z) - aim * 0.45 * power
	game.gesture._raw_hold = game.gesture.direct_hold


func _send(game, aim: Vector3, power: float) -> void:
	game.gesture.direct_hold = Vector3(game.place_x, 0.0, game.line_z)
	game.gesture.phase = "busy"
	game.gesture.direct_aim = aim
	game._on_shot_fired(power, 0.0)


func _find(game, name: String, skip := 0) -> Dictionary:
	for t in game.green.targets:
		if t["name"] == name:
			if skip == 0:
				return t
			skip -= 1
	return {}


func _slide(at: Vector2) -> void:
	Input.action_release("ui_accept")
	var e := InputEventMouseMotion.new()
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	e.position = at
	e.global_position = at
	get_viewport().push_input(e)


func _close_end(lawn, spots: Array, you: int, them: int, complete := false) -> void:
	lawn.shot_token += 1
	lawn._ai_token += 1
	lawn._return_token += 1
	lawn.disc.shot_in_progress = false
	lawn.disc.velocity = Vector3.ZERO
	lawn._clear_settled()
	_set_head(lawn, spots)
	lawn.disc.visible = false
	lawn.opponent = "local"
	lawn.throws_left = 0
	lawn.match_complete = false
	lawn.you_points = you
	lawn.them_points = them
	var count: Dictionary = lawn._count_end()
	if count["side"] == 0:
		lawn.you_points += count["shots"]
	elif count["side"] == 1:
		lawn.them_points += count["shots"]
	lawn.match_complete = lawn._is_match_over()
	lawn.result_next = lawn.match_complete
	lawn.ui.show_end_summary(lawn.end_number, "x", count["shots"], count["closest"], lawn._score_line(), lawn.match_complete)
	lawn._open_end_reveal()
	lawn._after_summary(count)


const TWO := [[0, Vector3(0.9, 0, 0.7)], [0, Vector3(-1.0, 0, 0.9)], [1, Vector3(-1.5, 0, 0.3)], [1, Vector3(0.8, 0, 2.6)], [0, Vector3(-0.9, 0, 3.0)], [1, Vector3(0.2, 0, 3.6)], [0, Vector3(-0.6, 0, -1.9)]]
const LOST := [[1, Vector3(0.5, 0, 0.5)], [0, Vector3(-1.3, 0, 0.9)], [1, Vector3(-0.9, 0, -0.3)], [1, Vector3(0.8, 0, 1.0)], [0, Vector3(-0.9, 0, 3.0)]]


func _stills() -> void:
	var wear := {"indoor": "carpet_blue", "royal_in": "carpet_navy", "gym": "carpet_green", "expo": "carpet_red", "night_in": "carpet_charcoal", "glass": "carpet_teal", "deco": "carpet_gold"}
	for place in wear:
		menu.profile.wallet["surface"] = ""
		menu.profile.wallet["carpet"] = wear[place]
		main._play({"rink": "lawn", "opponent": "ai", "difficulty": 1, "ditch": true, "back": "home", "match_index": 1, "arena": place, "weather_mode": "rain"})
		await _settle(8)
		var lawn = main.current
		_set_head(lawn, [[0, Vector3(0.8, 0, 0.5)], [1, Vector3(-0.5, 0, 0.35)], [0, Vector3(0.25, 0, -0.5)], [1, Vector3(-0.9, 0, -0.3)]])
		lawn._begin_ready()
		await get_tree().create_timer(1.0).timeout
		await _snap("h_%s" % place)
		lawn.rink.pose_lock = true
		lawn.ui.visible = false
		var lens: Camera3D = lawn.rink.view_camera()
		lens.look_at_from_position(Vector3(0.6, 1.1, -36.0), Vector3(0, 1.9, -60.0), Vector3.UP)
		await _settle(3)
		await _snap("i_%s" % place)
		lens.look_at_from_position(Vector3(4.5, 1.8, -20.0), Vector3(-9.0, 2.6, -42.0), Vector3.UP)
		await _settle(3)
		await _snap("j_%s" % place)
		if place == "indoor":
			lawn.rink.pose_lock = false
			lawn._enter_overview()
			await get_tree().create_timer(1.8).timeout
			await _snap("o_indoor")
	menu.profile.wallet["surface"] = "persian"
	main._play({"rink": "lawn", "opponent": "ai", "difficulty": 1, "ditch": true, "back": "home", "match_index": 1, "arena": "royal_in", "weather_mode": "rain"})
	await _settle(8)
	_set_head(main.current, [[0, Vector3(0.8, 0, 0.5)], [1, Vector3(-0.5, 0, 0.35)]])
	main.current._begin_ready()
	await get_tree().create_timer(1.0).timeout
	print("FILM say weather %s indoor %s pace %.2f" % [str(main.current.weather), main.current.rink.arena_indoor, main.current._home_pace()])
	await _snap("k_persian")
	main._leave()
	await get_tree().create_timer(1.0).timeout
	menu._show("shop")
	menu._set_shop_cat("rinks")
	menu.premium["shop"].inside = true
	menu._paint_shop()
	await get_tree().create_timer(3.0).timeout
	await _snap("s_halls")
	menu._set_shop_cat("cosmetics")
	menu.premium["shop"].shelf = "carpet"
	menu._paint_shop()
	await get_tree().create_timer(1.0).timeout
	await _snap("s_carpet")
	await _size(720, 1560)
	var poster = load("res://scripts/rink_poster.gd").new()
	get_tree().root.add_child(poster)
	await _settle(2)
	for place in wear:
		await poster._shoot(place)
		if poster.frames.has(place):
			poster.frames[place].get_image().save_jpg("/tmp/film/p_%s.jpg" % place, 0.95)


## Everything the bowl rolls through on the way, and where it stops.
func _sees(game, aim: Vector3, power: float) -> Array:
	var d = game.disc
	var pos := Vector3(game.place_x, 0.0, game.line_z)
	var vel: Vector3 = d._delivery_velocity(aim, power)
	var axis := Vector2(aim.x, aim.z).normalized()
	var out: Array = []
	for i in 1100:
		var was := pos
		var moved: Array = d._move_planar(pos, vel, d.radius, d.bias_ratio, true, 0.016, power, axis, false)
		pos = moved[0]
		vel = moved[1]
		for g in game.green.gates.size():
			if Layout.through(game.green.gates[g], was, pos):
				out.append(g)
		if d._in_sand(pos) or d._in_water(pos):
			return [-9]
		if vel.length() < d.STOP_SPEED:
			break
	return out


const Layout := preload("res://scripts/range_layout.gd")


func _through(game, name: String, gate: int) -> Dictionary:
	for bias in [1, 0, 2, 3]:
		for hand in [-1.0, 1.0]:
			game.bias_index = bias
			game.hand_sign = hand
			game.disc.configure_bowl(bias, hand)
			for skip in 2:
				var t: Dictionary = _find(game, name, skip)
				if t.is_empty():
					continue
				for dx in [0.0, -0.4, 0.4, -0.9, 0.9, -1.6, 1.6]:
					var s: Dictionary = _solve(game, t["pos"] + Vector3(dx, 0, 0))
					var ends: Vector3 = game.disc.predict_rest(Vector3(game.place_x, 0.0, game.line_z), s["aim"], s["power"], game.disc.bias_ratio)
					if Layout.reach_of(t, ends) > 0.9:
						continue
					if (gate < 0 and not _sees(game, s["aim"], s["power"]).has(-9)) or _sees(game, s["aim"], s["power"]).has(gate):
						print("FILM %s by gate %d: bias %d hand %.0f dx %.1f" % [name, gate, bias, hand, dx])
						return s
	return {}


func _film(_ident: String) -> void:
	var list = load("res://scripts/premium/surfaces.gd")
	for one in [["royal_check", "club"], ["highland", "royal_in"], ["marble", "royal_in"], ["neon", "royal_in"], ["molten", "royal_in"]]:
		main._play({"rink": "lawn", "opponent": "ai", "difficulty": 1, "ditch": true, "back": "home", "match_index": 1, "arena": one[1], "weather_mode": "off"})
		await _settle(8)
		var lawn = main.current
		lawn.rink.apply_look(list.row_of(one[0]), {})
		_set_head(lawn, [[1, Vector3(0.9, 0, 0.3)], [0, Vector3(-0.8, 0, -0.5)]])
		lawn.delivering_jack = false
		lawn.disc.delivering_jack = false
		lawn._begin_ready()
		for w in 30:
			await get_tree().process_frame
		lawn.ui.visible = false
		var best := [99.0, Vector3(0, 0, -1), 0.5]
		var from := Vector3(lawn.place_x, 0.0, lawn.line_z)
		for a in range(-14, 15):
			for w in range(6, 20):
				var aim := Vector3(float(a) * 0.02, 0, -1).normalized()
				var rest: Vector3 = lawn.disc.predict_rest(from, aim, w * 0.05, lawn.disc.bias_ratio)
				var off: float = rest.distance_to(Vector3(0.1, 0, lawn.rink._head.z + 0.5))
				if off < best[0]:
					best = [off, aim, w * 0.05]
		print("FILM say %s off %.2f power %.2f" % [one[0], best[0], best[2]])
		_send(lawn, best[1], best[2])
		await _roll(7.0)


func _count(tag: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var rs := RenderingServer
	print("FILM count %s draws %d prims %d" % [tag, rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
