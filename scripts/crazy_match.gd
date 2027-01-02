extends Node3D

signal tally_crazy(strokes: int, par: int)
signal event_begun(event: Dictionary)
signal event_over(event: Dictionary, score: int)

## Crazy Bowls: crazy golf with a bowl. Get it in the cup in as few as you can.
## The bias still bends, the kerbs bounce, and the water costs you one.

const DiscScript := preload("res://scripts/disc_controller.gd")
const BowlScript := preload("res://scripts/bowl.gd")
const FeelScript := preload("res://scripts/feel.gd")
const GreenScript := preload("res://scripts/crazy_green.gd")
const Course := preload("res://scripts/premium/crazy_course.gd")
const Holes := preload("res://scripts/crazy_holes.gd")
const HudScript := preload("res://scripts/premium/crazy_hud.gd")
const DashScript := preload("res://scripts/premium/aim_dash.gd")
const MOST_OVER := 5

var disc
var ui
var green
var feel
var gesture
var hud
var dash
var course: Array = []
## Set for the daily challenge. Empty for an ordinary round.
var event := {}
## One hole from the picker, or -1 for today's three.
var only := -1
var day := 0
var hole_index := 0
var strokes := 0
var card: Array = []
var hand_sign := -1.0
var bias_index := 0
var spot := Vector3.ZERO
var safe := Vector3.ZERO
var token := 0
var busy := true
var _wet := false
var _fired := 0.0


func _ready() -> void:
	ui = get_node("UI")
	feel = FeelScript.new()
	feel.name = "Feel"
	add_child(feel)
	disc = DiscScript.new()
	disc.name = "PlayerDisc"
	add_child(disc)
	hud = HudScript.new()
	hud.wear(ui)
	hud.onward.connect(_on_next)
	hud.again.connect(_on_again)
	hud.home.connect(func() -> void: ui.leave_requested.emit())
	disc.shot_started.connect(_on_shot_started)
	disc.shot_stopped.connect(_on_shot_stopped)
	disc.impacted.connect(func(speed: float, _jack: bool, _bank: bool) -> void: feel.contact(speed, false, true))
	ui.reset_requested.connect(func() -> void:
		# A finished card stays finished, and a challenge is never started again.
		if not event.is_empty():
			_say("One go each at this one", "Play it out")
		elif card.size() < course.size():
			_open_hole(hole_index)
	)
	ui.hand_selected.connect(_on_hand)
	ui.bias_selected.connect(_on_bias)
	ui.camera_requested.connect(_on_camera)
	ui.overview_requested.connect(_on_camera)
	if OS.has_feature("android") or OS.has_feature("ios"):
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_PORTRAIT)
	_wire_shot()
	day = int(event.get("day", Holes.today()))
	hud.one_hole = only >= 0
	hud.counts = not event.is_empty()
	_start_round()


func _wire_shot() -> void:
	gesture = preload("res://scripts/shot_gesture.gd").new()
	gesture.name = "ShotGesture"
	gesture.hit_test = _touches_bowl
	gesture.cancelled_pull.connect(func() -> void: ui.set_power_ratio(0.0))
	gesture.fired.connect(_on_fired)
	gesture.direct = true
	gesture.direct_runup = 0.30
	gesture.blocks_pointer = ui.blocks_shot_at
	add_child(gesture)
	dash = DashScript.new()
	add_child(dash)


func _start_round() -> void:
	card.clear()
	course = Holes.only(only, day) if only >= 0 else Holes.deal(day)
	hud.clear_sheet()
	_open_hole(0)


func _open_hole(index: int, fly: bool = true) -> void:
	token += 1
	busy = true
	hole_index = clampi(index, 0, course.size() - 1)
	while card.size() > hole_index:
		card.pop_back()
	strokes = 0
	hud.clear_sheet()
	dash.clear()
	if green != null:
		green.queue_free()
	var hole: Dictionary = course[hole_index]
	green = GreenScript.new()
	green.name = "Green"
	green.setup_hole(hole)
	add_child(green)
	disc.visible = true
	disc.weather = null
	disc.obstacles = []
	disc.ditch_mode = false
	disc.set_pace(Course.PACE, Course.DRAG)
	disc.set_green(Vector2(-60, -60), Vector2(60, 60))
	disc.set_course(Callable(green, "height_at"), [], [])
	disc.course_solver = Callable(green.course, "solve")
	disc.set_cup(green.cup, Course.CUP_RADIUS)
	disc.configure_bowl(bias_index, hand_sign)
	disc.set_palette(0)
	ui.hide_summary()
	ui.show_ditch_mode(false)
	spot = Vector3.ZERO
	safe = spot
	_seat()
	green.follow(spot, false)
	green.face(spot, true)
	hud.hole(hole, strokes, course.size())
	_lock(true)
	if fly:
		var mine := token
		hud.pop(str(hole["name"]), "Hole %d, par %d" % [int(hole["place"]), int(hole["par"])], 1.5)
		green.fly_in(3.0)
		while green != null and green.flying():
			await get_tree().process_frame
			if not is_inside_tree() or mine != token:
				return
	_ready_shot()


