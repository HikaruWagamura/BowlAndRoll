extends Node3D

## Pins. Your own curving bowl, seven ends, one bowl at each. The rack grows
## every end. Get them all and the next end is worth more. The pins are real
## bodies, so they fall how they fall.

signal tally_pins_done(score: int, strikes: int)
signal event_begun(event: Dictionary)
signal event_over(event: Dictionary, score: int)

const BowlScript := preload("res://scripts/bowl.gd")
const FeelScript := preload("res://scripts/feel.gd")
const GestureScript := preload("res://scripts/shot_gesture.gd")
const DashScript := preload("res://scripts/premium/aim_dash.gd")
const Kit := preload("res://scripts/premium/premium_kit.gd")
const Bank := preload("res://scripts/premium/crowd_bank.gd")

const ENDS := 7
## The gold pin in each rack is worth this many more.
const GOLD_PIN := 5
const R := 0.2
const TROUGH := 0.27
const HEAD_Z := -19.0
const GAP := 0.50
const PIN_TALL := 0.84
## The pin was drawn at 0.66 tall. Everything about it grows together.
const BIG := PIN_TALL / 0.66
const SLOW := 0.85
const SPEED_LOW := 6.4
const SPEED_HIGH := 16.0
const CURL := 0.42

var ui
var feel
var gesture
var dash
var cam: Camera3D
var ball: RigidBody3D
var look: Node3D
var pins: Array = []
var rack := 0
## What a pin is worth this end. One more for every strike in a row.
var times := 1
var strikes := 0
## One entry an end: {points, strike}.
var card: Array = []
var score := 0
var gold_won := 0
var hand := 1.0
var rolling := false
var over := false
var half := 2.1
var goal := ""
## Set when the score is for a friend to beat, or is an answer to theirs.
var event := {}
var _roll_time := 0.0
var _hit_time := -1.0
var _lane: Node3D
var _far := -22.0
var _wood := AudioStreamPlayer.new()
var _voices: Array = []
var _clacks := 0
var _shake := 0.0
var _eye := Vector3.ZERO
var _aim_at := Vector3.ZERO
var _token := 0
var _pin_mesh: Mesh
var _floor_mat: PhysicsMaterial
var _pin_mat := PhysicsMaterial.new()
var _crash := AudioStreamPlayer.new()
var _stands: Array = []
var _paints := {}
var _in_trough := false
var _in_pit := false
var _pit_time := 0.0
var _turned := 0.0
var _heading := Vector3.FORWARD


static func rack_rows(n: int) -> int:
	return mini(n + 1, 10)


static func rack_pins(n: int) -> int:
	var rows := rack_rows(n)
	return rows * (rows + 1) / 2


func _ready() -> void:
	ui = get_node("UI")
	ui.game = self
	feel = FeelScript.new()
	add_child(feel)
	for i in 9:
		var voice := AudioStreamPlayer.new()
		voice.stream = _clack(0.82 + 0.05 * float(i))
		add_child(voice)
		_voices.append(voice)
	_crash.stream = _smash()
	add_child(_crash)
	feel.murmur(true)
	feel.crowd_up.connect(_crowd)
	_floor_mat = PhysicsMaterial.new()
	_pin_mat.friction = 0.4
	_pin_mat.bounce = 0.36
	_floor_mat.friction = 0.55
	_floor_mat.bounce = 0.1
	_pin_mesh = _turn_pin()
	_build_room()
	_build_ball()
	gesture = GestureScript.new()
	gesture.direct = true
	gesture.hit_test = func(_at: Vector2) -> bool: return false
	gesture.blocks_pointer = ui.blocks
	gesture.fired.connect(_on_fired)
	add_child(gesture)
	dash = DashScript.new()
	add_child(dash)
	ui.hand_picked.connect(func(to: float) -> void:
		hand = to
		feel.tap()
	)
	ui.again.connect(_on_again)
	if OS.has_feature("android") or OS.has_feature("ios"):
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_PORTRAIT)
	new_game()


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _profile():
	return get_tree().root.get_meta("flickdisc_profile", null)


## Starting again throws this game away, so it takes another go.
func _on_again() -> void:
	if not event.is_empty():
		if str(event["kind"]) == "set":
			new_game()
		else:
			ui.shut()
			ui.shout("Play it out", "You get one go at this one", "steel", 1.6)
		return
	var who = _profile()
	if not over and who != null and int(who.go_price("pins")) > 0:
		ui.shut()
		ui.shout("No free goes", "Finish this one first", "steel", 1.6)
		return
	if who == null or who.take_go("pins"):
		new_game()


