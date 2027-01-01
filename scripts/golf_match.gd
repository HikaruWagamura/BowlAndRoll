extends Node3D

## Crazy Bowls. Mini golf with a bowl that bends. The kerbs bounce you, the
## windmill swats you, and the cup takes you if you come at it gently.
## A hole is a row in HOLES: its outline, tee, cup, par and what stands on it.

signal tally_golf(strokes: int, par: int)

const BowlScript := preload("res://scripts/bowl.gd")
const FeelScript := preload("res://scripts/feel.gd")
const GestureScript := preload("res://scripts/shot_gesture.gd")
const DashScript := preload("res://scripts/premium/aim_dash.gd")
const Kit := preload("res://scripts/premium/premium_kit.gd")
const Bank := preload("res://scripts/premium/crowd_bank.gd")

const HOLES := [
	{
		"name": "The Windmill",
		"par": 2,
		"tee": Vector2(0.0, 0.0),
		"cup": Vector2(3.35, -12.45),
		"outline": [Vector2(-1.3, 1.5), Vector2(-1.3, -11.2), Vector2(1.6, -14.1), Vector2(4.8, -14.1), Vector2(4.8, -10.7), Vector2(1.3, -10.7), Vector2(1.3, 1.5)],
		"mill": -6.0,
		# Where to face from each part of the hole: past this z, look there.
		"corner": Vector2(0.0, -12.4),
	},
]
const R := 0.2
const CUP := 0.31
const SLOW := 0.85
const CURL := 0.42
const SPEED_LOW := 2.0
const SPEED_HIGH := 9.6
const BOUNCE := 0.72
const MOST := 7
const DOOR := 0.36
const MILL_DEEP := 1.05
const HUB_Y := 1.62
const SAIL := 1.38
const SAIL_TURN := 0.95
const STEP := 1.0 / 240.0

var ui
var feel
var gesture
var dash
var cam: Camera3D
var look: Node3D
var hole: Dictionary
var strokes := 0
var hand := 1.0
var rolling := false
var over := false
var holed := false
var goal := ""
var at := Vector2.ZERO
var go := Vector2.ZERO
var sails := 0.35
var walls: Array = []
var _from := Vector2.ZERO
var _turned := 0.0
var _heading := Vector3.FORWARD
var _eye := Vector3.ZERO
var _aim_at := Vector3.ZERO
var _beyond := false
var _still := 0.0
var _swat := 0.0
var _hub: Node3D
var _flag: Node3D
var _stands: Array = []
var _bits := {}
var _token := 0


func _ready() -> void:
	ui = get_node("UI")
	ui.game = self
	feel = FeelScript.new()
	add_child(feel)
	feel.murmur(true)
	feel.crowd_up.connect(_crowd)
	hole = HOLES[0]
	_raise_walls()
	_build_air()
	_build_hole()
	_build_mill(float(hole["mill"]))
	_build_cup()
	look = BowlScript.new()
	add_child(look)
	look.setup_disc(0, -1.0, 0)
	look.rest_at(Vector3.ZERO)
	var holder := look.find_child("ClubBowl", true, false)
	if holder != null:
		for mesh in holder.find_children("*", "MeshInstance3D", true, false):
			if mesh.material_override is ShaderMaterial:
				mesh.material_override.set_shader_parameter("dress", 1.0)
	look.set_process(false)
	look.set_physics_process(false)
	gesture = GestureScript.new()
	gesture.direct = true
	gesture.hit_test = func(_where: Vector2) -> bool: return false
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
	if OS.has_feature("android") or OS.has_feature("ios"):
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_PORTRAIT)
	new_game()


func new_game() -> void:
	_token += 1
	strokes = 0
	over = false
	holed = false
	at = hole["tee"]
	look.visible = true
	ui.shut()
	_ready_shot()
	_eye = Vector3(0.0, 4.4, -2.2)
	_aim_at = Vector3(0.0, 1.0, float(hole["mill"]))
	ui.show_hole(str(hole["name"]), int(hole["par"]))
	feel.ding()


func _ready_shot() -> void:
	rolling = false
	go = Vector2.ZERO
	_still = 0.0
	_heading = _facing()
	_beyond = false
	gesture.anchor = Vector3.ZERO
	gesture.camera = cam
	gesture.arm()
	ui.rolling(false)


