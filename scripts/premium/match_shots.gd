extends "res://scripts/premium/shots.gd"

## Photographs both games being played, and checks the physics did not break.
##   godot --path . -- --matchshot

const PuckScript := preload("res://scripts/puck.gd")
const Metrics := preload("res://scripts/table_metrics.gd")


func run(owner_main) -> void:
	main = owner_main
	menu = main.menu
	DirAccess.make_dir_recursive_absolute(OUT + "/small")
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await _size(1080, 2340)
	_dress()
	await _plates()
	print("MATCH faults=%d" % faults)
	print("MATCH %s" % ("PASS" if faults == 0 else "FAIL"))
	get_tree().quit(0 if faults == 0 else 2)


## The buttons at the size a phone shows them.
func _close_up(name: String, nodes: Array) -> void:
	await RenderingServer.frame_post_draw
	var whole := get_viewport().get_texture().get_image()
	var k := float(whole.get_width()) / get_viewport().get_visible_rect().size.x
	var box: Rect2 = nodes[0].get_global_rect()
	for node in nodes:
		box = box.merge(node.get_global_rect())
	box = box.grow(8.0)
	var cut := Rect2i(Vector2i(box.position * k), Vector2i(box.size * k)).intersection(Rect2i(Vector2i.ZERO, whole.get_size()))
	whole.get_region(cut).save_jpg("%s/small/%s.jpg" % [OUT, name], 0.92)


func _touch(down: bool, at: Vector2) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = down
	press.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	press.position = at
	press.global_position = at
	get_viewport().push_input(press, true)


## Pulls with a finger from the bowl to the bottom of the glass.
func _pull(lawn, tag: String) -> void:
	var view := get_viewport().get_visible_rect().size
	var cam: Camera3D = lawn.rink.view_camera()
	var grab := cam.unproject_position(lawn.disc.global_position + Vector3(0.0, 0.2, 0.0))
	print("MATCH %sgrab y=%.0f of %.0f" % [tag, grab.y, view.y])
	var last := Vector2(grab.x - 26.0, view.y - 22.0)
	_touch(true, grab)
	Input.action_release("ui_accept")
	for i in 24:
		await get_tree().process_frame
		var at := grab.lerp(last, minf(1.0, float(i + 1) / 12.0))
		if str(lawn.gesture.phase) == "pull":
			lawn.gesture._apply_direct(at)
	await get_tree().create_timer(1.1).timeout
	_expect(str(lawn.gesture.phase) == "pull", "the finger takes hold of the bowl")
	_expect(float(lawn.gesture.direct_power) > 0.95, "full power is in reach (%.2f)" % lawn.gesture.direct_power)
	var low := cam.unproject_position(lawn.disc.global_position)
	_expect(low.y < view.y * 0.93, "the bowl stays on the screen pulled right back (%.0f of %.0f)" % [low.y, view.y])
	await _shot(tag + "lawn_pull")
	lawn.gesture.direct_power = 0.0
	lawn.gesture.arm()
	lawn.gesture.direct_hold = lawn.gesture.anchor
	await get_tree().create_timer(0.7).timeout


func _put(table_match, yours: bool, x: float, z: float):
	var puck = PuckScript.new()
	puck.setup(yours)
	table_match.pucks_root.add_child(puck)
	puck.global_position = Vector3(x, Metrics.DISC_CENTER_Y, z)
	table_match.pucks.append(puck)
	puck.played = true
	return puck


func _wait_table(game, most: float) -> void:
	var waited := 0.0
	while game.resolving and waited < most:
		await get_tree().process_frame
		waited += get_process_delta_time()