func new_game() -> void:
	_token += 1
	Engine.time_scale = 1.0
	rack = 0
	times = 1
	strikes = 0
	card = []
	rolling = false
	score = 0
	gold_won = 0
	over = false
	ui.shut()
	_next_rack()


func _next_rack() -> void:
	rack += 1
	for pin in pins:
		if is_instance_valid(pin):
			pin.queue_free()
	pins.clear()
	var rows := rack_rows(rack)
	half = maxf(2.1, float(rows - 1) * 0.5 * GAP + 1.15)
	_build_lane()
	# The bowl carries a little more as the rack gets deeper.
	ball.mass = 6.5 + 0.9 * float(rack)
	# One pin in each rack is gold, and it is never the easy one.
	var total := rack_pins(rack)
	var golden := randi_range(1, total - 1)
	var n := 0
	for row in rows:
		for i in row + 1:
			var x := (float(i) - float(row) * 0.5) * GAP
			var z := HEAD_Z - float(row) * GAP * 0.87
			_stand_pin(Vector3(x, 0.0, z), n == golden, 0.05 * float(row))
			n += 1
	_ready_ball()
	ui.show_rack(rack, total)
	for row in mini(rows, 6):
		get_tree().create_timer(0.16 + 0.05 * float(row)).timeout.connect(func() -> void: _knock(0.16))
	if rack == ENDS:
		feel.tension()


func _stand_pin(at: Vector3, golden: bool, wait: float) -> void:
	var pin := RigidBody3D.new()
	pin.mass = 0.55
	pin.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	pin.center_of_mass = Vector3(0, PIN_TALL * 0.40, 0)
	pin.physics_material_override = _pin_mat
	pin.angular_damp = 0.5
	pin.linear_damp = 0.15
	pin.contact_monitor = true
	pin.max_contacts_reported = 2
	var hold := CollisionShape3D.new()
	var hull := ConvexPolygonShape3D.new()
	var points := PackedVector3Array()
	for ring in [[0.0, 0.066], [0.20, 0.106], [0.47, 0.050], [0.60, 0.058], [0.66, 0.024]]:
		for k in 10:
			var a := TAU * float(k) / 10.0
			points.append(Vector3(cos(a) * ring[1], ring[0], sin(a) * ring[1]) * BIG)
	hull.points = points
	hold.shape = hull
	pin.add_child(hold)
	var body := MeshInstance3D.new()
	body.mesh = _pin_mesh
	if golden:
		body.material_override = _paint(Color(1.0, 0.74, 0.14), 0.24, 0.25, Color(1.0, 0.55, 0.05), 0.22)
		body.set_surface_override_material(1, _paint(Color(1.0, 0.95, 0.75), 0.3))
	pin.add_child(body)
	pin.set_meta("home", at)
	pin.set_meta("gold", golden)
	pin.set_meta("out", false)
	pin.body_entered.connect(_on_knock.bind(pin))
	add_child(pin)
	pins.append(pin)
	# They drop in a row at a time.
	pin.freeze = true
	pin.position = at + Vector3(0, 2.2, 0)
	body.scale = Vector3.ONE * 0.01
	var drop := create_tween()
	drop.tween_interval(wait)
	drop.tween_property(body, "scale", Vector3.ONE, 0.10)
	drop.parallel().tween_property(pin, "position", at + Vector3(0, 0.004, 0), 0.34).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	drop.tween_property(pin, "freeze", false, 0.0)


func _ready_ball() -> void:
	rolling = false
	_hit_time = -1.0
	_roll_time = 0.0
	ball.freeze = true
	ball.linear_velocity = Vector3.ZERO
	ball.position = Vector3(0, R, 0)
	look.visible = true
	gesture.anchor = ball.position
	gesture.camera = cam
	gesture.arm()
	_in_trough = false
	_in_pit = false
	_pit_time = 0.0
	ui.rolling(false)


func _on_fired(power: float, _needle: float) -> void:
	if over or rolling:
		gesture.arm()
		return
	if rack == 1 and not event.is_empty():
		event_begun.emit(event)
	_clacks = 0
	rolling = true
	_roll_time = 0.0
	dash.clear()
	ui.power(0.0)
	gesture.busy()
	ball.position = Vector3(gesture.direct_hold.x, R, gesture.direct_hold.z)
	ball.freeze = false
	ball.linear_velocity = gesture.direct_aim * lerpf(SPEED_LOW, SPEED_HIGH, power)
	feel.release(power)
	feel.hush(true)
	ui.rolling(true)


