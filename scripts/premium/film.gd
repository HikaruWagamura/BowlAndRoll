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


func _skip_end(lawn) -> void:
	for i in 30:
		if lawn.match_complete or lawn._end_counted:
			return
		lawn._apply_live_skip()
		await get_tree().process_frame


func _stills() -> void:
	# A thrown bowl, sent straight at a bowl and then at the jack.
	for what in ["bowl", "jack"]:
		var lawn = await _lawn_up([[1, Vector3(0.9, 0, 0.8)], [0, Vector3(-1.1, 0, 0.9)]])
		var mark = lawn.settled[0] if what == "bowl" else lawn.jack
		var was: Vector3 = mark.global_position
		lawn.opponent = "local"
		lawn.delivering_jack = false
		lawn.disc.obstacles = lawn._table()
		lawn.disc.fire_taken(Vector3(0, 0, -1), 0.5)
		await get_tree().physics_frame
		lawn.disc.global_position = was + Vector3(0.05, 0.0, 3.0)
		lawn.disc.velocity = Vector3(0, 0, -4.0)
		lawn.disc.shot_bias = 0.0
		var nearest := 99.0
		var t := 0.0
		while lawn.disc.shot_in_progress and t < 12.0:
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
			nearest = minf(nearest, lawn.disc.global_position.distance_to(mark.global_position))
		await get_tree().create_timer(0.3).timeout
		print("FILM knock %s: moved %.2f m, nearest centres %.2f, knocks %d, touched jack %s" % [what, was.distance_to(mark.global_position), nearest, lawn._bowl_knocks, lawn.disc.touched_jack])
		await _snap("knock_" + what)
		# Magnet keeps a toucher.
		if what == "jack":
			for b in lawn.settled:
				b.is_toucher = true
			lawn._pull_magnet(lawn.jack.global_position)
			print("FILM magnet touchers kept: %s" % str(lawn.settled.map(func(b): return b.is_toucher)))
		main._leave()
		await get_tree().create_timer(0.5).timeout
	# One end, level, in the three ways it can be played.
	for setup in [{"match_index": 0}, {"match_index": 1, "live": true, "live_host": true, "live_ends": 1, "live_points": 7}, {"match_index": 1}]:
		var play := {"rink": "lawn", "opponent": "ai", "rival": "Sable", "difficulty": 1, "ditch": true, "back": "home", "weather_mode": "off"}
		play.merge(setup, true)
		main._play(play)
		await get_tree().create_timer(1.5).timeout
		var lawn = main.current
		var told := []
		lawn.match_decided.connect(func(won: bool) -> void: told.append(won))
		var wanted: int = lawn._ends_target()
		lawn.end_number = wanted
		await _skip_end(lawn)
		await get_tree().create_timer(1.0).timeout
		print("FILM tie %s: end %d of %d, over %s, button %s, decided %s" % [str(setup), lawn.end_number, wanted, lawn.match_complete, lawn.ui.next_button.text, str(told)])
		await _snap("tie_%d" % wanted + ("_live" if setup.has("live") else ""))
		lawn._on_next_level_requested()
		await get_tree().create_timer(1.0).timeout
		lawn.you_points = 1
		await _skip_end(lawn)
		await get_tree().create_timer(0.5).timeout
		print("FILM after: end %d, over %s, button %s, decided %s" % [lawn.end_number, lawn.match_complete, lawn.ui.next_button.text, str(told)])
		main._leave()
		await get_tree().create_timer(0.8).timeout
	# The softest pulls.
	var game = await _lawn_up([[1, Vector3(0.9, 0, 0.8)]])
	game.opponent = "local"
	game._begin_ready()
	await get_tree().create_timer(0.5).timeout
	for power in [0.075, 0.085]:
		var at: Vector2 = game.rink.view_camera().unproject_position(game.disc.global_position + Vector3(0, 0.16, 0))
		_touch(true, at)
		await get_tree().process_frame
		var px: float = pow(power, 1.0 / 0.92) * maxf(minf(game.gesture._reach_px, game.gesture.direct_pull_px), 48.0)
		_touch(false, at + Vector2(0, px))
		await get_tree().process_frame
		print("FILM pull wanted %.3f got %.3f phase %s rolling %s" % [power, game.gesture.direct_power, game.gesture.phase, game.disc.shot_in_progress])
		await get_tree().create_timer(0.4).timeout
	main._leave()
	await get_tree().create_timer(0.5).timeout
	var me = main.menu.profile
	print("FILM title before %s, buy says: %s" % [me.owns_item("title_strategist"), me.buy_product("title_strategist")])
	me.grant_honour("stolen")
	print("FILM title after %s, owned %s" % [me.owns_item("title_strategist"), str(me.purse()["owned"])])
	main.menu._buy_product("title_strategist")
	print("FILM wearing %s" % me.purse()["title"])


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
	main._play({"rink": "range", "back": "home"})
	var game = main.current
	game.round_seed = 5
	game._open_round()
	game.green.fly_in(3.0)
	game.ui.show_bowl_controls(false)
	game.round_done = false
	await _roll(3.1)
	game.ui.show_bowl_controls(true)
	await _roll(0.6)
	for step in [["Green star", -1], ["Diamond", 0], ["Grand gold", 1], ]:
		if step[0] == "Grand gold":
			for row in game.jacks:
				row[0].queue_free()
			game.jacks.clear()
			game.disc.obstacles = []
		var s: Dictionary = _through(game, step[0], step[1])
		if s.is_empty():
			s = _through(game, step[0], 0)
		if s.is_empty():
			s = _through(game, step[0], -1)
		game.disc.paint_special("gold" if game.bowls_left == 1 else "")
		game.gesture.arm()
		for i in 26:
			var e := smoothstep(0.0, 1.0, float(i) / 22.0)
			_tug(game, Vector3(0, 0, -1).lerp(s["aim"], e).normalized(), maxf(0.08, float(s["power"]) * e))
			await get_tree().process_frame
			await _snap()
		_send(game, s["aim"], s["power"])
		await get_tree().process_frame
		while game.disc.shot_in_progress:
			await get_tree().process_frame
			await _snap()
		if step[0] == "Diamond":
			game.bowls_used = 4
			game.bowls_left = 1
			game.card.append({"label": "Runner", "color": Color("#FF8A1E"), "points": 400, "extra": ""})
			game.card.append({"label": "Purple hex", "color": Color("#8A3DFF"), "points": 600, "extra": "Bullseye"})
			game.points += 1000
		await _roll(3.0 if step[0] != "Grand gold" else 6.0)


func _count(tag: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var rs := RenderingServer
	print("FILM count %s draws %d prims %d" % [tag, rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
