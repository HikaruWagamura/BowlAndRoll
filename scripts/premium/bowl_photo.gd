extends Node

## Takes a proper photograph of the real bowl for a button: the same model,
## lacquer and colours that roll on the green. One small studio, one bowl at
## a time, and every picture is kept.

signal taken(key: String)

const BowlScript := preload("res://scripts/bowl.gd")
const GameKit := preload("res://scripts/kit.gd")
const SIDE := 224

static var _album := {}
var _wanted: Array = []
var _busy := false
var _room: SubViewport
var _stand: Node3D


static func key_of(spec: Dictionary) -> String:
	return "%d|%d|%s|%d|%d|%s" % [int(spec.get("team", 0)), int(spec.get("bias", 0)), str(spec.get("skin", "")), int(spec.get("color", 0)), int(spec.get("slot", 0)), str(spec.get("special", ""))]


## The picture if there is one. Otherwise it is taken, and taken() follows.
func of(spec: Dictionary) -> Texture2D:
	var key := key_of(spec)
	if _album.has(key):
		return _album[key]
	for waiting in _wanted:
		if key_of(waiting) == key:
			return null
	_wanted.append(spec)
	if not _busy:
		_busy = true
		_work.call_deferred()
	return null


## Photo skins can change under the same name.
static func forget_faces() -> void:
	for key in _album.keys():
		if str(key).contains("photo"):
			_album.erase(key)


func _build() -> void:
	_room = SubViewport.new()
	_room.size = Vector2i(SIDE, SIDE)
	_room.transparent_bg = true
	_room.own_world_3d = true
	_room.gui_disable_input = true
	_room.msaa_3d = Viewport.MSAA_4X
	_room.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_room)
	var air := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.90, 0.92, 1.0)
	env.ambient_light_energy = 0.95
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	air.environment = env
	_room.add_child(air)
	for lamp in [[Vector3(-46.0, -34.0, 0.0), Color(1.0, 0.96, 0.90), 1.95], [Vector3(-12.0, 62.0, 0.0), Color(0.70, 0.86, 1.0), 0.75]]:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = lamp[0]
		light.light_color = lamp[1]
		light.light_energy = lamp[2]
		light.shadow_enabled = false
		_room.add_child(light)
	_stand = Node3D.new()
	_stand.rotation_degrees = Vector3(0.0, 13.0, -14.0)
	_room.add_child(_stand)
	var lens := Camera3D.new()
	lens.fov = 19.4
	_room.add_child(lens)
	lens.look_at_from_position(Vector3(0.0, 0.34, 1.20), Vector3.ZERO, Vector3.UP)
	lens.current = true


func _work() -> void:
	if _room == null:
		_build()
	while not _wanted.is_empty():
		var spec: Dictionary = _wanted.pop_front()
		var key := key_of(spec)
		var bowl = _dress(spec)
		_room.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		await get_tree().process_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		if not is_inside_tree():
			return
		var image := _room.get_texture().get_image()
		_room.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_stand.remove_child(bowl)
		bowl.free()
		if image != null and image.get_width() > 2:
			image.fix_alpha_edges()
			image.generate_mipmaps()
			_album[key] = ImageTexture.create_from_image(image)
			taken.emit(key)
	_busy = false


func _dress(spec: Dictionary):
	var team := int(spec.get("team", 0))
	var bias := int(spec.get("bias", 0))
	var bowl = BowlScript.new()
	_stand.add_child(bowl)
	bowl.setup_disc(team, -1.0, bias)
	bowl.position = Vector3(0.0, -BowlScript.DISC_RADIUS, 0.0)
	if bowl._shadow != null:
		bowl._shadow.visible = false
	var holder := bowl.find_child("ClubBowl", true, false) as Node3D
	if holder == null:
		return bowl
	# The rolling part sits at its own height. Bring its middle to the lens.
	bowl.position -= _stand.to_local(holder.global_position)
	if str(spec.get("special", "")) != "":
		BowlScript.apply_special_finish(holder, str(spec["special"]))
		return bowl
	var skin := str(spec.get("skin", ""))
	if skin == "" or skin == "club" or skin == "standard":
		BowlScript._apply_club_finish(holder, team, bias)
		return bowl
	var was: int = GameKit.active_slot
	GameKit.active_slot = int(spec.get("slot", 0))
	GameKit.paint_holder(holder, {"bowl_skin": skin, "bowl_color": int(spec.get("color", 0)), "bowl_slot": GameKit.active_slot}, false)
	GameKit.active_slot = was
	return bowl