## The same law for the bowl and for the line of pearls in front of it.
func _curl(v: Vector3, dt: float) -> Vector3:
	var flat := Vector3(v.x, 0.0, v.z)
	var speed := flat.length()
	if speed < 0.05:
		return v
	# It bends more as it dies, like a bowl on grass.
	var turn := CURL * hand * dt * clampf(1.25 - speed / 18.0, 0.25, 1.0)
	flat = flat.rotated(Vector3.UP, turn) * (maxf(0.0, speed - SLOW * dt) / speed)
	return Vector3(flat.x, v.y, flat.z)


func _physics_process(delta: float) -> void:
	if not rolling:
		return
	_roll_time += delta
	if ball.position.y > R - 0.06:
		ball.linear_velocity = _curl(ball.linear_velocity, delta)
	_listen()
	var done := false
	if _hit_time >= 0.0:
		_hit_time += delta
		done = _hit_time > 1.2 and _all_still() or _hit_time > 4.2
	elif _roll_time > 1.0 and (ball.linear_velocity.length() < 0.12 or ball.position.z < HEAD_Z - 5.5 or ball.position.y < -2.0):
		done = true
	elif _in_pit:
		# Nothing was hit and the bowl has gone. No sense in waiting.
		_pit_time += delta
		done = _pit_time > 0.55
	elif _roll_time > 11.0:
		done = true
	if done:
		_finish_shot()


func _all_still() -> bool:
	for pin in pins:
		if not pin.get_meta("out") and pin.linear_velocity.length() > 0.12 and pin.position.y > -0.3:
			return false
	return true


func _on_knock(other: Node, pin: RigidBody3D) -> void:
	if not rolling or not (other is RigidBody3D):
		return
	var hard: float = clampf(pin.linear_velocity.length() / 6.0, 0.15, 1.0)
	if _clacks < 34:
		_knock(hard)
	if other == ball and _hit_time < 0.0:
		_first_hit()


func _knock(hard: float) -> void:
	if not feel._allows_sound():
		return
	var voice: AudioStreamPlayer = _voices[_clacks % _voices.size()]
	voice.pitch_scale = randf_range(0.90, 1.16)
	voice.volume_db = linear_to_db(hard) - 6.0 + feel._game_gain_db()
	voice.play()
	_clacks += 1


## The bowl dropping in the gutter, and landing in the pit behind the pins.
func _listen() -> void:
	var low := ball.position.y < R - 0.08
	if low and not _in_trough and not _in_pit:
		if ball.position.z > _far:
			_in_trough = true
			feel.board("drop", 2.6)
			feel.crowd_for(-1)
		else:
			_in_pit = true
			feel._play("bank", 0.8, -7.0)
	if _in_trough and not _in_pit and ball.position.z < _far:
		_in_pit = true
		feel._play("bank", 0.8, -7.0)


func _crowd(level: float) -> void:
	for stand in _stands:
		if is_instance_valid(stand):
			stand.react(level, 1.9)


func _first_hit() -> void:
	_hit_time = 0.0
	var speed := ball.linear_velocity.length()
	_shake = clampf(speed / 11.0, 0.25, 1.0) * 0.10
	feel._play("hit", randf_range(0.94, 1.02), lerpf(-12.0, -5.0, clampf(speed / 14.0, 0.0, 1.0)))
	feel._vibrate(34)
	if feel._allows_sound():
		var full := clampf(float(rack_pins(rack)) / 28.0, 0.15, 1.0)
		_crash.volume_db = lerpf(-19.0, -6.0, full * clampf(speed / 13.0, 0.3, 1.0)) + feel._game_gain_db()
		_crash.pitch_scale = lerpf(1.18, 0.96, full)
		_crash.play()
	_spark(ball.position + Vector3(0, 0.15, -0.15), 34, Color(1.0, 0.80, 0.36))
	# A breath of slow motion as they start to go.
	Engine.time_scale = 0.32
	create_tween().set_ignore_time_scale(true).tween_property(Engine, "time_scale", 1.0, 0.5).set_delay(0.42)