func _board(tag: String) -> void:
	main._play({"rink": "crokinole", "back": "home"})
	await _settle(10)
	var game = main.current
	game._test_hold_turns = true
	_expect(game.table != null, "the table is there")
	if tag == "":
		await _shot("board_open")
	for spot in [[false, 0.21, -0.52], [false, -0.48, 0.21], [true, -0.26, -0.20], [true, 0.62, 0.30], [false, -0.72, -0.44], [false, 0.36, -0.10], [true, -0.27, 0.62]]:
		_put(game, spot[0], spot[1], spot[2])
	game.discs_left = 6
	game.opponent_left = 5
	game.required_hit = true
	game._show_board()
	game.ui.status_label.text = game._rule_prompt(false)
	var aim: Vector3 = Vector3(-0.48, 0.0, 0.21) - game.active_puck.global_position
	aim.y = 0.0
	aim = aim.normalized()
	game.gesture.direct = true
	game.gesture.direct_aim = aim
	game.gesture.direct_power = 0.62
	game.gesture.direct_hold = game.active_puck.global_position
	game.gesture._raw_aim = aim
	game.gesture._raw_power = 0.62
	game.gesture._raw_hold = game.active_puck.global_position
	game.gesture.phase = "pull"
	game.ui.show_power(0.62)
	game.ui.hud.say("Hit one of theirs", "Miss them all and yours comes off")
	await _settle(6)
	await _shot(tag + "board_aim")
	if tag != "":
		return
	# A hard hit.
	game.gesture.busy()
	var struck = game.pucks[2]
	var was: Vector3 = struck.global_position
	game.disc.fire_at(aim, 0.75)
	await get_tree().create_timer(0.36).timeout
	await _shot("board_hit")
	await _wait_table(game, 12.0)
	_expect(not game.resolving, "the table settles")
	_expect(struck.removed or struck.global_position.distance_to(was) > 0.05, "the red disc moved")
	for puck in game.pucks:
		_expect(is_finite(puck.global_position.x) and absf(puck.global_position.x) < 2.0, "a disc is on the table")
	await _shot("board_after")
	# Straight in the hole.
	game._clear_pucks()
	game._start_round()
	await _settle(4)
	_put(game, true, 0.50, 0.12)
	_put(game, true, -0.62, -0.44)
	var twenty = game.active_puck
	game.disc.fire_at(Vector3(0.0, 0.0, -1.0), 0.56)
	var waited := 0.0
	while waited < 6.0 and not bool(twenty.sunk):
		await get_tree().process_frame
		waited += get_process_delta_time()
	_expect(bool(twenty.sunk), "a disc drops in the hole")
	# The held test parks it at once. Play the drop again for the camera.
	await _wait_table(game, 6.0)
	twenty.sunk = false
	twenty.velocity = Vector3(0.0, 0.0, -0.6)
	twenty.position = Vector3(0.0, Metrics.DISC_CENTER_Y, 0.02)
	twenty.sink_into_hole()
	game.table.twenty()
	game._show_twenty()
	await get_tree().create_timer(0.95).timeout
	await _shot("board_twenty")
	await get_tree().create_timer(2.6).timeout
	await _wait_table(game, 6.0)
	game._park_twenties()
	await _shot("board_parked")
	game.ui.show_rules(true)
	await _shot("board_rules")
	game.ui.show_rules(false)
	game.ui._open_pause()
	await _shot("board_pause")
	game.ui._resume_game()
	_put(game, false, 0.21, -0.52)
	_put(game, false, -0.48, 0.21)
	game._test_hold_turns = false
	game.discs_left = 0
	game.opponent_left = 0
	game._present_end()
	await get_tree().create_timer(1.8).timeout
	await _shot("board_count")
	# A real turn: yours drops, the big 20 plays, they answer, you are up again.
	# Sides swap the lead every round, so go on to one that you lead.
	game.end_number = 2
	game._on_next_level_requested()
	await _settle(4)
	_expect(int(game.discs_left) == 8 and game.active_puck != null, "the next round starts")
	game.disc.fire_at(Vector3(0.0, 0.0, -1.0), 0.56)
	var turn := 0.0
	while turn < 40.0 and not (int(game.discs_left) == 7 and int(game.opponent_left) == 7 and game.active_puck != null and not game.resolving and not game.ai_turn):
		await get_tree().process_frame
		turn += get_process_delta_time()
	_expect(turn < 40.0, "play comes back to you after a twenty (%.1f s)" % turn)
	await get_tree().create_timer(1.2).timeout
	_expect(game._close_want == 0.0 and game._eye.z > 1.8, "the camera is back behind your disc")
	var parked := 0
	for puck in game.pucks:
		if puck.sunk and puck.is_player:
			parked += 1
			_expect(puck.position.y > 0.05, "your twenty is on the rail")
	_expect(parked == 1, "one twenty kept")
	await _shot("board_next_turn")


