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
	var lawn = await _lawn_up(TWO)
	lawn.live_points = 5
	lawn.opponent = "local"
	lawn.ui.show_match("TO 5")
	lawn.ui.weather_compass.set_weather({"wind": 13.0, "compass": 200.0})
	lawn.ui.weather_mph.text = "13"
	lawn._begin_ready()
	lawn.ui.show_bowl_controls(true)
	await get_tree().create_timer(1.6).timeout
	await _snap("a_ready")
	lawn.gesture.phase = "pull"
	lawn.gesture._raw_aim = Vector3(0.05, 0, -1).normalized()
	for part in [[0.35, "b_pull35"], [0.9, "b_pull90"]]:
		lawn.ui.set_power_ratio(part[0])
		await get_tree().process_frame
		lawn.ui.set_power_ratio(part[0])
		await _snap(part[1])
	lawn.gesture.phase = "idle"
	lawn._enter_overview()
	await get_tree().create_timer(1.8).timeout
	await _snap("c_over")
	lawn._leave_overview()
	lawn.moments.last_bowl("Ivy holds 2, get inside", "It is all on this one")
	await get_tree().create_timer(0.8).timeout
	await _snap("d_last")
	_close_end(lawn, TWO, 1, 1)
	for i in 9:
		await get_tree().create_timer(0.5).timeout
		await _snap("e_end%d" % i)
	_close_end(lawn, LOST, 1, 1)
	for i in 5:
		await get_tree().create_timer(0.9).timeout
		await _snap("f_lost%d" % i)
	_close_end(lawn, TWO, 3, 2)
	for i in 8:
		await get_tree().create_timer(0.9).timeout
		await _snap("g_win%d" % i)
	_close_end(lawn, LOST, 3, 3)
	await get_tree().create_timer(8.0).timeout
	await _snap("h_beaten")
	lawn.live_rival = "Ivy"
	lawn._live_shots = 9
	lawn.ui.show_live_over("IVY LEFT", "The win goes to you.", lawn._score_line())
	lawn.end_show.notice("Ivy left", "The win goes to you.")
	await get_tree().create_timer(0.8).timeout
	await _snap("i_left")
	await _size(720, 1280)
	_close_end(lawn, TWO, 3, 2)
	await get_tree().create_timer(8.0).timeout
	await _snap("j_short")
	main._leave()
	await get_tree().create_timer(0.8).timeout
	await _snap("k_home")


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
	main._play({"rink": "lawn", "live": true, "live_host": true, "opponent": "ai", "rival": "Ivy", "difficulty": 1, "ditch": true, "back": "home", "match_index": 1, "live_points": 5, "weather_mode": "off"})
	await _settle(8)
	var lawn = main.current
	_set_head(lawn, TWO.slice(0, 5))
	lawn.delivering_jack = false
	lawn.disc.delivering_jack = false
	lawn.throws_left = 3
	lawn.throw_index = 5
	lawn._begin_ready()
	# Watch the camera through a whole change of player.
	var cam: Camera3D = lawn.rink.view_camera()
	var old: Vector3 = cam.global_position
	var was := Vector3.ZERO
	var worst := 0.0
	var at := 0
	var t0 := 0
	for i in 420:
		t0 = Time.get_ticks_usec()
		await get_tree().process_frame
		var v := (cam.global_position - old) * 30.0
		var push := (v - was).length()
		if i > 3 and push > worst:
			worst = push
			at = i
		if i > 3 and push > 6.0:
			print("FILM push %.1f m/s at frame %d, speed %.1f, live %s hold %s aim %s" % [push, i, v.length(), lawn.disc.shot_in_progress, lawn.rink._head_hold, lawn.rink._aiming])
		was = v
		old = cam.global_position
		await _snap()
	print("FILM worst push %.2f at %d" % [worst, at])
	for round in 2:
		for index in 4:
			t0 = Time.get_ticks_usec()
			lawn.disc.configure_bowl(index, -1.0)
			print("FILM dress %d round %d: %d us" % [index, round, Time.get_ticks_usec() - t0])
	t0 = Time.get_ticks_usec()
	var extra = preload("res://scripts/bowl.gd").new()
	extra.setup_disc(0, -1.0, 0)
	lawn.add_child(extra)
	print("FILM new bowl %d us" % (Time.get_ticks_usec() - t0))
	extra.queue_free()
	t0 = Time.get_ticks_usec()
	lawn._begin_ready()
	print("FILM begin ready %d us" % (Time.get_ticks_usec() - t0))
	lawn._ai_token += 1
	t0 = Time.get_ticks_usec()
	lawn.disc.set_palette(0)
	var t1 := Time.get_ticks_usec()
	lawn._place_rack()
	var t2 := Time.get_ticks_usec()
	lawn.ui.show_bias(1, 0)
	var t3 := Time.get_ticks_usec()
	lawn.disc.configure_bowl(1, -1.0)
	var t4 := Time.get_ticks_usec()
	print("FILM cost repaint %d rack %d chips %d configure %d us" % [t1 - t0, t2 - t1, t3 - t2, t4 - t3])
	_close_end(lawn, TWO, 1, 1)
	await _roll(6.2)
	_close_end(lawn, TWO, 3, 2)
	await _roll(10.0)


func _count(tag: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var rs := RenderingServer
	print("FILM count %s draws %d prims %d" % [tag, rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
