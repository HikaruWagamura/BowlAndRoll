extends Node3D

## The Crock and Hole table: board, rail, pegs, room, and the people round it.
## Every measure comes from table_metrics, so the picture and the play agree.

const Metrics := preload("res://scripts/table_metrics.gd")
const BankScript := preload("res://scripts/premium/crowd_bank.gd")
const TOP_SHADER := preload("res://shaders/table_top.gdshader")
const ART := "res://assets/premium/match/"

## The bake covers this far from the middle, each way.
const REACH := 17.8 * Metrics.INCH
const RAIL_IN := Metrics.DITCH_OUTER
const RAIL_OUT := 17.1 * Metrics.INCH
const RAIL_TOP := 0.079
const DITCH_FLOOR := -0.079
const TABLE_Y := -0.150
const CUP_DEPTH := 0.060
const CUP_RADIUS := Metrics.HOLE_RADIUS

var bank
var _sparks: GPUParticles3D


func _ready() -> void:
	# The bought board carried its own peg spots and disc height.
	Metrics.club_pegs = []
	Metrics.club_center_y = Metrics.DISC_CENTER_Y
	Metrics.club_ditch_y = Metrics.DITCH_Y
	_board()
	_cup()
	_pegs()
	_table()
	_room()
	_sparks = _spark_burst()


static func _uv(at: Vector3) -> Vector2:
	return Vector2(at.x, at.z) / (REACH * 2.0) + Vector2(0.5, 0.5)


## One mesh for everything the bake can colour. v holds height, tint, and
## where to read the picture when that is not straight down.
func _quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3, shade: Color, reads: Array = []) -> void:
	var points := [a, b, c, a, c, d]
	var from := [0, 1, 2, 0, 2, 3]
	for i in 6:
		tool.set_color(shade)
		tool.set_normal(normal)
		tool.set_uv(reads[from[i]] if reads.size() == 4 else _uv(points[i]))
		tool.add_vertex(points[i])


func _ringed(tool: SurfaceTool, inner: float, outer: float, y: float, steps: int, shade: Color) -> void:
	for i in steps:
		var a := TAU * float(i) / float(steps)
		var b := TAU * float(i + 1) / float(steps)
		var ca := Vector3(cos(a), 0.0, sin(a))
		var cb := Vector3(cos(b), 0.0, sin(b))
		var up := Vector3(0.0, y, 0.0)
		_quad(tool, ca * inner + up, ca * outer + up, cb * outer + up, cb * inner + up, Vector3.UP, shade)


func _wall(tool: SurfaceTool, radius: float, top: float, bottom: float, steps: int, shade: Color, read_at: float, out: float) -> void:
	for i in steps:
		var a := TAU * float(i) / float(steps)
		var b := TAU * float(i + 1) / float(steps)
		var ca := Vector3(cos(a), 0.0, sin(a))
		var cb := Vector3(cos(b), 0.0, sin(b))
		var ra := _uv(ca * read_at)
		var rb := _uv(cb * read_at)
		_quad(tool, ca * radius + Vector3.UP * top, cb * radius + Vector3.UP * top, cb * radius + Vector3.UP * bottom, ca * radius + Vector3.UP * bottom, (ca + cb).normalized() * out, shade, [ra, rb, rb, ra])


func _corner(radius: float, i: int) -> Vector3:
	var a := PI / 8.0 + float(i) * PI / 4.0
	return Vector3(cos(a), 0.0, sin(a)) * (radius / cos(PI / 8.0))


