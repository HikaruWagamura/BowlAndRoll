class_name RangeGreen
extends Node3D

## Topgolf-style bowls range. Overview camera, scoring rings, ramps, water.

const SURFACE_Y := 0.0
const NEAR_Z := 2.6

var course: Dictionary = {}
var tee := Vector3(0.0, 0.0, -2.2)
var LENGTH := 54.0
var HALF_WIDTH := 14.5
var FAR_Z := -54.0
var chase := false
var pose_lock := false
var water_spots: Array = []
var sand_spots: Array = []
var tree_spots: Array = []
var bumps: Array = []
var ramps: Array = []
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
var _cam_pos := Vector3(0.0, 18.0, 8.0)
var _cam_look := Vector3(0.0, 0.0, -28.0)
var _cam_fov := 38.0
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
	FAR_Z = -LENGTH
	patches = next["patches"]
	holes = next["holes"]
	water_spots = next["waters"]
	sand_spots = next["sands"]
	bumps = next["bumps"]
	ramps = next.get("ramps", [])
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
	for ramp in ramps:
		h += _ramp_height(x, z, ramp)
	for pond in water_spots:
		var at: Vector3 = pond["pos"]
		var radius: float = float(pond["radius"])
		var u := Vector2(x - at.x, z - at.z).length() / maxf(radius, 0.4)
		if u < 1.0:
			h -= 0.18 * (1.0 - u * u)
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


func _ramp_height(x: float, z: float, ramp: Dictionary) -> float:
	var at: Vector3 = ramp["pos"]
	var hx: float = float(ramp["hx"])
	var hz: float = float(ramp["hz"])
	if absf(x - at.x) > hx or absf(z - at.z) > hz:
		return 0.0
	var near_z := at.z + hz
	var t := clampf((near_z - z) / maxf(hz * 2.0, 0.2), 0.0, 1.0)
	var edge := 1.0 - clampf((absf(x - at.x) - hx * 0.55) / maxf(hx * 0.45, 0.05), 0.0, 1.0)
	return float(ramp["height"]) * t * edge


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
	_build_dash()
	_build_tee()
	_build_zones()
	_build_holes()
	_build_ramps()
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
	_mat = tee
	_head = Vector3(0.0, 0.0, FAR_Z * 0.55)
	_shot_pos = tee


func _overview_pos() -> Vector3:
	return Vector3(0.0, 20.5, tee.z + 10.5)


func _overview_look() -> Vector3:
	return Vector3(0.0, 0.05, FAR_Z * 0.58)


func _process(delta: float) -> void:
	if _camera == null or pose_lock:
		return
	var goal_pos := _overview_pos()
	var goal_look := _overview_look()
	var goal_fov := 38.0
	var response := 4.2
	if _head_hold:
		goal_pos = _head + Vector3(0.0, 7.2, 9.5)
		goal_look = _head + Vector3(0.0, 0.08, 0.0)
		goal_fov = 40.0
		response = 2.8
	elif chase and _shot_live:
		var cam_x := clampf(_shot_pos.x, -HALF_WIDTH * 0.45, HALF_WIDTH * 0.45)
		goal_pos = Vector3(cam_x, 8.5, _shot_pos.z + 9.0)
		goal_look = Vector3(cam_x, 0.12, _shot_pos.z - 14.0)
		goal_fov = 42.0
		response = 3.6
	elif chase and _aiming and not _shot_live:
		goal_pos = Vector3(_shot_pos.x, 2.2, _shot_pos.z + 4.4)
		goal_look = Vector3(0.0, 0.2, _shot_pos.z - 16.0)
		goal_fov = 46.0
		response = 3.2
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
	_camera.fov = 38.0
	_camera.near = 0.08
	_camera.far = 220.0
	_camera.current = true
	add_child(_camera)


func _build_outfield() -> void:
	var rough := _grass_material(Color(0.30, 0.68, 0.22), Color(0.18, 0.50, 0.14), 1.8, 80.0, 0.02, true, 2.2)
	_quad(Vector3(0.0, -0.08, -LENGTH * 0.5), Vector2(HALF_WIDTH * 5.5, LENGTH + 28.0), rough)


func _build_fairway() -> void:
	var nx := 22
	var nz := 48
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
	var rail := _lit(Color(0.92, 0.86, 0.42), 0.45, 0.12, Color(1.0, 0.9, 0.4), 0.08)
	_box(self, Vector3(HALF_WIDTH + 0.12, 0.06, -LENGTH * 0.5 + NEAR_Z * 0.5), Vector3(0.22, 0.12, LENGTH + NEAR_Z), rail)
	_box(self, Vector3(-HALF_WIDTH - 0.12, 0.06, -LENGTH * 0.5 + NEAR_Z * 0.5), Vector3(0.22, 0.12, LENGTH + NEAR_Z), rail)


func _build_dash() -> void:
	var z := -4.0
	while z > FAR_Z + 6.0:
		_box(self, Vector3(0.0, 0.03, z), Vector3(0.16, 0.02, 0.85), _white_line)
		z -= 1.55


func _build_tee() -> void:
	_ring(Vector3(tee.x, 0.04, tee.z), 1.15, 0.98, _white_line)
	_ring(Vector3(tee.x, 0.035, tee.z), 0.28, 0.08, _white_line)


func _build_zones() -> void:
	for patch in patches:
		_paint_ring(patch["pos"], float(patch["radius"]), patch["color"], str(patch["name"]), int(patch["gold"]))


