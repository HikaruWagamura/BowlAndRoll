class_name CrazyGreen
extends Node3D

## One Crazy Bowls hole as you see it. Everything solid comes from the course,
## so what you see is what the bowl hits.

const Course := preload("res://scripts/premium/crazy_course.gd")
const Pace := preload("res://scripts/premium/pace.gd")
const NOISE := preload("res://assets/premium/match/noise.png")
const SPARK := preload("res://assets/premium/match/spark.webp")
const GRASS := preload("res://shaders/grass.gdshader")
const WOOD := preload("res://shaders/wood.gdshader")
const WATER := preload("res://shaders/crazy_water.gdshader")
const ICE := preload("res://shaders/crazy_ice.gdshader")
const CUP_R := Course.CUP_RADIUS
const WET_Y := -0.17

const LOOKS := {
	"park": {
		"sky": Color("#2B2F7A"), "low": Color("#F39A78"), "sun": Color("#FFE3BC"), "sun_up": 1.05, "fill": Color("#8C7BFF"), "ambient": Color("#C7B6E6"),
		"a": Color("#43BE35"), "b": Color("#219A35"), "rough_a": Color("#1F7A34"), "rough_b": Color("#17652F"),
		"kerb": Color("#E5303C"), "kerb2": Color("#FFF3DF"), "hill": Color("#2A2B5C"), "hill2": Color("#171E3C"),
	},
	"lagoon": {
		"sky": Color("#1C2C78"), "low": Color("#FF8C6E"), "sun": Color("#FFD9B0"), "sun_up": 1.0, "fill": Color("#56B8FF"), "ambient": Color("#B9B6E6"),
		"a": Color("#36BE62"), "b": Color("#17995A"), "rough_a": Color("#1F7A34"), "rough_b": Color("#17652F"),
		"kerb": Color("#FF9F2E"), "kerb2": Color("#FFF3DF"), "hill": Color("#3C2F6C"), "hill2": Color("#1C2148"),
	},
	"snow": {
		"sky": Color("#060F38"), "low": Color("#2F6FA8"), "sun": Color("#DCEBFF"), "sun_up": 0.92, "fill": Color("#5B8CFF"), "ambient": Color("#9FBCF2"),
		"a": Color("#2FAE8C"), "b": Color("#178A78"), "rough_a": Color("#C6D9F2"), "rough_b": Color("#B3CAE9"),
		"kerb": Color("#2F7BFF"), "kerb2": Color("#F4FAFF"), "hill": Color("#1C3C74"), "hill2": Color("#122650"),
	},
}

var course = Course.new()
var hole: Dictionary = {}
var look: Dictionary = {}
var tee := Vector3.ZERO
var cup := Vector3.ZERO
var chase := true
var aim_side := 0.0
var pose_lock := false

var _camera: Camera3D
var _sails: Node3D
var _mill_top: Node3D
var _gates: Array = []
var _flag: Node3D
var _mid := Vector2.ZERO
var _reach := 12.0
var _cam_pos := Vector3.ZERO
var _cam_look := Vector3.ZERO
var _cam_fov := 50.0
var _cam_ready := false
var _yaw := 0.0
var _shot_pos := Vector3.ZERO
var _shot_live := false
var _hold := false
var _fly := 0.0
var _fly_long := 1.0


func setup_hole(next: Dictionary) -> void:
	hole = next
	course.setup(next)
	look = LOOKS[next["theme"]]
	cup = course.cup
	_shot_pos = tee
	_yaw = _yaw_of(course.heading(tee))
	var box := Rect2(next["lands"][0][0], Vector2.ZERO)
	for land in next["lands"]:
		for p in land:
			box = box.expand(p)
	_mid = box.get_center()
	_reach = maxf(box.size.y * 1.25, box.size.x * 2.55) + 1.5


func height_at(x: float, z: float) -> float:
	return course.height_at(x, z)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_sky_and_light()
	_lens()
	_low_sun()
	_far_hills()
	_ground()
	_fairway()
	_kerbs()
	_cup()
	if not (hole["bridge"] as Dictionary).is_empty():
		_bridge()
	if not (hole["mill"] as Dictionary).is_empty():
		_windmill()
	else:
		_posts()
	for i in (hole["gates"] as Array).size():
		_snow_gate(i)
	_scenery()
	_bulbs()
	_tee_mark()
	Pace.watch(self)


func view_camera() -> Camera3D:
	return _camera


# ---- What the game tells it -------------------------------------------------

func follow(pos: Vector3, live: bool) -> void:
	_shot_pos = pos
	_shot_live = live


func watch_cup(on: bool) -> void:
	_hold = on


func fly_in(secs: float) -> void:
	_fly = secs
	_fly_long = secs
	_cam_ready = false


func skip_fly() -> void:
	_fly = 0.0


func flying() -> bool:
	return _fly > 0.0


func forward() -> Vector3:
	return Vector3(-sin(_yaw), 0.0, -cos(_yaw))


static func _yaw_of(way: Vector3) -> float:
	return atan2(-way.x, -way.z)


## Points the lens and the pull at the next thing to aim for.
func face(at: Vector3, at_once: bool = false) -> void:
	var want := _yaw_of(course.heading(at))
	if at_once:
		_yaw = want
	_want_yaw = want

var _want_yaw := 0.0


# ---- Each frame -------------------------------------------------------------

func _physics_process(delta: float) -> void:
	course.clock += delta


func _process(delta: float) -> void:
	if _sails != null:
		_sails.rotation.z = course.sail_turn(course.clock)
	for i in _gates.size():
		_gates[i].position.x = course.gate_x(i, course.clock)
	if _flag != null:
		# The flag lifts out of the way as a bowl comes near.
		var near: bool = _shot_live and Vector2(_shot_pos.x - cup.x, _shot_pos.z - cup.z).length() < 3.0
		_flag.position.y = lerpf(_flag.position.y, 1.5 if near or _hold else 0.0, 1.0 - exp(-delta * 7.0))
	_yaw = lerp_angle(_yaw, _want_yaw, 1.0 - exp(-delta * (2.4 if _shot_live else 5.0)))
	_move_lens(delta)