## The way the camera and a straight pull both point.
func _facing() -> Vector3:
	var to: Vector2 = hole["cup"]
	if at.y > -10.2:
		to = hole["corner"]
	var way := to - at
	if way.length() < 0.2:
		way = Vector2(0, -1)
	return Vector3(way.x, 0.0, way.y).normalized()


func _turn() -> float:
	var way := _facing()
	return atan2(-way.x, -way.z)


func _on_fired(power: float, _needle: float) -> void:
	if over or rolling:
		gesture.arm()
		return
	strokes += 1
	var way: Vector3 = gesture.direct_aim.rotated(Vector3.UP, _turn())
	shoot(Vector2(way.x, way.z), power)


func shoot(way: Vector2, power: float) -> void:
	_from = at
	go = way.normalized() * lerpf(SPEED_LOW, SPEED_HIGH, power)
	rolling = true
	_still = 0.0
	_swat = 0.0
	_beyond = false
	dash.clear()
	gesture.busy()
	ui.power(0.0)
	feel.release(power)
	feel.hush(true)
	ui.rolling(true)


# --- the rules of the roll ------------------------------------------------

## Every kerb and wall as a line to bounce off.
func _raise_walls() -> void:
	walls.clear()
	var line: Array = hole["outline"]
	for i in line.size():
		walls.append([line[i], line[(i + 1) % line.size()]])
	var z := float(hole["mill"])
	for side in [-1.0, 1.0]:
		for face in [z + MILL_DEEP, z - MILL_DEEP]:
			walls.append([Vector2(side * DOOR, face), Vector2(side * 1.3, face)])
		walls.append([Vector2(side * DOOR, z + MILL_DEEP), Vector2(side * DOOR, z - MILL_DEEP)])


## One small step. The aim line and the bowl both use it, so they agree.
## Gives back how hard it struck something, or 0.
func _step(s: Array) -> float:
	var p: Vector2 = s[0]
	var v: Vector2 = s[1]
	var speed := v.length()
	if speed < 0.02:
		s[1] = Vector2.ZERO
		return 0.0
	var turn := CURL * hand * STEP * clampf(1.25 - speed / 12.0, 0.25, 1.0)
	# Turning left up the green is minus in these two axes.
	v = v.rotated(-turn) * (maxf(0.0, speed - SLOW * STEP) / speed)
	# The floor in the windmill falls away to both doors. Nothing stops inside.
	var inside := p.y - float(hole["mill"])
	if absf(inside) < MILL_DEEP + 0.35 and absf(p.x) < DOOR and absf(v.y) < 1.4:
		v.y += (1.0 if v.y > 0.0 else -1.0) * 2.6 * STEP
	p += v * STEP
	var struck := 0.0
	for wall in walls:
		var near := Geometry2D.get_closest_point_to_segment(p, wall[0], wall[1])
		var gap := p - near
		var far := gap.length()
		if far >= R or far < 0.0001:
			continue
		var out := gap / far
		p = near + out * R
		var into := v.dot(out)
		if into < 0.0:
			struck = maxf(struck, -into)
			v -= out * into * (1.0 + BOUNCE)
			v *= 0.985
	s[0] = p
	s[1] = v
	return struck


func _physics_process(delta: float) -> void:
	sails = fposmod(sails + SAIL_TURN * delta, TAU)
	if _hub != null:
		_hub.rotation.z = sails
	_swat = maxf(0.0, _swat - delta)
	if not rolling:
		return
	var steps := maxi(1, int(round(delta / STEP)))
	for i in steps:
		var s := [at, go]
		var struck := _step(s)
		at = s[0]
		go = s[1]
		if struck > 0.15:
			_knock(struck)
		_mind_sails()
		if _mind_cup():
			return
	if go.length() < 0.09:
		_still += delta
		if _still > 0.25:
			_stopped()
	else:
		_still = 0.0


func _knock(hard: float) -> void:
	feel.board("rail", clampf(hard * 0.42, 0.2, 3.2))
	if hard > 2.0:
		_spark(Vector3(at.x, 0.25, at.y), 10, Color(1.0, 0.82, 0.45))


