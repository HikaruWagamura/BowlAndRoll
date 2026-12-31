extends Node3D

## A turned disc: lacquered body, inlaid ring, gold line. Yours are the
## colour you picked, blue to begin with. Theirs are red, or blue against red.

const Kit := preload("res://scripts/kit.gd")
const BLUE := Color("#0636FF")
const RED := Color("#F2001A")

const Table := preload("res://scripts/premium/table_scene.gd")
const Metrics := preload("res://scripts/table_metrics.gd")

static var _parts := {}

var _body: Node3D
var _tilt := Vector3.ZERO


const WOOD := preload("res://shaders/puck.gdshader")
const SHADE := preload("res://shaders/puck_shade.gdshader")
const TALL := 0.034


## Turned on a lathe, with the edges running round softly.
static func _lathe(line: PackedVector2Array, steps: int) -> ArrayMesh:
	var lean := PackedVector2Array()
	for i in line.size():
		var run := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
		lean.append(Vector2(run.y, -run.x))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in steps:
		var a := TAU * float(i) / float(steps)
		var b := TAU * float(i + 1) / float(steps)
		for k in line.size() - 1:
			for corner in [[k, a], [k + 1, a], [k + 1, b], [k, a], [k + 1, b], [k, b]]:
				var p := line[corner[0]]
				var n := lean[corner[0]]
				var t: float = corner[1]
				tool.set_normal(Vector3(cos(t) * n.x, n.y, sin(t) * n.x))
				tool.add_vertex(Vector3(cos(t) * p.x, p.y, sin(t) * p.x))
	return tool.commit()


static func _shape(name: String) -> Mesh:
	if _parts.has(name):
		return _parts[name]
	var r := Metrics.DISC_RADIUS
	var lo := -Metrics.DISC_CENTER_Y + 0.0005
	var hi := lo + TALL
	var made: Mesh
	match name:
		"body":
			made = _lathe(PackedVector2Array([
				Vector2(r * 0.84, lo), Vector2(r * 0.92, lo + 0.0008), Vector2(r * 0.97, lo + 0.0034),
				Vector2(r * 0.995, lo + 0.0080), Vector2(r, lo + 0.0140), Vector2(r, hi - 0.0135),
				Vector2(r * 0.992, hi - 0.0080), Vector2(r * 0.968, hi - 0.0036), Vector2(r * 0.93, hi - 0.0008),
				Vector2(r * 0.88, hi), Vector2(r * 0.80, hi - 0.0004), Vector2(r * 0.745, hi - 0.0018),
				Vector2(r * 0.705, hi - 0.0034), Vector2(r * 0.66, hi - 0.0038), Vector2(r * 0.30, hi - 0.0038), Vector2(0.0, hi - 0.0038),
			]), 56)
		"inlay":
			made = _lathe(PackedVector2Array([Vector2(r * 0.60, hi - 0.0033), Vector2(r * 0.51, hi - 0.0031), Vector2(r * 0.42, hi - 0.0033)]), 56)
		"line":
			made = _lathe(PackedVector2Array([Vector2(r * 0.655, hi - 0.0032), Vector2(r * 0.63, hi - 0.0026), Vector2(r * 0.60, hi - 0.0030)]), 56)
		"eye":
			made = _lathe(PackedVector2Array([Vector2(r * 0.17, hi - 0.0033), Vector2(r * 0.12, hi - 0.0027), Vector2(0.0, hi - 0.0025)]), 28)
		"shade":
			var flat := PlaneMesh.new()
			flat.size = Vector2.ONE * r * 5.0
			made = flat
	_parts[name] = made
	return made


static func _paint(name: String, tint := Color.WHITE) -> Material:
	var key := "%s%s" % [name, tint.to_html()]
	if _parts.has(key):
		return _parts[key]
	var made: Material
	if name == "line":
		made = Table.metal(Color(1.0, 0.70, 0.30), 0.25)
	elif name == "shade":
		var soft := ShaderMaterial.new()
		soft.shader = SHADE
		soft.set_shader_parameter("wide", Metrics.DISC_RADIUS)
		soft.set_shader_parameter("edge", Metrics.SURFACE_RADIUS)
		soft.render_priority = 1
		made = soft
	else:
		var wood := ShaderMaterial.new()
		wood.shader = WOOD
		wood.set_shader_parameter("tint", tint)
		wood.set_shader_parameter("foot", -Metrics.DISC_CENTER_Y + 0.0005)
		wood.set_shader_parameter("tall", TALL)
		wood.set_shader_parameter("wide", Metrics.DISC_RADIUS)
		made = wood
	_parts[key] = made
	return made