func _board() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var face := Color(1, 1, 1, 1)
	_ringed(tool, CUP_RADIUS, Metrics.SURFACE_RADIUS, 0.0, 120, face)
	_wall(tool, Metrics.SURFACE_RADIUS, 0.0, DITCH_FLOOR, 120, Color(0.62, 0.62, 0.62, 0.3), Metrics.SURFACE_RADIUS * 0.985, 1.0)
	_ringed(tool, Metrics.SURFACE_RADIUS, RAIL_IN * 1.09, DITCH_FLOOR, 120, Color(1, 1, 1, 0.0))
	for i in 8:
		var a := _corner(RAIL_IN, i)
		var b := _corner(RAIL_IN, i + 1)
		var c := _corner(RAIL_OUT, i + 1)
		var d := _corner(RAIL_OUT, i)
		var mid := (a + b).normalized()
		var up := Vector3.UP * RAIL_TOP
		_quad(tool, a + up, d + up, c + up, b + up, Vector3.UP, face)
		# Felt runs up the inside of the rail.
		var felt_a := _uv(_corner(RAIL_IN * 0.93, i) * 0.93)
		var felt_b := _uv(_corner(RAIL_IN * 0.93, i + 1) * 0.93)
		_quad(tool, a + up, b + up, b + Vector3.UP * DITCH_FLOOR, a + Vector3.UP * DITCH_FLOOR, -mid, Color(0.75, 0.75, 0.75, 0.0), [felt_a, felt_b, felt_b, felt_a])
		# The outside face borrows the grain from the top of the rail.
		var hi_a := _uv(_corner(lerpf(RAIL_IN, RAIL_OUT, 0.55), i))
		var hi_b := _uv(_corner(lerpf(RAIL_IN, RAIL_OUT, 0.55), i + 1))
		var lo_a := _uv(_corner(lerpf(RAIL_IN, RAIL_OUT, 0.95), i))
		var lo_b := _uv(_corner(lerpf(RAIL_IN, RAIL_OUT, 0.95), i + 1))
		var turn := clampf(0.42 + 0.34 * mid.z, 0.2, 0.8)
		_quad(tool, d + up, c + up, c + Vector3.UP * TABLE_Y, d + Vector3.UP * TABLE_Y, mid, Color(turn, turn, turn, 0.35), [hi_a, hi_b, lo_b, lo_a])
	var paint := ShaderMaterial.new()
	paint.shader = TOP_SHADER
	paint.set_shader_parameter("baked", load(ART + "board_top.webp"))
	var body := MeshInstance3D.new()
	body.name = "BoardTop"
	body.mesh = tool.commit()
	body.material_override = paint
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(body)


## Turned on a lathe: pairs of radius and height, bottom to top.
static func turned(profile: PackedVector2Array, steps: int = 40) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in steps:
		var a := TAU * float(i) / float(steps)
		var b := TAU * float(i + 1) / float(steps)
		for k in profile.size() - 1:
			var lo := profile[k]
			var hi := profile[k + 1]
			var run := (hi - lo).normalized()
			var lean := Vector2(run.y, -run.x)
			for corner in [[lo, a], [hi, a], [hi, b], [lo, a], [hi, b], [lo, b]]:
				var p: Vector2 = corner[0]
				var t: float = corner[1]
				tool.set_normal(Vector3(cos(t) * lean.x, lean.y, sin(t) * lean.x))
				tool.add_vertex(Vector3(cos(t) * p.x, p.y, sin(t) * p.x))
	return tool.commit()


static func metal(tint: Color, rough: float) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.albedo_color = tint
	made.metallic = 1.0
	made.roughness = rough
	made.cull_mode = BaseMaterial3D.CULL_DISABLED
	return made


static func gloss(tint: Color, rough: float = 0.22) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.albedo_color = tint
	made.roughness = rough
	made.metallic_specular = 0.55
	made.cull_mode = BaseMaterial3D.CULL_DISABLED
	return made


