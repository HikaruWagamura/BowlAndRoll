class_name RangeGreen
extends Node3D

## The Range as you see it: a wide green climbing away under floodlights,
## packed banks down both sides, and lit targets set into the grass.

const Layout := preload("res://scripts/range_layout.gd")
const Bank := preload("res://scripts/premium/crowd_bank.gd")
const Pace := preload("res://scripts/premium/pace.gd")
const FACE := preload("res://assets/fonts/Inter-Black.otf")
const TARGET := preload("res://shaders/range_target.gdshader")
const GLOW := preload("res://shaders/range_glow.gdshader")
const WATER := preload("res://shaders/range_water.gdshader")
const NEON := preload("res://shaders/range_neon.gdshader")
const SAND := preload("res://shaders/range_sand.gdshader")
const NOISE := preload("res://assets/premium/match/noise.png")
const ART := "res://assets/premium/match/"
const SPOKES := 60
const ROWS := 4
const RISE := 0.50
const DEEP := 0.80

const EYE_UP := 2.40
const EYE_BACK := 3.70
const EYE_FOV := 60.0

var course: Dictionary = {}
var tee := Vector3(0.0, 0.0, -3.2)
var LENGTH := 78.0
var HALF_WIDTH := 20.0
var NEAR_Z := 6.0
var FAR_Z := -78.0
var chase := true
var pose_lock := false
var drop_fast := false
var water_spots: Array = []
var sand_spots: Array = []
var tree_spots: Array = []
var targets: Array = []
var gates: Array = []
## Which way you are pointing it, so the lens can look there with you.
var aim_side := 0.0

var _camera: Camera3D
var _nodes: Array = []
var _paints: Array = []
var _flash := PackedFloat32Array()
var _gate_paints: Array = []
var _gate_flash := PackedFloat32Array()
var _bank
var _clock := 0.0
var _cam_pos := Vector3.ZERO
var _cam_look := Vector3.ZERO
var _cam_fov := EYE_FOV
var _cam_ready := false
var _shot_pos := Vector3.ZERO
var _shot_vel := Vector3.ZERO
var _shot_live := false
var _aiming := false
var _mat := Vector3.ZERO
var _head := Vector3.ZERO
var _head_hold := false
var _intro := 0.0
var _room := 1.6
var _solid := SurfaceTool.new()
var _light := SurfaceTool.new()
var _side := 0.0


func setup_course(next: Dictionary) -> void:
	course = next
	tee = next["tee"]
	LENGTH = float(next["length"])
	HALF_WIDTH = float(next["half"])
	NEAR_Z = float(next.get("near", 6.0))
	FAR_Z = -LENGTH
	targets = next["targets"]
	gates = next["gates"]
	water_spots = next["waters"]
	sand_spots = next["sands"]
	_mat = tee
	_shot_pos = tee


func height_at(_x: float, z: float) -> float:
	return Layout.lift(z)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for tool in [_solid, _light]:
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_build_sky()
	_build_camera()
	_build_grass()
	_build_lines()
	_build_banks()
	_build_far_end()
	_build_floodlights()
	_build_tee()
	for i in targets.size():
		_build_target(i)
	for gate in gates:
		_build_gate(gate)
	for pond in water_spots:
		_build_pond(pond)
	for trap in sand_spots:
		_build_trap(trap)
	# Everything plain goes up in one piece, and so does all the light.
	var flat := _plain(Color.WHITE)
	flat.vertex_color_use_as_albedo = true
	flat.vertex_color_is_srgb = true
	_mesh(_solid.commit(), flat)
	var shine := ShaderMaterial.new()
	shine.shader = GLOW
	_mesh(_light.commit(), shine)
	Pace.watch(self)


func view_camera() -> Camera3D:
	return _camera


# ---- What the game tells it -------------------------------------------------

func note_delivery(pos: Vector3, vel: Vector3, live: bool, mat: Vector3, head_at: Vector3, aiming: bool = false) -> void:
	_shot_pos = pos
	_shot_vel = vel
	_shot_live = live
	_mat = mat
	_aiming = aiming
	if not _head_hold:
		_head = head_at


## room is how wide the thing it stopped on is, so all of it is in shot.
func focus_rest(at: Vector3, room: float = 1.6) -> void:
	_room = room
	_head = at
	_head_hold = true


