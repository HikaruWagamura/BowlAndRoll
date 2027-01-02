extends "res://scripts/premium/match_shots.gd"

## Plays Crazy Bowls by itself. It works out whether every pin can be holed,
## photographs each hole, and films it.
##   godot --path . -- --crazy=check | still | film1 | film2 | film3

const OUT_TO := "/tmp/crazy"
const HolesScript := preload("res://scripts/crazy_holes.gd")
const CourseScript := preload("res://scripts/premium/crazy_course.gd")
var _n := 0
var _filming := false


func run(owner_main) -> void:
	main = owner_main
	menu = main.menu
	var what := ""
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--crazy="):
			what = str(a).substr(8)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await _size(720, 1560)
	_dress()
	DirAccess.make_dir_recursive_absolute(OUT_TO)
	if what == "rules":
		menu._show("practice")
		await _wait(30)
		await _snap("practice")
		menu._launch_crazy()
		await _wait(1)
		var tries := 0
		while (main.current == null or main.current.get("green") == null) and tries < 300:
			tries += 1
			await _wait(1)
		print("CRAZY opened from the menu: %s" % (main.current != null and main.current.get("green") != null))
	else:
		main._play({"rink": "crazy", "back": "home"})
	for _i in 6:
		await get_tree().process_frame
	var game = main.current
	if what == "check":
		_check(game)
	elif what == "rules":
		await _rules(game)
	elif what == "still":
		await _stills(game)
	else:
		await _film(game, int(what.right(1)) - 1)
	print("CRAZY done ", what)
	get_tree().quit(0)


func _snap(name: String = "") -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if name == "":
		image.save_jpg("%s/f%04d.jpg" % [OUT_TO, _n], 0.92)
		_n += 1
	else:
		image.save_jpg("%s/%s.jpg" % [OUT_TO, name], 0.88)


func _wait(frames: int) -> void:
	for _i in frames:
		await get_tree().process_frame
		if _filming:
			await _snap()


## The best shot from here: in the cup if it can be, or as near as it gets.
func best_shot(course, disc, from: Vector3, at_clock: float, fine: bool) -> Dictionary:
	var ahead: Vector3 = course.heading(from)
	var target: Vector3 = course.look_at_from(from)
	var open_cup: bool = Vector2(target.x - course.cup.x, target.z - course.cup.z).length() < 0.05
	var best := {"score": 1.0e9}
	var near := maxf(Vector2(target.x - from.x, target.z - from.z).length(), 1.0)
	var far: float = course.hole["reach"]
	for turn in range(-30, 31, 2 if fine else 3):
		var aim := ahead.rotated(Vector3.UP, deg_to_rad(float(turn)))
		for k in (14 if fine else 9):
			var metres := lerpf(near * 0.9, minf(far, near * (1.7 if open_cup else 3.0) + 2.0), float(k) / (13.0 if fine else 8.0))
			var end: Dictionary = course.play_out(disc, from, aim, CourseScript.speed_for(metres), disc.bias_ratio, at_clock)
			var score := 1.0e6
			if end["holed"]:
				score = -100.0 + absf(float(turn)) * 0.1 + metres * 0.05
			elif not end["wet"]:
				var at: Vector3 = end["at"]
				var seen: Vector3 = course.look_at_from(at)
				var clear := Vector2(seen.x - course.cup.x, seen.z - course.cup.z).length() < 0.05
				score = Vector2(at.x - course.cup.x, at.z - course.cup.z).length() + (0.0 if clear else 40.0)
			if score < float(best["score"]):
				best = {"score": score, "aim": aim, "metres": metres, "end": end}
	return best


func _power_for(course, metres: float) -> float:
	var far: float = course.hole["reach"]
	return pow(clampf((metres - 0.9) / (far - 0.9), 0.0, 1.0), 1.0 / 1.35)


func _check(game) -> void:
	var disc = game.disc
	var bad := 0
	for h in HolesScript.count():
		for pin in HolesScript.PINS:
			var hole: Dictionary = HolesScript.all_holes()[h]
			HolesScript.put_pin(hole, pin)
			var course = CourseScript.new()
			course.setup(hole)
			var at := Vector3.ZERO
			var clock := 0.0
			var shots := 0
			var first_in := false
			while shots < 6:
				var best := best_shot(course, disc, at, clock, shots == 0)
				if not best.has("end"):
					break
				shots += 1
				clock += float(best["end"]["secs"]) + 2.0
				if best["end"]["holed"]:
					first_in = true
					break
				at = best["end"]["at"]
				at.y = 0.0
			var ok := first_in and shots <= int(hole["par"])
			if not ok:
				bad += 1
			print("CRAZY %s %s pin %d holed in %d, par %d%s" % ["ok" if ok else "BAD", hole["name"], pin + 1, shots, int(hole["par"]), "" if first_in else " NOT HOLED"])
	print("CRAZY bad=%d" % bad)


func _open(game, h: int, fly: bool) -> void:
	while game.card.size() < h:
		game.card.append(int(game.course[game.card.size()]["par"]))
	game._open_hole(h, fly)


func _stills(game) -> void:
	game.course = HolesScript.all_holes()
	for h in HolesScript.count():
		_open(game, h, false)
		await _wait(25)
		await _snap("hole%d_tee" % (h + 1))
		game.green.chase = false
		await _wait(70)
		await _snap("hole%d_above" % (h + 1))
		game.green.chase = true
		await _wait(50)
		await _tug(game, 210.0, 60.0)
		await _snap("hole%d_pull" % (h + 1))
		_touch(false, _from_px)
		await _wait(4)
		_open(game, h, false)
		game.green.watch_cup(true)
		await _wait(60)
		await _snap("hole%d_cup" % (h + 1))
	game.course = HolesScript.deal(0)
	game.card = [1, 3, 4]
	game.hud.sheet(game.course, game.card)
	await _wait(30)
	await _snap("scorecard")


