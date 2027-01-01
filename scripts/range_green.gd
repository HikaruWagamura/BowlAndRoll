class_name RangeGreen
extends Node3D

## Topgolf-style bowls range. Behind-the-bowl camera, mixed patches, banks, water.

const SURFACE_Y := 0.0
## Idle sit: closer and lower than the old map view, but not the lawn
## match close-up. Bowl sits up the frame so a full pull has grass under it.
const FOLLOW_Y := 0.92
const FOLLOW_BACK := 2.45
const FOLLOW_AHEAD := 7.2
const FOLLOW_FOV := 48.0
const PAINT_LIFT := 0.008
const PAINT_THICK := 0.01

var course: Dictionary = {}
var tee := Vector3(0.0, 0.0, -3.2)
var LENGTH := 72.0
var HALF_WIDTH := 14.5
var NEAR_Z := 6.0
var FAR_Z := -72.0
var chase := true
var pose_lock := false
var drop_fast := false
var water_spots: Array = []
var sand_spots: Array = []
var tree_spots: Array = []
var bumps: Array = []
var patches: Array = []
var holes: Array = []

var _camera: Camera3D
var _grass_shader: Shader
var _wood_shader: Shader
var _lawn_tex: Texture2D
var _wood_mat: ShaderMaterial
var _white_line: StandardMaterial3D
var _gold: StandardMaterial3D
var _leaf_mats: Array[StandardMaterial3D] = []
var _trunk_mat: StandardMaterial3D
var _cam_pos := Vector3(0.0, 0.92, -0.75)
var _cam_look := Vector3(0.0, 0.18, -10.4)
var _cam_fov := 48.0
var _cam_ready := false
var _shot_pos := Vector3.ZERO
var _shot_live := false
var _aiming := false
var _mat := Vector3.ZERO
var _head := Vector3.ZERO
var _head_hold := false


func setup_course(next: Dictionary) -> void:
	course = next
	tee = next["tee"]
	LENGTH = float(next["length"])
	HALF_WIDTH = float(next["half"])
	NEAR_Z = float(next.get("near", 6.0))
	FAR_Z = -LENGTH
	patches = next["patches"]
	holes = next["holes"]
	water_spots = next["waters"]
	sand_spots = next["sands"]
	bumps = next["bumps"]
	tree_spots = next["trees"]
	_mat = tee
	_head = Vector3(0.0, 0.0, FAR_Z * 0.55)
	_shot_pos = tee


func height_at(x: float, z: float) -> float:
	var h := 0.0
	for bump in bumps:
		var at: Vector3 = bump["pos"]
		var radius: float = maxf(float(bump["radius"]), 0.4)
		var rise: float = float(bump["height"])
		var u := Vector2(x - at.x, z - at.z).length() / radius
		if u < 1.0:
			var w := 1.0 - u * u
			h += rise * w * w
	for pond in water_spots:
		var at: Vector3 = pond["pos"]
		var rx := float(pond.get("rx", pond["radius"]))
		var rz := float(pond.get("rz", pond["radius"]))
		var dx := (x - at.x) / maxf(rx, 0.4)
		var dz := (z - at.z) / maxf(rz, 0.4)
		var u2 := dx * dx + dz * dz
		if u2 < 1.0:
			h -= 0.08 * (1.0 - u2)
	for trap in sand_spots:
		var at: Vector3 = trap["pos"]
		var radius: float = float(trap["radius"])
		var u := Vector2(x - at.x, z - at.z).length() / maxf(radius, 0.4)
		if u < 1.0:
			h -= 0.08 * (1.0 - u * u)
	for hole in holes:
		var at: Vector3 = hole["pos"]
		var radius: float = float(hole["radius"])
		var cup_u := Vector2(x - at.x, z - at.z).length() / maxf(radius * 0.42, 0.35)
		if cup_u < 0.55:
			h -= 0.22
		elif cup_u < 1.0:
			h -= 0.08 * (1.0 - cup_u * cup_u)
	return h