func _set_head(lawn, spots: Array) -> void:
	lawn.delivering_jack = false
	var at := Vector3(0.2, 0.0, lawn.line_z - 23.0)
	lawn.jack.rest_at(at)
	lawn.jack.visible = true
	lawn.jack_home = at
	lawn.rink.place_head(Vector2(at.x, at.z))
	lawn.disc.reset_to_start()
	for spot in spots:
		_bowl(lawn, spot[0], spot[1])
	lawn.disc.obstacles = lawn._table()
	lawn._paint_closest()
	lawn.throw_index = spots.size()
	lawn.throws_left = lawn._bowls_per_end() - spots.size()


func _lawn(tag: String) -> void:
	main._play({"rink": "lawn", "live": true, "live_host": true, "opponent": "ai", "rival": "Sable", "difficulty": 1, "ditch": true, "back": "home", "match_index": 1, "live_points": 11, "weather_mode": "off"})
	await _settle(8)
	var lawn = main.current
	_set_head(lawn, [[0, Vector3(0.8, 0, 0.5)], [1, Vector3(-0.5, 0, 0.35)], [0, Vector3(-1.2, 0, 1.0)], [1, Vector3(1.4, 0, -0.7)]])
	lawn._begin_ready()
	await get_tree().create_timer(1.2).timeout
	await _shot(tag + "lawn_ready")
	if tag == "":
		await _close_up("zoom_bias", lawn.ui.bias_buttons)
		await _close_up("zoom_hand", [lawn.ui.hand_switch])
	await _pull(lawn, tag)
	if tag == "":
		var keep = lawn._player_profile()
		keep.set_slot(1, "marble", 10)
		keep.set_slot(2, "galaxy", 12)
		keep.set_slot(3, "flame", 3)
		lawn.ui.skin.stock_shelf(keep)
		for i in 4:
			lawn.ui.skin._face_of(i)
		lawn.ui.skin._toggle_shelf()
		await get_tree().create_timer(1.6).timeout
		await _shot("lawn_shelf")
		await _close_up("zoom_shelf", [lawn.ui.skin._shelf, lawn.ui.skin._shelf_button])
		lawn.ui.skin.close_shelf()
		for slot in [1, 2, 3]:
			lawn.ui.skin.bowl_wanted.emit(slot)
			_expect(int(keep.bowl_slot) == slot, "bowl %d is in your hand" % (slot + 1))
			await get_tree().create_timer(0.3).timeout
			await _shot("lawn_worn_%d" % slot)
		lawn.ui.skin.bowl_wanted.emit(0)
		lawn.ui.special_open = true
		lawn.ui.show_specials({"explode": 2, "precision": 4, "speed": 1, "phantom": 3, "magnet": 1, "freeze": 2}, "speed", false, true)
		lawn.ui.hand_switch.set_forehand(false)
		await get_tree().create_timer(1.6).timeout
		await _shot("lawn_specials")
		await _close_up("zoom_specials", [lawn.ui.special_slot, lawn.ui.special_tray])
		lawn.ui.special_open = false
		lawn.ui.hand_switch.set_forehand(true)
		lawn._sync_specials()
	var hold: Vector3 = lawn.disc.start_position + Vector3(0.0, 0.0, 0.36)
	lawn.gesture.direct = true
	lawn.gesture.phase = "pull"
	lawn.gesture.direct_hold = hold
	lawn.gesture._raw_hold = hold
	lawn.gesture.direct_aim = Vector3(0.12, 0.0, -1.0).normalized()
	lawn.gesture._raw_aim = lawn.gesture.direct_aim
	lawn.gesture.direct_power = 0.58
	lawn.gesture._raw_power = 0.58
	lawn.ui.set_power_ratio(0.58)
	await get_tree().create_timer(0.9).timeout
	await _shot(tag + "lawn_aim")
	if tag != "":
		return
	lawn.gesture.busy()
	lawn.gesture.direct = false
	var power: float = lawn.disc.weight_for_length(23.4, lawn.disc.bias_ratio)
	lawn.disc.fire_taken(Vector3(0.13, 0.0, -1.0).normalized(), power)
	var slowest := 0.0
	var frames := 0
	await get_tree().create_timer(1.3).timeout
	await _shot("lawn_run")
	var waited := 0.0
	var near_shot := false
	while lawn.disc.shot_in_progress and waited < 14.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
		slowest = maxf(slowest, get_process_delta_time())
		frames += 1
		if not near_shot and lawn.disc.global_position.distance_to(lawn.jack.global_position) < 3.2:
			near_shot = true
			await _shot("lawn_close")
	print("MATCH lawn frames=%d seconds=%.1f" % [frames, waited])
	_expect(not lawn.disc.shot_in_progress, "the bowl comes to rest")
	lawn.rink.cheer(1.0, 3.0)
	await get_tree().create_timer(0.8).timeout
	await _shot("lawn_rest")
	lawn.ui._open_pause()
	await _shot("lawn_pause")
	lawn.ui._resume_game()