func release_head() -> void:
	_head_hold = false


func reset_view() -> void:
	_head_hold = false
	_shot_live = false
	_aiming = false
	_cam_ready = false
	drop_fast = false
	_mat = tee
	_head = tee
	_shot_pos = tee


## Fly in over the whole Range once, so you see what you are playing for.
func fly_in(secs: float) -> void:
	_intro = secs
	_cam_ready = false


func skip_fly() -> void:
	if _intro > 0.0:
		_intro = 0.0
		drop_fast = true


func flying() -> bool:
	return _intro > 0.0


func light_up(index: int) -> void:
	if index >= 0 and index < _flash.size():
		_flash[index] = 1.0


func light_gate(index: int) -> void:
	if index >= 0 and index < _gate_flash.size():
		_gate_flash[index] = 1.0


func cheer(level: float, secs: float = 1.8) -> void:
	if _bank != null:
		_bank.react(level, secs)


## Where the sign for this target floats.
func sign_at(index: int) -> Vector3:
	var at: Vector3 = targets[index]["pos"]
	var out := at.z - float(targets[index]["radius"]) * 0.75
	return Vector3(at.x, Layout.lift(out) + 0.55, out)


func gate_sign(index: int) -> Vector3:
	var at: Vector3 = gates[index]["pos"]
	return Vector3(at.x, Layout.lift(at.z) + float(gates[index]["half"]) + 1.0, at.z)


# ---- Each frame -------------------------------------------------------------

func _process(delta: float) -> void:
	_clock += delta
	for i in targets.size():
		var target: Dictionary = targets[i]
		if target.has("sweep"):
			var home: Vector3 = target["home"]
			var x := home.x + sin(_clock * float(target["pace"])) * float(target["sweep"])
			target["pos"] = Vector3(x, 0.0, home.z)
			_nodes[i].position.x = x
		if _flash[i] > 0.0:
			_flash[i] = maxf(0.0, _flash[i] - delta * 0.62)
			_paints[i].set_shader_parameter("flash", _flash[i])
	for i in _gate_flash.size():
		if _gate_flash[i] > 0.0:
			_gate_flash[i] = maxf(0.0, _gate_flash[i] - delta * 1.1)
			_gate_paints[i].set_shader_parameter("flash", _gate_flash[i])
	_move_lens(delta)


func _idle_eye() -> Array:
	# The lens leans the way you point, and only half as far, so the bowl
	# never runs away from your thumb.
	var out := Vector3(-sin(_side), 0.0, cos(_side))
	var at := Vector3(_mat.x * 0.6, 0.0, _mat.z)
	var eye := at + out * EYE_BACK + Vector3(0.0, EYE_UP, 0.0)
	var look := at - out * 15.0 + Vector3(0.0, -2.35, 0.0)
	return [eye, look]