func _move_lens(delta: float) -> void:
	if pose_lock:
		return
	var lean := 0.0 if _shot_live else clampf(aim_side, -0.8, 0.8) * 0.35
	var way := forward().rotated(Vector3.UP, -lean)
	var at := Vector3(_shot_pos.x, 0.0, _shot_pos.z)
	var want_pos := at - way * 3.5 + Vector3(0.0, 2.05, 0.0)
	var want_look := at + way * 6.0 + Vector3(0.0, 0.05, 0.0)
	var want_fov := 54.0
	var quick := 6.0
	if not chase:
		want_pos = Vector3(_mid.x, _reach, _mid.y + 2.5)
		want_look = Vector3(_mid.x, 0.0, _mid.y)
		want_fov = 56.0
	elif _hold:
		want_pos = cup - way * 2.9 + Vector3(0.55, 2.35, 0.0)
		want_look = cup + Vector3(0.0, 0.1, 0.0)
		want_fov = 48.0
		quick = 3.4
	if _fly > 0.0:
		_fly -= delta
		var t := clampf(1.0 - _fly / _fly_long, 0.0, 1.0)
		t = t * t * (3.0 - 2.0 * t)
		var last := course.heading(course.cup + (tee - course.cup).normalized() * 2.0)
		var from := cup - last * 4.6 + Vector3(1.4, 3.0, 0.0)
		var over := Vector3(_mid.x * 0.6 + 2.6, 7.2, _mid.y + 2.0)
		_cam_pos = from.lerp(over, t).lerp(over.lerp(want_pos, t), t)
		_cam_look = cup.lerp(want_look, t * t)
		_cam_fov = lerpf(50.0, want_fov, t)
		_cam_ready = true
	elif not _cam_ready:
		_cam_pos = want_pos
		_cam_look = want_look
		_cam_fov = want_fov
		_cam_ready = true
	else:
		var blend := 1.0 - exp(-quick * delta)
		_cam_pos = _cam_pos.lerp(want_pos, blend)
		_cam_look = _cam_look.lerp(want_look, blend)
		_cam_fov = lerpf(_cam_fov, want_fov, blend)
	_camera.position = _cam_pos
	_camera.fov = _cam_fov
	var toward := _cam_look - _cam_pos
	if toward.length() > 0.3 and absf(toward.normalized().dot(Vector3.UP)) < 0.996:
		_camera.look_at(_cam_look, Vector3.UP)
	if _mill_top != null:
		# Once you are through the arch the tower would stand in your way.
		var z: float = (hole["mill"]["at"] as Vector2).y
		_mill_top.visible = not (_shot_pos.z < z + 0.2 and _cam_pos.z < z + 4.6 and _cam_pos.z > z - 2.6 and _cam_pos.y < 4.5) or _fly > 0.0


# ---- Making things ----------------------------------------------------------

func _put(shape: Mesh, paint: Material, at := Vector3.ZERO, on: Node3D = null) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.mesh = shape
	made.material_override = paint
	made.position = at
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(on if on != null else self).add_child(made)
	return made


static func _paint(color: Color, rough: float = 0.6, metal: float = 0.0, glow: float = 0.0) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.albedo_color = color
	made.roughness = rough
	made.metallic = metal
	if glow > 0.0:
		made.emission_enabled = true
		made.emission = color
		made.emission_energy_multiplier = glow
	return made


static func _flat(color: Color, tinted: bool = false) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	made.albedo_color = color
	made.cull_mode = BaseMaterial3D.CULL_DISABLED
	made.vertex_color_use_as_albedo = tinted
	if color.a < 1.0 or tinted:
		made.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return made


func _block(at: Vector3, size: Vector3, paint: Material, on: Node3D = null) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = size
	return _put(shape, paint, at, on)


func _tube(at: Vector3, low: float, top: float, tall: float, paint: Material, sides: int = 20, on: Node3D = null) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.bottom_radius = low
	shape.top_radius = top
	shape.height = tall
	shape.radial_segments = sides
	shape.rings = 1
	return _put(shape, paint, at, on)


func _ball(at: Vector3, r: float, paint: Material, on: Node3D = null) -> MeshInstance3D:
	var shape := SphereMesh.new()
	shape.radius = r
	shape.height = r * 2.0
	shape.radial_segments = 20
	shape.rings = 10
	return _put(shape, paint, at, on)


