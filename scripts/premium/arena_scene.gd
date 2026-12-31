extends Node3D

## The ground round the green: packed banks, the club name on the boards, the
## lit clubhouse, lights on strings, and short grass where the lens is close.

const Bank := preload("res://scripts/premium/crowd_bank.gd")
const BLADES := preload("res://shaders/blades.gdshader")
const ART := "res://assets/premium/match/"
const FACE := preload("res://assets/fonts/Inter-Black.otf")
## Cut short. The bowl is 0.20, so this is a tenth of it.
const BLADE := 0.019
const ROWS := 4
const SPAN := 3.1
const Pace := preload("res://scripts/premium/pace.gd")
const RISE := 0.35
const DEEP := 0.62
## People and boards at their true size beside the bowls, so the far end
## looks as far away as it is.
const BUILD := 0.74

var half := 6.0
var ditch := 0.88
var far_z := -68.0
var bank
var _house: MeshInstance3D
var _wood: MeshInstance3D
var _bulbs: MultiMeshInstance3D
var _bulb_paint: StandardMaterial3D
var _board_paint: StandardMaterial3D
var _step_paint: StandardMaterial3D
var _blades: MultiMeshInstance3D
var _blade_paint: ShaderMaterial
var _trail: MeshInstance3D
var _trail_tool := ImmediateMesh.new()
var _run: Array = []
var _plain := true
var _names: Array[Label3D] = []


func raise(half_width: float, ditch_width: float, far: float) -> void:
	half = half_width
	ditch = ditch_width
	far_z = far
	_banks()
	_club()
	_woods()
	_strings()
	_turf()
	_trail_ready()


func _slab(at: Vector3, size: Vector3, paint: Material) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	var block := BoxMesh.new()
	block.size = size
	made.mesh = block
	made.position = at
	made.material_override = paint
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(made)
	return made


func _word(line: String, at: Vector3, turn: float, tall: float) -> void:
	var made := Label3D.new()
	made.text = line
	made.font = FACE
	made.font_size = 96
	made.pixel_size = tall / 96.0
	made.outline_size = 0
	made.modulate = Color("#FFE7B0")
	made.double_sided = false
	made.position = at
	made.rotation.y = turn
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(made)
	_names.append(made)


func _banks() -> void:
	_board_paint = StandardMaterial3D.new()
	_board_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_board_paint.albedo_color = Color("#101F52")
	_step_paint = StandardMaterial3D.new()
	_step_paint.albedo_color = Color("#10172E")
	_step_paint.roughness = 0.9
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color("#E7B457")
	gold.metallic = 0.4
	gold.roughness = 0.35
	var front := half + ditch + 1.45
	var near_z := 3.0
	var back := far_z - ditch - 1.35
	var long := near_z - back
	var mid := (near_z + back) * 0.5
	for side in [-1.0, 1.0]:
		_slab(Vector3(side * front, 0.38, mid), Vector3(0.12, 0.76, long), _board_paint)
		_slab(Vector3(side * front, 0.78, mid), Vector3(0.18, 0.05, long), gold)
		for r in ROWS:
			var tall := 0.46 + float(r) * RISE
			_slab(Vector3(side * (front + 0.5 + float(r) * DEEP), tall * 0.5, mid), Vector3(DEEP, tall, long), _step_paint)
		var z := -5.0
		var i := 0
		while z > far_z + 2.0:
			_word("BOWL & ROLL" if i % 2 == 0 else "THE OPEN", Vector3(side * (front - 0.07), 0.41, z), -side * PI * 0.5, 0.38)
			z -= 7.0
			i += 1
	var wide := front * 2.0
	_slab(Vector3(0.0, 0.38, back), Vector3(wide, 0.76, 0.12), _board_paint)
	_slab(Vector3(0.0, 0.78, back), Vector3(wide, 0.05, 0.18), gold)
	_word("BOWL & ROLL OPEN", Vector3(0.0, 0.56, back + 0.07), 0.0, 0.30)
	for x in [-0.34, 0.34]:
		_word("THE OPEN", Vector3(x * wide, 0.50, back + 0.07), 0.0, 0.26)
	for r in ROWS:
		var tall := 0.46 + float(r) * RISE
		_slab(Vector3(0.0, tall * 0.5, back - 0.5 - float(r) * DEEP), Vector3(wide + 7.0, tall, DEEP), _step_paint)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var seats: Array = []
	for r in range(ROWS - 1, -1, -1):
		var x := -front - 2.6
		while x < front + 2.6:
			seats.append(Vector3(x + rng.randf_range(-0.08, 0.08), 0.46 + float(r) * RISE, back - 0.5 - float(r) * DEEP))
			x += 0.56
	var sides: Array = []
	for side in [-1.0, 1.0]:
		for r in ROWS:
			var z := back + 0.6 + float(r % 2) * 0.4
			while z < near_z - 1.0:
				if rng.randf() > 0.05:
					sides.append(Vector3(side * (front + 0.5 + float(r) * DEEP), 0.46 + float(r) * RISE, z + rng.randf_range(-0.1, 0.1)))
				z += 0.70
	# Farthest first. In one place along the green the back row comes first.
	sides.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.z - absf(a.x) * 0.25 < b.z - absf(b.x) * 0.25)
	seats.append_array(sides)
	bank = Bank.new()
	add_child(bank)
	bank.seat(PackedVector3Array(seats), BUILD, 5)