func _finish_shot() -> void:
	rolling = false
	Engine.time_scale = 1.0
	var token := _token
	var fell: Array = []
	var left := 0
	for pin in pins:
		if pin.get_meta("out"):
			continue
		var home: Vector3 = pin.get_meta("home")
		var flat := Vector2(pin.position.x - home.x, pin.position.z - home.z).length()
		if pin.global_basis.y.y < 0.82 or pin.position.y < -0.1 or flat > GAP * 1.6:
			fell.append(pin)
		else:
			left += 1
	var extra := 0
	for pin in fell:
		pin.set_meta("out", true)
		if pin.get_meta("gold"):
			extra = GOLD_PIN
	var strike := left == 0
	var points := (fell.size() + extra) * times
	var worth := times
	score += points
	card.append({"points": points, "strike": strike})
	if strike:
		strikes += 1
		times += 1
	else:
		times = 1
	ui.show_shot(fell.size(), points, worth, strike, extra, rack == ENDS)
	feel.hush(false)
	if strike:
		feel.praise(3)
		feel.result_ting(3)
		feel.swell(1.0)
		_crowd(1.0)
		for side in [-1.0, 1.0]:
			_spark(Vector3(side * (half + 0.6), 0.5, HEAD_Z + 0.5), 46, Color(1.0, 0.78, 0.3))
	elif float(fell.size()) >= float(pins.size()) * 0.7:
		feel.result_ting(1)
		feel.crowd_for(1)
	elif fell.size() > 0:
		feel.result_ting(1)
		feel.crowd_for(0)
	_sweep(fell, 0.0)
	_sweep(pins.filter(func(pin) -> bool: return not pin.get_meta("out")), 0.75)
	await get_tree().create_timer(1.9 if strike else 1.5).timeout
	if token != _token or not is_inside_tree():
		return
	if rack >= ENDS:
		_end()
	else:
		_next_rack()


func _sweep(fell: Array, wait: float) -> void:
	for pin in fell:
		pin.collision_layer = 0
		pin.collision_mask = 0
		pin.freeze = true
		var body: MeshInstance3D = pin.get_child(1)
		if wait == 0.0 and pin.get_meta("gold"):
			_spark(pin.position + Vector3(0, 0.2, 0), 30, Color(1.0, 0.75, 0.2))
		var away := create_tween()
		away.tween_interval(wait + randf_range(0.10, 0.45))
		away.tween_property(pin, "position:y", pin.position.y + 0.35, 0.28).set_ease(Tween.EASE_OUT)
		away.parallel().tween_property(body, "scale", Vector3.ONE * 0.01, 0.28).set_ease(Tween.EASE_IN)


func _end() -> void:
	over = true
	gesture.busy()
	if event.is_empty():
		tally_pins_done.emit(score, strikes)
		var who = _profile()
		gold_won = int(who.round_gold) if who != null else 0
	elif str(event["kind"]) != "set":
		event_over.emit(event, score)
	feel._play("rankup", 1.0, -9.0)
	ui.show_end(score, strikes, gold_won)


func _process(delta: float) -> void:
	gesture.advance(delta)
	var real := delta / maxf(Engine.time_scale, 0.05)
	if not rolling and not over:
		_show_aim()
	if look.visible:
		_turn_look(delta)
	var pace := clampf(ball.linear_velocity.length() / 14.0, 0.0, 1.0) if rolling else 0.0
	feel.set_roll(0.0 if _in_trough or _in_pit else pace)
	feel.set_slide(pace if _in_trough and not _in_pit else 0.0)
	_move_camera(real)


func _show_aim() -> void:
	if str(gesture.phase) != "pull" or gesture.direct_power < 0.05:
		dash.clear()
		if str(gesture.phase) != "busy":
			ball.position = ball.position.lerp(Vector3(0, R, 0), 0.3)
		ui.power(0.0)
		return
	ball.position = Vector3(gesture.direct_hold.x, R, gesture.direct_hold.z)
	feel.aim(gesture.direct_power)
	ui.power(gesture.direct_power)
	var v: Vector3 = gesture.direct_aim * lerpf(SPEED_LOW, SPEED_HIGH, gesture.direct_power)
	var at := Vector3(ball.position.x, 0.0, ball.position.z)
	var path := PackedVector3Array([at])
	for i in 90:
		v = _curl(v, 1.0 / 60.0)
		at += v / 60.0
		path.append(at)
	dash.lay(path, 0.5, 8.5, 0.05, 0.30, 0.012, 5.2)


func _turn_look(delta: float) -> void:
	look.position = ball.position - Vector3(0, R, 0)
	var v := Vector3(ball.linear_velocity.x, 0.0, ball.linear_velocity.z) if rolling else Vector3.ZERO
	if v.length() > 0.05:
		_turned = fposmod(_turned + v.length() * delta / R, TAU)
		_heading = v
	elif not rolling:
		_heading = Vector3.FORWARD
	look.roll_basis = BowlScript.running_basis(_turned, _heading)
	look.present(v.length())