## A sail low enough to touch a bowl sends it back where it came from.
func _mind_sails() -> void:
	var plane := float(hole["mill"]) + MILL_DEEP + 0.16
	if _swat > 0.0 or absf(at.y - plane) > R or go.y > 0.0:
		return
	for k in 4:
		var turn := sails + PI * 0.5 * float(k)
		# Turn is measured from straight up, so straight down is PI.
		var down := wrapf(turn - PI, -PI, PI)
		if absf(down) > 0.9 or HUB_Y - SAIL * cos(down) > R * 1.7:
			continue
		var x := (HUB_Y - R) * tan(down)
		if absf(at.x - x) < R + 0.15:
			go = Vector2(go.x * 0.4 + 0.5, absf(go.y) * 0.55 + 0.5)
			_swat = 0.5
			feel.board("peg", 3.0)
			feel.crowd_for(-1)
			_spark(Vector3(at.x, 0.3, at.y), 18, Color(1.0, 0.82, 0.45))
			ui.shout("Swatted!", "Watch the sails", "steel", 1.3)
			return


func _mind_cup() -> bool:
	var cup: Vector2 = hole["cup"]
	var gap := cup - at
	var far := gap.length()
	var speed := go.length()
	# The turf dips a touch round the cup.
	if far < 0.85 and speed < 2.6 and far > 0.01:
		go += gap / far * 1.1 * STEP
	if far < CUP * 0.92 and speed < 3.4 or far < CUP * 0.45 and speed < 5.2:
		_sink()
		return true
	return false


func _sink() -> void:
	rolling = false
	holed = true
	go = Vector2.ZERO
	feel.board("hole", 3.0)
	var cup: Vector2 = hole["cup"]
	var drop := create_tween()
	drop.tween_method(func(t: float) -> void:
		at = at.lerp(cup, t)
		look.position.y = -0.55 * t * t
	, 0.0, 1.0, 0.24)
	drop.tween_callback(func() -> void: look.visible = false)
	var spot := Vector3(cup.x, 0.25, cup.y)
	for i in 3:
		get_tree().create_timer(0.12 + 0.16 * float(i)).timeout.connect(_spark.bind(spot, 46, [Color(1.0, 0.80, 0.3), Color(1.0, 0.35, 0.35), Color(0.4, 0.65, 1.0)][i]))
	var vs := strokes - int(hole["par"])
	feel.hush(false)
	feel.praise(3 if vs <= 0 else 1)
	feel.result_ting(3)
	feel.swell(1.0 if strokes == 1 else (0.6 if vs <= 0 else 0.35))
	_crowd(1.0 if vs <= 0 else 0.5)
	ui.show_sunk(strokes, vs)
	_close(1.9)


func _stopped() -> void:
	rolling = false
	feel.hush(false)
	if strokes >= MOST:
		ui.shout("Picked up", "%d is the most" % MOST, "steel", 1.5)
		_close(1.6)
		return
	var gap: float = at.distance_to(hole["cup"])
	if gap < 1.2:
		feel.crowd_for(-1)
		ui.shout("So close", "", "steel", 1.1)
	_ready_shot()


func _close(wait: float) -> void:
	var token := _token
	await get_tree().create_timer(wait).timeout
	if token != _token or not is_inside_tree():
		return
	over = true
	gesture.busy()
	tally_golf.emit(strokes, int(hole["par"]))
	ui.show_end_hole(strokes, int(hole["par"]), holed)


func _crowd(level: float) -> void:
	for stand in _stands:
		stand.react(level, 1.9)


# --- seeing it --------------------------------------------------------------

func _process(delta: float) -> void:
	gesture.advance(delta)
	if not rolling and not over and not holed:
		_show_aim()
	if not holed:
		look.position = Vector3(at.x, 0.0, at.y) + _draw_back()
	else:
		look.position.x = at.x
		look.position.z = at.y
	var v := Vector3(go.x, 0.0, go.y)
	if rolling and v.length() > 0.05:
		_turned = fposmod(_turned + v.length() * delta / R, TAU)
		_heading = v
	look.roll_basis = BowlScript.running_basis(_turned, _heading)
	look.present(v.length())
	feel.set_roll(clampf(v.length() / 11.0, 0.0, 1.0) if rolling else 0.0)
	if _flag != null:
		# The flag lifts out of the way, as somebody would for you.
		var near: bool = rolling and at.distance_to(hole["cup"]) < 2.2
		_flag.position.y = lerpf(_flag.position.y, 1.15 if near else 0.0, 1.0 - exp(-delta * 7.0))
	_move_camera(delta)


