extends Node3D

## The Range. Five bowls on a wide floodlit green full of targets. Stop on one
## to score, roll through a gate to multiply it, knock a gold jack for a bonus,
## and the last bowl is gold and counts double. Ranked never reads this.

signal tally_range(gold: int, label: String, kind: String)
signal tally_range_done(total: int)
signal event_begun(event: Dictionary)
signal event_over(event: Dictionary, score: int)

const DiscScript := preload("res://scripts/disc_controller.gd")
const BowlScript := preload("res://scripts/bowl.gd")
const FeelScript := preload("res://scripts/feel.gd")
const GreenScript := preload("res://scripts/range_green.gd")
const Layout := preload("res://scripts/range_layout.gd")
const HudScript := preload("res://scripts/premium/range_hud.gd")
const FxScript := preload("res://scripts/premium/range_fx.gd")
const DashScript := preload("res://scripts/premium/aim_dash.gd")

const PLACE_HALF := 1.65
static var _seen_it := false

var disc
var ui
var green
var feel
var gesture
var fan
var dash
var hud
var fx
var course: Dictionary = {}
var round_seed := 0
## Set for a challenge, a dare or a cup round. Empty for an ordinary go.
var event := {}
var bowls_max := Layout.BOWLS
var hand_sign := -1.0
var bias_index := 1
var place_x := 0.0
var line_z := 0.0
var shot_token := 0
var round_done := false
var bowls_left := Layout.BOWLS
var bowls_used := 0
var points := 0
var card: Array = []
var settled: Array = []
var jacks: Array = []
var _riders: Array = []
var _times := 1
var _bonus := 0
var _passed: Array = []
var _clipped: Array = []
var _went := Vector3.ZERO
var _was := Vector3.ZERO
var _wet := false
var _sandy := false
var _drip := 0.0


func _ready() -> void:
	ui = get_node("UI")
	feel = FeelScript.new()
	feel.name = "Feel"
	add_child(feel)
	disc = DiscScript.new()
	disc.name = "PlayerDisc"
	add_child(disc)
	fx = FxScript.new()
	fx.setup(disc, null, feel, null)
	add_child(fx)
	hud = HudScript.new()
	hud.wear(ui)
	hud.again.connect(_on_again)
	hud.home.connect(func() -> void: ui.leave_requested.emit())
	disc.shot_started.connect(_on_shot_started)
	disc.shot_stopped.connect(_on_shot_stopped)
	disc.impacted.connect(_on_impacted)
	ui.reset_requested.connect(_on_reset)
	ui.next_level_requested.connect(_on_next)
	ui.hand_selected.connect(_on_hand)
	ui.bias_selected.connect(_on_bias)
	ui.camera_requested.connect(_on_camera)
	ui.overview_requested.connect(_on_camera)
	if OS.has_feature("android") or OS.has_feature("ios"):
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_PORTRAIT)
	if not event.is_empty():
		round_seed = int(event["seed"])
		bowls_max = int(event.get("bowls", Layout.BOWLS))
		hud.bowls_max = bowls_max
	if round_seed == 0:
		round_seed = int(Time.get_unix_time_from_system())
	feel.murmur(true)
	_open_round()


func _input(event: InputEvent) -> void:
	if green != null and green.flying() and (event is InputEventMouseButton or event is InputEventScreenTouch) and event.pressed:
		green.skip_fly()


func _process(delta: float) -> void:
	if gesture != null:
		gesture.advance(delta)
	_sync_aim()
	if feel != null and disc != null:
		var speed: float = disc.velocity.length() if disc.shot_in_progress else 0.0
		feel.set_roll(speed / DiscScript.MAX_SPEED)
	if green == null or disc == null:
		return
	if disc.shot_in_progress:
		_watch_roll(delta)
	for rider in _riders:
		if is_instance_valid(rider[0]):
			rider[0].global_position.x = float(green.targets[rider[1]]["pos"].x) + float(rider[2])
	green.note_delivery(
		disc.get_global_transform_interpolated().origin,
		disc.velocity,
		disc.shot_in_progress,
		Vector3(place_x, 0.0, line_z),
		disc.global_position,
		disc.is_aiming
	)


