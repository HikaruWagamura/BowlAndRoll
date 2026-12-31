extends MeshInstance3D

## The line of light in front of your disc or bowl.

const DASH := 0.62

var _tool := ImmediateMesh.new()
var _paint := StandardMaterial3D.new()


func _ready() -> void:
	mesh = _tool
	_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_paint.vertex_color_use_as_albedo = true
	_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = _paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-40, -2, -90), Vector3(80, 6, 100))


func clear() -> void:
	_tool.clear_surfaces()


static func tint_for(power: float) -> Color:
	var cool := Color(0.20, 0.90, 1.0)
	var hot := Color(1.0, 0.20, 0.16)
	return cool.lerp(Color.WHITE, 0.35 * smoothstep(0.4, 0.8, power)).lerp(hot, smoothstep(0.84, 0.97, power))


## A straight or bending run of points. step is one dash and its gap.
func lay(points: PackedVector3Array, from: float, to: float, width: float, step: float, lift: float, power: float) -> void:
	_tool.clear_surfaces()
	if points.size() < 2 or to <= from:
		return
	var run := PackedFloat32Array([0.0])
	for i in range(1, points.size()):
		run.append(run[i - 1] + points[i].distance_to(points[i - 1]))
	var end := minf(to, run[run.size() - 1])
	var tint := tint_for(power)
	var slide := fposmod(float(Time.get_ticks_msec()) * 0.0006, 1.0) * step
	var at := from + slide - step
	var open := false
	while at < end:
		var a := maxf(at, from)
		var b := minf(at + step * DASH, end)
		at += step
		if b - a < step * 0.05:
			continue
		var pa := _spot(points, run, a)
		var pb := _spot(points, run, b)
		var along := pb - pa
		along.y = 0.0
		if along.length() < 0.0001:
			continue
		var across := along.normalized().cross(Vector3.UP) * width * 0.5
		var ahead := along.normalized() * width * 0.22
		var up := Vector3.UP * lift
		var fade_a := Color(tint, 1.0 * (1.0 - 0.6 * (a - from) / maxf(to - from, 0.01)))
		var fade_b := Color(tint, 1.0 * (1.0 - 0.6 * (b - from) / maxf(to - from, 0.01)))
		if not open:
			_tool.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
			open = true
		# A dark edge first, so the light reads on pale wood and bright grass.
		var rim := Color(0.0, 0.06, 0.16, fade_a.a * 0.55)
		var wide := across * 1.55
		var sit := Vector3.UP * lift * 0.7
		for corner in [pa - wide - ahead, pb - wide + ahead, pb + wide + ahead, pa - wide - ahead, pb + wide + ahead, pa + wide - ahead]:
			_tool.surface_set_color(rim)
			_tool.surface_add_vertex(corner + sit)
		for corner in [[pa - across, fade_a], [pb - across, fade_b], [pb + across, fade_b], [pa - across, fade_a], [pb + across, fade_b], [pa + across, fade_a]]:
			_tool.surface_set_color(corner[1])
			_tool.surface_add_vertex(corner[0] + up)
	if open:
		_tool.surface_end()


func _spot(points: PackedVector3Array, run: PackedFloat32Array, at: float) -> Vector3:
	for i in range(1, points.size()):
		if run[i] >= at:
			var gap := maxf(run[i] - run[i - 1], 0.00001)
			return points[i - 1].lerp(points[i], (at - run[i - 1]) / gap)
	return points[points.size() - 1]