func _many(shape: Mesh, paint: Material, spots: Array, tints: Array = []) -> void:
	if spots.is_empty():
		return
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = not tints.is_empty()
	many.mesh = shape
	many.instance_count = spots.size()
	for i in spots.size():
		many.set_instance_transform(i, spots[i])
		if not tints.is_empty():
			many.set_instance_color(i, tints[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


# ---- Sky and far off --------------------------------------------------------

func _sky_and_light() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var paint := ProceduralSkyMaterial.new()
	paint.sky_top_color = look["sky"]
	paint.sky_horizon_color = look["low"]
	paint.sky_curve = 0.13
	paint.ground_bottom_color = look["hill2"]
	paint.ground_horizon_color = look["low"]
	paint.sun_angle_max = 0.0
	sky.sky_material = paint
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = look["ambient"]
	env.ambient_light_energy = 0.55
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	# The same last step as the lawn. Some phones keep the last game's picture
	# on screen when the next one skips it.
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.05
	env.adjustment_saturation = 1.10
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	for row in [[look["sun"], look["sun_up"], Vector3(0.55, -1.0, -0.50)], [look["fill"], 0.35, Vector3(-0.6, -0.7, 0.35)]]:
		var lamp := DirectionalLight3D.new()
		lamp.light_color = row[0]
		lamp.light_energy = row[1]
		lamp.shadow_enabled = false
		lamp.look_at_from_position(Vector3.ZERO, row[2], Vector3.UP)
		add_child(lamp)


func _lens() -> void:
	_camera = Camera3D.new()
	_camera.name = "GameCamera"
	_camera.near = 0.08
	_camera.far = 260.0
	_camera.fov = 54.0
	_camera.current = true
	add_child(_camera)


## A big soft sun going down behind the hole, or the moon over the snow.
func _low_sun() -> void:
	var cold: bool = hole["theme"] == "snow"
	var at := Vector3(-16.0, 30.0, -92.0) if cold else Vector3(13.0, 9.0, -92.0)
	for row in ([[13.0, Color(0.55, 0.75, 1.0, 0.55)]] if cold else [[74.0, Color(1.0, 0.55, 0.30, 0.55)], [26.0, Color(1.0, 0.86, 0.60, 0.9)]]):
		var glow := QuadMesh.new()
		glow.size = Vector2.ONE * float(row[0]) * (2.0 if cold else 1.0)
		_put(glow, _spark_paint(row[1]), at)
	_ball(at, 3.0 if cold else 5.0, _flat(Color("#F4F8FF") if cold else Color("#FFE9BE")))


## Two rings of hills all the way round, so the hole never ends in air.
func _far_hills() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + int(hole["number"])
	for ring in 2:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var far := 78.0 - ring * 14.0
		var steps := 96
		var tops := PackedFloat32Array()
		var a := rng.randf() * 10.0
		for i in steps:
			var t := TAU * float(i) / steps
			var lump := 3.2 + 1.7 * sin(t * 3.0 + a) + 1.1 * sin(t * 7.0 + a * 2.0)
			if ring == 1:
				lump = 2.0 + 0.8 * sin(t * 5.0 + a) + absf(sin(t * 29.0 + a)) * 1.3
			if hole["theme"] == "snow" and ring == 0:
				lump = 5.0 + absf(sin(t * 6.0 + a)) * 5.0 + absf(sin(t * 15.0)) * 1.5
			tops.append(maxf(lump, 0.8))
		for i in steps:
			var n := (i + 1) % steps
			var p := Vector3(cos(TAU * i / steps), 0, sin(TAU * i / steps)) * far
			var q := Vector3(cos(TAU * n / steps), 0, sin(TAU * n / steps)) * far
			for v in [p + Vector3(0, -3, 0), p + Vector3(0, tops[i], 0), q + Vector3(0, tops[n], 0), p + Vector3(0, -3, 0), q + Vector3(0, tops[n], 0), q + Vector3(0, -3, 0)]:
				tool.add_vertex(v)
		_put(tool.commit(), _flat((look["hill"] as Color).lerp(look["low"], 0.25) if ring == 0 else look["hill2"]), Vector3(_mid.x, 0, _mid.y))


# ---- The hole itself --------------------------------------------------------

func _grass(a: Color, b: Color, wide: float, tone: float) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = GRASS
	made.set_shader_parameter("noise_tex", NOISE)
	made.set_shader_parameter("grass_tex", load("res://assets/grass/lawn_cut.jpg"))
	made.set_shader_parameter("use_grass_tex", true)
	made.set_shader_parameter("grass_tex_scale", 1.5)
	made.set_shader_parameter("stripe_a", a)
	made.set_shader_parameter("stripe_b", b)
	made.set_shader_parameter("stripe_width", wide)
	made.set_shader_parameter("half_width", 400.0)
	made.set_shader_parameter("depth_fade", 0.0)
	made.set_shader_parameter("tone", tone)
	return made


func _ground() -> void:
	# Left out under the cup, which has to go down through it.
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	var c := Vector2(cup.x, cup.z)
	var far := 85.0
	var gap := CUP_R + 0.06
	for box in [Rect2(c.x - far, c.y - far, far * 2.0, far - gap), Rect2(c.x - far, c.y + gap, far * 2.0, far - gap), Rect2(c.x - far, c.y - gap, far - gap, gap * 2.0), Rect2(c.x + gap, c.y - gap, far - gap, gap * 2.0)]:
		var q := [box.position, box.position + Vector2(box.size.x, 0), box.end, box.position + Vector2(0, box.size.y)]
		for k in [0, 1, 2, 0, 2, 3]:
			tool.add_vertex(Vector3(q[k].x, 0, q[k].y))
	var plane := tool.commit()
	if hole["theme"] == "lagoon":
		var wet := ShaderMaterial.new()
		wet.shader = WATER
		wet.set_shader_parameter("noise_tex", NOISE)
		_put(plane, wet, Vector3(0, WET_Y, 0))
		return
	_put(plane, _grass(look["rough_a"], look["rough_b"], 60.0, 0.66 if hole["theme"] == "snow" else 0.66), Vector3(0, -0.06, 0))


## A sheet over some shapes that follows every rise, with holes cut in it.
func _sheet(shapes: Array, cuts: Array, lift: float, paint: Material) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cell := 0.5
	for shape in shapes:
		var box := Rect2(shape[0], Vector2.ZERO)
		for p in shape:
			box = box.expand(p)
		for i in int(ceil(box.size.x / cell)):
			for j in int(ceil(box.size.y / cell)):
				var c := box.position + Vector2(i, j) * cell
				var square := PackedVector2Array([c, c + Vector2(cell, 0), c + Vector2(cell, cell), c + Vector2(0, cell)])
				var bits: Array = Geometry2D.intersect_polygons(square, shape)
				for cut in cuts:
					var left: Array = []
					for bit in bits:
						left.append_array(Geometry2D.clip_polygons(bit, cut))
					bits = left
				for bit in bits:
					var corners := Geometry2D.triangulate_polygon(bit)
					for k in range(0, corners.size(), 3):
						var a: Vector2 = bit[corners[k]]
						var b: Vector2 = bit[corners[k + 1]]
						var d: Vector2 = bit[corners[k + 2]]
						if (b - a).cross(d - a) < 0.0:
							var swap := b
							b = d
							d = swap
						for p in [a, b, d]:
							var y := height_at(p.x, p.y)
							tool.set_normal(Vector3(y - height_at(p.x + 0.1, p.y), 0.1, y - height_at(p.x, p.y + 0.1)).normalized())
							tool.add_vertex(Vector3(p.x, y + lift, p.y))
	_put(tool.commit(), paint)


func _ring_of(r: float, points: int = 32) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in points:
		out.append(Vector2(cup.x, cup.z) + Vector2(cos(TAU * i / points), sin(TAU * i / points)) * r)
	return out


func _fairway() -> void:
	_sheet(hole["lands"], [_ring_of(CUP_R)], 0.0, _grass(look["a"], look["b"], 0.95, 0.74))
	if not (hole["ice"] as PackedVector2Array).is_empty():
		var ice := ShaderMaterial.new()
		ice.shader = ICE
		ice.set_shader_parameter("noise_tex", NOISE)
		_sheet([hole["ice"]], [], 0.008, ice)


## Rounded kerbs in two colours, a gold stud on each corner, stone down to the
## ground, and a soft dark edge where the grass meets them.
func _kerbs() -> void:
	var bar := CylinderMesh.new()
	bar.top_radius = 0.15
	bar.bottom_radius = 0.15
	bar.height = 1.0
	bar.radial_segments = 14
	bar.rings = 1
	var spots: Array = []
	var tints: Array = []
	var studs: Array = []
	var shade := SurfaceTool.new()
	shade.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stone := SurfaceTool.new()
	stone.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := 0
	for n in (hole["lands"] as Array).size():
		var land: PackedVector2Array = hole["lands"][n]
		for i in land.size():
			var a := land[i]
			var b := land[(i + 1) % land.size()]
			var run := (b - a).normalized()
			var out := Vector2(run.y, -run.x)
			if Geometry2D.is_point_in_polygon((a + b) * 0.5 + out * 0.05, land):
				out = -out
			var deep := 0.30
			for v in [Vector3(a.x, 0, a.y), Vector3(b.x, 0, b.y), Vector3(b.x, -deep, b.y), Vector3(a.x, 0, a.y), Vector3(b.x, -deep, b.y), Vector3(a.x, -deep, a.y)]:
				stone.set_normal(Vector3(out.x, 0.0, out.y))
				stone.add_vertex(v + Vector3(out.x, 0.0, out.y) * (0.02 if (hole["open"][n] as Array).has(i) else 0.26))
			if (hole["open"][n] as Array).has(i):
				continue
			var long := a.distance_to(b)
			var bits := maxi(1, int(round(long / 0.95)))
			for k in bits:
				var mid := a.lerp(b, (k + 0.5) / bits) + out * 0.15
				var turn := Basis(Vector3(-run.y, 0, run.x), Vector3(run.x, 0, run.y), Vector3.UP)
				turn.y *= long / bits
				spots.append(Transform3D(turn, Vector3(mid.x, height_at(a.x, a.y) + 0.10, mid.y)))
				tints.append(look["kerb"] if count % 2 == 0 else look["kerb2"])
				count += 1
			studs.append(Transform3D(Basis.IDENTITY, Vector3(a.x + out.x * 0.15, 0.12, a.y + out.y * 0.15)))
			studs.append(Transform3D(Basis.IDENTITY, Vector3(b.x + out.x * 0.15, 0.12, b.y + out.y * 0.15)))
			_soft_edge(shade, a, b, -out, 0.42)
	for block in hole["blocks"]:
		var c: Vector2 = block[0]
		var h: Vector2 = block[1]
		var q := [c + Vector2(-h.x, -h.y), c + Vector2(h.x, -h.y), c + Vector2(h.x, h.y), c + Vector2(-h.x, h.y)]
		var ways := [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)]
		for i in 4:
			_soft_edge(shade, q[i], q[(i + 1) % 4], ways[i], 0.55)
	var glossy := _paint(Color.WHITE, 0.28)
	glossy.vertex_color_use_as_albedo = true
	_many(bar, glossy, spots, tints)
	var stud := SphereMesh.new()
	stud.radius = 0.20
	stud.height = 0.40
	stud.radial_segments = 18
	stud.rings = 9
	_many(stud, _paint(Color("#FFC445"), 0.30, 0.35, 0.10), studs)
	_put(shade.commit(), _flat(Color.WHITE, true))
	var rock := _paint(Color("#8E93AE") if hole["theme"] != "snow" else Color("#9FB6DA"), 0.85)
	rock.cull_mode = BaseMaterial3D.CULL_DISABLED
	_put(stone.commit(), rock)


func _soft_edge(tool: SurfaceTool, a: Vector2, b: Vector2, inward: Vector2, wide: float) -> void:
	var dark := Color(0.0, 0.03, 0.04, 0.46)
	var none := Color(0.0, 0.03, 0.04, 0.0)
	var c := a + inward * wide
	var d := b + inward * wide
	for row in [[a, dark], [b, dark], [d, none], [a, dark], [d, none], [c, none]]:
		tool.set_color(row[1])
		tool.add_vertex(Vector3(row[0].x, 0.016, row[0].y))


func _cup() -> void:
	var dark := _flat(Color("#0A1424"))
	var wall := CylinderMesh.new()
	wall.top_radius = CUP_R
	wall.bottom_radius = CUP_R
	wall.height = 0.50
	wall.cap_top = false
	wall.cap_bottom = true
	wall.radial_segments = 32
	_put(wall, dark, cup + Vector3(0, -0.25, 0))
	for row in [[CUP_R, CUP_R + 0.065, Color.WHITE, 0.016], [CUP_R + 0.065, CUP_R + 0.13, Color("#FFC233"), 0.015]]:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var inner := _ring_of(row[0], 48)
		var outer := _ring_of(row[1], 48)
		for i in 48:
			var n := (i + 1) % 48
			for p in [inner[i], outer[i], outer[n], inner[i], outer[n], inner[n]]:
				tool.add_vertex(Vector3(p.x, row[3], p.y))
		_put(tool.commit(), _flat(row[2]))
	_flag = Node3D.new()
	add_child(_flag)
	_tube(cup + Vector3(0, 0.90, 0), 0.022, 0.018, 2.2, _paint(Color("#FFF6E2"), 0.3, 0.0, 0.15), 10, _flag)
	_ball(cup + Vector3(0, 2.02, 0), 0.05, _paint(Color("#FFC233"), 0.3, 0.4, 0.3), _flag)
	var cloth := SurfaceTool.new()
	cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in [Vector3(0, 1.95, 0), Vector3(0.66, 1.72, 0.06), Vector3(0, 1.49, 0)]:
		cloth.add_vertex(cup + v)
	_put(cloth.commit(), _flat(Color("#FF3B47")), Vector3.ZERO, _flag)


func _tee_mark() -> void:
	var white := _flat(Color(1, 1, 1, 0.75))
	_block(Vector3(0, 0.012, 0.34), Vector3(1.5, 0.006, 0.05), white)
	for x in [-0.75, 0.75]:
		_ball(Vector3(x, 0.07, 0.34), 0.075, _paint(look["kerb"], 0.3))


func _bridge() -> void:
	var span: Dictionary = hole["bridge"]
	var half: float = span["half"]
	var wood := ShaderMaterial.new()
	wood.shader = WOOD
	wood.set_shader_parameter("base_color", Color("#C98B4E"))
	wood.set_shader_parameter("grain_color", Color("#B57A42"))
	var z: float = float(span["from"]) + 0.15
	var spots: Array = []
	while z > float(span["to"]) - 0.20:
		var lean := atan2(height_at(0, z - 0.1) - height_at(0, z + 0.1), 0.2)
		spots.append(Transform3D(Basis(Vector3.RIGHT, lean), Vector3(0, height_at(0, z) - 0.035, z)))
		z -= 0.30
	var plank := BoxMesh.new()
	plank.size = Vector3(half * 2.0 + 0.16, 0.07, 0.275)
	_many(plank, wood, spots)
	var post := _paint(Color("#7A4A28"), 0.7)
	var rope := _paint(Color("#FFE9C2"), 0.6, 0.0, 0.1)
	for side in [-1.0, 1.0]:
		var was := Vector3.ZERO
		for i in 5:
			var pz := lerpf(span["from"], span["to"], i / 4.0)
			var foot := Vector3(side * (half + 0.24), height_at(0, pz), pz)
			_tube(foot + Vector3(0, 0.14, 0), 0.055, 0.05, 0.85, post, 10)
			_ball(foot + Vector3(0, 0.60, 0), 0.085, _paint(Color("#FFD27A"), 0.4, 0.0, 1.1))
			if i > 0:
				var a := was + Vector3(0, 0.44, 0)
				var b := foot + Vector3(0, 0.44, 0)
				for k in 4:
					var p := a.lerp(b, k / 4.0) - Vector3(0, sin(PI * k / 4.0) * 0.12, 0)
					var q := a.lerp(b, (k + 1) / 4.0) - Vector3(0, sin(PI * (k + 1) / 4.0) * 0.12, 0)
					var line := _tube((p + q) * 0.5, 0.016, 0.016, p.distance_to(q), rope, 6)
					line.look_at_from_position((p + q) * 0.5, q, Vector3.UP)
					line.rotate_object_local(Vector3.RIGHT, PI * 0.5)
			was = foot


## A white tower over an arch, with four big sails that sweep the way through.
func _windmill() -> void:
	var mill: Dictionary = hole["mill"]
	var at := Vector3(mill["at"].x, 0, mill["at"].y)
	var cream := _paint(Color("#FFF1DC"), 0.75)
	var red := _paint(Color("#D9303B"), 0.45)
	var stone := _paint(Color("#B98F7A"), 0.9)
	var gold := _paint(Color("#FFC445"), 0.35, 0.3, 0.1)
	var warm := _paint(Color("#FFD27A"), 0.4, 0.0, 1.3)
	for side in [-1.0, 1.0]:
		_block(at + Vector3(side * 1.57, 0.45, 0), Vector3(1.44, 1.02, 1.70), stone)
		_block(at + Vector3(side * 0.90, 0.45, 0), Vector3(0.10, 1.0, 1.78), gold)
	# The arch is dark inside so the way through reads from the tee.
	_block(at + Vector3(0, 0.005, 0), Vector3(1.70, 0.02, 1.68), _flat(Color(0.0, 0.05, 0.03, 0.45)))
	_mill_top = Node3D.new()
	add_child(_mill_top)
	_block(at + Vector3(0, 1.06, 0), Vector3(4.60, 0.22, 1.86), gold, _mill_top)
	_block(at + Vector3(0, 1.20, 0), Vector3(4.44, 0.12, 1.70), stone, _mill_top)
	_tube(at + Vector3(0, 2.45, 0), 1.12, 0.78, 2.50, cream, 8, _mill_top).rotation.y = PI / 8.0
	_tube(at + Vector3(0, 3.74, 0), 0.94, 0.90, 0.14, gold, 8, _mill_top).rotation.y = PI / 8.0
	_tube(at + Vector3(0, 4.28, 0), 0.96, 0.05, 0.98, red, 8, _mill_top).rotation.y = PI / 8.0
	_ball(at + Vector3(0, 4.82, 0), 0.10, gold, _mill_top)
	for spot in [Vector3(-0.42, 1.78, 0.98), Vector3(0.42, 1.78, 0.98)]:
		_block(at + spot, Vector3(0.28, 0.40, 0.06), gold, _mill_top)
		_block(at + spot + Vector3(0, 0, 0.02), Vector3(0.20, 0.32, 0.06), warm, _mill_top)
	_sails = Node3D.new()
	_sails.position = Vector3(at.x, mill["hub"], mill["front"])
	_mill_top.add_child(_sails)
	var shaft := _tube(Vector3(0, 0, -0.18), 0.09, 0.09, 0.50, gold, 12, _sails)
	shaft.rotation.x = PI * 0.5
	_ball(Vector3(0, 0, 0.08), 0.17, gold, _sails)
	var long: float = mill["long"]
	for i in 4:
		var arm := Node3D.new()
		arm.rotation.z = PI * 0.5 * i
		_sails.add_child(arm)
		_block(Vector3(0, -long * 0.5, 0), Vector3(0.09, long, 0.07), red, arm)
		_block(Vector3(0.0, -long * 0.60, -0.02), Vector3(0.46, long * 0.74, 0.03), cream, arm)
		for k in 5:
			_block(Vector3(0, -long * (0.25 + 0.17 * k), 0.01), Vector3(0.48, 0.045, 0.05), red, arm)
		for x in [-0.22, 0.22]:
			_block(Vector3(x, -long * 0.60, 0.01), Vector3(0.04, long * 0.74, 0.05), red, arm)


## Anything solid standing on the green, as a painted crate with a gold lid.
func _posts() -> void:
	for block in hole["blocks"]:
		var at := Vector3((block[0] as Vector2).x, 0.0, (block[0] as Vector2).y)
		var size := (block[1] as Vector2) * 2.0
		_block(at + Vector3(0, 0.36, 0), Vector3(size.x, 0.72, size.y), _paint(look["kerb"], 0.35))
		_block(at + Vector3(0, 0.30, 0), Vector3(size.x + 0.02, 0.16, size.y + 0.02), _paint(look["kerb2"], 0.35))
		_block(at + Vector3(0, 0.76, 0), Vector3(size.x + 0.10, 0.09, size.y + 0.10), _paint(Color("#FFC445"), 0.30, 0.35, 0.10))
		_ball(at + Vector3(0, 0.95, 0), 0.16, _paint(Color("#FFD27A"), 0.4, 0.0, 1.1))


## A block of packed snow on a rail that slides across the ice.
func _snow_gate(i: int) -> void:
	var g: Array = hole["gates"][i]
	var half: Vector2 = g[1]
	var z: float = (g[0] as Vector2).y
	_block(Vector3(0, 0.014, z), Vector3(6.1, 0.006, 0.10), _flat(Color(0.03, 0.16, 0.36, 0.55)))
	var body := Node3D.new()
	body.position = Vector3(0, 0, z)
	add_child(body)
	_gates.append(body)
	var w := half.x * 2.0
	var d := half.y * 2.0
	_block(Vector3(0, 0.006, 0), Vector3(w + 0.30, 0.012, d + 0.30), _flat(Color(0.0, 0.10, 0.25, 0.35)), body)
	_block(Vector3(0, 0.30, 0), Vector3(w, 0.60, d), _paint(Color("#3E86F0"), 0.35), body)
	_block(Vector3(0, 0.34, 0), Vector3(w + 0.03, 0.14, d + 0.03), _paint(Color("#FFC445"), 0.35, 0.2, 0.1), body)
	var snow := _paint(Color("#F5FAFF"), 0.9)
	for k in 5:
		var lump := _ball(Vector3(lerpf(-half.x + 0.18, half.x - 0.18, k / 4.0), 0.60, 0), 0.26, snow, body)
		lump.scale = Vector3(1.15, 0.62 + 0.12 * (k % 2), 1.45)
	_snowman(Vector3(0, 0.66, 0), 0.62, body)


func _snowman(at: Vector3, size: float, on: Node3D = null) -> void:
	var snow := _paint(Color("#F5FAFF"), 0.9)
	var coal := _paint(Color("#1B2238"), 0.6)
	var body := Node3D.new()
	body.position = at
	body.scale = Vector3.ONE * size
	(on if on != null else self).add_child(body)
	_ball(Vector3(0, 0.38, 0), 0.44, snow, body)
	_ball(Vector3(0, 0.98, 0), 0.31, snow, body)
	for x in [-0.11, 0.11]:
		_ball(Vector3(x, 1.06, 0.27), 0.045, coal, body)
	var nose := _tube(Vector3(0, 0.97, 0.42), 0.055, 0.005, 0.28, _paint(Color("#FF8A2B"), 0.6), 10, body)
	nose.rotation.x = PI * 0.5
	var scarf := _tube(Vector3(0, 0.74, 0), 0.29, 0.27, 0.12, _paint(Color("#E5303C"), 0.7), 18, body)
	scarf.rotation.z = 0.06
	_tube(Vector3(0, 1.26, 0), 0.34, 0.34, 0.04, coal, 18, body)
	_tube(Vector3(0, 1.42, 0), 0.22, 0.24, 0.30, coal, 18, body)


# ---- Around the hole --------------------------------------------------------

func _room_at(p: Vector2, gap: float) -> bool:
	if course.on_ground(p):
		return false
	for land in hole["lands"]:
		for i in land.size():
			if Geometry2D.get_closest_point_to_segment(p, land[i], land[(i + 1) % land.size()]).distance_to(p) < gap:
				return false
	return Vector2(p.x, p.y).distance_to(Vector2(0, 2.5)) > gap + 1.5


func _scenery() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 70 + int(hole["number"])
	var theme := str(hole["theme"])
	var placed: Array = []
	var tries := 0
	var want := 26 if theme != "lagoon" else 14
	while placed.size() < want and tries < 600:
		tries += 1
		var p := _mid + Vector2(rng.randf_range(-19, 19), rng.randf_range(-24, 17))
		if not _room_at(p, 3.4):
			continue
		var crowded := false
		for q in placed:
			crowded = crowded or p.distance_to(q) < 3.0
		if crowded:
			continue
		placed.append(p)
		var size := rng.randf_range(0.85, 1.35)
		if theme == "park":
			_round_tree(Vector3(p.x, -0.06, p.y), size, rng)
		elif theme == "snow":
			_pine(Vector3(p.x, -0.06, p.y), size * 1.15)
		else:
			_islet(Vector3(p.x, WET_Y, p.y), size, rng)
	if theme == "park":
		_flowers(rng)
	elif theme == "snow":
		for p in [Vector3(-3.6, -0.06, -4.0), Vector3(4.4, -0.06, -16.8), Vector3(-4.0, -0.06, -19.0)]:
			if _room_at(Vector2(p.x, p.z), 0.85):
				_snowman(p, 1.05)
		_falling_snow()
	else:
		_lanterns(rng)


func _round_tree(at: Vector3, size: float, rng: RandomNumberGenerator) -> void:
	_tube(at + Vector3(0, 0.6 * size, 0), 0.15 * size, 0.10 * size, 1.3 * size, _paint(Color("#6E452C"), 0.9), 10)
	var shade: Color = [Color("#2E8B3C"), Color("#1F7440"), Color("#4B9E34")][rng.randi() % 3]
	_ball(at + Vector3(0, 1.75 * size, 0), 0.95 * size, _paint(shade, 0.9))
	_ball(at + Vector3(0.42 * size, 2.25 * size, 0.1), 0.66 * size, _paint(shade.lightened(0.08), 0.9))
	_ball(at + Vector3(-0.50 * size, 2.10 * size, 0.15), 0.60 * size, _paint(shade.darkened(0.08), 0.9))


func _pine(at: Vector3, size: float) -> void:
	_tube(at + Vector3(0, 0.3 * size, 0), 0.13 * size, 0.12 * size, 0.7 * size, _paint(Color("#4A3428"), 0.9), 8)
	for k in 3:
		var r := (1.05 - 0.26 * k) * size
		var y := (0.95 + 0.72 * k) * size
		_tube(at + Vector3(0, y, 0), r, 0.06, 1.05 * size, _paint(Color("#1B5A57"), 0.9), 12)
		_tube(at + Vector3(0, y + 0.20 * size, 0), r * 0.64, 0.04, 0.70 * size, _paint(Color("#EEF6FF"), 0.9), 12)


func _islet(at: Vector3, size: float, rng: RandomNumberGenerator) -> void:
	var sand := _ball(at, 1.25 * size, _paint(Color("#F0C98B"), 0.95))
	sand.scale.y = 0.22
	var lean := rng.randf_range(-0.28, 0.28)
	var bark := _paint(Color("#8A5B38"), 0.9)
	var top := at
	for k in 5:
		var next := top + Vector3(lean * (0.25 + 0.16 * k), 0.58 * size, 0)
		var piece := _tube((top + next) * 0.5, 0.13 * size, 0.11 * size, top.distance_to(next) + 0.05, bark, 10)
		piece.rotation.z = -atan2(next.x - top.x, next.y - top.y)
		top = next
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for leaf in 8:
		var a := TAU * leaf / 8.0 + lean
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-sin(a), 0, cos(a))
		var was: Array = []
		for k in 6:
			var t := k / 5.0
			var spine := top + out * (1.65 * size * t) + Vector3(0, (0.42 * sin(PI * t * 0.75) - 0.95 * t * t) * size, 0)
			var wide := 0.25 * size * sin(PI * clampf(t * 0.85 + 0.12, 0.0, 1.0))
			var now := [spine - side * wide - Vector3(0, wide * 0.5, 0), spine, spine + side * wide - Vector3(0, wide * 0.5, 0)]
			if k > 0:
				for j in 2:
					for v in [was[j], now[j], now[j + 1], was[j], now[j + 1], was[j + 1]]:
						tool.add_vertex(v)
			was = now
	tool.generate_normals()
	var green := _paint(Color("#2F9E5A"), 0.8)
	green.cull_mode = BaseMaterial3D.CULL_DISABLED
	_put(tool.commit(), green)
	for k in 3:
		_ball(top + Vector3(cos(k * 2.1) * 0.14, -0.10, sin(k * 2.1) * 0.14) * size, 0.10 * size, bark)