func _open_round() -> void:
	shot_token += 1
	round_done = false
	bowls_left = bowls_max
	bowls_used = 0
	points = 0
	card.clear()
	_clear_settled()
	course = Layout.deal(round_seed)
	if green != null:
		green.queue_free()
	green = GreenScript.new()
	green.name = "Green"
	green.setup_course(course)
	add_child(green)
	hud.green = green
	hud.clear_finish()
	_wire_shot()
	gesture.camera = green.view_camera()
	disc.set_pace(Layout.PACE, Layout.DRAG)
	disc.even_reach = Layout.REACH
	disc.ground_show = Callable(green, "height_at")
	disc.ditch_mode = false
	disc.set_green(Vector2(-green.HALF_WIDTH, green.FAR_Z + 0.4), Vector2(green.HALF_WIDTH, green.NEAR_Z))
	disc.set_cup(Vector3.ZERO, 0.0)
	disc.set_course(Callable(), green.water_spots, Layout.posts(course), green.sand_spots)
	disc.configure_bowl(bias_index, hand_sign)
	disc.set_palette(0)
	_set_jacks()
	place_x = green.tee.x
	line_z = green.tee.z
	disc.start_position = Vector3(place_x, 0.0, line_z)
	disc.reset_to_start()
	green.reset_view()
	ui.hide_summary()
	ui.show_ditch_mode(false)
	ui.show_weather(null)
	var profile = _profile()
	hud.best(int(profile.best_range) if profile != null else 0)
	hud.score(0, true)
	_begin_ready()
	if not _seen_it:
		_seen_it = true
		_fly_in()


func _fly_in() -> void:
	gesture.busy()
	ui.show_bowl_controls(false)
	green.fly_in(3.0)
	var token := shot_token
	while green != null and green.flying():
		await get_tree().process_frame
		if not is_inside_tree() or token != shot_token:
			return
	_begin_ready()


func _profile():
	return get_tree().root.get_meta("flickdisc_profile", null)


## Three gold jacks stand about the green. Knock one and it pays.
func _set_jacks() -> void:
	for row in jacks:
		if is_instance_valid(row[0]):
			row[0].queue_free()
	jacks.clear()
	for at in course["jacks"]:
		var body = BowlScript.new()
		body.setup_jack()
		add_child(body)
		body.rest_at(at)
		body.global_position.y = Layout.lift(at.z)
		body.reset_physics_interpolation()
		var gold := StandardMaterial3D.new()
		gold.albedo_color = Color("#FFB21C")
		gold.metallic = 0.55
		gold.roughness = 0.22
		gold.emission_enabled = true
		gold.emission = Color("#C56A00")
		gold.emission_energy_multiplier = 0.55
		for mesh in body._spin.find_children("*", "MeshInstance3D", true, false):
			mesh.material_override = gold
		jacks.append([body, Vector3(at.x, 0.0, at.z), false])


func _wire_shot() -> void:
	if gesture != null:
		return
	var shot := preload("res://scripts/shot_gesture.gd").new()
	shot.name = "ShotGesture"
	shot.hit_test = _pointer_hits_disc
	shot.board_point = _board_point
	shot.cancelled_pull.connect(_on_pull_cancelled)
	shot.fired.connect(_on_shot_fired)
	shot.direct = true
	shot.blocks_pointer = ui.blocks_shot_at
	add_child(shot)
	gesture = shot
	fan = preload("res://scripts/shot_fan.gd").new()
	fan.name = "ShotFan"
	ui.add_child(fan)
	dash = DashScript.new()
	add_child(dash)


func _begin_ready() -> void:
	shot_token += 1
	disc.start_position = Vector3(place_x, 0.0, line_z)
	disc.global_position = disc.start_position
	disc.in_sand = false
	disc.obstacles = _bodies()
	disc.configure_bowl(bias_index, hand_sign)
	var last := bowls_left == 1
	disc.paint_special("gold" if last else "")
	if last:
		fx.score_burst(Vector3(place_x, 0.0, line_z), Color("#FFB41E"), 0.2)
		feel.special("arm", -2.0)
	gesture.arm()
	gesture.anchor = disc.start_position
	gesture.camera = green.view_camera()
	ui.show_bowl_controls(true)
	ui.show_bias(bias_index, 0)
	ui.show_hand(hand_sign < 0.0, _bowl_name())
	ui.status_label.visible = true
	ui.status_label.text = "Gold bowl, double points" if last else "Stop on a target"
	ui.score_label.text = " "
	hud.bowls(bowls_left, last)


func _on_pull_cancelled() -> void:
	disc.global_position = Vector3(place_x, 0.0, line_z)
	if disc.is_aiming:
		disc.preview_take(Vector3(0.0, 0.0, -1.0), 0.0)
	ui.set_power_ratio(0.0)


