extends Node3D

## Bowl Range: five bowls on a long, wide green. Zones pay gold. Super
## holes pay more. Water and bunkers score nothing. Elo never reads this.

signal tally_range(gold: int, label: String, kind: String)
signal tally_range_done(total: int)

const DiscScript := preload("res://scripts/disc_controller.gd")
const BowlScript := preload("res://scripts/bowl.gd")
const FeelScript := preload("res://scripts/feel.gd")
const GreenScript := preload("res://scripts/range_green.gd")
const Layout := preload("res://scripts/range_layout.gd")

const PLACE_HALF := 1.65

var disc
var ui
var green
var feel
var gesture
var fan
var cue
var cue_blocks
var cue_kind := 0
var cue_solid
var course: Dictionary = {}
var round_seed := 0
var hand_sign := -1.0
var bias_index := 1
var place_x := 0.0
var line_z := 0.0
var shot_token := 0
var round_done := false
var bowls_left := 5
var bowls_used := 0
var gold_total := 0
var card: Array = []
var settled: Array = []
var _intro_follow := false


func _ready() -> void:
	ui = get_node("UI")
	feel = FeelScript.new()
	feel.name = "Feel"
	add_child(feel)
	disc = DiscScript.new()
	disc.name = "PlayerDisc"
	add_child(disc)
	disc.aim_changed.connect(_on_aim)
	disc.shot_started.connect(_on_shot_started)
	disc.shot_stopped.connect(_on_shot_stopped)
	disc.impacted.connect(_on_impacted)
	ui.reset_requested.connect(_on_reset)
	ui.next_level_requested.connect(_on_next)
	ui.hand_selected.connect(_on_hand)
	ui.bias_selected.connect(_on_bias)
	ui.camera_requested.connect(_on_camera)
	ui.overview_requested.connect(_on_camera)
	ui.cue_cycle_requested.connect(_on_cue)
	if OS.has_feature("android") or OS.has_feature("ios"):
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_PORTRAIT)
	round_seed = Time.get_unix_time_from_system()
	if OS.get_cmdline_user_args().has("--rangetest"):
		round_seed = 44
	_open_round()
	if OS.get_cmdline_user_args().has("--rangetest"):
		call_deferred("_rangetest")


func _process(delta: float) -> void:
	if gesture != null:
		gesture.advance(delta)
	_sync_fan()
	if feel != null and disc != null:
		var speed: float = disc.velocity.length() if disc.shot_in_progress else 0.0
		feel.set_roll(speed / DiscScript.MAX_SPEED)
	if green != null and disc != null:
		green.note_delivery(
			disc.global_position,
			disc.velocity,
			disc.shot_in_progress,
			Vector3(place_x, 0.0, line_z),
			disc.global_position,
			disc.is_aiming
		)


func _open_round() -> void:
	round_done = false
	bowls_left = Layout.BOWLS
	bowls_used = 0
	gold_total = 0
	card.clear()
	_clear_settled()
	course = Layout.deal(round_seed)
	if green != null:
		green.queue_free()
		green = null
	green = GreenScript.new()
	green.name = "Green"
	green.setup_course(course)
	green.chase = false
	add_child(green)
	_wire_shot()
	if gesture != null:
		gesture.camera = green.view_camera()
	disc.set_pace(Layout.PACE, Layout.DRAG)
	disc.ditch_mode = false
	disc.set_green(Vector2(-green.HALF_WIDTH, green.FAR_Z), Vector2(green.HALF_WIDTH, green.NEAR_Z))
	disc.set_cup(Vector3.ZERO, 0.0)
	disc.set_course(Callable(green, "height_at"), green.water_spots, green.tree_spots, green.sand_spots)
	disc.configure_bowl(bias_index, hand_sign)
	disc.set_palette(0)
	place_x = green.tee.x
	line_z = green.tee.z
	disc.start_position = Vector3(place_x, green.height_at(place_x, line_z), line_z)
	disc.reset_to_start()
	green.reset_view()
	ui.hide_summary()
	ui.show_ditch_mode(false)
	ui.show_weather(null)
	if ui.ditch_button != null:
		ui.ditch_button.visible = false
	ui.show_camera_mode(green.chase)
	if ui.camera_button != null:
		ui.camera_button.text = "FOLLOW" if green.chase else "OVERVIEW"
	ui.show_match("BOWL RANGE")
	ui.show_bias(bias_index, 0)
	ui.show_hand(hand_sign < 0.0, _bowl_name())
	ui.show_range_prompt(bowls_left, gold_total)
	_begin_ready()
	_intro_follow = not OS.get_cmdline_user_args().has("--rangetest")
	if _intro_follow:
		_reveal_follow()