func _flowers(rng: RandomNumberGenerator) -> void:
	var spots: Array = []
	var tints: Array = []
	var stems: Array = []
	var shades := [Color("#FF5A6E"), Color("#FFC53A"), Color("#FFFFFF"), Color("#C77BFF")]
	for land in hole["lands"]:
		for i in land.size():
			var a: Vector2 = land[i]
			var b: Vector2 = land[(i + 1) % land.size()]
			for k in int(a.distance_to(b) * 5.0):
				var run := (b - a).normalized()
				var out := Vector2(run.y, -run.x)
				if Geometry2D.is_point_in_polygon((a + b) * 0.5 + out * 0.1, land):
					out = -out
				var t := rng.randf()
				if int(a.lerp(b, t).y * 0.45) % 2 == 0:
					continue
				var p := a.lerp(b, t) + out * rng.randf_range(0.50, 1.25)
				if course.on_ground(p) or not _clear_of_mill(p):
					continue
				var y := rng.randf_range(0.12, 0.26)
				spots.append(Transform3D(Basis.from_scale(Vector3(1, 0.7, 1) * rng.randf_range(0.8, 1.3)), Vector3(p.x, y, p.y)))
				stems.append(Transform3D(Basis.from_scale(Vector3(1, y + 0.06, 1)), Vector3(p.x, (y - 0.06) * 0.5, p.y)))
				tints.append(shades[int(absf(a.lerp(b, t).y) * 0.45) % 4].lerp(Color.WHITE, rng.randf() * 0.18))
	var bloom := SphereMesh.new()
	bloom.radius = 0.085
	bloom.height = 0.17
	bloom.radial_segments = 10
	bloom.rings = 5
	var petal := _paint(Color.WHITE, 0.8, 0.0)
	petal.vertex_color_use_as_albedo = true
	_many(bloom, petal, spots, tints)
	var stem := CylinderMesh.new()
	stem.top_radius = 0.014
	stem.bottom_radius = 0.018
	stem.height = 1.0
	stem.radial_segments = 5
	stem.rings = 1
	_many(stem, _paint(Color("#2C8A3A"), 0.9), stems)


