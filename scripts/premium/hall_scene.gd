extends "res://scripts/premium/arena_scene.gd"

## An indoor hall: the same boards and packed stands as outside, under an arched
## roof. One bay of wall and roof is painted and repeats all the way up, with a
## wall of its own at the far end. tools/hall_art.py paints them.

const HALLS := "res://assets/premium/halls/"
const WALL := 6.5
const ARCH := 4.0
const BAY := 8.0
const STEPS := 18
## Where the top of the wall sits in the picture, from the floor up.
const WALL_SHARE := 650.0 / 1940.0
const LOOKS := {
	"indoor": {"lamp": Color(1.0, 0.97, 0.90), "power": 1.0, "air": Color(0.62, 0.60, 0.56), "board": Color("#14286E"), "step": Color("#1B2650"), "crowd": Color(1.04, 1.01, 0.96)},
	"royal_in": {"lamp": Color(1.0, 0.92, 0.78), "power": 0.98, "air": Color(0.34, 0.24, 0.24), "board": Color("#5A0A1A"), "step": Color("#24080E"), "crowd": Color(1.0, 0.92, 0.84)},
	"gym": {"lamp": Color(0.98, 1.0, 1.0), "power": 1.06, "air": Color(0.66, 0.72, 0.76), "board": Color("#0F6A3A"), "step": Color("#4A3318"), "crowd": Color(1.05, 1.05, 1.05)},
	"expo": {"lamp": Color(0.90, 0.94, 1.0), "power": 1.0, "air": Color(0.10, 0.12, 0.24), "board": Color("#1B1E8C"), "step": Color("#0A0D1E"), "crowd": Color(0.66, 0.68, 0.92), "glow": true},
	"night_in": {"lamp": Color(0.96, 0.88, 1.0), "power": 0.92, "air": Color(0.16, 0.08, 0.30), "board": Color("#3A0F6A"), "step": Color("#12061F"), "crowd": Color(0.80, 0.62, 0.95), "glow": true},
	"glass": {"lamp": Color(1.0, 0.98, 0.90), "power": 1.12, "air": Color(0.62, 0.78, 0.92), "board": Color("#0E5A34"), "step": Color("#56636E"), "crowd": Color(1.08, 1.07, 1.02)},
	"deco": {"lamp": Color(1.0, 0.93, 0.78), "power": 0.96, "air": Color(0.16, 0.26, 0.22), "board": Color("#0B0B0B"), "step": Color("#0C0A06"), "crowd": Color(0.98, 0.92, 0.80)},
}

var _bay_paint: StandardMaterial3D
var _end_paint: StandardMaterial3D


func raise(half_width: float, ditch_width: float, far: float) -> void:
	half = half_width
	ditch = ditch_width
	far_z = far
	_banks()
	_bay_paint = _flat()
	_end_paint = _flat()
	_shell()
	_floor()


func _flat() -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	made.disable_fog = true
	return made


## The room from the side: up the wall, then over to the ridge. x, y, and how
## far up the picture that is.
func _outline(wide: float) -> Array:
	var out: Array = [Vector3(wide, 0.0, 0.0), Vector3(wide, WALL, WALL_SHARE)]
	var along := 0.0
	var was := Vector2(wide, WALL)
	for i in range(1, STEPS + 1):
		var turn := PI * 0.5 * float(i) / float(STEPS)
		var at := Vector2(cos(turn) * wide, WALL + sin(turn) * ARCH)
		along += at.distance_to(was)
		was = at
		out.append(Vector3(at.x, at.y, along))
	for i in range(2, out.size()):
		out[i].z = WALL_SHARE + (1.0 - WALL_SHARE) * out[i].z / along
	return out


## Seen only from inside, so looking down from above the roof is not there.
func _quad(tool: SurfaceTool, spots: Array, marks: Array, inside: Vector3) -> void:
	var middle: Vector3 = (spots[0] + spots[2]) * 0.5
	var turned: bool = (spots[1] - spots[0]).cross(spots[2] - spots[0]).dot(inside - middle) > 0.0
	for i in ([0, 2, 1, 0, 3, 2] if turned else [0, 1, 2, 0, 2, 3]):
		tool.set_uv(marks[i])
		tool.add_vertex(spots[i])


func _hang(tool: SurfaceTool, paint: Material) -> void:
	var made := MeshInstance3D.new()
	made.mesh = tool.commit()
	made.material_override = paint
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(made)


func _shell() -> void:
	var wide := half + ditch + 1.45 + 0.5 + float(ROWS) * DEEP + 0.4
	var end := far_z - ditch - 1.35 - 0.5 - float(ROWS) * DEEP - 0.3
	var line := _outline(wide)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bays := int(ceil((12.0 - end) / BAY))
	for bay in bays:
		var a := end + float(bay) * BAY
		var b := a + BAY
		for side in [-1.0, 1.0]:
			# Left to right as you face that wall, so words read the right way.
			var ua := 0.0 if side > 0.0 else 1.0
			for i in line.size() - 1:
				var p: Vector3 = line[i]
				var q: Vector3 = line[i + 1]
				_quad(tool,
					[Vector3(p.x * side, p.y, a), Vector3(p.x * side, p.y, b), Vector3(q.x * side, q.y, b), Vector3(q.x * side, q.y, a)],
					[Vector2(ua, 1.0 - p.z), Vector2(1.0 - ua, 1.0 - p.z), Vector2(1.0 - ua, 1.0 - q.z), Vector2(ua, 1.0 - q.z)],
					Vector3(0.0, 4.0, a + BAY * 0.5))
	_hang(tool, _bay_paint)
	tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tall := WALL + ARCH
	for i in line.size() - 1:
		var p: Vector3 = line[i]
		var q: Vector3 = line[i + 1]
		if q.y - p.y < 0.001:
			continue
		var spots := [Vector3(-p.x, p.y, end), Vector3(p.x, p.y, end), Vector3(q.x, q.y, end), Vector3(-q.x, q.y, end)]
		var marks := spots.map(func(at: Vector3) -> Vector2: return Vector2(0.5 + at.x / (wide * 2.0), 1.0 - at.y / tall))
		_quad(tool, spots, marks, Vector3(0.0, 4.0, end + 10.0))
	_hang(tool, _end_paint)


## Dark boards under everything, so no gap shows beside the rink.
func _floor() -> void:
	_slab(Vector3(0.0, -0.9, far_z * 0.5), Vector3((half + 8.0) * 2.0, 0.1, absf(far_z) + 40.0), _step_paint)


## Hangs one hall and says how to light it.
func dress(theme: String) -> Dictionary:
	var ident := theme if LOOKS.has(theme) else "indoor"
	var look: Dictionary = LOOKS[ident]
	_bay_paint.albedo_texture = load(HALLS + ident + "_bay.webp")
	_end_paint.albedo_texture = load(HALLS + ident + "_end.webp")
	_board_paint.albedo_color = look["board"]
	_step_paint.albedo_color = look["step"]
	bank.light(look["crowd"])
	return look


func light(_theme: String, _time: String = "") -> Dictionary:
	return {}


func wet(_amount: float) -> void:
	pass