func _wire_shot() -> void:
	if gesture != null:
		return
	var shot := preload("res://scripts/shot_gesture.gd").new()
	shot.name = "ShotGesture"
	shot.hit_test = _pointer_hits_disc
	shot.board_point = _board_point
	shot.place_at.connect(_on_place_at)
	shot.aim_set.connect(_on_aim_set)
	shot.kept_aim.connect(func() -> void: ui.show_aim_ready(false))
	shot.opened_take.connect(_on_take_opened)
	shot.cancelled_pull.connect(_on_pull_cancelled)
	shot.fired.connect(_on_shot_fired)
	shot.direct = true
	shot.blocks_pointer = ui.blocks_shot_at
	add_child(shot)
	gesture = shot
	fan = preload("res://scripts/shot_fan.gd").new()
	fan.name = "ShotFan"
	ui.add_child(fan)
	cue_blocks = preload("res://scripts/aim_cue.gd").new()
	add_child(cue_blocks)
	cue_solid = preload("res://scripts/aim_cue_solid.gd").new()
	add_child(cue_solid)
	cue = cue_blocks


func _begin_ready() -> void:
	shot_token += 1
	var y := 0.0
	if green != null:
		y = green.height_at(place_x, line_z)
	disc.start_position = Vector3(place_x, y, line_z)
	disc.global_position = disc.start_position
	disc.in_sand = false
	disc.obstacles = _range_table()
	disc.configure_bowl(bias_index, hand_sign)
	if gesture != null:
		gesture.arm()
		gesture.anchor = disc.start_position
		if green != null:
			gesture.camera = green.view_camera()
	ui.show_bowl_controls(true)
	ui.show_bias(bias_index, 0)
	ui.show_hand(hand_sign < 0.0, _bowl_name())
	ui.show_place_line(false)


func _on_place_at(spot: Vector3) -> void:
	if round_done or disc.shot_in_progress:
		return
	place_x = clampf(spot.x, -PLACE_HALF, PLACE_HALF)
	var y: float = green.height_at(place_x, line_z) if green != null else 0.0
	disc.start_position = Vector3(place_x, y, line_z)
	disc.global_position = disc.start_position
	if green != null:
		green.release_head()
	ui.show_sliding(false)


func _on_aim_set(_amount: float) -> void:
	ui.show_aiming_line(false)


func _on_take_opened() -> void:
	ui.show_take_shot(false)
	ui.set_power_ratio(0.0)
	feel.tap()


func _on_pull_cancelled() -> void:
	var y: float = green.height_at(place_x, line_z) if green != null else 0.0
	disc.global_position = Vector3(place_x, y, line_z)
	if disc.is_aiming:
		disc.preview_take(Vector3(0.0, 0.0, -1.0), 0.0)
	ui.show_take_shot(false)
	ui.set_power_ratio(0.0)


func _on_shot_fired(power: float, _needle: float) -> void:
	var y: float = green.height_at(place_x, line_z) if green != null else 0.0
	disc.start_position = Vector3(place_x, y, line_z)
	if gesture != null and gesture.direct:
		disc.global_position = gesture.direct_hold
		disc.fire_taken(gesture.direct_aim, power)
		return
	disc.fire_taken(Vector3(0.0, 0.0, -1.0), power)