func _on_shot_fired(power: float, _needle: float) -> void:
	disc.start_position = Vector3(place_x, 0.0, line_z)
	disc.global_position = gesture.direct_hold
	disc.fire_taken(gesture.direct_aim, power)


func _on_shot_started() -> void:
	bowls_used += 1
	bowls_left = maxi(bowls_max - bowls_used, 0)
	if bowls_used == 1 and not event.is_empty():
		event_begun.emit(event)
	_times = 1
	_bonus = 0
	_passed.clear()
	_clipped.clear()
	_went = Vector3.ZERO
	_wet = false
	_sandy = false
	_was = disc.global_position
	if not green.chase:
		_on_camera()
	ui.set_power_ratio(0.0)
	ui.show_bowl_controls(false)
	ui.status_label.text = ""
	hud.bowls(bowls_left, false)
	feel.release(disc.power_ratio)


## Gates, gold jacks, water and sand, as the bowl meets them.
func _watch_roll(delta: float) -> void:
	var now: Vector3 = disc.global_position
	var seen := Vector3(now.x, Layout.lift(now.z), now.z)
	for i in green.gates.size():
		if not _passed.has(i) and Layout.through(green.gates[i], _was, now):
			_passed.append(i)
			var gate: Dictionary = green.gates[i]
			_times *= int(gate["times"])
			green.light_gate(i)
			fx.gate_burst(Vector3(gate["pos"].x, Layout.lift(gate["pos"].z), gate["pos"].z), gate["color"])
			hud.pop("x%d" % _times, "", "#%s" % (gate["color"] as Color).lerp(Color.WHITE, 0.35).to_html(false), 0.6)
			feel.special("range_gate", 0.0)
			green.cheer(0.45, 1.0)
	for post in disc.tree_spots:
		var at: Vector3 = post["pos"]
		# It comes off a post between two pictures, so look for the turn.
		var turned: bool = _went.length() > 0.5 and _went.dot(disc.velocity) < _went.length() * disc.velocity.length() * 0.992
		if turned and not _clipped.has(post) and Vector2(now.x - at.x, now.z - at.z).length() < 1.1:
			_clipped.append(post)
			feel.contact(maxf(disc.velocity.length(), 3.0), false, true)
			fx.gate_burst(Vector3(at.x, Layout.lift(at.z), at.z), Color("#FFD765"))
	for row in jacks:
		if row[2] or not is_instance_valid(row[0]):
			continue
		var at: Vector3 = row[0].global_position
		if Vector2(at.x - row[1].x, at.z - row[1].z).length() > 0.10:
			row[2] = true
			_bonus += Layout.JACK_PAY
			fx.score_burst(at, Color("#FFB41E"), 0.3)
			hud.pop("+%d" % Layout.JACK_PAY, "Gold jack", "gold", 0.7)
			feel.special("range_hit", -2.0)
			green.cheer(0.4, 1.0)
	if disc.in_ditch and not _wet:
		_wet = true
		fx.splash(seen)
		feel.special("range_splash", 0.0)
		disc.visible = false
	if disc.in_sand and not _sandy:
		_sandy = true
		fx.puff(seen)
	if bowls_left == 0 and not _wet and disc.velocity.length() > 0.5:
		_drip += delta
		if _drip > 0.03:
			_drip = 0.0
			fx.trail_gold(seen + Vector3(0.0, 0.18, 0.0))
	_was = now
	_went = disc.velocity


func _on_impacted(speed: float, hit_jack: bool, hit_bank: bool) -> void:
	feel.contact(speed, hit_jack, hit_bank)


func _on_shot_stopped() -> void:
	_finish_shot.call_deferred(shot_token)