func _clear_of_mill(p: Vector2) -> bool:
	var mill: Dictionary = hole["mill"]
	if mill.is_empty():
		return true
	var d := (p - (mill["at"] as Vector2)).abs()
	return d.x > 2.6 or d.y > 1.4


func _lanterns(rng: RandomNumberGenerator) -> void:
	var glow := _paint(Color("#FFC66B"), 0.5, 0.0, 1.2)
	var base := _paint(Color("#B5543C"), 0.7)
	var halos: Array = []
	var n := 0
	while n < 22:
		var p := _mid + Vector2(rng.randf_range(-13, 13), rng.randf_range(-15, 14))
		if not _room_at(p, 0.9) or course.on_ground(p):
			n += 0 if rng.randf() < 0.97 else 1
			continue
		_block(Vector3(p.x, WET_Y + 0.03, p.y), Vector3(0.42, 0.06, 0.42), base)
		_tube(Vector3(p.x, WET_Y + 0.24, p.y), 0.15, 0.17, 0.36, glow, 8)
		halos.append(Vector3(p.x, WET_Y + 0.26, p.y))
		n += 1
	_sparks(halos, 1.5, Color(1.0, 0.62, 0.28, 0.55))


func _falling_snow() -> void:
	var fall := CPUParticles3D.new()
	fall.amount = 150
	fall.lifetime = 7.0
	fall.preprocess = 7.0
	fall.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	fall.emission_box_extents = Vector3(11, 0.5, 15)
	fall.position = Vector3(_mid.x, 7.0, _mid.y)
	fall.direction = Vector3(0.2, -1, 0.1)
	fall.spread = 12.0
	fall.gravity = Vector3.ZERO
	fall.initial_velocity_min = 0.8
	fall.initial_velocity_max = 1.3
	fall.scale_amount_min = 0.5
	fall.scale_amount_max = 1.1
	var flake := QuadMesh.new()
	flake.size = Vector2(0.11, 0.11)
	flake.material = _spark_paint(Color(0.9, 0.95, 1.0, 0.9))
	fall.mesh = flake
	add_child(fall)