func _move_lens(delta: float) -> void:
	if _camera == null or pose_lock:
		return
	_side = lerp_angle(_side, clampf(aim_side, -0.7, 0.7) * 0.5 if _aiming else 0.0, 1.0 - exp(-delta * 5.0))
	var stand := _idle_eye()
	var goal_pos: Vector3 = stand[0]
	var goal_look: Vector3 = stand[1]
	var goal_fov := EYE_FOV
	var response := 4.6
	if not chase:
		goal_pos = Vector3(0.0, 62.0, FAR_Z * 0.24)
		goal_look = Vector3(0.0, 0.0, FAR_Z * 0.465)
		goal_fov = 69.0
		response = 4.0
	elif _head_hold:
		var h := Layout.lift(_head.z)
		goal_pos = Vector3(_head.x * 0.92, h + 3.3 + _room * 0.55, _head.z + 5.0 + _room)
		goal_look = Vector3(_head.x, h + 0.1, _head.z - 0.8)
		goal_fov = 50.0
		response = 3.0
	elif _shot_live:
		var h := Layout.lift(_shot_pos.z)
		# Close behind while it is quick, up and over as it dies.
		var quick := clampf(_shot_vel.length() / 16.0, 0.0, 1.0)
		goal_pos = Vector3(_shot_pos.x * 0.90, h + lerpf(3.2, 2.1, quick), _shot_pos.z + lerpf(5.6, 5.0, quick))
		goal_look = Vector3(_shot_pos.x, Layout.lift(_shot_pos.z - 9.0) * 0.6 + h * 0.4 + 0.2, _shot_pos.z - 5.0)
		goal_fov = lerpf(50.0, 60.0, quick)
		response = 5.2
	if _intro > 0.0:
		_intro -= delta
		var t := clampf(1.0 - _intro / 3.0, 0.0, 1.0)
		t = t * t * (3.0 - 2.0 * t)
		var from := Vector3(9.0, 9.5, FAR_Z + 26.0)
		var mid := Vector3(-7.0, 11.0, -24.0)
		var a := from.lerp(mid, t)
		var b := mid.lerp(goal_pos, t)
		_cam_pos = a.lerp(b, t)
		_cam_look = Vector3(0.0, Layout.lift(-66.0), -68.0).lerp(goal_look, t * t)
		_cam_fov = lerpf(58.0, goal_fov, t)
		_cam_ready = true
		_aim_lens()
		return
	if drop_fast and not _shot_live:
		response = 8.5
		if _cam_pos.distance_to(goal_pos) < 0.5:
			drop_fast = false
	if not _cam_ready:
		_cam_pos = goal_pos
		_cam_look = goal_look
		_cam_fov = goal_fov
		_cam_ready = true
	var blend := 1.0 - exp(-response * delta)
	_cam_pos = _cam_pos.lerp(goal_pos, blend)
	_cam_look = _cam_look.lerp(goal_look, blend)
	_cam_fov = lerpf(_cam_fov, goal_fov, blend)
	_aim_lens()


func _aim_lens() -> void:
	_camera.position = _cam_pos
	_camera.fov = _cam_fov
	var toward := _cam_look - _cam_pos
	if toward.length() > 0.5 and absf(toward.normalized().dot(Vector3.UP)) < 0.99:
		_camera.look_at(_cam_look, Vector3.UP)


# ---- Sky, light and ground --------------------------------------------------

func _build_sky() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var paint := ProceduralSkyMaterial.new()
	paint.sky_top_color = Color("#060B2A")
	paint.sky_horizon_color = Color("#232A74")
	paint.sky_curve = 0.20
	paint.ground_bottom_color = Color("#070C26")
	paint.ground_horizon_color = Color("#232A74")
	paint.sun_angle_max = 0.0
	sky.sky_material = paint
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#A9BEFF")
	env.ambient_light_energy = 0.62
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	# The same last step as the lawn. Some phones keep the lawn's final
	# picture on screen when the next game skips this step.
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.02
	env.adjustment_saturation = 1.0
	env.fog_enabled = false
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var key := DirectionalLight3D.new()
	key.light_color = Color("#FFF4E2")
	key.light_energy = 1.05
	key.shadow_enabled = false
	key.look_at_from_position(Vector3.ZERO, Vector3(0.35, -1.1, -0.45), Vector3.UP)
	add_child(key)
	var fill := DirectionalLight3D.new()
	fill.light_color = Color("#7FA0FF")
	fill.light_energy = 0.40
	fill.shadow_enabled = false
	fill.look_at_from_position(Vector3.ZERO, Vector3(-0.5, -0.8, 0.3), Vector3.UP)
	add_child(fill)


func _build_camera() -> void:
	_camera = Camera3D.new()
	_camera.name = "GameCamera"
	_camera.fov = EYE_FOV
	_camera.near = 0.08
	_camera.far = 300.0
	_camera.current = true
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_camera)


func _build_grass() -> void:
	var green := ShaderMaterial.new()
	green.shader = load("res://shaders/grass.gdshader")
	green.set_shader_parameter("noise_tex", NOISE)
	green.set_shader_parameter("grass_tex", load("res://assets/grass/lawn_cut.jpg"))
	green.set_shader_parameter("use_grass_tex", true)
	green.set_shader_parameter("grass_tex_scale", 1.7)
	green.set_shader_parameter("stripe_a", Color(0.26, 0.66, 0.24))
	green.set_shader_parameter("stripe_b", Color(0.15, 0.50, 0.20))
	green.set_shader_parameter("stripe_width", 2.5)
	green.set_shader_parameter("half_width", HALF_WIDTH)
	green.set_shader_parameter("depth_fade", 0.10)
	green.set_shader_parameter("tone", 0.56)
	_strip(-HALF_WIDTH - 1.0, HALF_WIDTH + 1.0, 0.0, 0.0, green, NEAR_Z + 4.0)