func _on_shot_started() -> void:
	bowls_used += 1
	bowls_left = maxi(Layout.BOWLS - bowls_used, 0)
	ui.set_power_ratio(0.0)
	ui.show_in_motion("YOU", _bowl_name(), hand_sign < 0.0, _score_line())
	feel.release(disc.power_ratio)


func _on_impacted(speed: float, hit_jack: bool, hit_bank: bool) -> void:
	feel.contact(speed, hit_jack, hit_bank)


func _on_shot_stopped() -> void:
	call_deferred("_finish_shot", shot_token)


func _finish_shot(token: int) -> void:
	if token != shot_token or not is_inside_tree() or green == null or round_done:
		return
	var rest: Vector3 = disc.global_position
	var wet: bool = disc.in_ditch
	var sand: bool = disc.in_sand or Layout.sand_at(course, rest)
	var scored: Dictionary = Layout.score_at(course, rest, wet, sand)
	var gold := int(scored["gold"])
	var label := str(scored["label"])
	var kind := str(scored["kind"])
	gold_total += gold
	card.append(scored)
	tally_range.emit(gold, label, kind)
	_leave_bowl(rest, wet)
	if green != null:
		green.focus_rest(rest)
	ui.show_range_result(scored, bowls_left, gold_total, rest.distance_to(green.tee))
	if bowls_left <= 0:
		_finish_round()
		return
	if gesture != null:
		gesture.busy()
	await get_tree().create_timer(1.8).timeout
	if token != shot_token or not is_inside_tree() or round_done:
		return
	if green != null:
		green.release_head()
	place_x = green.tee.x
	line_z = green.tee.z
	disc.reset_to_start()
	_begin_ready()
	ui.show_range_prompt(bowls_left, gold_total)


func _leave_bowl(rest: Vector3, wet: bool) -> void:
	var thrown = BowlScript.new()
	thrown.setup_disc(0, hand_sign)
	thrown.side = 0
	thrown.roll_basis = disc.roll_basis
	thrown.lean = disc.rest_lean
	thrown.travel = disc.travel_facing
	add_child(thrown)
	if wet:
		thrown.drop_in_ditch(rest)
	else:
		thrown.rest_at(rest)
		if green != null:
			thrown.global_position = Vector3(rest.x, green.height_at(rest.x, rest.z), rest.z)
	settled.append(thrown)


func _finish_round() -> void:
	round_done = true
	tally_range_done.emit(gold_total)
	ui.show_range_done(gold_total, card)
	if gesture != null:
		gesture.busy()


func _clear_settled() -> void:
	for body in settled:
		if body != null:
			body.queue_free()
	settled.clear()
	if disc != null:
		disc.obstacles = []


func _range_table() -> Array:
	var bodies: Array = []
	for body in settled:
		if body != null and is_instance_valid(body):
			bodies.append(body)
	return bodies


func _score_line() -> String:
	return "BOWL %d / %d  •  %d GOLD" % [bowls_used, Layout.BOWLS, gold_total]


func _bowl_name() -> String:
	return str(BowlScript.bowl_type(bias_index)["name"])


func _on_reset() -> void:
	feel.tap()
	round_seed = Time.get_unix_time_from_system()
	if OS.get_cmdline_user_args().has("--rangetest"):
		round_seed = 44
	_open_round()


func _on_next() -> void:
	feel.tap()
	round_seed = Time.get_unix_time_from_system()
	_open_round()


func _on_hand(forehand: bool) -> void:
	if disc.shot_in_progress:
		return
	feel.tap()
	disc.set_hand(-1.0 if forehand else 1.0)
	hand_sign = disc.hand_sign
	ui.show_hand(forehand, _bowl_name())


func _on_bias(index: int) -> void:
	if disc.shot_in_progress:
		return
	feel.tap()
	bias_index = clampi(index, 0, 3)
	disc.configure_bowl(bias_index, hand_sign)
	ui.show_bias(bias_index, 0)
	ui.show_hand(hand_sign < 0.0, _bowl_name())