func _club() -> void:
	_house = MeshInstance3D.new()
	var card := QuadMesh.new()
	card.size = Vector2(21.0, 10.5)
	_house.mesh = card
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_texture = load(ART + "clubhouse.webp")
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.disable_fog = true
	paint.render_priority = -10
	_house.material_override = paint
	_house.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_house.position = Vector3(0.0, 5.1, far_z - 9.5)
	add_child(_house)


## Trees behind the banks, all the way across, so the club never ends in air.
func _woods() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for layer in 2:
		var z := far_z - 13.0 + float(layer) * 1.6
		var x := -70.0
		var shade := Color(0.075, 0.085, 0.115) if layer == 0 else Color(0.040, 0.052, 0.060)
		while x < 70.0:
			var r := rng.randf_range(3.0, 5.0)
			var top := rng.randf_range(3.3, 5.1) + (1.1 if layer == 0 else -0.5)
			for i in 14:
				var a := PI * float(i) / 14.0
				var b := PI * float(i + 1) / 14.0
				for p in [Vector3(x, -1.0, z), Vector3(x + cos(b) * r, top - r + sin(b) * r, z), Vector3(x + cos(a) * r, top - r + sin(a) * r, z)]:
					tool.set_color(shade)
					tool.add_vertex(p)
			for p in [Vector3(x - r, -1.0, z), Vector3(x - r, top - r, z), Vector3(x + r, top - r, z), Vector3(x - r, -1.0, z), Vector3(x + r, top - r, z), Vector3(x + r, -1.0, z)]:
				tool.set_color(shade)
				tool.add_vertex(p)
			x += r * 1.05
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.disable_fog = true
	_wood = MeshInstance3D.new()
	_wood.mesh = tool.commit()
	_wood.material_override = paint
	_wood.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_wood)


func _strings() -> void:
	var spots: Array[Vector3] = []
	var out := half + ditch + 5.4
	for side in [-1.0, 1.0]:
		var z := far_z - 4.0
		while z < -6.0:
			for i in 7:
				var t := float(i) / 7.0
				spots.append(Vector3(side * out, 3.8 - sin(t * PI) * 0.7, z + t * 9.0))
			z += 9.0
	for i in 25:
		var t := float(i) / 24.0
		spots.append(Vector3(lerpf(-out, out, t), 5.1 - absf(sin(t * PI * 3.0)) * 0.85, far_z - 5.4))
	var glow := QuadMesh.new()
	glow.size = Vector2(0.62, 0.62)
	_bulb_paint = StandardMaterial3D.new()
	_bulb_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_bulb_paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_bulb_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_bulb_paint.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_bulb_paint.albedo_texture = load(ART + "spark.webp")
	_bulb_paint.disable_fog = true
	glow.material = _bulb_paint
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = glow
	many.instance_count = spots.size()
	for i in spots.size():
		many.set_instance_transform(i, Transform3D(Basis.IDENTITY, spots[i]))
	_bulbs = MultiMeshInstance3D.new()
	_bulbs.multimesh = many
	_bulbs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_bulbs)


