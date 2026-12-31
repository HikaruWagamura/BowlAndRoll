extends MultiMeshInstance3D

## A bank of spectators. Give it seats, then call react() when something
## happens on the green.

const SHEET := "res://assets/premium/match/crowd.webp"
const SHADER := preload("res://shaders/crowd.gdshader")
const PEOPLE := 12

var _paint: ShaderMaterial
var _level := 0.0
var _want := 0.0
var _hold := 0.0


## seats: positions of the bench each person sits on, farthest first, so the
## nearer card is always drawn over the one behind it.
func seat(seats: PackedVector3Array, tall: float, seed_value: int = 1, face_lens: bool = false) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var card := QuadMesh.new()
	# The sheet frames a person 1.57 units tall with the bench at 0.265.
	card.size = Vector2(1.256, 1.57)
	card.center_offset = Vector3(0.0, 0.785 - 0.265, 0.0)
	_paint = ShaderMaterial.new()
	_paint.shader = SHADER
	_paint.set_shader_parameter("sheet", load(SHEET))
	_paint.set_shader_parameter("face_lens", face_lens)
	card.material = _paint
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = card
	many.instance_count = seats.size()
	var last := -1
	var box := AABB()
	for i in seats.size():
		var who := rng.randi() % PEOPLE
		if who == last:
			who = (who + 5) % PEOPLE
		last = who
		var side := tall * rng.randf_range(0.93, 1.07)
		many.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * side), seats[i]))
		many.set_instance_custom_data(i, Color(float(who), rng.randf(), float(rng.randi() % 2), rng.randf_range(0.04, 0.98)))
		box = AABB(seats[i], Vector3.ZERO) if i == 0 else box.expand(seats[i])
	multimesh = many
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = box.grow(tall * 1.6)


func light(tint: Color, haze: float = 0.0, haze_tint: Color = Color(0.6, 0.5, 0.6)) -> void:
	if _paint == null:
		return
	_paint.set_shader_parameter("light_tint", tint)
	_paint.set_shader_parameter("haze", haze)
	_paint.set_shader_parameter("haze_tint", haze_tint)


## level 0 to 1 is how many get up, for so many seconds.
func react(level: float, seconds: float = 1.6) -> void:
	_want = clampf(level, 0.0, 1.0)
	_hold = seconds


func _process(delta: float) -> void:
	if _paint == null:
		return
	_hold = maxf(0.0, _hold - delta)
	if _hold <= 0.0:
		_want = 0.0
	var next := move_toward(_level, _want, delta * (4.5 if _want > _level else 0.8))
	if next != _level:
		_level = next
		_paint.set_shader_parameter("cheer", _level)