func _reveal_follow() -> void:
	var token := shot_token
	await get_tree().create_timer(0.38).timeout
	if not _intro_follow or token != shot_token or round_done or green == null:
		return
	_intro_follow = false
	green.drop_fast = true
	green.chase = true
	ui.show_camera_mode(true)
	if ui.camera_button != null:
		ui.camera_button.text = "FOLLOW"


func _on_camera() -> void:
	feel.tap()
	_intro_follow = false
	if green != null:
		green.chase = not green.chase
		ui.show_camera_mode(green.chase)
		if ui.camera_button != null:
			ui.camera_button.text = "FOLLOW" if green.chase else "OVERVIEW"


func _on_cue() -> void:
	feel.tap()
	cue_kind = (cue_kind + 1) % 4
	if cue_blocks != null and cue_blocks.has_method("set_heads"):
		var heads := 8
		if cue_kind == 1:
			heads = 5
		elif cue_kind == 2:
			heads = 3
		cue_blocks.set_heads(heads)
	ui.show_cue_kind(cue_kind)


func _on_aim(_direction: Vector2, power_ratio: float) -> void:
	ui.set_power_ratio(power_ratio)


func _pointer_hits_disc(screen_position: Vector2) -> bool:
	if disc == null or not disc.visible or disc.shot_in_progress or green == null:
		return false
	var cam: Camera3D = green.view_camera()
	if cam == null:
		return false
	var disc_screen := cam.unproject_position(disc.global_position)
	var edge := cam.unproject_position(disc.global_position + Vector3(disc.radius * 2.4, 0.0, 0.0))
	return disc_screen.distance_to(screen_position) <= maxf(disc_screen.distance_to(edge), 110.0)


func _board_point(screen_position: Vector2) -> Vector3:
	if green == null:
		return disc.global_position
	var cam: Camera3D = green.view_camera()
	if cam == null:
		return disc.global_position
	var origin := cam.project_ray_origin(screen_position)
	var direction := cam.project_ray_normal(screen_position)
	if absf(direction.y) < 0.00001:
		return disc.global_position
	var distance := (0.0 - origin.y) / direction.y
	if distance < 0.0:
		return disc.global_position
	return origin + direction * distance


func _sync_fan() -> void:
	if gesture == null or fan == null or disc == null or green == null:
		return
	var cam: Camera3D = green.view_camera()
	if cam == null:
		return
	gesture.camera = cam
	var placed := Vector3(place_x, disc.global_position.y, line_z)
	gesture.anchor = placed
	var phase := str(gesture.phase)
	var live: bool = phase != "busy" and bool(disc.visible) and not bool(disc.shot_in_progress)
	var pulling: bool = live and phase == "pull"
	var power: float = gesture.direct_power if pulling else 0.0
	if ui != null:
		ui.lock_shot_hud(pulling)
	if live:
		if pulling:
			disc.global_position = gesture.direct_hold
			disc.preview_take(gesture.direct_aim, maxf(power, 0.12))
			feel.aim(power)
			ui.show_drag(disc.reach_for(power), false)
			ui.set_power_ratio(power)
		else:
			disc.global_position = placed
			disc.preview_take(Vector3(0.0, 0.0, -1.0), 0.0)
	var live_pos: Vector3 = disc.global_position
	var bowl_px := cam.unproject_position(live_pos + Vector3(0.0, 0.16, 0.0))
	var centre := cam.unproject_position(live_pos)
	fan.present(bowl_px, power, 0.0, false, -PI * 0.5, 120.0)
	if cue != null and cue_kind != 3:
		if pulling:
			cue.present(disc.grass_cue(power), power, disc.aim_direction)
		else:
			cue.clear()
	elif cue != null:
		cue.clear()
	fan.set_cue(PackedVector2Array(), PackedFloat32Array(), false)
	fan.set_aim(Vector2.ZERO, Vector2.ZERO, false)
	fan.set_line(Vector2.ZERO, Vector2.ZERO, false)
	fan.set_disc(bowl_px, false)
	fan.set_bowl(centre, 28.0)
	fan.set_finger(gesture.finger, pulling)