func _put(mesh: Mesh, paint: Material, at: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = paint
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


func _cup() -> void:
	var r := CUP_RADIUS
	var felt := gloss(Color("#0B2C20"), 0.95)
	_put(turned(PackedVector2Array([Vector2(0.0, -CUP_DEPTH), Vector2(r, -CUP_DEPTH), Vector2(r, 0.0)]), 48), felt)
	_put(turned(PackedVector2Array([
		Vector2(r - 0.001, -0.012), Vector2(r - 0.001, 0.003), Vector2(r + 0.002, 0.006),
		Vector2(r + 0.008, 0.006), Vector2(r + 0.011, 0.003), Vector2(r + 0.012, 0.0),
	]), 64), metal(Color(1.0, 0.70, 0.30), 0.22))


func _pegs() -> void:
	var r := Metrics.PEG_RADIUS
	var brass := metal(Color(1.0, 0.70, 0.30), 0.22)
	var ivory := gloss(Color("#F4ECE0"), 0.42)
	var post := turned(PackedVector2Array([
		Vector2(r * 1.45, 0.0), Vector2(r * 1.45, 0.006), Vector2(r * 0.86, 0.013), Vector2(r * 0.86, 0.070),
		Vector2(r * 0.96, 0.076), Vector2(r * 0.80, 0.088), Vector2(r * 0.45, 0.095), Vector2(0.0, 0.097),
	]), 24)
	var sleeve := turned(PackedVector2Array([
		Vector2(r * 0.9, 0.018), Vector2(r * 1.05, 0.022), Vector2(r * 1.05, 0.060), Vector2(r * 0.9, 0.064),
	]), 24)
	for at in Metrics.peg_positions():
		_put(post, brass, Vector3(at.x, 0.0, at.z))
		_put(sleeve, ivory, Vector3(at.x, 0.0, at.z))


func _table() -> void:
	var top := QuadMesh.new()
	top.size = Vector2(9.0, 7.0)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_texture = load(ART + "table.webp")
	var node := _put(top, paint, Vector3(0.0, TABLE_Y, 1.2))
	node.rotation_degrees.x = -90.0


func _room() -> void:
	var back := QuadMesh.new()
	back.size = Vector2(20.0, 10.0)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_texture = load(ART + "room.webp")
	_put(back, paint, Vector3(0.0, 0.6, -8.6))
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var seats := PackedVector3Array()
	for back_row in 6:
		var row := 5 - back_row
		var x := -4.2 - float(row) * 0.3 + (0.31 if row % 2 == 1 else 0.0)
		while x < 4.4 + float(row) * 0.3:
			seats.append(Vector3(x + rng.randf_range(-0.05, 0.05), -1.12 + float(row) * 0.42, -3.35 - float(row) * 0.62))
			x += 0.60
	bank = BankScript.new()
	bank.name = "Crowd"
	add_child(bank)
	bank.seat(seats, 0.86, 7, true)
	bank.light(Color(0.80, 0.74, 0.74))


func _spark_burst() -> GPUParticles3D:
	var made := GPUParticles3D.new()
	made.amount = 70
	made.lifetime = 1.5
	made.one_shot = true
	made.explosiveness = 0.92
	made.emitting = false
	made.position = Vector3(0.0, 0.03, 0.0)
	made.visibility_aabb = AABB(Vector3(-1.5, -0.5, -1.5), Vector3(3, 3, 3))
	var how := ParticleProcessMaterial.new()
	how.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	how.emission_ring_axis = Vector3.UP
	how.emission_ring_radius = CUP_RADIUS
	how.emission_ring_inner_radius = CUP_RADIUS * 0.6
	how.emission_ring_height = 0.01
	how.direction = Vector3.UP
	how.spread = 38.0
	how.initial_velocity_min = 0.35
	how.initial_velocity_max = 1.35
	how.gravity = Vector3(0.0, -1.1, 0.0)
	how.damping_min = 0.3
	how.damping_max = 0.9
	how.scale_min = 0.35
	how.scale_max = 1.2
	var fall := Curve.new()
	fall.add_point(Vector2(0.0, 1.0))
	fall.add_point(Vector2(0.6, 0.8))
	fall.add_point(Vector2(1.0, 0.0))
	var fall_tex := CurveTexture.new()
	fall_tex.curve = fall
	how.scale_curve = fall_tex
	made.process_material = how
	var fleck := QuadMesh.new()
	fleck.size = Vector2(0.030, 0.030)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	glow.albedo_texture = load(ART + "spark.webp")
	fleck.material = glow
	made.draw_pass_1 = fleck
	add_child(made)
	return made


func twenty() -> void:
	_sparks.restart()
	_sparks.emitting = true
	bank.react(1.0, 2.4)


func react(level: float) -> void:
	bank.react(level, 1.3)


## Lamps for the brass and the lacquer to mirror. Nothing here is seen itself.
static func mirror() -> Sky:
	var made := Sky.new()
	var paint := PanoramaSkyMaterial.new()
	paint.panorama = load(ART + "lamps.webp")
	paint.energy_multiplier = 1.6
	made.sky_material = paint
	made.radiance_size = Sky.RADIANCE_SIZE_128
	return made