## A sheet that follows the climb of the green, from one x to another. A colour
## joins the one big mesh. A material gets a mesh of its own.
func _strip(x0: float, x1: float, y0: float, y1: float, paint: Variant, from_z: float = 6.0) -> void:
	if paint is Material:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		_lay_strip(tool, x0, x1, y0, y1, from_z)
		_mesh(tool.commit(), paint)
		return
	_solid.set_color(paint)
	_lay_strip(_solid, x0, x1, y0, y1, from_z)


func _lay_strip(tool: SurfaceTool, x0: float, x1: float, y0: float, y1: float, from_z: float) -> void:
	var steps := 42
	for i in steps:
		var za := lerpf(from_z, FAR_Z, float(i) / steps)
		var zb := lerpf(from_z, FAR_Z, float(i + 1) / steps)
		var ha := Layout.lift(za)
		var hb := Layout.lift(zb)
		var p: Array[Vector3] = [Vector3(x0, ha + y0, za), Vector3(x1, ha + y1, za), Vector3(x0, hb + y0, zb), Vector3(x1, hb + y1, zb)]
		for k in [0, 2, 1, 1, 2, 3]:
			tool.set_normal(Vector3.UP)
			tool.set_uv(Vector2(float(k % 2), 0.0))
			tool.add_vertex(p[k])


func _mesh(shape: Mesh, paint: Material, at := Vector3.ZERO) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.mesh = shape
	made.material_override = paint
	made.position = at
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(made)
	return made


static func _plain(color: Color, see_through: bool = false) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = color
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.disable_fog = true
	if see_through:
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return paint


## White arcs every twenty metres, so you can feel how big it is.
func _build_lines() -> void:
	var white := _plain(Color(0.92, 0.97, 0.90, 0.34), true)
	for out in [20, 40, 60]:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var steps := 48
		var half := asin(minf(0.99, HALF_WIDTH / float(out)))
		for i in steps:
			var p: Array = []
			for k in 2:
				var a := lerpf(-half, half, float(i + k) / steps)
				for r in [float(out) - 0.05, float(out) + 0.05]:
					var z: float = tee.z - cos(a) * r
					p.append(Vector3(clampf(sin(a) * r, -HALF_WIDTH, HALF_WIDTH), Layout.lift(z) + 0.022, z))
			for k in [0, 1, 2, 2, 1, 3]:
				tool.add_vertex(p[k])
		_mesh(tool.commit(), white)
		for side in [-1.0, 1.0]:
			var z := _mark_z(float(out))
			_word("%d m" % out, Vector3(side * (HALF_WIDTH + 0.96), Layout.lift(z) + 0.42, z), -side * PI * 0.5, 0.62, Color("#FFFFFF"))


func _word(line: String, at: Vector3, turn: float, tall: float, tint: Color = Color("#FFE7B0")) -> void:
	var made := Label3D.new()
	made.text = line
	made.font = FACE
	made.font_size = 96
	made.pixel_size = tall / 96.0
	made.outline_size = 0
	made.modulate = tint
	made.double_sided = false
	made.position = at
	made.rotation.y = turn
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(made)


# ---- The arena --------------------------------------------------------------

func _glow(tint: Color, power: float) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = GLOW
	paint.set_shader_parameter("tint", tint)
	paint.set_shader_parameter("power", power)
	return paint


## Light of this colour, ready for the one big sheet of light.
static func _lit(tint: Color, power: float) -> Color:
	var c := tint.srgb_to_linear()
	return Color(minf(c.r * power, 1.0), minf(c.g * power, 1.0), minf(c.b * power, 1.0))


