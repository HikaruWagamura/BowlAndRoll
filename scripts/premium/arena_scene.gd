extends Node3D

## The ground round the green: packed banks, the club name on the boards, the
## lit clubhouse, and lights on strings. Nothing here moves with the lens.

const Bank := preload("res://scripts/premium/crowd_bank.gd")
const ART := "res://assets/premium/match/"
const FACE := preload("res://assets/fonts/Inter-Black.otf")
const ROWS := 4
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
var _names: Array[Label3D] = []


func raise(half_width: float, ditch_width: float, far: float) -> void:
	half = half_width
	ditch = ditch_width
	far_z = far
	_banks()
	_club()
	_woods()
	_strings()
	Pace.watch(self)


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


const SCAPES := "res://assets/premium/scapes/"
## Rinks that are always seen after dark have one picture only.
const DARK_ONLY := ["night", "pine_night"]
## What each light does to the sky, the view and everybody in the seats.
const TIMES := {
	"day": {"scape": "day", "tint": Color(1, 1, 1), "crowd": Color(1.06, 1.04, 1.0), "top": Color(0.20, 0.52, 0.90), "low": Color(0.80, 0.93, 1.0)},
	"overcast": {"scape": "day", "tint": Color(0.74, 0.78, 0.84), "crowd": Color(0.84, 0.87, 0.92), "top": Color(0.52, 0.59, 0.67), "low": Color(0.80, 0.84, 0.87), "sun": Color(0.90, 0.94, 1.0), "power": 0.84, "air": Color(0.78, 0.84, 0.92), "fill": 0.42},
	"sunset": {"scape": "day", "tint": Color(1.0, 0.74, 0.62), "crowd": Color(1.06, 0.82, 0.68), "top": Color(0.34, 0.27, 0.58), "low": Color(1.0, 0.72, 0.42), "sun": Color(1.0, 0.72, 0.44), "power": 1.22, "air": Color(0.96, 0.78, 0.80), "fill": 0.36, "low_sun": true},
	"evening": {"scape": "night", "tint": Color(1.22, 1.08, 1.14), "crowd": Color(0.90, 0.78, 0.86), "top": Color(0.20, 0.18, 0.42), "low": Color(0.86, 0.54, 0.58), "sun": Color(1.0, 0.82, 0.74), "power": 0.86, "air": Color(0.80, 0.72, 0.90), "fill": 0.34, "low_sun": true, "bulbs": true},
	"night": {"scape": "night", "tint": Color(0.94, 0.97, 1.08), "crowd": Color(0.52, 0.56, 0.78), "top": Color(0.03, 0.05, 0.15), "low": Color(0.14, 0.20, 0.42), "sun": Color(0.66, 0.78, 1.0), "power": 0.56, "air": Color(0.46, 0.54, 0.84), "fill": 0.26, "bulbs": true, "glow": true},
	"flood": {"scape": "night", "tint": Color(1.12, 1.14, 1.20), "crowd": Color(0.90, 0.92, 1.06), "top": Color(0.04, 0.06, 0.18), "low": Color(0.18, 0.28, 0.54), "sun": Color(0.94, 0.97, 1.0), "power": 1.12, "air": Color(0.66, 0.74, 0.96), "fill": 0.38, "bulbs": true, "glow": true, "masts": true},
}

var _sky: MeshInstance3D
var _scape: MeshInstance3D
var _masts: Array[MeshInstance3D] = []
var _sky_tint := Color.WHITE
var _scape_tint := Color.WHITE
var _seats_tint := Color.WHITE


## The light a rink is made for.
static func own_time(theme: String) -> String:
	if theme == "club":
		return "evening"
	return "flood" if theme in ["night", "pine_night", "stadium"] else "day"


func _card(size: Vector2, at: Vector3, depth: int, clear: bool) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = size
	made.mesh = quad
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.disable_fog = true
	if clear:
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.render_priority = depth
	made.material_override = paint
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	made.position = at
	add_child(made)
	return made


func _hang_view() -> void:
	_sky = _card(Vector2(104.0, 46.0), Vector3(0.0, 19.0, far_z - 30.0), -20, false)
	_scape = _card(Vector2(50.0, 16.7), Vector3(0.0, 9.35, far_z - 9.0), -12, true)
	for x in [-1.0, 1.0]:
		for spot in [Vector2(half + 3.0, far_z - 5.6), Vector2(half + ditch + 6.6, far_z * 0.5)]:
			var mast := _card(Vector2(4.2, 12.1), Vector3(x * spot.x, 6.6, spot.y), -8, true)
			mast.material_override.albedo_texture = load(SCAPES + "tower.webp")
			_masts.append(mast)


## Paints the far end for a rink in the light that is on it.
func light(theme: String, time: String = "") -> Dictionary:
	if _sky == null:
		_hang_view()
	var club := theme == "club"
	# The club keeps the evening it has always had.
	var as_was := club and time == ""
	if time == "":
		time = own_time(theme)
	var look: Dictionary = TIMES[time]
	_house.visible = club
	_wood.visible = club
	_scape.visible = not club
	_sky.visible = not as_was
	_sky_tint = Color.WHITE
	_scape_tint = look["tint"]
	_seats_tint = Color(0.92, 0.84, 0.84) if as_was else look["crowd"]
	if not as_was:
		_sky.material_override.albedo_texture = load(SCAPES + "sky_%s.webp" % time)
	if club:
		_scape_tint = Color(0.92, 0.88, 0.90) if as_was else Color(0.92, 0.88, 0.90) * look["crowd"]
		_house.material_override.albedo_color = _scape_tint
	else:
		var kind := "night" if theme in DARK_ONLY else str(look["scape"])
		_scape.material_override.albedo_texture = load(SCAPES + "%s_%s.webp" % [theme, kind])
	# The painted views have lamps of their own.
	_bulbs.visible = club and (as_was or bool(look.get("bulbs", false)))
	for mast in _masts:
		mast.visible = bool(look.get("masts", false))
	wet(0.0)
	return look if not as_was else {}


## Rain takes the shine off everyone, and off the sky.
func wet(amount: float) -> void:
	var grey := Color(1, 1, 1).lerp(Color(0.60, 0.64, 0.72), clampf(amount, 0.0, 1.0))
	bank.light(_seats_tint * grey, 0.16 * amount, Color(0.45, 0.49, 0.54))
	if _sky != null:
		_sky.material_override.albedo_color = _sky_tint * grey
		_scape.material_override.albedo_color = _scape_tint * grey


func react(level: float, seconds: float = 1.6) -> void:
	bank.react(level, seconds)