func _from_past(mill: float) -> bool:
	return not rolling or _from.y < mill


## Somewhere between the bowl and where it is going, so you see both.
func _ahead(part: float) -> Vector3:
	var cup: Vector2 = hole["cup"]
	return Vector3(at.x, 0.1, at.y).lerp(Vector3(cup.x * 0.45, 0.5, cup.y - 1.2), part)


## The bowl comes back with your finger, but never through a kerb.
func _draw_back() -> Vector3:
	if rolling or str(gesture.phase) != "pull":
		return Vector3.ZERO
	var back: Vector3 = -gesture.direct_aim.rotated(Vector3.UP, _turn()) * gesture.direct_power * 0.55
	for wall in walls:
		var spot := at + Vector2(back.x, back.z)
		if Geometry2D.get_closest_point_to_segment(spot, wall[0], wall[1]).distance_to(spot) < R:
			return Vector3.ZERO
	return back


func _show_aim() -> void:
	if str(gesture.phase) != "pull" or gesture.direct_power < 0.05:
		dash.clear()
		ui.power(0.0)
		return
	feel.aim(gesture.direct_power)
	ui.power(gesture.direct_power)
	var way: Vector3 = gesture.direct_aim.rotated(Vector3.UP, _turn())
	_heading = way
	var s := [at, Vector2(way.x, way.z) * lerpf(SPEED_LOW, SPEED_HIGH, gesture.direct_power)]
	var path := PackedVector3Array([Vector3(at.x, 0, at.y)])
	var run := 0.0
	for i in 1400:
		_step(s)
		if s[1] == Vector2.ZERO:
			break
		if i % 6 == 5:
			var spot := Vector3(s[0].x, 0.0, s[0].y)
			run += spot.distance_to(path[path.size() - 1])
			path.append(spot)
			if run > 5.0:
				break
	dash.lay(path, 0.42, 4.6, 0.045, 0.27, 0.012, 4.8)


func _move_camera(delta: float) -> void:
	var ball := Vector3(at.x, 0.0, at.y)
	var way := _facing()
	var eye := ball - way * 3.9 + Vector3(0, 1.95, 0)
	var aim := ball + way * 4.6 + Vector3(0, 0.30, 0)
	var ease := 3.4
	var mill := float(hole["mill"])
	if holed or over:
		var cup: Vector2 = hole["cup"]
		eye = Vector3(cup.x - 1.5, 3.0, cup.y + 4.6)
		aim = Vector3(cup.x + 0.15, 0.55 if not over else -0.75, cup.y)
		ease = 2.4
	elif rolling:
		if _from.y > mill and at.y < mill:
			if not _beyond:
				# Out of the back door, and the picture is already there.
				_beyond = true
				_eye = Vector3(-0.7, 3.35, mill - 0.5)
				_aim_at = _ahead(0.72)
			eye = Vector3(lerpf(-0.7, 0.9, clampf(at.x / 3.0, 0.0, 1.0)), 3.2, mill - 1.3)
			aim = _ahead(0.72 - 0.5 * clampf((mill - 2.0 - at.y) / 4.0, 0.0, 1.0))
			ease = 4.5
		elif _from.y > mill:
			var z := maxf(at.y, mill + 2.1)
			var side := at.x * (0.3 if go.y < 0.0 else 0.8)
			eye = Vector3(side, 1.9, z + 3.7)
			aim = Vector3(side, 0.75, z - 4.0)
		else:
			eye = ball - way * 3.7 + Vector3(0, 2.3, 0)
			aim = ball + way * 1.6
	elif _eye.distance_to(eye) > 7.0 and _beyond == false and _eye.z > mill and eye.z < mill:
		_eye = eye
		_aim_at = aim
	# Just past the windmill there is no room behind you, so look from above.
	if not (holed or over) and at.y < mill and _from_past(mill) and eye.z > mill - 0.95 and absf(eye.x) < 1.9:
		eye = Vector3(ball.x * 0.6, 3.6, mill - 0.95)
		aim = ball + way * 1.5
	var part := 1.0 - exp(-delta * ease)
	_eye = _eye.lerp(eye, part)
	_aim_at = _aim_at.lerp(aim, part)
	cam.look_at_from_position(_eye, _aim_at, Vector3.UP)