## Bowls fired into a crowd. No two may ever share the same grass.
func _solid() -> void:
	var worst := 1.0
	var worst_rest := 1.0
	var hits := 0
	for shot in [[0.05, 30.0], [0.0, 44.0], [-0.03, 26.0], [0.02, 60.0]]:
		main._play({"rink": "lawn", "live": true, "live_host": true, "opponent": "ai", "rival": "Sable", "difficulty": 1, "ditch": true, "back": "home", "match_index": 1, "live_points": 11, "weather_mode": "off"})
		await _settle(6)
		var lawn = main.current
		_set_head(lawn, [[0, Vector3(0.0, 0, 0.42)], [1, Vector3(-0.42, 0, 0.2)], [0, Vector3(0.40, 0, 0.1)], [1, Vector3(-0.2, 0, 0.82)], [0, Vector3(0.22, 0, 0.80)]])
		lawn._begin_ready()
		await _settle(2)
		# Nothing to look at here, so do not spend the time drawing it.
		lawn.rink.visible = false
		lawn.gesture.busy()
		lawn.disc.set_hand(-1.0)
		lawn.disc.fire_taken(Vector3(shot[0], 0.0, -1.0).normalized(), lawn.disc.weight_for_length(shot[1], 0.0))
		var bodies: Array = lawn.disc.obstacles.duplicate()
		bodies.append(lawn.disc)
		var was: Vector3 = bodies[0].global_position
		var ticks := 0
		while lawn.disc.shot_in_progress and ticks < 1800:
			await get_tree().physics_frame
			ticks += 1
			worst = minf(worst, _nearest(bodies))
		worst_rest = minf(worst_rest, _nearest(bodies))
		if bodies[0].global_position.distance_to(was) > 0.02:
			hits += 1
		await _settle(1)
		lawn.rink.visible = true
		if float(shot[1]) == 44.0:
			await _settle(12)
			await _shot("lawn_knock")
	print("MATCH closest pair moving %.4f m, at rest %.4f m, heads moved %d of 4" % [worst, worst_rest, hits])
	_expect(hits > 0, "the head gets hit")
	_expect(worst > -0.03, "bowls never pass through each other")
	_expect(worst_rest > -0.004, "bowls at rest touch but never overlap")


## Clear grass between the closest two, in metres. Below nought is overlap.
func _nearest(bodies: Array) -> float:
	var out := 9.0
	for i in bodies.size():
		for j in range(i + 1, bodies.size()):
			var a = bodies[i]
			var b = bodies[j]
			if a.in_ditch or b.in_ditch or not a.visible or not b.visible:
				continue
			var gap := Vector2(a.global_position.x - b.global_position.x, a.global_position.z - b.global_position.z).length()
			out = minf(out, gap - float(a.radius) - float(b.radius))
	return out