func _rangetest() -> void:
	print("RANGECAM_V2 follow_y=0.92 back=2.45")
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DisplayServer.window_set_size(Vector2i(1080, 2340))
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.55).timeout
	await RenderingServer.frame_post_draw
	_dump("range_hero_overview")
	if green != null:
		green.pose_lock = true
		var cam: Camera3D = green.view_camera()
		if cam != null:
			cam.current = true
			cam.position = green._follow_pos()
			cam.look_at(green._follow_look(), Vector3.UP)
			cam.fov = green.FOLLOW_FOV
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_dump("range_hero_tee")
	if green != null:
		var mid_cam: Camera3D = green.view_camera()
		if mid_cam != null:
			mid_cam.position = Vector3(0.0, 16.0, -12.0)
			mid_cam.look_at(Vector3(0.0, 0.1, -28.0), Vector3.UP)
			mid_cam.fov = 40.0
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_dump("range_hero_mid")
	if green != null and green.holes.size() > 0:
		var hole_at: Vector3 = green.holes[0]["pos"]
		var hole_cam: Camera3D = green.view_camera()
		if hole_cam != null:
			hole_cam.position = hole_at + Vector3(0.4, 8.2, 9.5)
			hole_cam.look_at(hole_at + Vector3(0.0, 0.05, 0.0), Vector3.UP)
			hole_cam.fov = 32.0
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_dump("range_hero_super")
	if green != null and green.water_spots.size() > 0:
		var pond_at: Vector3 = green.water_spots[0]["pos"]
		var water_cam: Camera3D = green.view_camera()
		if water_cam != null:
			water_cam.position = pond_at + Vector3(-3.4, 9.5, 7.8)
			water_cam.look_at(pond_at + Vector3(0.0, 0.1, 0.0), Vector3.UP)
			water_cam.fov = 34.0
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_dump("range_hero_water")
	if green != null:
		var edge_cam: Camera3D = green.view_camera()
		if edge_cam != null:
			edge_cam.position = Vector3(green.HALF_WIDTH + 6.5, 9.0, -26.0)
			edge_cam.look_at(Vector3(green.HALF_WIDTH - 1.0, 0.2, -26.0), Vector3.UP)
			edge_cam.fov = 38.0
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_dump("range_hero_edge")
	if green != null:
		green.pose_lock = false
		green.chase = false
		ui.show_camera_mode(false)
		green.reset_view()
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_dump("range_overhead")
	if green != null:
		green.chase = true
		ui.show_camera_mode(true)
		green.reset_view()
		green.pose_lock = true
		var ready_cam: Camera3D = green.view_camera()
		if ready_cam != null:
			ready_cam.position = green._follow_pos()
			ready_cam.look_at(green._follow_look(), Vector3.UP)
			ready_cam.fov = green.FOLLOW_FOV
	for _wait in 10:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_dump("range_ready")
	_dump_bowl_frame("idle")
	if gesture != null and disc != null:
		gesture.phase = "pull"
		gesture.direct_hold = disc.start_position + Vector3(0.0, 0.0, 0.72)
		gesture._raw_hold = gesture.direct_hold
		gesture.direct_aim = Vector3(0.0, 0.0, -1.0)
		gesture._raw_aim = gesture.direct_aim
		gesture.direct_power = 1.0
		gesture._raw_power = 1.0
		disc.global_position = gesture.direct_hold
		disc.is_aiming = true
	for _pull in 8:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_dump("range_full_pull")
	_dump_bowl_frame("pull")
	if gesture != null:
		gesture.phase = "idle"
		gesture.direct_power = 0.0
		gesture._raw_power = 0.0
		gesture.direct_hold = disc.start_position
		gesture._raw_hold = disc.start_position
	if disc != null:
		disc.global_position = disc.start_position
		disc.is_aiming = false
	if green != null:
		green.pose_lock = false
	disc.fire_taken(Vector3(-0.18, 0.0, -1.0), 0.18)
	var waited := 0.0
	while disc.shot_in_progress and waited < 10.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
	await get_tree().create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	_dump("range_rest")
	await _dump_knock()
	print("RANGE_PACK n=%d" % int(course.get("patches", []).size()))
	print("RANGETEST done gold=%d bowls=%d" % [gold_total, bowls_used])
	get_tree().quit(0)