static var _lawn: MultiMesh


func _turf() -> void:
	_blade_paint = ShaderMaterial.new()
	_blade_paint.shader = BLADES
	_blade_paint.set_shader_parameter("green", Vector4(-half, far_z, half, 0.0))
	_blade_paint.set_shader_parameter("span", SPAN)
	if _lawn == null:
		_lawn = _tufts()
	_blades = MultiMeshInstance3D.new()
	_blades.multimesh = _lawn
	_blades.material_override = _blade_paint
	_blades.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_blades.custom_aabb = AABB(Vector3(-half - 5.0, -1.0, far_z - 5.0), Vector3(half * 2.0 + 10.0, 2.0, -far_z + 15.0))
	add_child(_blades)
	Pace.watch(self)


## Grown once and kept, so the next match opens straight away.
static func _tufts() -> MultiMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 6:
		var foot := Vector3(rng.randf_range(-0.022, 0.022), 0.0, rng.randf_range(-0.022, 0.022))
		var turn := rng.randf() * PI
		var side := Vector3(cos(turn), 0.0, sin(turn)) * 0.0023
		var tip := foot + Vector3(rng.randf_range(-0.007, 0.007), BLADE * rng.randf_range(0.75, 1.1), rng.randf_range(-0.007, 0.007))
		for corner in [[foot - side, 0.0], [foot + side, 0.0], [tip, 1.0]]:
			tool.set_uv(Vector2(0.0, corner[1]))
			tool.set_normal(Vector3.UP)
			tool.add_vertex(corner[0])
	var tuft := tool.commit()
	var span := SPAN
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = tuft
	var side_n := 58
	many.instance_count = side_n * side_n
	# Mixed up, so a slower phone can drop half of them and still have an
	# even lawn.
	var order: Array = range(side_n * side_n)
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var keep: int = order[i]
		order[i] = order[j]
		order[j] = keep
	for n in side_n * side_n:
		var i: int = order[n]
		var spot := Vector3((float(i % side_n) + rng.randf()) / float(side_n) * span, 0.0, (float(i / side_n) + rng.randf()) / float(side_n) * span)
		many.set_instance_transform(n, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), spot))
		many.set_instance_custom_data(n, Color(rng.randf(), 0.0, 0.0, 0.0))
	return many


## How much of the short grass this phone can carry.
func thin(share: float) -> void:
	_blades.visible = _plain and share > 0.0
	_lawn.visible_instance_count = -1 if share >= 1.0 else int(_lawn.instance_count * share)


## The same colours the green itself wears.
func turf(a: Color, b: Color, width: float, plain: bool) -> void:
	_blade_paint.set_shader_parameter("stripe_a", a)
	_blade_paint.set_shader_parameter("stripe_b", b)
	_blade_paint.set_shader_parameter("stripe_width", width)
	_plain = plain
	_blades.visible = plain and Pace.grass() > 0.0


func lines(span: Vector4, tee: float) -> void:
	_blade_paint.set_shader_parameter("chalk_lines", span)
	_blade_paint.set_shader_parameter("chalk_tee", tee)