func _move_camera(delta: float) -> void:
	var deep := float(rack_rows(rack)) * GAP
	var eye := Vector3(0, 2.0, 4.1)
	var aim := Vector3(0, 0.15, -7.5)
	if rolling:
		var z: float = maxf(ball.position.z, HEAD_Z + 2.6)
		eye = Vector3(ball.position.x * 0.35, 1.62, z + 3.05)
		aim = Vector3(ball.position.x * 0.3, 0.1, z - 5.0)
		if _in_trough:
			eye.x = ball.position.x * 0.62
			aim.x = ball.position.x * 0.80
		if _hit_time >= 0.0:
			eye = Vector3(ball.position.x * 0.2, 2.2 + deep * 0.42, HEAD_Z + 3.5 + deep * 0.55)
			aim = Vector3(0, 0.05, HEAD_Z - deep * 0.42)
	elif over:
		eye = Vector3(0, 2.8, HEAD_Z + 9.0)
		aim = Vector3(0, 0.4, HEAD_Z - 1.0)
	var ease := 1.0 - exp(-delta * (4.6 if rolling else 3.4))
	_eye = _eye.lerp(eye, ease)
	_aim_at = _aim_at.lerp(aim, ease)
	_shake = maxf(0.0, _shake - delta * 0.22)
	var jolt := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _shake * 0.5
	cam.look_at_from_position(_eye + jolt, _aim_at + jolt, Vector3.UP)


func _spark(at: Vector3, many: int, tint: Color) -> void:
	var out := CPUParticles3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.09, 0.09)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	paint.albedo_texture = Kit.tex("match/spark.webp")
	paint.albedo_color = tint
	quad.material = paint
	out.mesh = quad
	out.one_shot = true
	out.explosiveness = 1.0
	out.amount = many
	out.lifetime = 0.8
	out.direction = Vector3.UP
	out.spread = 75.0
	out.initial_velocity_min = 1.5
	out.initial_velocity_max = 5.0
	out.gravity = Vector3(0, -7, 0)
	add_child(out)
	out.position = at
	out.emitting = true
	get_tree().create_timer(1.6).timeout.connect(out.queue_free)


# --- the room -----------------------------------------------------------

func _build_room() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.012, 0.018, 0.05)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.68, 0.95)
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 0.95
	var lamps := PanoramaSkyMaterial.new()
	lamps.panorama = load("res://assets/premium/match/lamps.webp")
	env.sky = Sky.new()
	env.sky.sky_material = lamps
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	world.environment = env
	add_child(world)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-58, 24, 0)
	key.light_energy = 0.72
	key.light_color = Color(1.0, 0.96, 0.88)
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 34.0
	add_child(key)
	var spot := OmniLight3D.new()
	spot.position = Vector3(0, 2.6, HEAD_Z + 3.0)
	spot.omni_range = 10.0
	spot.light_energy = 2.4
	spot.light_color = Color(1.0, 0.84, 0.55)
	add_child(spot)
	cam = Camera3D.new()
	cam.name = "Camera3D"
	cam.fov = 47.0
	cam.far = 90.0
	add_child(cam)
	_eye = Vector3(0, 3.4, HEAD_Z + 4.0)
	_aim_at = Vector3(0, 0.3, HEAD_Z)
	cam.look_at_from_position(_eye, _aim_at, Vector3.UP)
	cam.current = true
	# The hall itself stands behind the pins, ring and all.
	var wall := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(15.6, 12.0)
	wall.mesh = quad
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_texture = Kit.tex("scenes/hall.webp")
	paint.uv1_scale = Vector3(1.0, 0.70, 1.0)
	paint.uv1_offset = Vector3(0.0, 0.02, 0.0)
	paint.albedo_color = Color(0.92, 0.92, 0.98)
	wall.material_override = paint
	wall.position = Vector3(0, 5.35, HEAD_Z - 6.6)
	add_child(wall)
	for side in [-1.0, 1.0]:
		_box(self, Vector3(side * 8.4, 3.0, -11.0), Vector3(0.1, 7.4, 44), _paint(Color(0.02, 0.03, 0.12), 0.9))
	_box(self, Vector3(0, -0.52, -11.0), Vector3(24, 0.05, 44), _paint(Color(0.008, 0.012, 0.045), 0.6))


