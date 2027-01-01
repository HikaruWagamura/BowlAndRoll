extends Node3D

## The aiming guide in both games: a trail of white pearls lying along the
## path, smaller and fainter the further they go.

const PEARL := preload("res://shaders/pearl.gdshader")
const SHADOW := preload("res://shaders/pearl_shadow.gdshader")
const MOST := 32

var _balls: MultiMeshInstance3D
var _shades: MultiMeshInstance3D
var _ink := ShaderMaterial.new()


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 24
	ball.rings = 12
	var white := ShaderMaterial.new()
	white.shader = PEARL
	white.render_priority = 5
	ball.material = white
	var flat := PlaneMesh.new()
	flat.size = Vector2(2.0, 2.0)
	_ink.shader = SHADOW
	_ink.render_priority = 4
	flat.material = _ink
	_shades = _many(flat)
	_balls = _many(ball)


func _many(mesh: Mesh) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = mesh
	many.instance_count = MOST
	many.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-40, -2, -90), Vector3(80, 6, 100))
	add_child(node)
	return node


## Brown shade on the wood in place of green on the grass.
func on_wood() -> void:
	_ink.set_shader_parameter("ink", Color(0.24, 0.10, 0.0))


func clear() -> void:
	if _balls != null:
		_balls.multimesh.visible_instance_count = 0
		_shades.multimesh.visible_instance_count = 0


## points is the path. Pearls of this radius go from one distance to another,
## one every gap, fading towards fade_to. lift is how far above the path the
## shadows lie.
func lay(points: PackedVector3Array, from: float, to: float, radius: float, gap: float, lift: float, fade_to: float) -> void:
	clear()
	if points.size() < 2:
		return
	var run := PackedFloat32Array([0.0])
	for i in range(1, points.size()):
		run.append(run[i - 1] + points[i].distance_to(points[i - 1]))
	var end := minf(to, run[run.size() - 1])
	var count := mini(MOST, int(floor((end - from) / gap)) + 1)
	if end < from or count <= 0:
		return
	# Furthest first, so a near pearl is drawn over the one behind it.
	for n in count:
		var at := from + gap * float(count - 1 - n)
		var part := at / maxf(fade_to, 0.001)
		var size := radius * (1.0 - 0.25 * minf(part, 1.0))
		var seen := 1.0 - 0.86 * smoothstep(0.30, 1.0, part)
		var here := _spot(points, run, at)
		var tell := Color(seen, 0.0, 0.0, 0.0)
		_balls.multimesh.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3(here.x, here.y + size + lift * 0.4, here.z)))
		_balls.multimesh.set_instance_custom_data(n, tell)
		_shades.multimesh.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3(size * 1.75, 1.0, size * 1.75)), Vector3(here.x + size * 0.5, here.y + lift, here.z)))
		_shades.multimesh.set_instance_custom_data(n, tell)
	_balls.multimesh.visible_instance_count = count
	_shades.multimesh.visible_instance_count = count


func _spot(points: PackedVector3Array, run: PackedFloat32Array, at: float) -> Vector3:
	for i in range(1, points.size()):
		if run[i] >= at:
			var gap := maxf(run[i] - run[i - 1], 0.00001)
			return points[i - 1].lerp(points[i], (at - run[i - 1]) / gap)
	return points[points.size() - 1]