## Whose disc is what colour, for the table and the scoreboard alike.
static func tint(yours: bool, kit: Dictionary) -> Color:
	var index := int(kit.get("disc_color", Kit.DISC_BLUE))
	var mine: Color = BLUE if index == Kit.DISC_BLUE else Kit.palette(index)["a"]
	if yours:
		return mine
	var reddish := mine.s > 0.55 and (mine.h < 0.07 or mine.h > 0.92)
	return BLUE if reddish else RED


func dress(yours: bool, kit: Dictionary = {}) -> void:
	_body = Node3D.new()
	add_child(_body)
	var main := tint(yours, kit)
	var pale := main.lerp(Color.WHITE, 0.9)
	if main.get_luminance() > 0.72:
		pale = Color("#2A2320")
	var art := yours and Kit.uses_custom_disc(kit) and int(Kit.skin(str(kit["disc_skin"]))["look"]) == Kit.LOOK_GRAPHIC
	for part in [["body", main], ["inlay", pale], ["line", Color.WHITE], ["eye", pale]]:
		if art and part[0] != "body" and part[0] != "line":
			continue
		var node := MeshInstance3D.new()
		node.mesh = _shape(part[0])
		node.material_override = _paint(part[0], part[1])
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_body.add_child(node)
	if art:
		# Your pattern, set into the top inside the gold line.
		var face := CylinderMesh.new()
		face.top_radius = Metrics.DISC_RADIUS * 0.60
		face.bottom_radius = face.top_radius
		face.height = 0.004
		face.radial_segments = 48
		var set_in := MeshInstance3D.new()
		set_in.mesh = face
		set_in.position.y = -Metrics.DISC_CENTER_Y + 0.0312
		set_in.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Kit.paint_disc(set_in, kit)
		_body.add_child(set_in)
	var under := MeshInstance3D.new()
	under.name = "Shade"
	under.mesh = _shape("shade")
	under.material_override = _paint("shade")
	under.position = Vector3(0.0, -Metrics.DISC_CENTER_Y + 0.0036, 0.0)
	under.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(under)


## Off the edge: it drops and rattles instead of jumping down.
func fall(height: float) -> void:
	_body.position.y = height
	var drop := create_tween()
	drop.tween_property(_body, "position:y", 0.0, 0.09).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	drop.tween_property(_body, "position:y", 0.012, 0.05).set_ease(Tween.EASE_OUT)
	drop.tween_property(_body, "position:y", 0.0, 0.05).set_ease(Tween.EASE_IN)


## Tips over the lip, then lies in the cup.
func sink(heading: Vector3) -> void:
	if _fall != null:
		_fall.kill()
	get_node("Shade").visible = false
	var lean := heading if heading.length() > 0.05 else Vector3(0.0, 0.0, -1.0)
	var axis := Vector3.UP.cross(lean.normalized())
	var drop := create_tween()
	_fall = drop
	drop.tween_method(func(t: float) -> void:
		_body.transform = Transform3D(Basis(axis, 0.42 * sin(t * PI * 0.62)), Vector3(0.0, -0.030 * t, 0.0))
	, 0.0, 1.0, 0.26).set_ease(Tween.EASE_IN)
	drop.tween_method(func(t: float) -> void:
		_body.transform = Transform3D(Basis(axis, 0.39 * (1.0 - t)), Vector3(0.0, lerpf(-0.030, -0.041, t), 0.0))
	, 0.0, 1.0, 0.16).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


var _fall: Tween


func lift_out() -> void:
	if _fall != null:
		_fall.kill()
	get_node("Shade").visible = true
	_body.transform = Transform3D.IDENTITY


func turn(amount: float) -> void:
	_body.rotate_y(amount)