static func _spark_paint(tint: Color) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	made.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	made.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	made.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	made.billboard_keep_scale = true
	made.albedo_texture = SPARK
	made.albedo_color = tint
	made.vertex_color_use_as_albedo = true
	return made


func _sparks(spots: Array, size: float, tint: Color) -> void:
	var glow := QuadMesh.new()
	glow.size = Vector2(size, size)
	var at: Array = []
	for p in spots:
		at.append(Transform3D(Basis.IDENTITY, p))
	_many(glow, _spark_paint(tint), at)


## Strings of bulbs on poles down both sides.
func _bulbs() -> void:
	var post := _paint(Color("#3A2F4E"), 0.7)
	var spots: Array = []
	var wide := 5.2
	for side in [-1.0, 1.0]:
		var was := Vector3.ZERO
		for i in 5:
			var p := Vector3(side * wide, 0, 1.0 - 6.0 * i)
			if hole["theme"] == "lagoon" and side > 0.0 and i > 2:
				break
			_tube(p + Vector3(0, 1.45, 0), 0.055, 0.045, 3.3, post, 8)
			var top := p + Vector3(0, 3.05, 0)
			if i > 0:
				for k in 9:
					var t := (k + 0.5) / 9.0
					spots.append(was.lerp(top, t) - Vector3(0, sin(PI * t) * 0.62, 0))
			was = top
	_sparks(spots, 0.60, Color(1.0, 0.80, 0.46, 0.9))
	var bulb := SphereMesh.new()
	bulb.radius = 0.05
	bulb.height = 0.10
	bulb.radial_segments = 8
	bulb.rings = 4
	var at: Array = []
	for p in spots:
		at.append(Transform3D(Basis.IDENTITY, p))
	_many(bulb, _flat(Color("#FFF0C4")), at)