func _seat() -> void:
	disc.start_position = Vector3(spot.x, green.height_at(spot.x, spot.z), spot.z)
	disc.reset_to_start()
	disc.in_cup = false
	disc.in_ditch = false
	disc.reset_physics_interpolation()


func _lock(on: bool) -> void:
	busy = on
	if on:
		gesture.busy()
	else:
		gesture.arm()
	ui.show_bowl_controls(not on)


func _ready_shot() -> void:
	token += 1
	_wet = false
	_seat()
	disc.visible = true
	disc.configure_bowl(bias_index, hand_sign)
	green.follow(spot, false)
	green.face(spot)
	_lock(false)
	ui.show_bias(bias_index, 0)
	ui.show_hand(hand_sign < 0.0, _bowl_name())
	var hole: Dictionary = course[hole_index]
	var left := _to_cup(spot)
	if strokes == 0:
		_say("Pull back, then let go", str(hole["tip"]))
	else:
		_say("%.1f m to the cup" % left, "Bowl %d, par %d" % [strokes + 1, int(hole["par"])])
	hud.hole(hole, strokes, course.size())


func _say(line: String, under: String) -> void:
	ui.status_label.visible = line != ""
	ui.status_label.text = line
	ui.score_label.text = under if under != "" else " "


func _to_cup(at: Vector3) -> float:
	return Vector2(at.x - green.cup.x, at.z - green.cup.z).length()


func _input(event: InputEvent) -> void:
	if green != null and green.flying() and (event is InputEventMouseButton or event is InputEventScreenTouch) and event.pressed:
		green.skip_fly()


## The pull is read as if you always faced up the screen. Turn it to match
## the way you are really facing.
func _turned(aim: Vector3) -> Vector3:
	var yaw: float = GreenScript._yaw_of(green.forward())
	return aim.rotated(Vector3.UP, yaw)


func _process(delta: float) -> void:
	if green == null or disc == null:
		return
	gesture.camera = green.view_camera()
	gesture.anchor = spot
	gesture.advance(delta)
	var rolling: bool = disc.shot_in_progress
	feel.set_roll(disc.velocity.length() / DiscScript.MAX_SPEED if rolling and not disc.in_cup and not disc.in_ditch else 0.0)
	var at: Vector3 = disc.get_global_transform_interpolated().origin if rolling else spot
	if not (rolling and (disc.in_cup or disc.in_ditch)):
		green.follow(at, rolling)
	if rolling:
		green.face(at)
		_watch_roll()
	_aim(rolling)


func _watch_roll() -> void:
	if disc.in_ditch and not _wet:
		_wet = true
		green.burst(Vector3(disc.global_position.x, -0.1, disc.global_position.z), "splash")
		feel.special("range_splash", -2.0)
	if _wet and disc.global_position.y < -0.16:
		disc.visible = false
	elif disc.in_cup:
		green.watch_cup(true)


func _aim(rolling: bool) -> void:
	var live: bool = not busy and not rolling
	var pulling: bool = live and gesture.phase == "pull"
	ui.lock_shot_hud(pulling)
	hud.pulling = pulling
	green.aim_side = 0.0
	if not live:
		dash.clear()
		hud.over_cup(Vector2.ZERO, 0.0, false)
		return
	var power: float = gesture.direct_power if pulling else 0.0
	var aim: Vector3 = green.forward()
	if pulling:
		green.aim_side = atan2(gesture.direct_aim.x, -gesture.direct_aim.z)
		aim = _turned(gesture.direct_aim)
		disc.global_position = _held()
		disc.preview_take(aim, maxf(power, 0.12))
		feel.aim(power)
		ui.set_power_ratio(power)
		hud.reach = green.course.reach_for(power)
	else:
		disc.global_position = Vector3(spot.x, green.height_at(spot.x, spot.z), spot.z)
		disc.preview_take(aim, 0.0)
	var long: float = green.course.reach_for(power) if pulling else 4.0
	var show := clampf(long, 1.2, 6.5)
	var path: PackedVector3Array = green.course.dots(disc, disc.global_position, aim, Course.speed_for(long), disc.bias_ratio, show)
	dash.lay(path, 0.42, show, 0.050, 0.42, 0.030, show + 0.4)
	var cam: Camera3D = green.view_camera()
	var tip: Vector3 = green.cup + Vector3(0, 2.1, 0)
	hud.over_cup(cam.unproject_position(tip), _to_cup(spot), green.chase and not cam.is_position_behind(tip))