## The lane is as wide as the rack needs.
func _build_lane() -> void:
	if _lane != null:
		_lane.queue_free()
	_lane = Node3D.new()
	add_child(_lane)
	var near := 2.4
	var far := HEAD_Z - float(rack_rows(rack)) * GAP * 0.87 - 0.55
	_far = far
	var long := near - far
	var mid := (near + far) * 0.5
	var turf := MeshInstance3D.new()
	var flat := PlaneMesh.new()
	flat.size = Vector2(half * 2.0, long)
	turf.mesh = flat
	turf.position = Vector3(0, 0.0, mid)
	var grass := ShaderMaterial.new()
	grass.shader = preload("res://shaders/grass.gdshader")
	grass.set_shader_parameter("noise_tex", preload("res://assets/premium/match/noise.png"))
	grass.set_shader_parameter("stripe_a", Color(0.15, 0.36, 0.10))
	grass.set_shader_parameter("stripe_b", Color(0.09, 0.25, 0.065))
	grass.set_shader_parameter("stripe_width", 0.7)
	grass.set_shader_parameter("half_width", half)
	grass.set_shader_parameter("depth_fade", 0.05)
	turf.material_override = grass
	_lane.add_child(turf)
	_solid(Vector3(0, -0.25, mid), Vector3(half * 2.0, 0.5, long))
	_solid(Vector3(0, -0.62, mid), Vector3(half * 2.0 + 3.0, 0.2, long + 6.0))
	var gold := _paint(Color(1.0, 0.74, 0.28), 0.25, 0.8, Color(1.0, 0.6, 0.15), 0.35)
	var navy := _paint(Color(0.012, 0.022, 0.10), 0.55)
	var strip := _glow(Color(1.0, 0.80, 0.42), 2.4)
	var metal := _paint(Color(0.06, 0.11, 0.42), 0.40, 0.0, Color(0.05, 0.16, 0.9), 0.30)
	metal.cull_mode = BaseMaterial3D.CULL_DISABLED
	_stands = []
	for side in [-1.0, 1.0]:
		var mid_x: float = side * (half + 0.06 + TROUGH)
		_box(_lane, Vector3(side * (half + 0.03), -0.05, mid), Vector3(0.06, 0.12, long), gold)
		_trough(mid_x, near, far, metal)
		# A thread of light along the bottom of it, so you can see how deep it is.
		_box(_lane, Vector3(mid_x, -TROUGH + 0.006, mid), Vector3(0.018, 0.006, long), _glow(Color(0.28, 0.55, 1.0), 1.1)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var edge: float = half + 0.06 + TROUGH * 2.0
		_box(_lane, Vector3(side * (edge + 0.22), -0.18, mid), Vector3(0.44, 0.44, long), navy)
		_box(_lane, Vector3(side * (edge + 0.03), 0.05, mid), Vector3(0.05, 0.035, long), strip).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_solid(Vector3(side * (edge + 0.12), 0.85, mid), Vector3(0.24, 2.6, long + 6.0))
		_stand(side, edge + 0.7, far)
	# The pit behind, with a padded board across the back of it.
	var wide := half * 2.0 + 1.9
	_box(_lane, Vector3(0, 0.10, far - 1.40), Vector3(wide, 1.25, 0.10), _paint(Color(0.016, 0.03, 0.15), 0.7))
	for i in 9:
		_box(_lane, Vector3((float(i) - 4.0) * wide / 9.0, 0.10, far - 1.345), Vector3(0.012, 1.2, 0.01), _paint(Color(0.004, 0.008, 0.04), 1.0))
	_box(_lane, Vector3(0, 0.75, far - 1.38), Vector3(wide, 0.05, 0.14), gold)
	var bulb := SphereMesh.new()
	bulb.radius = 0.045
	bulb.height = 0.09
	bulb.radial_segments = 10
	bulb.rings = 5
	bulb.material = _glow(Color(1.0, 0.84, 0.50), 2.2)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = bulb
	many.instance_count = int(wide / 0.32)
	for i in many.instance_count:
		many.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3((float(i) - float(many.instance_count - 1) * 0.5) * 0.32, 0.64, far - 1.33)))
	var row := MultiMeshInstance3D.new()
	row.multimesh = many
	row.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lane.add_child(row)
	_box(_lane, Vector3(0, -0.24, near), Vector3(half * 2.0 + 0.12, 0.5, 0.06), gold)
	_solid(Vector3(0, 0.6, far - 1.5), Vector3(half * 2.0 + 3.0, 3.0, 0.3))
	# Arrows in the grass to line up on, as on a bowling lane.
	for i in 5:
		var mark := MeshInstance3D.new()
		var prism := PrismMesh.new()
		prism.size = Vector3(0.15, 0.55, 0.004)
		mark.mesh = prism
		mark.material_override = _paint(Color(0.96, 0.97, 0.90), 0.8)
		mark.rotation_degrees = Vector3(-90, 0, 0)
		mark.position = Vector3(float(i - 2) * half * 0.36, 0.006, -6.0 - 0.6 * float(2 - absi(i - 2)))
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_lane.add_child(mark)