func _trail_ready() -> void:
	_trail = MeshInstance3D.new()
	_trail.mesh = _trail_tool
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	# Strongest down the middle, nothing at the sides.
	var fall := Gradient.new()
	fall.offsets = PackedFloat32Array([0.0, 0.32, 0.5, 0.68, 1.0])
	fall.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.75), Color.WHITE, Color(1, 1, 1, 0.75), Color(1, 1, 1, 0)])
	var soft := GradientTexture2D.new()
	soft.gradient = fall
	soft.width = 32
	soft.height = 4
	paint.albedo_texture = soft
	_trail.material_override = paint
	_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_trail.custom_aabb = AABB(Vector3(-half, -1, far_z), Vector3(half * 2.0, 2, -far_z))
	add_child(_trail)


## Where a bowl has pressed the grass down. Fades as the blades stand up.
func track(at: Vector3, rolling: bool) -> void:
	var now := float(Time.get_ticks_msec()) * 0.001
	if rolling and at.y > -0.05:
		if _run.is_empty() or Vector2(at.x - _run[-1][0].x, at.z - _run[-1][0].z).length() > 0.12:
			_run.append([Vector3(at.x, 0.0215, at.z), now])
	while _run.size() > 0 and (now - float(_run[0][1]) > 3.2 or _run.size() > 260):
		_run.pop_front()
	_trail_tool.clear_surfaces()
	if _run.size() < 3:
		return
	_trail_tool.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in _run.size():
		var here: Vector3 = _run[i][0]
		var ahead: Vector3 = _run[mini(i + 1, _run.size() - 1)][0]
		var behind: Vector3 = _run[maxi(i - 1, 0)][0]
		var along := ahead - behind
		if along.length() < 0.0001:
			along = Vector3.FORWARD
		var across := along.normalized().cross(Vector3.UP) * 0.105
		var fresh := 1.0 - (now - float(_run[i][1])) / 3.2
		var tint := Color(0.90, 1.0, 0.66, 0.26 * clampf(fresh, 0.0, 1.0))
		_trail_tool.surface_set_color(tint)
		_trail_tool.surface_set_uv(Vector2(0.0, 0.5))
		_trail_tool.surface_add_vertex(here - across)
		_trail_tool.surface_set_color(tint)
		_trail_tool.surface_set_uv(Vector2(1.0, 0.5))
		_trail_tool.surface_add_vertex(here + across)
	_trail_tool.surface_end()


func lift_trail() -> void:
	_run.clear()
	_trail_tool.clear_surfaces()


## Light for each kind of day. dusk shows the painted clubhouse.
func light(theme: String) -> void:
	var dusk := theme == "club"
	var dark := theme == "night" or theme == "pine_night"
	_house.visible = dusk or theme == "night"
	_wood.visible = _house.visible
	_bulbs.visible = dusk or dark or theme == "stadium" or theme == "showground"
	if dark:
		bank.light(Color(0.50, 0.52, 0.72))
		_house.material_override.albedo_color = Color(0.78, 0.74, 0.84)
	elif dusk:
		bank.light(Color(0.92, 0.84, 0.84))
		_house.material_override.albedo_color = Color(0.92, 0.88, 0.90)
	elif theme == "stadium":
		bank.light(Color(0.84, 0.88, 1.0))
	else:
		bank.light(Color(1.06, 1.04, 1.0))


## Rain takes the shine off everyone.
func wet(amount: float) -> void:
	if amount > 0.04:
		bank.light(Color(1, 1, 1).lerp(Color(0.62, 0.66, 0.74), amount), 0.16 * amount, Color(0.45, 0.49, 0.54))


func react(level: float, seconds: float = 1.6) -> void:
	bank.react(level, seconds)


func _process(_delta: float) -> void:
	var lens := get_viewport().get_camera_3d()
	if lens == null or not _blades.visible:
		return
	var ahead := -lens.global_basis.z
	ahead.y = 0.0
	var at := lens.global_position + (ahead.normalized() if ahead.length() > 0.01 else Vector3.FORWARD) * 1.9
	_blade_paint.set_shader_parameter("centre", Vector2(at.x, at.z))