func _finish_shot(token: int) -> void:
	if token != shot_token or not is_inside_tree() or green == null or round_done:
		return
	var rest: Vector3 = disc.global_position
	var seen := Vector3(rest.x, Layout.lift(rest.z), rest.z)
	var wet: bool = disc.in_ditch
	var scored: Dictionary = Layout.score_at(course, rest, wet, disc.in_sand)
	var gold := int(scored["gold"])
	var last := bowls_left == 0
	var notes := PackedStringArray()
	if bool(scored["bull"]):
		notes.append("bullseye")
	if gold > 0 and _times > 1:
		gold *= _times
		notes.append("x%d gate" % _times)
	if gold > 0 and last:
		gold *= 2
		notes.append("gold bowl")
	var won := gold + _bonus
	points += won
	if _bonus > 0:
		notes.append("gold jack" if _bonus == Layout.JACK_PAY else "%d gold jacks" % int(_bonus / Layout.JACK_PAY))
	var extra := ", ".join(notes)
	if extra != "" and not extra.begins_with("x"):
		extra = extra.substr(0, 1).to_upper() + extra.substr(1)
	card.append({"label": scored["label"], "color": scored.get("color", Color("#55648F")), "points": won, "extra": extra})
	tally_range.emit(won, str(scored["label"]), str(scored["kind"]))
	_leave_bowl(rest, wet, int(scored["index"]), last)
	hud.score(points)
	var spot := int(scored["index"])
	green.focus_rest(rest, 1.2 if spot < 0 else float(green.targets[spot]["radius"]))
	var big := clampf(absf(float(gold)) / 800.0, 0.0, 1.0)
	if gold > 0:
		green.light_up(int(scored["index"]))
		fx.score_burst(seen, scored["color"], big)
		hud.pop("+%s" % hud.Kit.thousands(gold), extra if extra != "" else str(scored["label"]), "gold")
		feel.special("range_big" if gold >= 400 else "range_hit", 0.0)
		feel._vibrate(70 if gold >= 400 else 35)
		green.cheer(0.35 + big * 0.65, 1.6 + big)
		if gold >= 400:
			feel.praise(2)
	elif gold < 0:
		green.light_up(int(scored["index"]))
		hud.pop("-%d" % absi(gold), "Red ring", "bad")
		feel.special("range_bad", 0.0)
	else:
		hud.pop(str(scored["label"]), "", "#FFFFFF", 1.0)
		if not wet:
			feel.special("range_bad", -8.0)
	gesture.busy()
	var wait := 2.3 if gold >= 400 else 1.9
	await get_tree().create_timer(wait).timeout
	if token != shot_token or not is_inside_tree() or round_done:
		return
	if bowls_left <= 0:
		_finish_round()
		return
	green.release_head()
	green.drop_fast = true
	place_x = green.tee.x
	line_z = green.tee.z
	disc.visible = true
	disc.reset_to_start()
	_begin_ready()


func _leave_bowl(rest: Vector3, wet: bool, index: int, gold: bool) -> void:
	disc.visible = false
	if wet:
		return
	var thrown = BowlScript.new()
	thrown.setup_disc(0, hand_sign, bias_index)
	thrown.side = 0
	thrown.roll_basis = disc.roll_basis
	thrown.lean = disc.rest_lean
	thrown.travel = disc.travel_facing
	add_child(thrown)
	thrown.rest_at(rest)
	thrown.global_position = Vector3(rest.x, Layout.lift(rest.z), rest.z)
	thrown.reset_physics_interpolation()
	if gold:
		var holder = thrown._spin.get_node_or_null("ClubBowl")
		if holder != null:
			BowlScript.apply_special_finish(holder, "gold")
	settled.append(thrown)
	if index >= 0 and green.targets[index].has("sweep"):
		# It stopped on the one that moves, so it goes along for the ride.
		thrown.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		_riders.append([thrown, index, rest.x - float(green.targets[index]["pos"].x)])


func _finish_round() -> void:
	round_done = true
	var profile = _profile()
	var old: int = int(profile.best_range) if profile != null else 0
	var counts := event.is_empty() or str(event["kind"]) in ["daily", "cup"]
	if counts:
		tally_range_done.emit(points)
	# The purse pays for the whole round, and only so often in a day.
	var paid: int = int(profile.round_gold) if profile != null and counts else 0
	gesture.busy()
	ui.show_bowl_controls(false)
	ui.status_label.text = ""
	green.release_head()
	green.chase = true
	if points > old and points > 0:
		feel.special("range_big", 0.0)
		green.cheer(1.0, 3.0)
	if not event.is_empty():
		_finish_event()
	hud.finish(card, points, old, paid)


## What the card at the end says and offers when the round was for something.
func _finish_event() -> void:
	var leave := func() -> void: ui.leave_requested.emit()
	if str(event["kind"]) == "set":
		hud.heading = "Good enough to send?"
		hud.note = "%s gets one go to beat it" % event["to"]
		hud.choices = [["Send it to %s" % event["to"], "gold", func() -> void:
			event_over.emit(event, points)
			leave.call()
		], ["Bowl another", "navy", _on_next]]
		return
	event_over.emit(event, points)
	hud.note = "Your score is in"
	hud.heading = str(event["title"])
	if str(event["kind"]) == "dare":
		var won := points > int(event["beat"])
		hud.heading = "You beat %s!" % event["who"] if won else "%s keeps it" % event["who"]
		hud.note = "%s was the one to beat" % hud.Kit.thousands(int(event["beat"]))
		if won:
			feel.special("range_big", 0.0)
			green.cheer(1.0, 3.0)
	hud.choices = [["See the table" if str(event["kind"]) != "dare" else "Done", "gold", leave]]


