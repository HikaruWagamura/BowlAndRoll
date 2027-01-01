extends Node3D

## Pins. Your own curving bowl against a rack that grows every time you clear
## it. Clear a rack and you win bowls back. Run out of bowls and that is the
## game. The pins are real bodies, so they fall how they fall.

signal tally_pins(gold: int)
signal tally_pins_done(score: int, rack: int)

const BowlScript := preload("res://scripts/bowl.gd")
const FeelScript := preload("res://scripts/feel.gd")
const GestureScript := preload("res://scripts/shot_gesture.gd")
const DashScript := preload("res://scripts/premium/aim_dash.gd")
const Kit := preload("res://scripts/premium/premium_kit.gd")
const Economy := preload("res://scripts/economy.gd")

const START_BOWLS := 5
const CLEAR_BACK := 2
const STRIKE_BACK := 3
const MOST_BOWLS := 9
const MORE_BOWLS := 3
const MORE_GOLD := 40
const R := 0.2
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
var bowls := START_BOWLS
var score := 0
var gold_won := 0
var shots_here := 0
var hand := 1.0
var rolling := false
var over := false
var half := 2.1
var continued := 0
var goal := ""
var _roll_time := 0.0
var _hit_time := -1.0
var _down := 0
var _lane: Node3D
var _wood := AudioStreamPlayer.new()
var _voices: Array = []
var _clacks := 0
var _shake := 0.0
var _eye := Vector3.ZERO
var _aim_at := Vector3.ZERO
var _token := 0
var _pin_mesh: Mesh
var _floor_mat: PhysicsMaterial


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
	for i in 7:
		var voice := AudioStreamPlayer.new()
		voice.stream = _clack()
		add_child(voice)
		_voices.append(voice)
	_floor_mat = PhysicsMaterial.new()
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
	ui.again.connect(new_game)
	ui.more.connect(buy_more)
	if OS.has_feature("android") or OS.has_feature("ios"):
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_PORTRAIT)
	new_game()


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func new_game() -> void:
	_token += 1
	Engine.time_scale = 1.0
	rack = 0
	bowls = START_BOWLS
	score = 0
	gold_won = 0
	continued = 0
	over = false
	ui.shut()
	_next_rack()


func _next_rack() -> void:
	rack += 1
	shots_here = 0
	_down = 0
	for pin in pins:
		if is_instance_valid(pin):
			pin.queue_free()
	pins.clear()
	var rows := rack_rows(rack)
	half = maxf(2.1, float(rows - 1) * 0.5 * GAP + 1.15)
	_build_lane()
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
	feel.ding()


func _stand_pin(at: Vector3, golden: bool, wait: float) -> void:
	var pin := RigidBody3D.new()
	pin.mass = 0.55
	pin.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	pin.center_of_mass = Vector3(0, PIN_TALL * 0.40, 0)
	pin.physics_material_override = _floor_mat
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
	ui.show_bowls(bowls)


func _on_fired(power: float, _needle: float) -> void:
	if over or rolling or bowls <= 0:
		gesture.arm()
		return
	bowls -= 1
	shots_here += 1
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
	ui.show_bowls(bowls)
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
	var done := false
	if _hit_time >= 0.0:
		_hit_time += delta
		done = _hit_time > 1.2 and _all_still() or _hit_time > 4.2
	elif _roll_time > 1.0 and (ball.linear_velocity.length() < 0.12 or ball.position.z < HEAD_Z - 5.5 or ball.position.y < -2.0):
		done = true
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
	if _clacks < 26:
		var voice: AudioStreamPlayer = _voices[_clacks % _voices.size()]
		voice.pitch_scale = randf_range(0.86, 1.24)
		voice.volume_db = linear_to_db(hard) - 4.0 + feel._game_gain_db()
		if feel._allows_sound():
			voice.play()
		_clacks += 1
	if other == ball and _hit_time < 0.0:
		_first_hit()


func _first_hit() -> void:
	_hit_time = 0.0
	var speed := ball.linear_velocity.length()
	_shake = clampf(speed / 11.0, 0.25, 1.0) * 0.10
	feel.contact(clampf(speed / 9.0, 0.4, 1.0), false, false)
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
	var gold := 0
	for pin in fell:
		pin.set_meta("out", true)
		if pin.get_meta("gold"):
			gold += 5
	var clear := left == 0
	var strike := clear and shots_here == 1
	var points := fell.size() * (2 if strike else 1)
	score += points
	_down += fell.size()
	var back := 0
	if clear:
		gold += 2 + rack
		back = STRIKE_BACK if strike else CLEAR_BACK
	if gold > 0:
		gold_won += gold
		tally_pins.emit(gold)
	ui.show_shot(fell.size(), left, strike, clear, gold, back)
	if strike:
		feel.praise(3)
		feel.swell(1.0)
	elif clear:
		feel.praise(2)
		feel.swell(0.7)
	elif fell.size() > 0:
		feel.result_ting(1)
	_sweep(fell)
	# Two goes at a rack is a spare. After that it still counts, just slower.
	await get_tree().create_timer(1.75 if clear else 1.25).timeout
	if token != _token or not is_inside_tree():
		return
	bowls = mini(MOST_BOWLS, bowls + back)
	ui.rolling(false)
	if clear:
		_next_rack()
	elif bowls <= 0:
		_end()
	else:
		for pin in pins:
			if not pin.get_meta("out"):
				pin.freeze = true
				pin.rotation = Vector3.ZERO
				pin.position.y = 0.004
				pin.set_deferred("freeze", false)
		_ready_ball()


