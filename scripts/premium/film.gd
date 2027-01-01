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
		lawn.special_fx._process(0.0)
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
		lawn._commit_fire(0.0, lawn.disc.start_position, aim, power * 1.06, lawn.bias_index, lawn.hand_sign, false, false)
		guard = 0
		while lawn.disc.shot_in_progress and guard < 300:
			await get_tree().process_frame
			if lawn.disc.global_position.distance_to(to) < 6.0:
				await _snap()
			guard += 1
		await _roll(1.0)


func _stills() -> void:
	var stand = null
	menu._show("shop")
	await get_tree().create_timer(10.0).timeout
	await _snap("shop")
	for node in menu.find_children("*", "Control", true, false):
		if node.get_script() != null and str(node.get_script().resource_path).ends_with("bowl_stand.gd"):
			stand = node
	# Precision, from every sort of jack, hand and bias.
	var lawn = await _lawn_up([])
	for row in [[0.2, 23.0, 0, -1.0], [-1.2, 27.0, 0, 1.0], [1.4, 31.0, 1, -1.0], [0.0, 21.5, 2, 1.0], [-0.8, 25.0, 3, -1.0], [0.6, 33.0, 3, 1.0]]:
		lawn.jack.rest_at(Vector3(row[0], 0.0, lawn.line_z - row[1]))
		lawn.disc.configure_bowl(row[2], row[3])
		lawn.SpecialBowls.apply_send(lawn.disc, "precision")
		var t0 := Time.get_ticks_usec()
		var got: Dictionary = lawn._precision_delivery(Vector3(0, 0, -1), 0.5)
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		var rest: Vector3 = lawn.disc.predict_rest(Vector3(lawn.place_x, 0, lawn.line_z), got["aim"], got["power"], lawn.disc.bias_ratio)
		if row[1] > 30.0:
			print("FILM green %s..%s line=%.2f jack=%s" % [lawn.disc.green_min, lawn.disc.green_max, lawn.line_z, lawn.jack.global_position])
			for pw in [0.2, 0.25, 0.3, 0.4, 0.6]:
				var w: Vector3 = lawn.disc.predict_rest(Vector3(lawn.place_x, 0, lawn.line_z), Vector3(0, 0, -1), pw, lawn.disc.bias_ratio)
				print("FILM   power %.2f runs %.2f wide %.2f" % [pw, lawn.line_z - w.z, w.x])
			print("FILM   got %s" % [got])
		print("FILM precision %s lands %.2f m from the jack, %.0f ms" % [row, lawn._distance(rest, lawn.jack.global_position), ms])
	menu = main.menu
	if stand != null:
		for row in menu.ClubEconomy.SPECIALS:
			stand.photo({"special": row["id"]})
		await get_tree().create_timer(9.0).timeout
		for key in stand._shots:
			if str(key).begins_with("special_"):
				stand._shots[key].get_image().save_png("/tmp/film/%s.png" % key)
	lawn = await _lawn_up([[1, Vector3(0.75, 0, 0.5)], [1, Vector3(-0.9, 0, 0.35)]])
	for hand in [-1.0, 1.0]:
		for ident in lawn.SpecialBowls.ids():
			lawn.disc.configure_bowl(lawn.SpecialBowls.ids().find(ident) % 4, hand)
			lawn.SpecialBowls.apply_send(lawn.disc, ident)
			lawn.special_fx.arm(ident)
			await get_tree().create_timer(1.1).timeout
			await _snap("mat_%s_%s" % [ident, "b" if hand > 0.0 else "f"])
