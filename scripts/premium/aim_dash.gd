extends MeshInstance3D

## The line of light in front of your disc or bowl.

const RIBBON := preload("res://shaders/aim_ribbon.gdshader")
const STEPS := 64

var _tool := ImmediateMesh.new()
var _paint := ShaderMaterial.new()


func _ready() -> void:
	mesh = _tool
	_paint.shader = RIBBON
	_paint.render_priority = 4
	material_override = _paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-40, -2, -90), Vector3(80, 6, 100))


func clear() -> void:
	_tool.clear_surfaces()


static func tint_for(power: float) -> Color:
	var cool := Color(0.36, 0.84, 1.0)
	var warm := Color(1.0, 0.80, 0.34)
	var hot := Color(1.0, 0.27, 0.20)
	return cool.lerp(warm, smoothstep(0.55, 0.80, power)).lerp(hot, smoothstep(0.86, 0.98, power))


## A straight or bending run of points, drawn from one distance to another.
## width is the soft glow; the bright thread is a small part of it.
func lay(points: PackedVector3Array, from: float, to: float, width: float, lift: float, power: float, on_wood: bool = false) -> void:
	_tool.clear_surfaces()
	if points.size() < 2:
		return
	var run := PackedFloat32Array([0.0])
	for i in range(1, points.size()):
		run.append(run[i - 1] + points[i].distance_to(points[i - 1]))
	var end := minf(to, run[run.size() - 1])
	if end - from < width * 1.6:
		return
	_paint.set_shader_parameter("tint", tint_for(power))
	_paint.set_shader_parameter("total", end - from)
	_paint.set_shader_parameter("half_wide", width * 0.5)
	_paint.set_shader_parameter("pace", power)
	_paint.set_shader_parameter("on_wood", 1.0 if on_wood else 0.0)
	_tool.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var gap := (end - from) / float(STEPS)
	for i in STEPS + 1:
		var at := from + gap * float(i)
		var here := _spot(points, run, at)
		var along := _spot(points, run, minf(at + gap, end)) - _spot(points, run, maxf(at - gap, 0.0))
		along.y = 0.0
		if along.length() < 0.00001:
			along = Vector3.FORWARD
		var across := along.normalized().cross(Vector3.UP) * width * 0.5
		_tool.surface_set_uv(Vector2(-1.0, at - from))
		_tool.surface_add_vertex(here - across + Vector3.UP * lift)
		_tool.surface_set_uv(Vector2(1.0, at - from))
		_tool.surface_add_vertex(here + across + Vector3.UP * lift)
	_tool.surface_end()


func _spot(points: PackedVector3Array, run: PackedFloat32Array, at: float) -> Vector3:
	for i in range(1, points.size()):
		if run[i] >= at:
			var gap := maxf(run[i] - run[i - 1], 0.00001)
			return points[i - 1].lerp(points[i], (at - run[i - 1]) / gap)
	return points[points.size() - 1]