## Where your hand holds it. Never through a kerb or over the water.
func _held() -> Vector3:
	var back: Vector3 = gesture.direct_hold - Vector3(gesture.anchor)
	var want := spot + _turned(back)
	for wall in green.course.walls:
		var p := Vector2(want.x, want.z)
		if Geometry2D.get_closest_point_to_segment(p, wall[0], wall[1]).distance_to(p) < disc.radius + 0.01:
			return Vector3(spot.x, green.height_at(spot.x, spot.z), spot.z)
	if not green.course.clear_path(Vector2(spot.x, spot.z), Vector2(want.x, want.z)):
		want = spot
	return Vector3(want.x, green.height_at(want.x, want.z), want.z)


func _on_fired(power: float, _needle: float) -> void:
	launch(_held(), _turned(gesture.direct_aim), power)


func launch(from: Vector3, aim: Vector3, power: float) -> void:
	disc.start_position = from
	disc.global_position = from
	_fired = Course.speed_for(green.course.reach_for(power))
	disc.fire_taken(aim, maxf(power, 0.09))
	disc.velocity = aim.normalized() * _fired


func _on_shot_started() -> void:
	busy = true
	if strokes == 0 and card.is_empty() and not event.is_empty():
		event_begun.emit(event)
	strokes += 1
	safe = spot
	if not green.chase:
		green.chase = true
	dash.clear()
	ui.set_power_ratio(0.0)
	ui.show_bowl_controls(false)
	_say("", "")
	hud.hole(course[hole_index], strokes, course.size())
	feel.release(disc.power_ratio)


func _on_shot_stopped() -> void:
	_finish_shot.call_deferred(token)


func _finish_shot(mine: int) -> void:
	if mine != token or not is_inside_tree() or green == null:
		return
	gesture.busy()
	var par := int(course[hole_index]["par"])
	if disc.in_cup:
		_holed(strokes, false)
		return
	if disc.in_ditch:
		strokes += 1
		hud.hole(course[hole_index], strokes, course.size())
		hud.pop("Splash", "One more on your score", 1.1, "#9ADCFF")
		await get_tree().create_timer(1.35).timeout
		if mine != token or not is_inside_tree():
			return
		spot = safe
	else:
		spot = Vector3(disc.global_position.x, 0.0, disc.global_position.z)
		await get_tree().create_timer(0.25).timeout
		if mine != token or not is_inside_tree():
			return
	if strokes >= par + MOST_OVER:
		_holed(par + MOST_OVER, true)
		return
	_ready_shot()


func _holed(score: int, gave_up: bool) -> void:
	token += 1
	busy = true
	var hole: Dictionary = course[hole_index]
	card.append(score)
	hud.hole(hole, score, course.size())
	var keeps = get_tree().root.get_meta("flickdisc_profile", null)
	if keeps != null and not gave_up:
		keeps.note_hole(int(hole["number"]), score)
	var mine := token
	if gave_up:
		hud.pop("Picked up", "%d is the most you can take" % score, 1.4, "#C9D6FF")
	else:
		green.watch_cup(true)
		green.burst(green.cup + Vector3(0, 0.1, 0), "paper")
		feel.good()
		feel.swell(1.0 if score == 1 else (0.7 if score <= int(hole["par"]) else 0.35), score <= int(hole["par"]))
		feel._vibrate(60 if score <= int(hole["par"]) else 30)
		hud.pop(word_for(score, int(hole["par"])), "In the cup in %d" % score, 1.9)
	await get_tree().create_timer(2.1).timeout
	if mine != token or not is_inside_tree():
		return
	var paid := -1
	if card.size() >= course.size() and only < 0:
		var all := 0
		var level := 0
		for i in card.size():
			all += int(card[i])
			level += int(course[i]["par"])
		tally_crazy.emit(all, level)
		var keeper = get_tree().root.get_meta("flickdisc_profile", null)
		paid = int(keeper.round_gold) if keeper != null else 0
		if not event.is_empty():
			event_over.emit(event, all)
	hud.sheet(course, card, paid)


static func word_for(score: int, par: int) -> String:
	if score == 1:
		return "Hole in one!"
	match score - par:
		-2:
			return "Eagle!"
		-1:
			return "Birdie!"
		0:
			return "Par"
		1:
			return "Bogey"
	return "%d over" % (score - par)


func _on_again() -> void:
	if not event.is_empty():
		return
	var profile = get_tree().root.get_meta("flickdisc_profile", null)
	if only >= 0 or profile == null or profile.take_go("crazy"):
		_start_round()


func _on_next() -> void:
	feel.tap()
	if card.size() >= course.size():
		_on_again()
	else:
		_open_hole(card.size())


func _bowl_name() -> String:
	return str(BowlScript.bowl_type(bias_index)["name"])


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


## Up above to see the whole hole, and back down.
func _on_camera() -> void:
	if green == null or disc.shot_in_progress:
		return
	feel.tap()
	green.skip_fly()
	green.chase = not green.chase


func _touches_bowl(screen: Vector2) -> bool:
	if busy or green == null or not green.chase:
		return false
	var cam: Camera3D = green.view_camera()
	return cam.unproject_position(disc.global_position + Vector3(0, 0.2, 0)).distance_to(screen) <= 120.0