var _from_px := Vector2.ZERO


## A real finger on the glass, held back.
func _tug(game, down: float, across: float) -> void:
	var cam: Camera3D = game.green.view_camera()
	_from_px = cam.unproject_position(game.spot + Vector3(0, 0.15, 0))
	_touch(true, _from_px)
	for i in 14:
		var t := (i + 1) / 14.0
		game.gesture._apply_direct(_from_px + Vector2(-across, down) * t)
		await _wait(1)
	await _wait(12)
	print("CRAZY pull phase=%s power=%.2f" % [game.gesture.phase, game.gesture.direct_power])


func _film(game, h: int) -> void:
	_open(game, h, true)
	_filming = true
	await _wait(95)
	var guard := 0
	while game.card.size() == h and guard < 7:
		guard += 1
		await _wait(8)
		var from: Vector3 = game.spot
		# Show the bowl being pulled back, then let go in time with the sails.
		var found := {}
		for wait in range(0, 90, 15):
			var trial := best_shot(game.green.course, game.disc, from, game.green.course.clock + (26.0 + wait) / 30.0, false)
			if found.is_empty() or float(trial["score"]) < float(found["score"]) - 0.5:
				found = trial
				found["wait"] = wait
			if float(found["score"]) < 0.0:
				break
		await _wait(int(found["wait"]))
		var power := _power_for(game.green.course, found["metres"])
		var local: Vector3 = (found["aim"] as Vector3).rotated(Vector3.UP, -game.GreenScript._yaw_of(game.green.forward()))
		game.gesture.phase = "pull"
		game.gesture.direct_hold = from
		game.gesture._raw_aim = local
		for i in 24:
			game.gesture._raw_power = power * minf(1.0, (i + 1) / 18.0)
			await _wait(1)
		game.gesture.phase = "busy"
		# The sails have moved on while we pulled. Take the best line now.
		var now := best_shot(game.green.course, game.disc, from, game.green.course.clock, true)
		print("CRAZY film hole %d shot %d score %.1f metres %.1f" % [h + 1, guard, now["score"], now["metres"]])
		game.launch(from, now["aim"], _power_for(game.green.course, now["metres"]))
		var frames := 0
		while game.busy and game.card.size() == h and frames < 420:
			frames += 1
			await _wait(1)
	await _wait(100)
	print("CRAZY film frames %d strokes %s" % [_n, game.card])


func _say_if(ok: bool, what: String) -> void:
	print("CRAZY %s %s" % ["ok" if ok else "BAD", what])


func _stop(game) -> void:
	var guard := 0
	while game.busy and guard < 900:
		guard += 1
		await _wait(1)


## The parts of a round a good player never shows you.
func _rules(game) -> void:
	_open(game, 1, false)
	await _wait(10)
	game.launch(game.spot, Vector3(0.32, 0.0, -1.0).normalized(), _power_for(game.green.course, 9.0))
	await _wait(38)
	await _snap("splash")
	await _stop(game)
	_say_if(game.strokes == 2, "the water costs one more (%d)" % game.strokes)
	_say_if(game.spot.length() < 0.1 and game.disc.visible and not game.disc.in_ditch, "the bowl goes back where it was")
	_open(game, 0, false)
	await _wait(10)
	var course = game.green.course
	game.spot = Vector3(course.cup.x * 0.6, 0.0, course.cup.z - 1.0)
	game.strokes = 1
	game._ready_shot()
	await _wait(60)
	var back: Vector3 = game.green.forward()
	_say_if(back.z > 0.5, "past the cup you turn round (%.2f)" % back.z)
	await _snap("turned_round")
	var to := Vector3(course.cup) - Vector3(game.spot)
	to.y = 0.0
	game.launch(game.spot, to.normalized(), _power_for(course, to.length() + 0.4))
	await _stop_or_sheet(game, 0)
	_say_if(game.card.size() == 1 and int(game.card[0]) == 2, "and can hole it from there %s" % [game.card])
	game._on_next()
	await _wait(5)
	_say_if(game.hole_index == 1, "next hole opens")
	game.green.skip_fly()
	await _wait(5)
	game.strokes = 7
	game.launch(game.spot, Vector3(0.0, 0.0, -1.0), _power_for(game.green.course, 2.0))
	await _stop_or_sheet(game, 1)
	_say_if(game.card.size() == 2 and int(game.card[1]) == 8, "you pick up after five over %s" % [game.card])
	game._open_hole(2, false)
	await _wait(5)
	game.launch(game.spot, Vector3(0.0, 0.0, -1.0), 1.0)
	await _wait(10)
	game.ui.reset_requested.emit()
	await _wait(5)
	game.green.skip_fly()
	await _wait(10)
	_say_if(game.strokes == 0 and not game.disc.shot_in_progress and not game.busy, "start again works while the bowl is rolling")
	game.ui.leave_requested.emit()
	await _wait(20)
	_say_if(main.current == null, "home closes the game")


func _stop_or_sheet(game, had: int) -> void:
	var guard := 0
	while game.card.size() == had and guard < 900:
		guard += 1
		await _wait(1)