func _shed(shape: ArrayMesh, at: Vector3, tint: Color, power: float) -> void:
	var tell := shape.surface_get_arrays(0)
	var spots: PackedVector3Array = tell[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = tell[Mesh.ARRAY_TEX_UV]
	var order: PackedInt32Array = tell[Mesh.ARRAY_INDEX]
	_light.set_color(_lit(tint, power))
	for i in order:
		_light.set_normal(Vector3.UP)
		_light.set_uv(uvs[i])
		_light.add_vertex(spots[i] + at)


func _build_banks() -> void:
	var navy := Color("#14245E")
	var cap := Color("#E7B457")
	var lamp := Color("#FFE3A0")
	var step := Color("#0C1434")
	var wall := HALF_WIDTH + 1.0
	for side in [-1.0, 1.0]:
		_strip(side * wall, side * wall + side * 0.01, 0.0, 1.0, navy)
		_strip(side * (wall - 0.03), side * (wall - 0.02), 0.78, 0.88, lamp)
		_strip(side * (wall - 0.08), side * (wall + 0.16), 1.02, 1.02, cap)
		_light.set_color(_lit(Color("#FFB45A"), 0.34))
		_lay_strip(_light, side * (wall - 0.02), side * (wall - 3.2), 0.020, 0.020, 6.0)
		for r in ROWS:
			var x := wall + 0.16 + float(r) * DEEP
			var y := 0.62 + float(r) * RISE
			_strip(side * x, side * (x + 0.01), y - RISE, y, step)
			_strip(side * x, side * (x + DEEP), y, y, Color("#16224F"))
		var z := -7.0
		while z > FAR_Z + 4.0:
			if _clear_wall(z):
				_word("BOWL & ROLL", Vector3(side * (wall - 0.04), Layout.lift(z) + 0.42, z), -side * PI * 0.5, 0.42)
			z -= 9.5
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var seats: Array = []
	var back := FAR_Z - 0.3
	for r in ROWS + 2:
		var x := -wall - 2.4
		while x < wall + 2.4:
			seats.append(Vector3(x + rng.randf_range(-0.1, 0.1), Layout.lift(FAR_Z) + 1.3 + float(r) * RISE, back - 0.5 - float(r) * DEEP))
			x += 0.80
	for side in [-1.0, 1.0]:
		for r in ROWS:
			var z := FAR_Z + 0.5 + float(r % 2) * 0.5
			while z < -7.0:
				if rng.randf() > 0.06:
					seats.append(Vector3(side * (wall + 0.5 + float(r) * DEEP), Layout.lift(z) + 0.62 + float(r) * RISE, z + rng.randf_range(-0.12, 0.12)))
				z += 1.0
	seats.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.z - absf(a.x) * 0.2 < b.z - absf(b.x) * 0.2)
	_bank = Bank.new()
	add_child(_bank)
	_bank.seat(PackedVector3Array(seats), 0.98, 9)
	_bank.light(Color(0.62, 0.62, 0.84))


func _mark_z(out: float) -> float:
	return tee.z - sqrt(maxf(out * out - HALF_WIDTH * HALF_WIDTH, 4.0))


func _clear_wall(z: float) -> bool:
	for out in [20.0, 40.0, 60.0]:
		if absf(z - _mark_z(out)) < 3.4:
			return false
	return true


func _build_far_end() -> void:
	var base := Layout.lift(FAR_Z)
	var wall := HALF_WIDTH + 1.0
	_slab(Vector3(0.0, base + 0.55, FAR_Z), Vector3(wall * 2.0, 1.1, 0.2), Color("#14245E"))
	_slab(Vector3(0.0, base + 1.13, FAR_Z), Vector3(wall * 2.0, 0.08, 0.3), Color("#E7B457"))
	_slab(Vector3(0.0, base + 0.86, FAR_Z + 0.12), Vector3(wall * 2.0, 0.09, 0.02), Color("#FFE3A0"))
	for r in ROWS + 2:
		_slab(Vector3(0.0, base + 1.0 + float(r) * RISE, FAR_Z - 0.8 - float(r) * DEEP), Vector3(wall * 2.0 + 8.0, RISE, DEEP), Color("#101A42"))
	# The sky glows a little over the far stand, as it does over any ground.
	_light.set_color(_lit(Color("#5A48FF"), 0.34))
	for i in SPOKES:
		for k in [-1, i, i + 1]:
			var a := TAU * float(k) / SPOKES
			var out := Vector3.ZERO if k < 0 else Vector3(cos(a) * 52.0, sin(a) * 24.0, 0.0)
			_light.set_normal(Vector3.UP)
			_light.set_uv(Vector2(0.0 if k < 0 else 1.0, 0.0))
			_light.add_vertex(Vector3(0.0, base + 6.0, FAR_Z - 12.0) + out)
	# The big board over the far stand.
	var up := base + 7.4
	var at := FAR_Z - 6.6
	_slab(Vector3(0.0, up, at), Vector3(19.0, 3.6, 0.4), Color("#E7B457"))
	_slab(Vector3(0.0, up, at + 0.12), Vector3(18.6, 3.2, 0.4), Color("#0E1B52"))
	_word("THE RANGE", Vector3(0.0, up + 0.05, at + 0.36), 0.0, 2.1, Color("#FFD765"))
	for side in [-1.0, 1.0]:
		_slab(Vector3(side * 7.4, up - 4.0, at - 0.1), Vector3(0.45, 5.0, 0.3), Color("#0C1434"))