func _clear_settled() -> void:
	for body in settled:
		if is_instance_valid(body):
			body.queue_free()
	settled.clear()
	_riders.clear()
	if disc != null:
		disc.obstacles = []


func _bodies() -> Array:
	var out: Array = []
	for body in settled:
		if is_instance_valid(body):
			out.append(body)
	for row in jacks:
		if is_instance_valid(row[0]) and not row[2]:
			out.append(row[0])
		elif is_instance_valid(row[0]):
			row[0].visible = false
	return out


func _bowl_name() -> String:
	return str(BowlScript.bowl_type(bias_index)["name"])


## Starting again throws this round away, so it takes another go.
func _on_reset() -> void:
	if bowls_used == 0 and not round_done:
		return
	if not event.is_empty():
		if str(event["kind"]) == "set":
			_on_next()
		else:
			ui.status_label.text = "One go each at this one. Play it out."
		return
	var profile = _profile()
	if profile != null and profile.go_price("range") > 0:
		ui.status_label.text = "No free goes left. Finish this round first."
		return
	_on_again()


func _on_again() -> void:
	var profile = _profile()
	if profile == null or profile.take_go("range"):
		_on_next()


func _on_next() -> void:
	feel.tap()
	if event.is_empty():
		round_seed += 1 + randi() % 9973
	disc.visible = true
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
	disc.paint_special("gold" if bowls_left == 1 else "")
	ui.show_bias(bias_index, 0)
	ui.show_hand(hand_sign < 0.0, _bowl_name())


## Up in the floodlights to see it all, and back down.
func _on_camera() -> void:
	if green == null or round_done:
		return
	feel.tap()
	green.skip_fly()
	green.chase = not green.chase
	green.drop_fast = green.chase
	ui.show_bowl_controls(green.chase and not disc.shot_in_progress)


func _pointer_hits_disc(screen_position: Vector2) -> bool:
	if disc == null or not disc.visible or disc.shot_in_progress or green == null or not green.chase:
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


func _sync_aim() -> void:
	if gesture == null or fan == null or disc == null or green == null:
		return
	var cam: Camera3D = green.view_camera()
	if cam == null:
		return
	gesture.camera = cam
	var placed := Vector3(place_x, 0.0, line_z)
	gesture.anchor = placed
	var phase := str(gesture.phase)
	var live: bool = phase != "busy" and bool(disc.visible) and not bool(disc.shot_in_progress)
	var pulling: bool = live and phase == "pull"
	var power: float = gesture.direct_power if pulling else 0.0
	ui.lock_shot_hud(pulling)
	hud.pulling = pulling
	hud.rolling = not live
	green.aim_side = 0.0
	if live:
		if pulling:
			disc.global_position = gesture.direct_hold
			disc.preview_take(gesture.direct_aim, maxf(power, 0.12))
			feel.aim(power)
			ui.set_power_ratio(power)
			hud.reach = disc.reach_for(power)
			green.aim_side = atan2(gesture.direct_aim.x, -gesture.direct_aim.z)
		else:
			disc.global_position = placed
			disc.preview_take(Vector3(0.0, 0.0, -1.0), 0.0)
	var at: Vector3 = disc.global_position
	var bowl_px := cam.unproject_position(at + Vector3(0.0, 0.16, 0.0))
	fan.present(bowl_px, power, 0.0, false, -PI * 0.5, 120.0)
	if live and green.chase and not green.flying():
		var path: PackedVector3Array = disc.grass_cue(power if pulling else 0.70)
		for i in path.size():
			path[i].y = Layout.lift(path[i].z)
		dash.lay(path, 1.05, 11.0 if pulling else 5.6, 0.062, 0.74, 0.030, 11.6 if pulling else 6.0)
	else:
		dash.clear()
	fan.set_cue(PackedVector2Array(), PackedFloat32Array(), false)
	fan.set_aim(Vector2.ZERO, Vector2.ZERO, false)
	fan.set_line(Vector2.ZERO, Vector2.ZERO, false)
	fan.set_disc(bowl_px, false)
	fan.set_bowl(cam.unproject_position(at), 34.0)
	fan.set_finger(gesture.finger, pulling)
