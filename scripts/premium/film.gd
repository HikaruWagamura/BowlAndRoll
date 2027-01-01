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


func _stills() -> void:
	menu._show("home")
	await get_tree().create_timer(3.0).timeout
	menu._set_shop_cat("bowls")
	menu._show("shop")
	await get_tree().create_timer(12.0).timeout
	await _snap("shop_top")
	var page = null
	for node in menu.find_children("*", "Control", true, false):
		if node.get_script() != null and str(node.get_script().resource_path).ends_with("shop_screen.gd"):
			page = node
	var hold = page._content.get_parent()
	hold.scroll_vertical = 9999
	await get_tree().create_timer(0.6).timeout
	await _snap("shop_low")
	hold.scroll_vertical = 0
	var before := [menu.profile.gold(), menu.profile.special_count("explode")]
	var found := 0
	for b in page.find_children("*", "Button", true, false):
		if str(b.get("accessibility_name")).to_lower().contains("explode") and str(b.get("accessibility_name")).contains("gold"):
			print("FILM button '%s' %s" % [b.get("accessibility_name"), b.size])
			if found == 0:
				b.pressed.emit()
			found += 1
	await get_tree().create_timer(2.5).timeout
	print("FILM bought gold %d to %d, explode %d to %d" % [before[0], menu.profile.gold(), before[1], menu.profile.special_count("explode")])
	await _snap("shop_bought")
	await _size(720, 1280)
	await get_tree().create_timer(2.0).timeout
	await _snap("shop_short")