func _sweep(fell: Array) -> void:
	for pin in fell:
		pin.collision_layer = 0
		pin.collision_mask = 0
		pin.freeze = true
		var body: MeshInstance3D = pin.get_child(1)
		if pin.get_meta("gold"):
			_spark(pin.position + Vector3(0, 0.2, 0), 30, Color(1.0, 0.75, 0.2))
		var away := create_tween()
		away.tween_interval(randf_range(0.10, 0.45))
		away.tween_property(pin, "position:y", pin.position.y + 0.35, 0.28).set_ease(Tween.EASE_OUT)
		away.parallel().tween_property(body, "scale", Vector3.ONE * 0.01, 0.28).set_ease(Tween.EASE_IN)


func _end() -> void:
	over = true
	gesture.busy()
	tally_pins_done.emit(score, rack)
	ui.show_end(score, rack, gold_won, more_price())


func more_price() -> int:
	return MORE_GOLD * (continued + 1)


func buy_more() -> void:
	var profile = ui.profile()
	if profile == null or not over or profile.gold() < more_price():
		return
	profile.wallet = Economy.spend_gold(profile.purse(), more_price(), "pins_bowls")
	profile.save_profile()
	continued += 1
	over = false
	bowls = MORE_BOWLS
	feel.ding()
	ui.shut()
	for pin in pins:
		if not pin.get_meta("out"):
			pin.freeze = false
	_ready_ball()


func _process(delta: float) -> void:
	gesture.advance(delta)
	var real := delta / maxf(Engine.time_scale, 0.05)
	if not rolling and not over:
		_show_aim()
	if look.visible:
		_turn_look()
	feel.set_roll(clampf(ball.linear_velocity.length() / 14.0, 0.0, 1.0) if rolling else 0.0)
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


func _turn_look() -> void:
	look.position = ball.position - Vector3(0, R, 0)
	if rolling:
		var v := ball.linear_velocity
		look.travel = Vector3(v.x, 0, v.z)


func _move_camera(delta: float) -> void:
	var deep := float(rack_rows(rack)) * GAP
	var eye := Vector3(0, 2.0, 4.1)
	var aim := Vector3(0, 0.15, -7.5)
	if rolling:
		var z: float = maxf(ball.position.z, HEAD_Z + 2.6)
		eye = Vector3(ball.position.x * 0.35, 1.62, z + 3.05)
		aim = Vector3(ball.position.x * 0.3, 0.1, z - 5.0)
		if _hit_time >= 0.0:
			eye = Vector3(ball.position.x * 0.2, 2.2 + deep * 0.42, HEAD_Z + 3.5 + deep * 0.55)
			aim = Vector3(0, 0.05, HEAD_Z - deep * 0.42)
	elif over:
		eye = Vector3(0, 3.0, HEAD_Z + 6.5)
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
		for i in 13:
			var post := _box(self, Vector3(side * 5.6, 1.9, 3.0 - float(i) * 2.5), Vector3(0.06, 4.4, 0.06), _glow(Color(1.0, 0.76, 0.34), 2.6))
			post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_box(self, Vector3(side * 6.0, 1.9, 3.0 - float(i) * 2.5 - 1.25), Vector3(0.1, 4.6, 2.3), _paint(Color(0.05, 0.08, 0.26), 0.7))
	_box(self, Vector3(0, -0.52, -11.0), Vector3(24, 0.05, 44), _paint(Color(0.02, 0.03, 0.09), 0.16, 0.4))


## The lane is as wide as the rack needs.
func _build_lane() -> void:
	if _lane != null:
		_lane.queue_free()
	_lane = Node3D.new()
	add_child(_lane)
	var near := 2.4
	var far := HEAD_Z - float(rack_rows(rack)) * GAP * 0.87 - 0.55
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
	var navy := _paint(Color(0.06, 0.10, 0.34), 0.25, 0.3)
	var strip := _glow(Color(1.0, 0.80, 0.42), 2.4)
	for side in [-1.0, 1.0]:
		_box(_lane, Vector3(side * (half + 0.03), -0.05, mid), Vector3(0.06, 0.12, long), gold)
		_box(_lane, Vector3(side * (half + 0.62), 0.02, mid), Vector3(0.16, 0.40, long), navy)
		var tube := _box(_lane, Vector3(side * (half + 0.62), 0.24, mid), Vector3(0.05, 0.045, long), strip)
		tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_solid(Vector3(side * (half + 0.68), 0.5, mid), Vector3(0.24, 2.2, long + 6.0))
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
	var out := StandardMaterial3D.new()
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


## Maple on maple, made from nothing.
func _clack() -> AudioStreamWAV:
	var rate := 22050
	var many := int(rate * 0.16)
	var data := PackedByteArray()
	data.resize(many * 2)
	var low := 0.0
	for i in many:
		var t := float(i) / float(rate)
		var tone := sin(TAU * 980.0 * t) * 0.5 + sin(TAU * 1630.0 * t) * 0.32 + sin(TAU * 2710.0 * t) * 0.2
		low = lerpf(low, randf_range(-1.0, 1.0), 0.45)
		var wave := tone * exp(-t * 46.0) + low * exp(-t * 130.0) * 0.9
		data.encode_s16(i * 2, int(clampf(wave * 0.75, -1.0, 1.0) * 32000.0))
	var out := AudioStreamWAV.new()
	out.format = AudioStreamWAV.FORMAT_16_BITS
	out.mix_rate = rate
	out.data = data
	return out
