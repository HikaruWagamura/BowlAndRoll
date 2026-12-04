extends Node

## Photographs the real club bowl, with the same special finish used in a match.


const BowlScript := preload("res://scripts/bowl.gd")

var _vp: SubViewport
var _world: Node3D
var _queue: Array[String] = []
var _busy := false
var frames: Dictionary = {}

signal frame_ready(ident: String)


func _ready() -> void:
	_vp = SubViewport.new()
	_vp.name = "BowlPosterViewport"
	_vp.own_world_3d = true
	_vp.handle_input_locally = false
	_vp.gui_disable_input = true
	_vp.transparent_bg = false
	_vp.msaa_3d = Viewport.MSAA_DISABLED
	_vp.size = Vector2i(900, 340)
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vp)
	_world = Node3D.new()
	_world.name = "BowlStage"
	_vp.add_child(_world)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.055, 0.08, 0.16)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.68, 0.78)
	env.ambient_light_energy = 0.55
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	_world.add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, 32.0, 0.0)
	sun.light_energy = 1.7
	sun.shadow_enabled = false
	_world.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-16.0, -150.0, 0.0)
	fill.light_energy = 0.55
	fill.light_color = Color(0.75, 0.86, 1.0)
	fill.shadow_enabled = false
	_world.add_child(fill)
	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 0.78, 2.25)
	cam.fov = 30.0
	cam.current = true
	_world.add_child(cam)
	cam.look_at(Vector3(0.0, 0.16, 0.0))


func texture_of(ident: String) -> Texture2D:
	if not frames.has(ident):
		return null
	return frames[ident]


func idle() -> bool:
	return not _busy and _queue.is_empty()


func request(ident: String) -> void:
	if ident == "" or frames.has(ident):
		return
	if not _queue.has(ident):
		_queue.append(ident)
	if _busy:
		return
	_busy = true
	_pump()


func request_all() -> void:
	for ident in ["explode", "precision", "speed", "phantom", "magnet", "freeze"]:
		request(ident)


func _pump() -> void:
	while not _queue.is_empty():
		var ident: String = _queue.pop_front()
		await _shoot(ident)
		frame_ready.emit(ident)
	_busy = false
	if _vp != null:
		_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED


func _shoot(ident: String) -> void:
	_clear_row()
	for i in 4:
		var bowl := BowlScript.new()
		bowl.name = "PosterBowl%d" % i
		_world.add_child(bowl)
		bowl.setup_disc(0, -1.0, i % 4)
		bowl.rest_at(Vector3(-1.14 + float(i) * 0.76, 0.0, 0.0))
		var holder := bowl.find_child("ClubBowl", true, false) as Node3D
		if holder != null:
			BowlScript.apply_special_finish(holder, ident)
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var view_tex: ViewportTexture = _vp.get_texture()
	if view_tex == null:
		return
	var img := view_tex.get_image()
	if img == null or img.get_width() < 2:
		return
	frames[ident] = ImageTexture.create_from_image(img)
	_clear_row()


func _clear_row() -> void:
	if _world == null:
		return
	for child in _world.get_children():
		if str(child.name).begins_with("PosterBowl"):
			_world.remove_child(child)
			child.free()
