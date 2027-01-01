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


func _film(ident: String) -> void:
	var spots := [[1, Vector3(0.35, 0, 0.45)], [1, Vector3(-0.42, 0, 0.25)], [0, Vector3(-1.1, 0, 0.9)], [1, Vector3(1.15, 0, -0.6)], [0, Vector3(0.7, 0, 1.3)], [1, Vector3(-0.3, 0, -1.0)]]
	if ident == "precision" or ident == "freeze":
		spots = [[1, Vector3(0.75, 0, 0.5)], [1, Vector3(-0.9, 0, 0.35)], [0, Vector3(-1.4, 0, 1.2)], [1, Vector3(1.3, 0, -0.9)]]
	if ident == "magnet":
		spots = [[0, Vector3(1.5, 0, 0.6)], [0, Vector3(-1.3, 0, 0.9)], [1, Vector3(-1.5, 0, -0.9)], [0, Vector3(0.9, 0, -1.4)]]
	var lawn = await _lawn_up(spots)
	var bias: float = lawn.disc.bias_ratio
	var aim := Vector3(0.13, 0.0, -1.0).normalized()
	var power: float = lawn.disc.weight_for_length(23.4, bias)
	if ident in ["explode", "speed"]:
		aim = Vector3(0.016 if ident == "speed" else 0.10, 0.0, -1.0).normalized()
		power = lawn.disc.weight_for_length(27.0, bias)
	if ident in ["precision", "freeze"]:
		lawn.place_x = 0.0
		var t0 := Time.get_ticks_usec()
		var solved: Dictionary = lawn._precision_delivery(aim, power)
		print("FILM solve %.1f ms aim=%s p=%.3f" % [(Time.get_ticks_usec() - t0) / 1000.0, solved["aim"], solved["power"]])
		aim = solved["aim"]
		power = solved["power"]
	if ident == "phantom":
		aim = Vector3(0.20, 0.0, -1.0).normalized()
	await _roll(0.3)
	lawn.special_pick = ident
	lawn.special_used = false
	lawn.SpecialBowls.apply_send(lawn.disc, ident)
	lawn.special_fx.arm(ident)
	await _roll(1.3)
	lawn.gesture.busy()
	lawn._commit_fire(0.0, lawn.disc.start_position, aim, power, lawn.bias_index, lawn.hand_sign, false, false)
	var guard := 0
	var most := 0
	var slow := 0
	while lawn.disc.shot_in_progress and guard < 420:
		await get_tree().process_frame
		var t1 := Time.get_ticks_usec()
		slow = maxi(slow, Time.get_ticks_usec() - t1)
		most = maxi(most, lawn.special_fx._bits.size())
		await _snap()
		guard += 1
	print("FILM %s most bits %d, slowest effects step %.2f ms" % [ident, most, slow / 1000.0])
	print("FILM %s jack gap %.2f" % [ident, lawn._distance(lawn.disc.global_position, lawn.jack.global_position)])
	print("FILM %s rolled %d frames" % [ident, guard])
	lawn.special_used = true
	await _roll(2.8)
	if ident == "freeze":
		var thrown = lawn.settled[-1]
		lawn._return_token += 1
		lawn.disc.reset_to_start()
		var to: Vector3 = thrown.global_position
		for i in 9:
			await get_tree().process_frame
		lawn.rink.release_head()
		lawn._commit_fire(0.0, lawn.disc.start_position, aim, power * 1.7, lawn.bias_index, lawn.hand_sign, false, false)
		guard = 0
		while lawn.disc.shot_in_progress and guard < 300:
			await get_tree().process_frame
			if lawn.disc.global_position.distance_to(to) < 6.0:
				await _snap()
			guard += 1
		await _roll(1.0)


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


func _stills() -> void:
	var lawn = await _lawn_up([[1, Vector3(0.35, 0, 0.45)], [0, Vector3(-1.1, 0, 0.9)]])
	await _count("LAWN")
	main._leave()
	await get_tree().create_timer(0.5).timeout
	var game = await _range_up()
	game.round_seed = 5
	for i in 4:
		await get_tree().create_timer(0.62).timeout
		await _snap("a_intro%d" % i)
	while game.green.flying():
		await get_tree().process_frame
	await get_tree().create_timer(1.2).timeout
	await _snap("b_ready")
	var rs := RenderingServer
	print("FILM draws %d prims %d" % [rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	await _count("all")
	var hide := {"ui": game.ui, "disc": game.disc, "bank": game.green._bank, "dash": game.dash, "green": game.green, "fx": game.fx}
	for k in hide:
		hide[k].visible = false
		await _count("no " + k)
		hide[k].visible = true
	for row in game.jacks:
		row[0].visible = false
	await _count("no jacks")
	for row in game.jacks:
		row[0].visible = true
	game._on_camera()
	await get_tree().create_timer(1.8).timeout
	await _snap("c_over")
	game._on_camera()
	await get_tree().create_timer(1.8).timeout
	var goes := ["Green ring", "gate", "Diamond", "water", "Grand gold"]
	for n in 5:
		var want := Vector3.ZERO
		if goes[n] == "gate":
			var g: Dictionary = game.green.gates[0]
			want = g["pos"] * 1.35
			want.x = float(g["pos"].x) * 1.35
		elif goes[n] == "water":
			want = game.green.water_spots[0]["pos"]
		else:
			want = _find(game, goes[n])["pos"]
		var s := _solve(game, want)
		_tug(game, s["aim"], s["power"])
		await get_tree().create_timer(0.8).timeout
		_tug(game, s["aim"], s["power"])
		await get_tree().process_frame
		await _snap("d%d_pull" % n)
		_send(game, s["aim"], s["power"])
		var t0 := Time.get_ticks_msec()
		var k := 0
		while game.disc.shot_in_progress:
			await get_tree().create_timer(0.9).timeout
			if k < 9 and (n == 1 or k % 2 == 0):
				await _snap("d%d_roll%d" % [n, k])
			k += 1
		print("FILM %s want %.1f,%.1f rest %.1f,%.1f secs %.1f p %.2f card %s" % [goes[n], want.x, want.z, game.disc.global_position.x, game.disc.global_position.z, (Time.get_ticks_msec() - t0) / 1000.0, s["power"], str(game.card)])
		await _snap("e%d_end0" % n)
		await get_tree().create_timer(0.5).timeout
		await _snap("e%d_end1" % n)
		if n == 4:
			await get_tree().create_timer(3.2).timeout
			await _snap("f_finish")
		else:
			await get_tree().create_timer(3.0).timeout
	var prof = game._profile()
	print("FILM best %s paid %d points %d" % [str(prof.best_range), game.gold_paid, game.points])
	await _size(720, 1280)
	await get_tree().create_timer(0.5).timeout
	await _snap("g_finish_short")
	game._on_next()
	await get_tree().create_timer(1.6).timeout
	await _snap("g_ready_short")


func _count(tag: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var rs := RenderingServer
	print("FILM count %s draws %d prims %d" % [tag, rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
