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


static func _shape(name: String) -> Mesh:
	if _parts.has(name):
		return _parts[name]
	var r := Metrics.DISC_RADIUS
	var lo := -Metrics.DISC_CENTER_Y + 0.001
	var hi := lo + 0.034
	var made: Mesh
	match name:
		"body":
			made = Table.turned(PackedVector2Array([
				Vector2(0.0, lo), Vector2(r - 0.005, lo), Vector2(r, lo + 0.006), Vector2(r, hi - 0.007),
				Vector2(r - 0.002, hi - 0.003), Vector2(r - 0.007, hi), Vector2(r * 0.74, hi),
				Vector2(r * 0.68, hi - 0.003), Vector2(0.0, hi - 0.003),
			]), 48)
		"inlay":
			made = Table.turned(PackedVector2Array([Vector2(r * 0.60, hi - 0.0022), Vector2(r * 0.42, hi - 0.0022)]), 48)
		"line":
			made = Table.turned(PackedVector2Array([Vector2(r * 0.655, hi - 0.0020), Vector2(r * 0.60, hi - 0.0020)]), 48)
		"eye":
			made = Table.turned(PackedVector2Array([Vector2(r * 0.17, hi - 0.0022), Vector2(0.0, hi - 0.0022)]), 24)
		"shade":
			var flat := QuadMesh.new()
			flat.size = Vector2.ONE * r * 3.3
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
		var soft := StandardMaterial3D.new()
		soft.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		soft.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		soft.albedo_color = Color(0.09, 0.03, 0.01, 0.62)
		soft.albedo_texture = load("res://assets/premium/match/spark.webp")
		made = soft
	else:
		made = Table.gloss(tint, 0.20)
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
	under.rotation_degrees.x = -90.0
	under.position = Vector3(0.012, -Metrics.DISC_CENTER_Y + 0.0015, 0.016)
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