func _ready() -> void:
	_grass_shader = load("res://shaders/grass.gdshader")
	_lawn_tex = load("res://assets/grass/lawn_cut.jpg")
	_wood_shader = load("res://shaders/wood.gdshader")
	_wood_mat = ShaderMaterial.new()
	_wood_mat.shader = _wood_shader
	_white_line = _lit(Color(0.98, 0.99, 0.96), 0.42, 0.0, Color(0.95, 1.0, 0.96), 0.18)
	_gold = _lit(Color(0.95, 0.78, 0.32), 0.38, 0.45, Color(1.0, 0.86, 0.4), 0.15)
	_trunk_mat = _lit(Color(0.40, 0.26, 0.14), 0.86)
	for green in [Color(0.20, 0.72, 0.28), Color(0.12, 0.55, 0.22), Color(0.32, 0.82, 0.30)]:
		_leaf_mats.append(_lit(green, 0.9))
	_build_environment()
	_build_lights()
	_build_camera()
	_build_outfield()
	_build_fairway()
	_build_banks()
	_build_dash()
	_build_tee()
	_build_zones()
	_build_holes()
	_build_water()
	_build_sand()
	_build_trees()
	_build_clubhouse()


func view_camera() -> Camera3D:
	return _camera


func note_delivery(pos: Vector3, _vel: Vector3, live: bool, mat: Vector3, head_at: Vector3, aiming: bool = false) -> void:
	_shot_pos = pos
	_shot_live = live
	_mat = mat
	_aiming = aiming
	if not _head_hold:
		_head = head_at


func focus_rest(at: Vector3) -> void:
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
	_head = Vector3(0.0, 0.0, FAR_Z * 0.55)
	_shot_pos = tee


func _follow_pos() -> Vector3:
	return Vector3(0.0, FOLLOW_Y, tee.z + FOLLOW_BACK)


func _follow_look() -> Vector3:
	return Vector3(0.0, 0.16, tee.z - FOLLOW_AHEAD)


func _overview_pos() -> Vector3:
	return Vector3(0.0, 72.0, tee.z + 12.0)


func _overview_look() -> Vector3:
	return Vector3(0.0, 0.0, FAR_Z * 0.48)


func _process(delta: float) -> void:
	if _camera == null or pose_lock:
		return
	var goal_pos := _follow_pos()
	var goal_look := _follow_look()
	var goal_fov := FOLLOW_FOV
	var response := 4.6
	if not chase:
		goal_pos = _overview_pos()
		goal_look = _overview_look()
		goal_fov = 48.0
		response = 5.0
	if _head_hold:
		goal_pos = _head + Vector3(0.0, 6.4, 11.0)
		goal_look = _head + Vector3(0.0, 0.12, -5.0)
		goal_fov = 40.0
		response = 2.8
	elif chase and _shot_live:
		var cam_x := clampf(_shot_pos.x, -HALF_WIDTH * 0.45, HALF_WIDTH * 0.45)
		goal_pos = Vector3(cam_x, 2.8, _shot_pos.z + 4.6)
		goal_look = Vector3(cam_x, 0.14, _shot_pos.z - 12.0)
		goal_fov = 46.0
		response = 3.6
	elif chase and _aiming and not _shot_live:
		goal_pos = _follow_pos()
		goal_look = _follow_look()
		goal_fov = FOLLOW_FOV
		response = 3.4
	if drop_fast and chase and not _shot_live:
		response = 9.2
		if _cam_pos.distance_to(_follow_pos()) < 1.15:
			drop_fast = false
	goal_pos.y = maxf(goal_pos.y, 0.5)
	if not _cam_ready:
		_cam_pos = goal_pos
		_cam_look = goal_look
		_cam_fov = goal_fov
		_cam_ready = true
	var blend := 1.0 - exp(-response * delta)
	_cam_pos = _cam_pos.lerp(goal_pos, blend)
	_cam_look = _cam_look.lerp(goal_look, blend)
	_cam_fov = lerpf(_cam_fov, goal_fov, blend)
	_camera.position = _cam_pos
	_camera.fov = _cam_fov
	var toward := _cam_look - _cam_pos
	if toward.length() > 0.5 and absf(toward.normalized().dot(Vector3.UP)) < 0.96:
		_camera.look_at(_cam_look, Vector3.UP)