func _spark(where: Vector3, many: int, tint: Color) -> void:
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
	out.lifetime = 0.9
	out.direction = Vector3.UP
	out.spread = 60.0
	out.initial_velocity_min = 1.2
	out.initial_velocity_max = 5.2
	out.gravity = Vector3(0, -7, 0)
	add_child(out)
	out.position = where
	out.emitting = true
	get_tree().create_timer(1.8).timeout.connect(out.queue_free)


# --- the place --------------------------------------------------------------

func _build_air() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	var dusk := ProceduralSkyMaterial.new()
	dusk.sky_top_color = Color("#1A1250")
	dusk.sky_horizon_color = Color("#D9667A")
	dusk.sky_curve = 0.22
	dusk.ground_bottom_color = Color("#0A1020")
	dusk.ground_horizon_color = Color("#3A2048")
	dusk.sun_angle_max = 0.0
	env.sky = Sky.new()
	env.sky.sky_material = dusk
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.70, 0.66, 0.95)
	env.ambient_light_energy = 0.45
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.03
	env.glow_hdr_threshold = 0.95
	world.environment = env
	add_child(world)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-52, 28, 0)
	key.light_energy = 0.75
	key.light_color = Color(1.0, 0.93, 0.82)
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 24.0
	add_child(key)
	cam = Camera3D.new()
	cam.name = "Camera3D"
	cam.fov = 50.0
	cam.far = 90.0
	add_child(cam)
	cam.current = true
	var land := MeshInstance3D.new()
	var flat := PlaneMesh.new()
	flat.size = Vector2(90, 90)
	land.mesh = flat
	land.material_override = _turf(Color(0.035, 0.11, 0.045), Color(0.028, 0.09, 0.038), 1.1)
	land.position = Vector3(0, -0.14, -8)
	add_child(land)
	# The clubhouse, over the far kerb and again past the corner.
	_club(Vector3(0.5, 3.1, -27.0), 0.0, 15.0)
	_club(Vector3(22.0, 3.1, -12.0), -90.0, 15.0)
	var seats := PackedVector3Array()
	for k in range(2, -1, -1):
		for i in 15:
			seats.append(Vector3(-3.2 + 0.78 * float(i) + 0.3 * float(k % 2), 0.35 + 0.5 * float(k), -15.8 - 0.75 * float(k)))
	_crowd_bank(seats, 3, Vector3(2.4, 0.0, -16.6), Vector3(12.4, 1.0, 2.6))
	_box(self, Vector3(2.4, 0.15, -15.25), Vector3(12.4, 0.95, 0.10), _paint(Color(0.02, 0.04, 0.20), 0.8))
	_box(self, Vector3(2.4, 0.64, -15.25), Vector3(12.4, 0.05, 0.14), _paint(Color(1.0, 0.68, 0.22), 0.25, 0.85))
	seats = PackedVector3Array()
	for k in range(2, -1, -1):
		for i in 8:
			seats.append(Vector3(6.7 + 0.75 * float(k), 0.35 + 0.5 * float(k), -15.0 + 0.78 * float(i) + 0.3 * float(k % 2)))
	_crowd_bank(seats, 8, Vector3(7.5, 0.0, -12.3), Vector3(2.6, 1.0, 6.6))
	_box(self, Vector3(6.1, 0.15, -12.1), Vector3(0.10, 0.95, 6.4), _paint(Color(0.02, 0.04, 0.20), 0.8))
	_box(self, Vector3(6.1, 0.64, -12.1), Vector3(0.14, 0.05, 6.4), _paint(Color(1.0, 0.68, 0.22), 0.25, 0.85))
	_bushes()


func _club(where: Vector3, turn: float, wide: float) -> void:
	var node := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(wide, wide * 0.5)
	node.mesh = quad
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_texture = Kit.tex("match/clubhouse.webp")
	node.material_override = paint
	node.position = where
	node.rotation_degrees.y = turn
	add_child(node)