func _slab(at: Vector3, size: Vector3, tint: Color) -> void:
	var block := BoxMesh.new()
	block.size = size
	var tell := block.get_mesh_arrays()
	var spots: PackedVector3Array = tell[Mesh.ARRAY_VERTEX]
	var order: PackedInt32Array = tell[Mesh.ARRAY_INDEX]
	_solid.set_color(tint)
	for i in order:
		_solid.set_normal(Vector3.UP)
		_solid.set_uv(Vector2.ZERO)
		_solid.add_vertex(spots[i] + at)


func _build_floodlights() -> void:
	var steel := Color("#141F4C")
	var lamp := _plain(Color("#FFFFFF"))
	var lamps: Array[Vector3] = []
	var glare: Array[Vector3] = []
	for side in [-1.0, 1.0]:
		for z in [-26.0, -52.0, -79.0]:
			var foot := Layout.lift(z)
			var x: float = side * (HALF_WIDTH + 5.2)
			_slab(Vector3(x, foot + 5.6, z), Vector3(0.34, 11.2, 0.34), steel)
			_slab(Vector3(x, foot + 11.9, z - 0.15), Vector3(3.6, 2.0, 0.2), steel)
			for i in 4:
				for j in 2:
					lamps.append(Vector3(x + (float(i) - 1.5) * 0.82, foot + 11.5 + float(j) * 0.86, z))
			glare.append(Vector3(x, foot + 11.9, z + 0.3))
			var pool := Vector3(side * 11.0, 0.0, z + 7.0)
			_shed(_sheet("circle", 11.0, pool, [[0.0, 0.016, 0.0], [0.5, 0.016, 0.5], [1.0, 0.016, 1.0]]), pool, Color("#FFF0C8"), 0.13)
	var bulb := SphereMesh.new()
	bulb.radius = 0.34
	bulb.height = 0.68
	bulb.radial_segments = 10
	bulb.rings = 5
	_many(bulb, lamps, lamp)
	_many(_card(11.0), glare, _spark(Color(0.62, 0.74, 1.0, 0.85)))
	var strings: Array[Vector3] = []
	for z in [-34.0, -58.0]:
		for i in 34:
			var t := float(i) / 33.0
			strings.append(Vector3(lerpf(-HALF_WIDTH - 5.0, HALF_WIDTH + 5.0, t), Layout.lift(z) + 10.6 - sin(t * PI) * 2.6, z))
	_many(_card(0.95), strings, _spark(Color(1.0, 0.80, 0.46)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var stars: Array[Vector3] = []
	for i in 90:
		stars.append(Vector3(rng.randf_range(-95.0, 95.0), rng.randf_range(26.0, 105.0), -190.0))
	_many(_card(1.1), stars, _spark(Color(0.70, 0.78, 1.0, 0.55)))


func _card(side: float) -> QuadMesh:
	var card := QuadMesh.new()
	card.size = Vector2(side, side)
	return card


func _spark(tint: Color) -> StandardMaterial3D:
	var paint := _plain(tint, true)
	paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	paint.albedo_texture = load(ART + "spark.webp")
	return paint


func _many(shape: Mesh, spots: Array[Vector3], paint: Material) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = shape
	many.instance_count = spots.size()
	for i in spots.size():
		many.set_instance_transform(i, Transform3D(Basis.IDENTITY, spots[i]))
	var made := MultiMeshInstance3D.new()
	made.multimesh = many
	made.material_override = paint
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(made)


func _build_tee() -> void:
	var ring := _sheet("circle", 0.62, tee, [[0.86, 0.020, 0.86], [1.0, 0.020, 1.0]])
	_mesh(ring, _plain(Color(0.95, 0.97, 1.0, 0.75), true), tee)
	_shed(_sheet("circle", 0.62, tee, [[1.0, 0.018, 0.0], [2.0, 0.018, 1.0]]), tee, Color("#6FA0FF"), 0.30)


# ---- Targets ----------------------------------------------------------------

## A round sheet laid on the climbing grass. Each band is how far out, how
## high, and what the shader is told.
func _sheet(shape: String, radius: float, at: Vector3, bands: Array) -> ArrayMesh:
	var spots := PackedVector3Array()
	var leans := PackedVector3Array()
	var uvs := PackedVector2Array()
	var order := PackedInt32Array()
	for b in bands.size():
		for i in SPOKES + 1:
			var a := TAU * float(i) / SPOKES
			var r := radius * Layout.edge(shape, a) * float(bands[b][0])
			var z := sin(a) * r
			spots.append(Vector3(cos(a) * r, Layout.lift(at.z + z) + float(bands[b][1]), z))
			var tilt := 0.0
			if b > 0 or b < bands.size() - 1:
				var p: Array = bands[maxi(b - 1, 0)]
				var q: Array = bands[mini(b + 1, bands.size() - 1)]
				tilt = (float(q[1]) - float(p[1])) / maxf((float(q[0]) - float(p[0])) * radius, 0.01)
			leans.append(Vector3(-cos(a) * tilt, 1.0, -sin(a) * tilt).normalized())
			uvs.append(Vector2(float(bands[b][2]), float(i) / SPOKES))
	for b in bands.size() - 1:
		for i in SPOKES:
			var p := b * (SPOKES + 1) + i
			var q := p + SPOKES + 1
			order.append_array(PackedInt32Array([p, q, p + 1, p + 1, q, q + 1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = spots
	arrays[Mesh.ARRAY_NORMAL] = leans
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = order
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return made


func _build_target(index: int) -> void:
	var target: Dictionary = targets[index]
	var at: Vector3 = target["pos"]
	var radius := float(target["radius"])
	var shape := str(target["shape"])
	var tint: Color = target["color"]
	var holder := Node3D.new()
	holder.position = at
	add_child(holder)
	var paint := ShaderMaterial.new()
	paint.shader = TARGET
	paint.set_shader_parameter("paint", Color("#F58F0A") if str(target["kind"]) == "super" else tint)
	paint.set_shader_parameter("bull", Layout.BULL if int(target["gold"]) > 0 else 0.34)
	paint.set_shader_parameter("chase", 1.0 if absf(float(target["gold"])) >= 400.0 else 0.35)
	var face := _mesh(_sheet(shape, radius, at, [[0.0, 0.034, 0.0], [0.34, 0.034, 0.34], [0.80, 0.036, 0.80], [0.90, 0.050, 0.90], [0.94, 0.105, 0.94], [0.99, 0.085, 0.985], [1.03, 0.0, 1.0]]), paint)
	remove_child(face)
	holder.add_child(face)
	# Warm light turns lemon on green grass, so gold throws a redder one.
	var throw := Color("#FF7A18") if tint.r > 0.9 and tint.g > 0.5 else tint
	var halo := _sheet(shape, radius, at, [[1.0, 0.026, 0.0], [1.35, 0.026, 0.45], [1.9, 0.026, 1.0]])
	if target.has("sweep"):
		var ring := _mesh(halo, _glow(throw, 0.50))
		remove_child(ring)
		holder.add_child(ring)
	else:
		_shed(halo, at, throw, 0.55)
	_nodes.append(holder)
	_paints.append(paint)
	_flash.append(0.0)


## A neon arch. Roll under it and the bowl is worth more.
func _build_gate(gate: Dictionary) -> void:
	var at: Vector3 = gate["pos"]
	var half := float(gate["half"])
	var base := Layout.lift(at.z)
	var tint: Color = gate["color"]
	var path: Array[Vector3] = [Vector3(-half, 0.0, 0.0), Vector3(-half, 0.45, 0.0)]
	for i in 21:
		var a := PI - PI * float(i) / 20.0
		path.append(Vector3(cos(a) * half, 0.45 + sin(a) * half * 0.86, 0.0))
	path.append(Vector3(half, 0.0, 0.0))
	var lit := ShaderMaterial.new()
	lit.shader = NEON
	lit.set_shader_parameter("tint", tint)
	var foot := at + Vector3(0.0, base, 0.0)
	_mesh(_tube(path, 0.085), lit, foot)
	# The glow in the air is a ribbon each side of the tube, fading out.
	_light.set_color(_lit(tint, 0.62))
	for i in path.size() - 1:
		for side in [-1.0, 1.0]:
			var p: Array[Vector3] = []
			for k in [i, i + 1]:
				var way := (path[mini(k + 1, path.size() - 1)] - path[maxi(k - 1, 0)]).normalized()
				var across := way.cross(Vector3.BACK).normalized()
				p.append(path[k])
				p.append(path[k] + across * float(side) * 0.46)
			for k in [0, 1, 2, 2, 1, 3]:
				_light.set_normal(Vector3.UP)
				_light.set_uv(Vector2(float(k % 2), 0.0))
				_light.add_vertex(foot + p[k] + Vector3(0.0, 0.0, -0.02))
	# It stands on two navy blocks with a gold band.
	for side in [-1.0, 1.0]:
		var block := foot + Vector3(side * half, 0.0, 0.0)
		_slab(block + Vector3(0.0, 0.13, 0.0), Vector3(0.50, 0.26, 0.50), Color("#1B2F7C"))
		_slab(block + Vector3(0.0, 0.285, 0.0), Vector3(0.54, 0.05, 0.54), Color("#E7B457"))
		_slab(block + Vector3(0.0, 0.13, 0.252), Vector3(0.50, 0.26, 0.01), Color("#14245E"))
	_shed(_sheet("circle", half, at, [[0.0, 0.024, 0.15], [1.6, 0.024, 1.0]]), at, tint, 0.45)
	_gate_paints.append(lit)
	_gate_flash.append(0.0)


func _tube(path: Array[Vector3], thick: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 8
	var rings: Array = []
	for i in path.size():
		var way := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		var across := way.cross(Vector3.BACK).normalized()
		var ring: Array = []
		for k in sides + 1:
			var a := TAU * float(k) / sides
			var lean: Vector3 = across * cos(a) + Vector3.BACK * sin(a)
			ring.append([path[i] + lean * thick, lean])
		rings.append(ring)
	for i in rings.size() - 1:
		for k in sides:
			for p in [rings[i][k], rings[i + 1][k], rings[i][k + 1], rings[i][k + 1], rings[i + 1][k], rings[i + 1][k + 1]]:
				tool.set_normal(p[1])
				tool.add_vertex(p[0])
	return tool.commit()


func _oval(spot: Dictionary, scale_by: float, y: float, from: float, to: float) -> ArrayMesh:
	var at: Vector3 = spot["pos"]
	var rx := float(spot.get("rx", spot["radius"])) * scale_by
	var rz := float(spot.get("rz", spot["radius"])) * scale_by
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in SPOKES:
		var ends: Array = []
		for k in 2:
			var a := TAU * float(i + k) / SPOKES
			for t in [from, to]:
				var z: float = sin(a) * rz * t
				ends.append([Vector3(cos(a) * rx * t, Layout.lift(at.z + z) + y, z), t])
		for k in [0, 1, 2, 2, 1, 3]:
			tool.set_uv(Vector2(ends[k][1], 0.0))
			tool.add_vertex(ends[k][0])
	return tool.commit()


func _build_pond(pond: Dictionary) -> void:
	var paint := ShaderMaterial.new()
	paint.shader = WATER
	_mesh(_oval(pond, 1.0, 0.030, 0.0, 1.0), paint, pond["pos"])


func _build_trap(trap: Dictionary) -> void:
	var sand := ShaderMaterial.new()
	sand.shader = SAND
	sand.set_shader_parameter("noise_tex", NOISE)
	_mesh(_oval(trap, 1.0, 0.030, 0.0, 1.0), sand, trap["pos"])