func _build_environment() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.32, 0.62, 0.98)
	sky_mat.sky_horizon_color = Color(0.72, 0.88, 1.0)
	sky_mat.ground_bottom_color = Color(0.18, 0.42, 0.22)
	sky_mat.ground_horizon_color = Color(0.70, 0.86, 0.62)
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.90, 0.94, 1.0)
	env.ambient_light_energy = 0.78
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	# Same last step as the lawn, set to change nothing. Some phones keep the
	# lawn's final picture on screen when the next game skips this step.
	env.adjustment_enabled = true
	env.fog_enabled = false
	world.environment = env
	add_child(world)


func _build_lights() -> void:
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.97, 0.90)
	sun.light_energy = 1.28
	sun.shadow_enabled = false
	sun.look_at_from_position(Vector3.ZERO, Vector3(0.22, -1.15, -0.2), Vector3.UP)
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.light_color = Color(0.70, 0.82, 1.0)
	fill.light_energy = 0.42
	fill.look_at_from_position(Vector3.ZERO, Vector3(-0.4, -0.8, -0.2), Vector3.UP)
	add_child(fill)


func _build_camera() -> void:
	_camera = Camera3D.new()
	_camera.name = "GameCamera"
	_camera.fov = FOLLOW_FOV
	_camera.near = 0.08
	_camera.far = 360.0
	_camera.current = true
	add_child(_camera)


func _build_outfield() -> void:
	var rough := _grass_material(Color(0.30, 0.68, 0.22), Color(0.18, 0.50, 0.14), 1.8, 80.0, 0.02, true, 2.2)
	_quad(Vector3(0.0, -0.08, -LENGTH * 0.5), Vector2(HALF_WIDTH * 5.5, LENGTH + 28.0), rough)