func _arenas() -> void:
	for ident in ["garden", "stadium", "night", "coast", "indoor", "village", "common"]:
		main._play({"rink": "lawn", "opponent": "ai", "difficulty": 1, "ditch": true, "back": "home", "match_index": 1, "arena": ident, "weather_mode": "off"})
		await _settle(8)
		var lawn = main.current
		_set_head(lawn, [[0, Vector3(0.8, 0, 0.5)], [1, Vector3(-0.5, 0, 0.35)]])
		lawn._begin_ready()
		await get_tree().create_timer(0.7).timeout
		await _shot("arena_" + ident)
		if ident == "garden":
			lawn.weather.rain = lawn.weather.RAIN_HEAVY
			lawn.rink.apply_weather(lawn.weather)
			await get_tree().create_timer(1.2).timeout
			await _shot("arena_rain")


func _plate(name: String, cam: Camera3D) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/small/%s.jpg" % [OUT, name], 0.93)
	var t := cam.global_transform
	print("MATCH CAM %s %s %s %s %s fov=%f keep=%d" % [name, t.origin, t.basis.x, t.basis.y, t.basis.z, cam.fov, cam.keep_aspect])


func _plates() -> void:
	main._play({"rink": "lawn", "live": true, "live_host": true, "opponent": "ai", "rival": "Sable", "difficulty": 1, "ditch": true, "back": "home", "match_index": 1, "live_points": 11, "weather_mode": "off"})
	await _settle(8)
	var lawn = main.current
	_set_head(lawn, [[0, Vector3(0.8, 0, 0.5)], [1, Vector3(-0.5, 0, 0.35)], [0, Vector3(-1.2, 0, 1.0)], [1, Vector3(1.4, 0, -0.7)]])
	lawn._begin_ready()
	await get_tree().create_timer(1.0).timeout
	lawn.dash.visible = false
	var hold: Vector3 = lawn.disc.start_position + Vector3(0.0, 0.0, 0.40)
	lawn.gesture.direct = true
	lawn.gesture.phase = "pull"
	lawn.gesture.direct_hold = hold
	lawn.gesture._raw_hold = hold
	lawn.gesture.direct_aim = Vector3(0.075, 0.0, -1.0).normalized()
	lawn.gesture._raw_aim = lawn.gesture.direct_aim
	lawn.gesture.direct_power = 0.58
	lawn.gesture._raw_power = 0.58
	lawn.ui.set_power_ratio(0.58)
	await get_tree().create_timer(1.8).timeout
	await _plate("plate_lawn", lawn.rink.view_camera())
	print("MATCH BOWL %s JACK %s" % [lawn.disc.global_position, lawn.jack.global_position])
	print("MATCH PATH %s" % [lawn.disc.grass_cue(0.58)])
	main._play({"rink": "crokinole", "back": "home"})
	await _settle(10)
	var game = main.current
	game._test_hold_turns = true
	for spot in [[false, 0.21, -0.52], [false, -0.30, 0.30], [true, 0.62, 0.30], [false, -0.72, -0.44]]:
		_put(game, spot[0], spot[1], spot[2])
	game.discs_left = 6
	game.opponent_left = 5
	game.required_hit = true
	game._show_board()
	game.dash.visible = false
	var aim: Vector3 = Vector3(-0.27, 0.0, 0.30) - game.active_puck.global_position
	aim.y = 0.0
	aim = aim.normalized()
	game.gesture.direct = true
	game.gesture.direct_aim = aim
	game.gesture.direct_power = 0.55
	game.gesture.direct_hold = game.active_puck.global_position
	game.gesture._raw_aim = aim
	game.gesture._raw_power = 0.55
	game.gesture._raw_hold = game.active_puck.global_position
	game.gesture.phase = "pull"
	game.ui.show_power(0.55)
	await get_tree().create_timer(2.0).timeout
	await _plate("plate_board", game.camera)
	print("MATCH DISC %s AIM %s" % [game.active_puck.global_position, game._pull_aim()])