func _dump_knock() -> void:
	if green == null or disc == null:
		return
	shot_token += 1
	_clear_settled()
	disc.reset_to_start()
	disc.bowl_bias = 0.0
	disc.bias_ratio = 0.0
	disc.shot_bias = 0.0
	var sit: Vector3 = Vector3(disc.start_position.x, 0.0, disc.start_position.z - 0.95)
	sit.y = green.height_at(sit.x, sit.z)
	var other = BowlScript.new()
	other.setup_disc(1, 1.0)
	other.side = 1
	add_child(other)
	other.rest_at(sit)
	other.global_position = sit
	settled.append(other)
	disc.obstacles = _range_table()
	var before: Vector3 = other.global_position
	var look: Camera3D = green.view_camera()
	if look != null:
		green.pose_lock = true
		look.position = sit + Vector3(-0.35, 1.55, 3.1)
		look.look_at(sit + Vector3(0.0, 0.12, -0.2), Vector3.UP)
		look.fov = 46.0
	for _settle in 8:
		await get_tree().physics_frame
	await RenderingServer.frame_post_draw
	_dump("range_knock_ready")
	print("RANGE_KNOCK fire pos=(%.2f,%.2f) sit=(%.2f,%.2f) n=%d" % [
		disc.global_position.x, disc.global_position.z,
		other.global_position.x, other.global_position.z,
		disc.obstacles.size(),
	])
	for _cool in 6:
		await get_tree().physics_frame
	disc.fire_taken(Vector3(0.0, 0.0, -1.0), 0.55)
	var frames := 0
	while disc.shot_in_progress and frames < 300:
		await get_tree().physics_frame
		frames += 1
		if frames == 10:
			await RenderingServer.frame_post_draw
			_dump("range_knock_hit")
			print("RANGE_KNOCK mid disc=(%.2f,%.2f) sit=(%.2f,%.2f) moving=%s" % [
				disc.global_position.x,
				disc.global_position.z,
				other.global_position.x,
				other.global_position.z,
				str(other.moving),
			])
	await get_tree().create_timer(0.2).timeout
	await RenderingServer.frame_post_draw
	_dump("range_knock")
	print("RANGE_KNOCK moved=%.3f disc=(%.2f,%.2f) sit=(%.2f,%.2f) obstacles=%d" % [
		before.distance_to(other.global_position),
		disc.global_position.x,
		disc.global_position.z,
		other.global_position.x,
		other.global_position.z,
		disc.obstacles.size(),
	])
	if green != null:
		green.pose_lock = false


func tee_cam_z() -> float:
	if green == null:
		return 1.4
	return green.tee.z + green.FOLLOW_BACK


func _dump_bowl_frame(tag: String) -> void:
	if green == null or disc == null:
		return
	var cam: Camera3D = green.view_camera()
	if cam == null:
		return
	var view := get_viewport().get_visible_rect().size
	var px := cam.unproject_position(disc.global_position)
	print("RANGECAM %s bowl_y=%.3f cam_y=%.2f cam_z=%.2f fov=%.1f" % [
		tag,
		px.y / maxf(view.y, 1.0),
		cam.position.y,
		cam.position.z,
		cam.fov,
	])


func _dump(name: String) -> void:
	var tex: Texture2D = get_viewport().get_texture()
	if tex == null:
		return
	var img := tex.get_image()
	if img == null:
		return
	DirAccess.make_dir_recursive_absolute("/opt/cursor/artifacts")
	img.save_png("/opt/cursor/artifacts/%s.png" % name)
	print("RANGE_SHOT %s" % name)