# ---- Bursts -----------------------------------------------------------------

func burst(at: Vector3, kind: String) -> void:
	var made := CPUParticles3D.new()
	made.one_shot = true
	made.explosiveness = 0.95
	made.position = at
	made.direction = Vector3.UP
	made.gravity = Vector3(0, -7.5, 0)
	var bit: Mesh
	if kind == "splash":
		made.amount = 44
		made.lifetime = 0.9
		made.spread = 38.0
		made.initial_velocity_min = 2.0
		made.initial_velocity_max = 4.4
		var drop := QuadMesh.new()
		drop.size = Vector2(0.17, 0.17)
		drop.material = _spark_paint(Color(0.70, 0.92, 1.0, 1.0))
		bit = drop
	else:
		made.amount = 90
		made.lifetime = 1.9
		made.spread = 32.0
		made.initial_velocity_min = 3.4
		made.initial_velocity_max = 6.6
		made.angular_velocity_min = -400.0
		made.angular_velocity_max = 400.0
		made.particle_flag_rotate_y = true
		var paper := QuadMesh.new()
		paper.size = Vector2(0.11, 0.07)
		var ink := _flat(Color.WHITE, true)
		ink.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		paper.material = ink
		bit = paper
		var ramp := Gradient.new()
		ramp.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
		ramp.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75])
		ramp.colors = PackedColorArray([Color("#FFC233"), Color("#FF4B5C"), Color("#3E8BFF"), Color("#FFFFFF")])
		made.color_initial_ramp = ramp
	made.mesh = bit
	add_child(made)
	made.emitting = true
	get_tree().create_timer(made.lifetime + 0.4).timeout.connect(made.queue_free)