func _build_fairway() -> void:
	var nx := 22
	var nz := 60
	var min_x := -HALF_WIDTH
	var max_x := HALF_WIDTH
	var min_z := FAR_Z
	var max_z := NEAR_Z
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idxs := PackedInt32Array()
	for j in nz + 1:
		var tz := float(j) / float(nz)
		var z := lerpf(max_z, min_z, tz)
		for i in nx + 1:
			var tx := float(i) / float(nx)
			var x := lerpf(min_x, max_x, tx)
			var y := height_at(x, z)
			verts.append(Vector3(x, y, z))
			uvs.append(Vector2(x * 0.28, z * 0.28))
			var hx := height_at(x + 0.25, z) - y
			var hz := height_at(x, z + 0.25) - y
			var n := Vector3(-hx, 0.25, -hz)
			if n.length() < 0.001:
				n = Vector3.UP
			norms.append(n.normalized())
	for j in nz:
		for i in nx:
			var a := j * (nx + 1) + i
			var b := a + 1
			var c := a + nx + 1
			var d := c + 1
			idxs.append_array(PackedInt32Array([a, c, b, b, c, d]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idxs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var surface := MeshInstance3D.new()
	surface.name = "PlayingGreen"
	surface.mesh = mesh
	surface.material_override = _grass_material(
		Color(0.42, 0.84, 0.22),
		Color(0.22, 0.64, 0.16),
		0.85,
		HALF_WIDTH,
		0.04,
		true,
		0.85
	)
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(surface)


func _build_dash() -> void:
	var z := -4.0
	while z > FAR_Z + 6.0:
		_box(self, Vector3(0.0, 0.03, z), Vector3(0.16, 0.02, 0.85), _white_line)
		z -= 1.55


func _build_tee() -> void:
	_ring(Vector3(tee.x, 0.04, tee.z), 1.15, 0.98, _white_line)
	_ring(Vector3(tee.x, 0.035, tee.z), 0.28, 0.08, _white_line)


func _build_banks() -> void:
	var timber: Material = _wood_mat if _wood_mat != null else _lit(Color(0.46, 0.30, 0.14), 0.74)
	var cap := _lit(Color(0.93, 0.86, 0.62), 0.48, 0.08, Color(1.0, 0.92, 0.55), 0.12)
	var ditch := _lit(Color(0.16, 0.12, 0.07), 0.94)
	var inner := _white_line
	var h := 0.68
	var w := 1.05
	var span_z := NEAR_Z - FAR_Z
	var center_z := (NEAR_Z + FAR_Z) * 0.5
	_box(self, Vector3(-HALF_WIDTH - w * 0.5, h * 0.5, center_z), Vector3(w, h, span_z + w * 2.0), timber)
	_box(self, Vector3(HALF_WIDTH + w * 0.5, h * 0.5, center_z), Vector3(w, h, span_z + w * 2.0), timber)
	_box(self, Vector3(0.0, h * 0.5, NEAR_Z + w * 0.5), Vector3(HALF_WIDTH * 2.0 + w * 2.0, h, w), timber)
	_box(self, Vector3(0.0, h * 0.5, FAR_Z - w * 0.5), Vector3(HALF_WIDTH * 2.0 + w * 2.0, h, w), timber)
	_box(self, Vector3(-HALF_WIDTH - w * 0.5, h + 0.04, center_z), Vector3(w * 0.92, 0.08, span_z + w * 1.85), cap)
	_box(self, Vector3(HALF_WIDTH + w * 0.5, h + 0.04, center_z), Vector3(w * 0.92, 0.08, span_z + w * 1.85), cap)
	_box(self, Vector3(0.0, h + 0.04, NEAR_Z + w * 0.5), Vector3(HALF_WIDTH * 2.0 + w * 1.85, 0.08, w * 0.92), cap)
	_box(self, Vector3(0.0, h + 0.04, FAR_Z - w * 0.5), Vector3(HALF_WIDTH * 2.0 + w * 1.85, 0.08, w * 0.92), cap)
	_box(self, Vector3(-HALF_WIDTH + 0.32, 0.02, center_z), Vector3(0.64, 0.06, span_z - 0.4), ditch)
	_box(self, Vector3(HALF_WIDTH - 0.32, 0.02, center_z), Vector3(0.64, 0.06, span_z - 0.4), ditch)
	_box(self, Vector3(0.0, 0.02, NEAR_Z - 0.32), Vector3(HALF_WIDTH * 2.0 - 0.4, 0.06, 0.64), ditch)
	_box(self, Vector3(0.0, 0.02, FAR_Z + 0.32), Vector3(HALF_WIDTH * 2.0 - 0.4, 0.06, 0.64), ditch)
	_box(self, Vector3(-HALF_WIDTH + 0.70, 0.045, center_z), Vector3(0.10, 0.04, span_z - 0.9), inner)
	_box(self, Vector3(HALF_WIDTH - 0.70, 0.045, center_z), Vector3(0.10, 0.04, span_z - 0.9), inner)
	_box(self, Vector3(0.0, 0.045, NEAR_Z - 0.70), Vector3(HALF_WIDTH * 2.0 - 1.4, 0.04, 0.10), inner)
	_box(self, Vector3(0.0, 0.045, FAR_Z + 0.70), Vector3(HALF_WIDTH * 2.0 - 1.4, 0.04, 0.10), inner)
	var post := _lit(Color(0.38, 0.24, 0.12), 0.7)
	var z := NEAR_Z - 1.5
	while z > FAR_Z + 1.5:
		_cylinder(self, Vector3(-HALF_WIDTH - w * 0.15, 1.05, z), 0.07, 2.1, post, Vector3.ZERO, 8, false)
		_cylinder(self, Vector3(HALF_WIDTH + w * 0.15, 1.05, z), 0.07, 2.1, post, Vector3.ZERO, 8, false)
		z -= 5.2


func _build_zones() -> void:
	for patch in patches:
		_paint_patch(patch)


func _paint_patch(patch: Dictionary) -> void:
	var shape := str(patch.get("shape", "circle"))
	var at: Vector3 = patch["pos"]
	var color: Color = patch["color"]
	var caption := str(patch["name"])
	var gold := int(patch["gold"])
	var kind := str(patch.get("kind", "zone"))
	if shape == "rect":
		_paint_rect(at, float(patch["hx"]), float(patch["hz"]), color, caption, gold, kind, float(patch.get("yaw", 0.0)))
	elif shape == "oval":
		_paint_oval(at, float(patch["rx"]), float(patch["rz"]), color, caption, gold, kind)
	else:
		_paint_ring(at, float(patch.get("radius", 1.0)), color, caption, gold, kind)


func _paint_rect(at: Vector3, hx: float, hz: float, color: Color, caption: String, gold: int, kind: String, yaw: float = 0.0) -> void:
	var y := height_at(at.x, at.z) + PAINT_LIFT
	var holder := Node3D.new()
	holder.position = Vector3(at.x, y, at.z)
	holder.rotation.y = yaw
	add_child(holder)
	var outer := _paint_mat(color, 0.88)
	var inner := _paint_mat(color.darkened(0.22), 0.80)
	_box(holder, Vector3.ZERO, Vector3(hx * 2.0, PAINT_THICK, hz * 2.0), outer)
	_box(holder, Vector3(0.0, 0.001, 0.0), Vector3(hx * 1.58, PAINT_THICK, hz * 1.58), inner)
	_stamp_patch_label(Vector3(at.x, y + 0.03, at.z), caption, gold, kind)


func _paint_oval(at: Vector3, rx: float, rz: float, color: Color, caption: String, gold: int, kind: String) -> void:
	var y := height_at(at.x, at.z) + PAINT_LIFT
	var holder := Node3D.new()
	holder.position = Vector3(at.x, y, at.z)
	holder.scale = Vector3(maxf(rx, 0.2), 1.0, maxf(rz, 0.2))
	add_child(holder)
	var outer := _paint_mat(color, 0.88)
	var inner := _paint_mat(color.darkened(0.22), 0.80)
	_cylinder(holder, Vector3.ZERO, 1.0, PAINT_THICK, outer, Vector3.ZERO, 36, false)
	_cylinder(holder, Vector3(0.0, 0.001, 0.0), 0.78, PAINT_THICK, inner, Vector3.ZERO, 32, false)
	_stamp_patch_label(Vector3(at.x, y + 0.03, at.z), caption, gold, kind)


func _stamp_patch_label(at: Vector3, caption: String, gold: int, kind: String) -> void:
	var text := caption
	if kind == "bonus":
		text = "BONUS x2"
	elif kind != "half":
		text = str(gold)
	var size := 0.46
	if abs(gold) >= 500:
		size = 0.68
	elif kind == "bonus" or kind == "minus":
		size = 0.50
	elif abs(gold) >= 200:
		size = 0.54
	var tag := _flat_label(text, size)
	tag.position = at
	add_child(tag)


func _build_holes() -> void:
	for hole in holes:
		_paint_ring(hole["pos"], float(hole["radius"]), hole["color"], str(hole["name"]), int(hole["gold"]), "super")
		var at: Vector3 = hole["pos"]
		var y := height_at(at.x, at.z)
		_cylinder(self, Vector3(at.x, y - 0.12, at.z), float(hole["radius"]) * 0.22, 0.28, _lit(Color(0.04, 0.02, 0.01), 0.95), Vector3.ZERO, 18, false, true, true)


func _paint_mat(color: Color, alpha: float) -> StandardMaterial3D:
	var mat := _lit(Color(color.r, color.g, color.b, alpha), 0.62, 0.0, color, 0.42)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return mat


func _paint_ring(at: Vector3, radius: float, color: Color, caption: String, gold: int, kind: String = "zone") -> void:
	var y := height_at(at.x, at.z) + PAINT_LIFT
	var outer_mat := _paint_mat(color, 0.90)
	var mid_mat := _paint_mat(color.darkened(0.18), 0.84)
	var core := _paint_mat(color.lightened(0.08), 0.72)
	var thick := 0.04 if kind == "super" else PAINT_THICK
	_cylinder(self, Vector3(at.x, y, at.z), radius, thick, outer_mat, Vector3.ZERO, 36, false)
	_cylinder(self, Vector3(at.x, y + 0.001, at.z), radius * 0.78, thick, mid_mat, Vector3.ZERO, 32, false)
	_cylinder(self, Vector3(at.x, y + 0.002, at.z), radius * 0.48, thick, core, Vector3.ZERO, 24, false)
	var text := caption
	if kind == "bonus":
		text = "BONUS x2"
	elif kind != "half":
		text = str(gold)
	var size := 0.46
	if abs(gold) >= 500:
		size = 0.68
	elif kind == "bonus" or kind == "minus":
		size = 0.50
	elif abs(gold) >= 200:
		size = 0.54
	var tag := _flat_label(text, size)
	tag.position = Vector3(at.x, y + 0.03, at.z)
	add_child(tag)


func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var n: Vector3 = (b - a).cross(c - a)
	if n.length() < 0.0001:
		n = Vector3.UP
	n = n.normalized()
	st.set_normal(n)
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)


func _build_water() -> void:
	var mud := _lit(Color(0.46, 0.34, 0.16), 0.86)
	var stone := _lit(Color(0.62, 0.58, 0.50), 0.76)
	var dark_stone := _lit(Color(0.40, 0.38, 0.34), 0.82)
	var deep := _lit(Color(0.06, 0.30, 0.52), 0.18, 0.08, Color(0.10, 0.42, 0.66), 0.35)
	var water := _lit(Color(0.14, 0.58, 0.86), 0.12, 0.06, Color(0.32, 0.78, 1.0), 0.72)
	var foam := _lit(Color(0.88, 0.96, 1.0), 0.32, 0.0, Color(0.92, 0.98, 1.0), 0.22)
	var rng := RandomNumberGenerator.new()
	rng.seed = 90210
	for pond in water_spots:
		var at: Vector3 = pond["pos"]
		var rx: float = float(pond.get("rx", pond["radius"]))
		var rz: float = float(pond.get("rz", pond["radius"]))
		var bowl := Node3D.new()
		bowl.position = Vector3(at.x, 0.0, at.z)
		bowl.scale = Vector3(rx / maxf(rz, 0.2), 1.0, 1.0)
		add_child(bowl)
		_cylinder(bowl, Vector3(0.0, 0.03, 0.0), rz * 1.22, 0.18, mud, Vector3.ZERO, 48, false)
		_cylinder(bowl, Vector3(0.0, 0.06, 0.0), rz * 1.02, 0.10, deep, Vector3.ZERO, 48, false)
		_cylinder(bowl, Vector3(0.0, 0.11, 0.0), rz * 0.94, 0.08, water, Vector3.ZERO, 48, false)
		_ring(Vector3(0.0, 0.16, 0.0), rz * 1.05, rz * 0.88, foam, bowl)
		for i in 16:
			var ang := TAU * float(i) / 16.0 + rng.randf_range(-0.06, 0.06)
			var dist := rng.randf_range(1.05, 1.18)
			var pebble := dark_stone if i % 2 == 0 else stone
			var px := cos(ang) * rx * dist
			var pz := sin(ang) * rz * dist
			_sphere(self, Vector3(at.x + px, 0.14, at.z + pz), rng.randf_range(0.18, 0.32), pebble, 10, false)


func _build_sand() -> void:
	var sand := _lit(Color(0.90, 0.78, 0.48), 0.92)
	var lip := _lit(Color(0.62, 0.48, 0.26), 0.8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4412
	for trap in sand_spots:
		var at: Vector3 = trap["pos"]
		var radius: float = float(trap["radius"])
		var y := height_at(at.x, at.z)
		_cylinder(self, Vector3(at.x, y + 0.015, at.z), radius * 1.12, 0.1, lip, Vector3.ZERO, 28, false)
		_cylinder(self, Vector3(at.x, y + 0.045, at.z), radius * 0.96, 0.08, sand, Vector3.ZERO, 28, false)
		_cylinder(self, Vector3(at.x + radius * 0.28, y + 0.05, at.z - radius * 0.18), radius * 0.55, 0.07, sand, Vector3.ZERO, 20, false)
		_sphere(self, Vector3(at.x + rng.randf_range(-0.4, 0.4), y + 0.12, at.z + rng.randf_range(-0.3, 0.3)), 0.18, lip, 8, false)


func _build_trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 441
	for tree in tree_spots:
		var at: Vector3 = tree["pos"]
		var scale: float = float(tree.get("scale", 1.0))
		var leaf: StandardMaterial3D = _leaf_mats[rng.randi() % _leaf_mats.size()]
		var y := height_at(at.x, at.z)
		var trunk_h := 1.2 * scale
		_cylinder(self, Vector3(at.x, y + trunk_h * 0.5, at.z), 0.1 * scale, trunk_h, _trunk_mat, Vector3.ZERO, 10, true)
		var crown := y + trunk_h + 0.15 * scale
		_sphere(self, Vector3(at.x, crown + 0.5 * scale, at.z), 0.78 * scale, leaf, 12, true)
		_sphere(self, Vector3(at.x, crown + 0.22 * scale, at.z), 0.95 * scale, leaf, 12, true)
		if rng.randf() > 0.45:
			var bloom := _lit(Color(0.92, 0.45, 0.72) if rng.randf() > 0.5 else Color(0.95, 0.82, 0.28), 0.55)
			_sphere(self, Vector3(at.x + 0.55 * scale, 0.22, at.z + 0.2), 0.22 * scale, bloom, 8, false)


func _build_clubhouse() -> void:
	var club := Node3D.new()
	club.name = "Clubhouse"
	club.position = Vector3(0.0, 0.0, FAR_Z - 5.2)
	add_child(club)
	var wall := _lit(Color(0.96, 0.94, 0.90), 0.7)
	var trim := _lit(Color(0.86, 0.84, 0.78), 0.62)
	var roof_mat := _lit(Color(0.22, 0.38, 0.62), 0.5, 0.08)
	var glass := _lit(Color(0.16, 0.32, 0.48), 0.16, 0.35, Color(0.45, 0.7, 0.95), 0.32)
	var door := _lit(Color(0.42, 0.24, 0.16), 0.58)
	_box(club, Vector3(0.0, 0.22, 0.0), Vector3(10.2, 0.44, 6.6), trim)
	_box(club, Vector3(0.0, 2.05, 0.0), Vector3(9.2, 3.3, 5.6), wall)
	var roof := MeshInstance3D.new()
	roof.mesh = _roof_mesh(10.4, 6.8, 1.9)
	roof.position = Vector3(0.0, 3.72, 0.0)
	roof.material_override = roof_mat
	club.add_child(roof)
	_box(club, Vector3(0.0, 4.55, 2.6), Vector3(2.4, 1.7, 0.55), wall)
	_clock(club, Vector3(0.0, 4.72, 2.95))
	var front_z := 2.82
	_box(club, Vector3(0.0, 1.25, front_z), Vector3(1.3, 2.15, 0.12), door)
	for wx in [-2.85, -1.6, 1.6, 2.85]:
		_box(club, Vector3(wx, 1.4, front_z), Vector3(0.82, 1.1, 0.1), glass)
		_box(club, Vector3(wx, 2.9, front_z), Vector3(0.82, 0.74, 0.1), glass)
	var plaque := _lit(Color(0.10, 0.24, 0.42), 0.42, 0.1)
	_box(club, Vector3(0.0, 3.18, front_z + 0.02), Vector3(4.6, 0.62, 0.08), plaque)
	var sign := _label("BOWL & ROLL", 0.32)
	sign.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	sign.position = Vector3(0.0, 3.18, front_z + 0.12)
	club.add_child(sign)
	for side in [-1.0, 1.0]:
		_cylinder(club, Vector3(side * 4.0, 1.7, 4.2), 0.04, 3.4, _gold, Vector3.ZERO, 8, false)
		var flag := _lit(Color(0.12, 0.34, 0.62) if side > 0.0 else Color(0.78, 0.16, 0.22), 0.5)
		_box(club, Vector3(side * 4.38, 3.1, 4.2), Vector3(0.72, 0.42, 0.04), flag)


func _clock(parent: Node3D, pos: Vector3) -> void:
	var rim := _lit(Color(0.14, 0.17, 0.22), 0.4, 0.25)
	var face := _lit(Color(0.98, 0.96, 0.90), 0.4)
	_cylinder(parent, pos, 0.46, 0.08, rim, Vector3(PI * 0.5, 0.0, 0.0), 24, false)
	_cylinder(parent, pos + Vector3(0.0, 0.0, 0.02), 0.36, 0.06, face, Vector3(PI * 0.5, 0.0, 0.0), 24, false)


func _roof_mesh(width: float, depth: float, rise: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := width * 0.5
	var hd := depth * 0.5
	var fl := Vector3(-hw, 0.0, hd)
	var fr := Vector3(hw, 0.0, hd)
	var bl := Vector3(-hw, 0.0, -hd)
	var br := Vector3(hw, 0.0, -hd)
	var rl := Vector3(-hw, rise, 0.0)
	var rr := Vector3(hw, rise, 0.0)
	_tri(st, fl, fr, rr)
	_tri(st, fl, rr, rl)
	_tri(st, br, bl, rl)
	_tri(st, br, rl, rr)
	_tri(st, bl, fl, rl)
	_tri(st, fr, br, rr)
	return st.commit()


func _flat_label(text: String, height_m: float) -> Label3D:
	var label := _label(text, height_m)
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	label.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	return label


func _label(text: String, height_m: float) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font_size = 96
	label.pixel_size = height_m / 96.0
	label.modulate = Color(0.99, 0.98, 0.94)
	label.outline_modulate = Color(0.05, 0.10, 0.2)
	label.outline_size = 14
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return label


func _quad(pos: Vector3, size: Vector2, mat: Material) -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = size
	ground.mesh = plane
	ground.position = pos
	ground.material_override = mat
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)


func _grass_material(a: Color, b: Color, stripe: float, half: float, fade: float, cut: bool, cut_scale: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = _grass_shader
	mat.set_shader_parameter("noise_tex", preload("res://assets/premium/match/noise.png"))
	mat.set_shader_parameter("stripe_a", a)
	mat.set_shader_parameter("stripe_b", b)
	mat.set_shader_parameter("stripe_width", stripe)
	mat.set_shader_parameter("half_width", half)
	mat.set_shader_parameter("depth_fade", fade)
	if cut and _lawn_tex != null:
		mat.set_shader_parameter("grass_tex", _lawn_tex)
		mat.set_shader_parameter("grass_tex_scale", cut_scale)
		mat.set_shader_parameter("use_grass_tex", true)
	return mat


func _lit(color: Color, roughness: float, metallic: float = 0.0, emission: Color = Color(0, 0, 0), emission_energy: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	if emission_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = emission
		mat.emission_energy_multiplier = emission_energy
	return mat


func _box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = rot
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


func _cylinder(parent: Node3D, pos: Vector3, radius: float, height: float, mat: Material, rot: Vector3 = Vector3.ZERO, segments: int = 16, shadows: bool = false, cap_top: bool = true, cap_bottom: bool = true) -> void:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = segments
	mesh.cap_top = cap_top
	mesh.cap_bottom = cap_bottom
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = rot
	mi.material_override = mat
	if not shadows:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


func _sphere(parent: Node3D, pos: Vector3, radius: float, mat: Material, segments: int = 12, shadows: bool = false) -> void:
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = segments
	mesh.rings = maxi(4, segments / 2)
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = mat
	if not shadows:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


func _ring(at: Vector3, outer_r: float, inner_r: float, mat: Material, parent: Node3D = null) -> void:
	var mi := MeshInstance3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 36
	for i in segs:
		var a0 := TAU * float(i) / float(segs)
		var a1 := TAU * float(i + 1) / float(segs)
		var o0 := Vector3(cos(a0) * outer_r, 0.0, sin(a0) * outer_r)
		var o1 := Vector3(cos(a1) * outer_r, 0.0, sin(a1) * outer_r)
		var i0 := Vector3(cos(a0) * inner_r, 0.0, sin(a0) * inner_r)
		var i1 := Vector3(cos(a1) * inner_r, 0.0, sin(a1) * inner_r)
		st.set_normal(Vector3.UP)
		st.add_vertex(o0)
		st.add_vertex(o1)
		st.add_vertex(i1)
		st.add_vertex(o0)
		st.add_vertex(i1)
		st.add_vertex(i0)
	mi.mesh = st.commit()
	mi.position = at
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if parent == null:
		add_child(mi)
	else:
		parent.add_child(mi)
