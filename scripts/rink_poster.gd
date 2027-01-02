extends Node

## One real rink, photographed for the shop. Each card is a frame from this camera.


const RinkScript := preload("res://scripts/rink_view.gd")

## The light to photograph it in.
var time := "day"
var _vp: SubViewport
var _rink: RinkView
var _half := -1.0
var _queue: Array[String] = []
var _busy := false
var frames: Dictionary = {}

signal frame_ready(ident: String)


func _ready() -> void:
	_vp = SubViewport.new()
	_vp.name = "PosterViewport"
	_vp.own_world_3d = true
	_vp.handle_input_locally = false
	_vp.gui_disable_input = true
	_vp.transparent_bg = false
	_vp.msaa_3d = Viewport.MSAA_DISABLED
	_vp.size = Vector2i(720, 405)
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vp)


func texture_of(ident: String) -> Texture2D:
	request(ident)
	if not frames.has(ident):
		return null
	return frames[ident]


func idle() -> bool:
	return not _busy and _queue.is_empty()


func request(ident: String) -> void:
	if ident == "" or frames.has(ident):
		return
	# Taken already, so nothing has to be built while you wait.
	var kept := "res://assets/premium/rinks/%s.webp" % ident
	if ResourceLoader.exists(kept):
		frames[ident] = load(kept)
		return
	if not _queue.has(ident):
		_queue.append(ident)
	if _busy:
		return
	_busy = true
	_pump()


func request_all() -> void:
	for row in ClubEconomy.ARENAS:
		request(str(row["id"]))


func _pump() -> void:
	while not _queue.is_empty():
		var ident: String = _queue.pop_front()
		await _shoot(ident)
		frame_ready.emit(ident)
	_busy = false
	if _vp != null:
		_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED


func _shoot(ident: String) -> void:
	var arena: Dictionary = ClubEconomy.arena_of(ident)
	var half := ClubEconomy.half_of(arena)
	if _rink == null or not is_equal_approx(_half, half):
		_mount(half)
	if _rink == null:
		return
	_dress(arena)
	_rink.hold_mat_view()
	# Walk up the green, so the clubhouse and the trees tell the rinks apart.
	var lens: Camera3D = _rink.view_camera()
	lens.fov = 44.0
	lens.look_at_from_position(Vector3(1.6, 2.1, -47.0), Vector3(0.0, 1.7, -74.0), Vector3.UP)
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


func _mount(half: float) -> void:
	if _rink != null:
		_vp.remove_child(_rink)
		_rink.free()
		_rink = null
	_half = half
	_rink = RinkScript.new()
	_rink.name = "PosterRink"
	_rink.prepare_span(68.0, half)
	_vp.add_child(_rink)


func _dress(arena: Dictionary) -> void:
	var bag := {
		"arena": str(arena.get("id", "club")),
		"grass": "championship",
		"carpet": "carpet_blue",
		"light": "day",
	}
	_rink.apply_look(ClubEconomy.surface_of(bag), ClubEconomy.light_of(time))
	_rink.apply_arena(arena)
	_rink._env.adjustment_saturation = 1.32
	_rink._env.adjustment_contrast = 1.16
	_rink._env.adjustment_brightness *= 0.90