## The gutter: half a pipe, drawn and solid, so the bowl really runs along it.
func _trough(x: float, near: float, far: float, paint: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 14:
		var a := PI * float(k) / 14.0
		var b := PI * float(k + 1) / 14.0
		for spot in [[a, near], [b, far], [a, far], [a, near], [b, near], [b, far]]:
			st.set_normal(Vector3(cos(spot[0]), sin(spot[0]), 0.0))
			st.add_vertex(Vector3(x - cos(spot[0]) * TROUGH, -sin(spot[0]) * TROUGH, spot[1]))
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	node.material_override = paint
	_lane.add_child(node)
	var body := StaticBody3D.new()
	body.physics_material_override = _floor_mat
	var hold := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(node.mesh.get_faces())
	shape.backface_collision = true
	hold.shape = shape
	body.add_child(hold)
	_lane.add_child(body)


## Three steps of people down each side of the pins.
func _stand(side: float, from: float, far: float) -> void:
	var seats := PackedVector3Array()
	var step := _paint(Color(0.014, 0.022, 0.10), 0.8)
	var lip := _glow(Color(1.0, 0.72, 0.30), 0.9)
	var front := HEAD_Z + 7.5
	var back := far - 1.0
	for k in 4:
		var tall := 0.20 + 0.42 * float(k)
		_box(_lane, Vector3(side * (from + 0.8 * float(k) + 0.4), tall * 0.5 - 0.25, (front + back) * 0.5), Vector3(0.8, tall + 0.5, front - back), step)
		_box(_lane, Vector3(side * (from + 0.8 * float(k) + 0.01), tall - 0.01, (front + back) * 0.5), Vector3(0.02, 0.02, front - back), lip).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rows := int((front - back) / 1.05)
	for i in rows:
		for k in range(3, -1, -1):
			seats.append(Vector3(side * (from + 0.8 * float(k) + 0.42), 0.20 + 0.42 * float(k) + 0.24, back + 0.5 + 1.05 * float(i) + 0.3 * float(k % 2)))
	var bank = Bank.new()
	_lane.add_child(bank)
	bank.seat(seats, 0.92, 11 if side < 0.0 else 29)
	bank.light(Color(0.62, 0.58, 0.72), 0.12, Color(0.05, 0.07, 0.22))
	_stands.append(bank)


func _build_ball() -> void:
	ball = RigidBody3D.new()
	ball.mass = 6.5
	# Only the grass slows it. The engine adds its own drag unless told not to.
	ball.linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	ball.linear_damp = 0.0
	ball.axis_lock_angular_x = true
	ball.axis_lock_angular_y = true
	ball.axis_lock_angular_z = true
	ball.continuous_cd = true
	ball.contact_monitor = true
	ball.max_contacts_reported = 6
	var slick := PhysicsMaterial.new()
	slick.friction = 0.0
	slick.bounce = 0.05
	ball.physics_material_override = slick
	var hold := CollisionShape3D.new()
	var round := SphereShape3D.new()
	round.radius = R
	hold.shape = round
	ball.add_child(hold)
	add_child(ball)
	look = BowlScript.new()
	add_child(look)
	look.setup_disc(0, -1.0, 0)
	look.rest_at(Vector3.ZERO)
	# The flecks and rings the menu pictures have.
	var holder := look.find_child("ClubBowl", true, false)
	if holder != null:
		for mesh in holder.find_children("*", "MeshInstance3D", true, false):
			if mesh.material_override is ShaderMaterial:
				mesh.material_override.set_shader_parameter("dress", 1.0)
	look.set_process(false)
	look.set_physics_process(false)


func _solid(at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.physics_material_override = _floor_mat
	var hold := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	hold.shape = shape
	body.add_child(hold)
	body.position = at
	_lane.add_child(body)


func _box(parent: Node, at: Vector3, size: Vector3, paint: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.material_override = paint
	node.position = at
	parent.add_child(node)
	return node


func _paint(tint: Color, rough: float, metal: float = 0.0, shine := Color.BLACK, much: float = 0.0) -> StandardMaterial3D:
	var key := [tint, rough, metal, shine, much]
	if _paints.has(key):
		return _paints[key]
	var out := StandardMaterial3D.new()
	_paints[key] = out
	# Dark things stay blue. The lamps would turn them brown.
	if tint.get_luminance() < 0.1 and metal == 0.0:
		out.metallic_specular = 0.0
	out.albedo_color = tint
	out.roughness = rough
	out.metallic = metal
	if much > 0.0:
		out.emission_enabled = true
		out.emission = shine
		out.emission_energy_multiplier = much
	return out


func _glow(tint: Color, much: float) -> StandardMaterial3D:
	return _paint(tint, 0.4, 0.0, tint, much)


## A pin turned on a lathe: white lacquer, then two red bands at the neck.
func _turn_pin() -> Mesh:
	var outline: Array = []
	var knots := [[0.0, 0.062], [0.015, 0.068], [0.10, 0.093], [0.20, 0.106], [0.30, 0.094], [0.40, 0.062], [0.47, 0.048], [0.53, 0.051], [0.59, 0.059], [0.63, 0.048], [0.652, 0.026], [0.66, 0.0]]
	for i in knots.size() - 1:
		var a: Array = knots[maxi(0, i - 1)]
		var b: Array = knots[i]
		var c: Array = knots[i + 1]
		var d: Array = knots[mini(knots.size() - 1, i + 2)]
		for s in 4:
			var t := float(s) / 4.0
			outline.append(Vector2(cubic_interpolate(b[1], c[1], a[1], d[1], t), lerpf(b[0], c[0], t)))
	outline.append(Vector2(0.0, 0.66))
	var mesh := ArrayMesh.new()
	for band in 2:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in outline.size() - 1:
			var p: Vector2 = outline[i]
			var q: Vector2 = outline[i + 1]
			var middle := (p.y + q.y) * 0.5
			var red := (middle > 0.405 and middle < 0.442) or (middle > 0.475 and middle < 0.512)
			if red != (band == 1):
				continue
			var way := Vector2(q.y - p.y, p.x - q.x).normalized()
			for k in 24:
				var a0 := TAU * float(k) / 24.0
				var a1 := TAU * float(k + 1) / 24.0
				var spots := [[p, a0], [q, a1], [q, a0], [p, a0], [p, a1], [q, a1]]
				for spot in spots:
					var at: Vector2 = spot[0]
					var turn: float = spot[1]
					st.set_normal(Vector3(cos(turn) * way.x, way.y, sin(turn) * way.x))
					st.add_vertex(Vector3(cos(turn) * at.x, at.y, sin(turn) * at.x) * BIG)
		st.commit(mesh)
		mesh.surface_set_material(band, _paint(Color(0.86, 0.85, 0.83), 0.2, 0.0, Color(1.0, 0.97, 0.9), 0.05) if band == 0 else _paint(Color(0.82, 0.05, 0.10), 0.22))
	return mesh


## Maple on maple, made from nothing: a hard tick, then a short hollow ring.
func _clack(size: float) -> AudioStreamWAV:
	var rate := 22050
	var wave := PackedFloat32Array()
	wave.resize(int(rate * 0.20))
	_strike_wood(wave, 0, size, 0.8, rate)
	return _to_wav(wave, rate)


## A whole rack going at once: one deep thump and a long tumble of clatter.
func _smash() -> AudioStreamWAV:
	var rate := 22050
	var wave := PackedFloat32Array()
	wave.resize(int(rate * 1.15))
	for i in int(rate * 0.25):
		var t := float(i) / float(rate)
		wave[i] += sin(TAU * (92.0 - 90.0 * t) * t) * exp(-t * 17.0) * 0.55
	var at := 0.0
	for n in 30:
		_strike_wood(wave, int(at * rate), randf_range(0.72, 1.35), randf_range(0.20, 0.46) * exp(-at * 2.1), rate)
		at += randf_range(0.004, 0.034) * (1.0 + at * 2.6)
		if at > 0.92:
			break
	return _to_wav(wave, rate)


func _strike_wood(wave: PackedFloat32Array, from: int, size: float, loud: float, rate: int) -> void:
	var low := 0.0
	var tones := [[760.0, 0.50, 34.0], [1240.0, 0.36, 48.0], [2050.0, 0.22, 70.0], [3350.0, 0.12, 105.0]]
	for i in mini(int(rate * 0.19), wave.size() - from):
		var t := float(i) / float(rate)
		var now := 0.0
		for tone in tones:
			now += sin(TAU * tone[0] * size * t) * tone[1] * exp(-t * tone[2])
		low = lerpf(low, randf_range(-1.0, 1.0), 0.5)
		now += low * exp(-t * 240.0) * 0.8
		wave[from + i] += now * loud * minf(1.0, float(i) / 10.0)


func _to_wav(wave: PackedFloat32Array, rate: int) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(wave.size() * 2)
	for i in wave.size():
		# Soft at the top, so a pile of knocks never crackles.
		data.encode_s16(i * 2, int(tanh(wave[i]) * 31000.0))
	var out := AudioStreamWAV.new()
	out.format = AudioStreamWAV.FORMAT_16_BITS
	out.mix_rate = rate
	out.data = data
	return out