func _crowd_bank(seats: PackedVector3Array, seed_value: int, mid: Vector3, size: Vector3) -> void:
	_box(self, mid + Vector3(0, -0.2, 0), size, _paint(Color(0.02, 0.03, 0.14), 0.9))
	var bank = Bank.new()
	add_child(bank)
	bank.seat(seats, 0.95, seed_value)
	bank.light(Color(0.72, 0.66, 0.80), 0.10, Color(0.10, 0.06, 0.25))
	_stands.append(bank)


func _bushes() -> void:
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 0.9
	ball.radial_segments = 14
	ball.rings = 7
	ball.material = _paint(Color(0.035, 0.15, 0.05), 0.95)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var spots: Array = []
	for side in [-1.0, 1.0]:
		for i in 16:
			spots.append(Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(0.7, 1.35)), Vector3(side * rng.randf_range(2.3, 3.4), 0.05, 2.0 - float(i) * 0.82)))
	# Only the near side on the right, the rest is where the hole turns.
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = ball
	spots = spots.filter(func(t: Transform3D) -> bool: return t.origin.x < 0.0 or t.origin.z > -8.6)
	many.instance_count = spots.size()
	for i in spots.size():
		many.set_instance_transform(i, spots[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	add_child(node)
	# Lanterns on strings down both sides.
	var lamps: Array = []
	for side in [-1.0, 1.0]:
		for span in 3:
			var z0 := 1.5 - 4.0 * float(span)
			_box(self, Vector3(side * 1.95, 1.25, z0), Vector3(0.05, 2.6, 0.05), _paint(Color(0.05, 0.05, 0.16), 0.6))
			if span == 2:
				continue
			for i in 7:
				var t := (float(i) + 0.5) / 7.0
				lamps.append(Vector3(side * 1.95, 2.5 - 0.5 * sin(PI * t), z0 - 4.0 * t))
	_dots(lamps, 0.055, _glow(Color(1.0, 0.80, 0.45), 2.3))


func _dots(spots: Array, size: float, paint: Material) -> void:
	var bulb := SphereMesh.new()
	bulb.radius = size
	bulb.height = size * 2.0
	bulb.radial_segments = 10
	bulb.rings = 5
	bulb.material = paint
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = bulb
	many.instance_count = spots.size()
	for i in spots.size():
		many.set_instance_transform(i, Transform3D(Basis.IDENTITY, spots[i]))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _build_hole() -> void:
	var line := PackedVector2Array(hole["outline"])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var order := Geometry2D.triangulate_polygon(line)
	for i in range(0, order.size(), 3):
		var a := line[order[i]]
		var b := line[order[i + 1]]
		var c := line[order[i + 2]]
		if (b - a).cross(c - a) < 0.0:
			var swap := b
			b = c
			c = swap
		for p in [a, b, c]:
			st.add_vertex(Vector3(p.x, 0.0, p.y))
	var turf := MeshInstance3D.new()
	turf.mesh = st.commit()
	turf.material_override = _turf(Color(0.15, 0.36, 0.10), Color(0.09, 0.25, 0.065), 0.52)
	add_child(turf)
	var red := _paint(Color(0.62, 0.02, 0.05), 0.35)
	var white := _paint(Color(0.72, 0.71, 0.69), 0.5)
	var lamps: Array = []
	for i in line.size():
		var a := line[i]
		var b := line[(i + 1) % line.size()]
		var way := (b - a).normalized()
		# Out is to the left of the way round, and the kerb sits outside the line.
		var out := Vector2(way.y, -way.x)
		if Geometry2D.is_point_in_polygon((a + b) * 0.5 + out * 0.1, line):
			out = -out
		var long := a.distance_to(b)
		var count := maxi(1, int(round(long / 0.42)))
		var each := long / float(count)
		for n in count:
			var mid := a + way * each * (float(n) + 0.5) + out * 0.07
			var block := _box(self, Vector3(mid.x, 0.0, mid.y), Vector3(0.14, 0.24, each + (0.10 if n == 0 or n == count - 1 else 0.0)), red if n % 2 == 0 else white)
			block.rotation.y = atan2(way.x, way.y)
			if n % 2 == 0:
				lamps.append(Vector3(mid.x, 0.16, mid.y))
	_dots(lamps, 0.04, _glow(Color(1.0, 0.80, 0.42), 2.4))
	# The mat you bowl from.
	var tee: Vector2 = hole["tee"]
	_box(self, Vector3(tee.x, 0.004, tee.y), Vector3(0.85, 0.008, 0.62), _paint(Color(0.03, 0.06, 0.28), 0.7))


func _build_mill(z: float) -> void:
	var mill := Node3D.new()
	mill.position = Vector3(0, 0, z)
	mill.scale = Vector3(1.2, 1.2, 1.2)
	add_child(mill)
	var white := _paint(Color(0.72, 0.71, 0.69), 0.5)
	var navy := _paint(Color(0.03, 0.06, 0.28), 0.4)
	var red := _paint(Color(0.62, 0.02, 0.05), 0.35)
	var gold := _paint(Color(1.0, 0.68, 0.22), 0.25, 0.85)
	var dark := _paint(Color(0.01, 0.01, 0.03), 1.0)
	_cone(mill, 0.78, 0.50, 1.55, white, Vector3(0, 0.78, 0), 8)
	for y in [0.10, 0.98, 1.52]:
		_cone(mill, lerpf(0.81, 0.53, y / 1.55), lerpf(0.80, 0.52, y / 1.55), 0.07, navy, Vector3(0, y, 0), 8)
	_cone(mill, 0.62, 0.05, 0.50, red, Vector3(0, 1.80, 0), 8)
	var knob := SphereMesh.new()
	knob.radius = 0.07
	knob.height = 0.14
	_mesh(mill, knob, gold, Vector3(0, 2.08, 0))
	for face in [1.0, -1.0]:
		# A doorway you can bowl through, front and back.
		_box(mill, Vector3(0, 0.23, face * 0.60), Vector3(0.58, 0.46, 0.5), dark)
		_cone(mill, 0.29, 0.29, 0.5, dark, Vector3(0, 0.46, face * 0.60), 28).rotation_degrees.x = 90
		var arch := TorusMesh.new()
		arch.inner_radius = 0.28
		arch.outer_radius = 0.36
		_mesh(mill, arch, gold, Vector3(0, 0.46, face * 0.845)).rotation_degrees.x = 90
		_box(mill, Vector3(0, 0.23, face * 0.895), Vector3(0.60, 0.46, 0.02), dark)
		for side in [-1.0, 1.0]:
			_box(mill, Vector3(side * 0.32, 0.23, face * 0.88), Vector3(0.08, 0.48, 0.08), gold)
			_box(mill, Vector3(side * 0.24, 1.24, face * 0.53), Vector3(0.15, 0.20, 0.03), _glow(Color(1.0, 0.72, 0.28), 1.6))
	# Garden walls either side, so the door is the only way through.
	var brick := _paint(Color(0.34, 0.10, 0.07), 0.9)
	var cap := _paint(Color(0.62, 0.60, 0.57), 0.7)
	var petals := [Color(0.95, 0.25, 0.40), Color(1.0, 0.72, 0.15), Color(0.85, 0.85, 0.95)]
	for face in [1.0, -1.0]:
		for side in [-1.0, 1.0]:
			_box(self, Vector3(side * 0.86, 0.15, z + face * (MILL_DEEP - 0.09)), Vector3(0.88, 0.34, 0.18), brick)
			_box(self, Vector3(side * 0.86, 0.34, z + face * (MILL_DEEP - 0.09)), Vector3(0.92, 0.05, 0.24), cap)
			for i in 9:
				var spot := Vector3(side * (0.98 + 0.28 * float(i % 3) * 0.55), 0.42 + 0.05 * float(i % 2), z + face * (MILL_DEEP - 0.26 - 0.06 * float(i / 3)))
				_dots([spot], 0.055, _paint(petals[i % 3], 0.7))
	_hub = Node3D.new()
	_hub.position = Vector3(0, HUB_Y, z + MILL_DEEP + 0.16)
	add_child(_hub)
	_cone(self, 0.05, 0.05, 0.60, gold, Vector3(0, HUB_Y, z + MILL_DEEP - 0.14), 12).rotation_degrees.x = 90
	_cone(_hub, 0.12, 0.12, 0.16, gold, Vector3.ZERO, 24).rotation_degrees.x = 90
	for k in 4:
		var arm := Node3D.new()
		arm.rotation.z = PI * 0.5 * float(k)
		_hub.add_child(arm)
		_box(arm, Vector3(0, SAIL * 0.5, 0.02), Vector3(0.05, SAIL, 0.035), gold)
		_box(arm, Vector3(0.15, SAIL * 0.62, 0.0), Vector3(0.28, SAIL * 0.72, 0.02), red if k % 2 == 0 else white)
		for j in 5:
			_box(arm, Vector3(0.15, SAIL * (0.27 + 0.175 * float(j)), 0.008), Vector3(0.30, 0.024, 0.032), gold)


func _build_cup() -> void:
	var cup: Vector2 = hole["cup"]
	var spot := Vector3(cup.x, 0.0, cup.y)
	_cone(self, CUP + 0.05, CUP + 0.05, 0.012, _paint(Color(1.0, 0.68, 0.22), 0.25, 0.85), spot + Vector3(0, 0.003, 0), 40)
	_cone(self, CUP, CUP, 0.014, _paint(Color(0.004, 0.004, 0.01), 1.0), spot + Vector3(0, 0.005, 0), 40)
	_flag = Node3D.new()
	_flag.position = spot
	add_child(_flag)
	_cone(_flag, 0.018, 0.018, 1.5, _paint(Color(0.85, 0.85, 0.88), 0.25, 0.6), Vector3(0, 0.75, 0), 10)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var point := func(k: int, top: bool) -> Vector3:
		var t := float(k) / 14.0
		return Vector3(0.60 * t, 1.48 - 0.20 * t if top else 1.08 + 0.20 * t, 0.05 * sin(t * 7.0))
	for i in 14:
		for p in [point.call(i, true), point.call(i + 1, true), point.call(i + 1, false), point.call(i, true), point.call(i + 1, false), point.call(i, false)]:
			st.add_vertex(p)
	st.generate_normals()
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color(0.75, 0.02, 0.05)
	cloth.roughness = 0.6
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mesh(_flag, st.commit(), cloth, Vector3.ZERO)
	var lamp := OmniLight3D.new()
	lamp.position = spot + Vector3(-0.6, 1.9, 0.8)
	lamp.light_color = Color(1.0, 0.84, 0.58)
	lamp.light_energy = 1.1
	lamp.omni_range = 4.5
	add_child(lamp)


func _turf(a: Color, b: Color, stripe: float) -> ShaderMaterial:
	var grass := ShaderMaterial.new()
	grass.shader = preload("res://shaders/grass.gdshader")
	grass.set_shader_parameter("noise_tex", preload("res://assets/premium/match/noise.png"))
	grass.set_shader_parameter("stripe_a", a)
	grass.set_shader_parameter("stripe_b", b)
	grass.set_shader_parameter("stripe_width", stripe)
	grass.set_shader_parameter("half_width", 40.0)
	grass.set_shader_parameter("depth_fade", 0.05)
	return grass


func _mesh(parent: Node, mesh: Mesh, paint: Material, where: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = paint
	node.position = where
	parent.add_child(node)
	return node


func _box(parent: Node, where: Vector3, size: Vector3, paint: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _mesh(parent, mesh, paint, where)


func _cone(parent: Node, low: float, high: float, tall: float, paint: Material, where: Vector3, sides: int) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = low
	mesh.top_radius = high
	mesh.height = tall
	mesh.radial_segments = sides
	var node := _mesh(parent, mesh, paint, where)
	if sides == 8:
		node.rotation_degrees.y = 22.5
	return node


func _paint(tint: Color, rough: float, metal: float = 0.0) -> StandardMaterial3D:
	var key := [tint, rough, metal]
	if _bits.has(key):
		return _bits[key]
	var out := StandardMaterial3D.new()
	out.albedo_color = tint
	out.roughness = rough
	out.metallic = metal
	if tint.get_luminance() < 0.05 and metal == 0.0:
		out.metallic_specular = 0.0
	_bits[key] = out
	return out


func _glow(tint: Color, much: float) -> StandardMaterial3D:
	var key := [tint, much]
	if _bits.has(key):
		return _bits[key]
	var out := StandardMaterial3D.new()
	out.albedo_color = tint
	out.emission_enabled = true
	out.emission = tint
	out.emission_energy_multiplier = much
	_bits[key] = out
	return out