func _build_holes() -> void:
	for hole in holes:
		_paint_ring(hole["pos"], float(hole["radius"]), hole["color"], str(hole["name"]), int(hole["gold"]))
		var at: Vector3 = hole["pos"]
		var y := height_at(at.x, at.z)
		_cylinder(self, Vector3(at.x, y - 0.12, at.z), float(hole["radius"]) * 0.22, 0.28, _lit(Color(0.04, 0.02, 0.01), 0.95), Vector3.ZERO, 18, false, true, true)


func _paint_ring(at: Vector3, radius: float, color: Color, caption: String, gold: int) -> void:
	var y := height_at(at.x, at.z) + 0.035
	var glow := Color(color.r, color.g, color.b, 0.92)
	var inner := Color(color.r * 0.55, color.g * 0.55, color.b * 0.55, 0.88)
	var outer_mat := _lit(glow, 0.28, 0.12, color, 0.85)
	outer_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var mid_mat := _lit(inner, 0.35, 0.08, color * 0.7, 0.45)
	mid_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var core := _lit(Color(color.r, color.g, color.b, 0.55), 0.4, 0.0, color, 0.25)
	core.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_cylinder(self, Vector3(at.x, y, at.z), radius, 0.045, outer_mat, Vector3.ZERO, 36, false)
	_cylinder(self, Vector3(at.x, y + 0.012, at.z), radius * 0.72, 0.04, mid_mat, Vector3.ZERO, 32, false)
	_cylinder(self, Vector3(at.x, y + 0.02, at.z), radius * 0.42, 0.035, core, Vector3.ZERO, 24, false)
	var tag := _flat_label(caption if caption.begins_with("BONUS") else str(gold), 0.95 if gold >= 500 else 0.78)
	tag.position = Vector3(at.x, y + 0.06, at.z)
	add_child(tag)


func _build_ramps() -> void:
	var deck := _lit(Color(0.18, 0.42, 0.92), 0.42, 0.08, Color(0.35, 0.6, 1.0), 0.35)
	var rail := _lit(Color(0.12, 0.18, 0.32), 0.55)
	var arrow := _lit(Color(0.55, 0.85, 1.0), 0.3, 0.0, Color(0.7, 0.95, 1.0), 0.55)
	for ramp in ramps:
		var at: Vector3 = ramp["pos"]
		var hx: float = float(ramp["hx"])
		var hz: float = float(ramp["hz"])
		var rise: float = float(ramp["height"])
		var near_z := at.z + hz
		var far_z := at.z - hz
		_wedge(Vector3(at.x, 0.0, at.z), hx * 2.0, hz * 2.0, rise, deck)
		_box(self, Vector3(at.x - hx, rise * 0.55, at.z), Vector3(0.08, rise + 0.12, hz * 2.0), rail)
		_box(self, Vector3(at.x + hx, rise * 0.55, at.z), Vector3(0.08, rise + 0.12, hz * 2.0), rail)
		_box(self, Vector3(at.x, rise + 0.04, far_z + 0.4), Vector3(hx * 1.2, 0.05, 0.7), arrow)
		var title := "RAMP" if str(ramp.get("kind", "")) == "jump" else "HIGH JUMP"
		var tag := _flat_label(title, 0.42)
		tag.position = Vector3(at.x, rise + 0.12, at.z)
		add_child(tag)


func _wedge(at: Vector3, width: float, depth: float, rise: float, mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := width * 0.5
	var hd := depth * 0.5
	var n := Vector3(at.x - hw, 0.02, at.z + hd)
	var f := Vector3(at.x - hw, rise, at.z - hd)
	var n2 := Vector3(at.x + hw, 0.02, at.z + hd)
	var f2 := Vector3(at.x + hw, rise, at.z - hd)
	_tri(st, n, n2, f2)
	_tri(st, n, f2, f)
	_tri(st, n, f, Vector3(n.x, 0.02, f.z))
	_tri(st, n2, Vector3(n2.x, 0.02, f2.z), f2)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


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
	var bank := _lit(Color(0.55, 0.48, 0.28), 0.82)
	var water := _lit(Color(0.12, 0.42, 0.72, 0.92), 0.08, 0.22, Color(0.25, 0.6, 0.9), 0.4)
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var rock := _lit(Color(0.62, 0.60, 0.56), 0.78)
	for pond in water_spots:
		var at: Vector3 = pond["pos"]
		var radius: float = float(pond["radius"])
		var y := height_at(at.x, at.z)
		_cylinder(self, Vector3(at.x, y + 0.02, at.z), radius * 1.12, 0.12, bank, Vector3.ZERO, 28, false)
		_cylinder(self, Vector3(at.x, y + 0.07, at.z), radius * 0.96, 0.1, water, Vector3.ZERO, 28, false)
		_box(self, Vector3(at.x + 0.35, y + 0.28, at.z - 0.2), Vector3(0.7, 0.38, 0.55), rock)


func _build_sand() -> void:
	var sand := _lit(Color(0.90, 0.78, 0.48), 0.92)
	var lip := _lit(Color(0.62, 0.48, 0.26), 0.8)
	for trap in sand_spots:
		var at: Vector3 = trap["pos"]
		var radius: float = float(trap["radius"])
		var y := height_at(at.x, at.z)
		_cylinder(self, Vector3(at.x, y + 0.015, at.z), radius * 1.12, 0.1, lip, Vector3.ZERO, 24, false)
		_cylinder(self, Vector3(at.x, y + 0.045, at.z), radius * 0.96, 0.08, sand, Vector3.ZERO, 24, false)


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


func _ring(at: Vector3, outer_r: float, inner_r: float, mat: Material) -> void:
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
	add_child(mi)
