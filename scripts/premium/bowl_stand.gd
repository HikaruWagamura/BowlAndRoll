extends Control

## Your real bowl, lit and turning, over any painted page. Drag it and it
## turns with you. It also photographs bowls for the little pictures, so a
## tile always shows the thing you will play with.

signal photographed

const BowlScript := preload("res://scripts/bowl.gd")
const BowlKit := preload("res://scripts/kit.gd")
const Metrics := preload("res://scripts/table_metrics.gd")
const TableDisc := preload("res://scripts/premium/table_disc.gd")
## The side of the bowl with the rings, a little past square on.
const FACE := -PI * 0.5 + 0.42
const SHOT := 256
## Discs are smaller than bowls. Bring them up to the same size on the stand.
const DISC_UP := 0.2 / Metrics.DISC_RADIUS

var _vp: SubViewport
var _bowl: Node3D
var _disc: Node3D
var _sitter_disc: Node3D
var _studio: SubViewport
var _sitter: Node3D
var _look := {}
var _spin := FACE
var _speed := 0.0
var _clock := 0.0
var _tilt := 0.0
var _drag := false
var _face := ""
var _hop := 0.0
var _queue: Array = []
var _shots := {}
var _busy := false


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	mouse_filter = MOUSE_FILTER_STOP
	_vp = _room(Vector2i(640, 640))
	_bowl = BowlScript.new()
	_vp.add_child(_bowl)
	_bowl.setup_disc(0, -1.0, 0)
	var view := TextureRect.new()
	view.texture = _vp.get_texture()
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	view.mouse_filter = MOUSE_FILTER_IGNORE
	view.set_anchors_preset(PRESET_FULL_RECT)
	add_child(view)
	_studio = _room(Vector2i(SHOT, SHOT))
	_sitter = BowlScript.new()
	_studio.add_child(_sitter)
	_sitter.setup_disc(0, -1.0, 0)


func _room(size_px: Vector2i) -> SubViewport:
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.gui_disable_input = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.size = size_px
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.70, 0.76, 0.98)
	env.ambient_light_energy = 0.42
	# The lamps over the table, for lacquer to mirror.
	var lamps := PanoramaSkyMaterial.new()
	lamps.panorama = load("res://assets/premium/match/lamps.webp")
	env.sky = Sky.new()
	env.sky.sky_material = lamps
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.06
	env.adjustment_contrast = 1.05
	var world := WorldEnvironment.new()
	world.environment = env
	vp.add_child(world)
	# A warm key from the front, and a gold strip down each edge like the hall.
	for lamp in [
		[Vector3(-34.0, -28.0, 0.0), 1.45, Color(1.0, 0.98, 0.96)],
		[Vector3(-12.0, 152.0, 0.0), 0.8, Color(1.0, 0.86, 0.60)],
		[Vector3(-12.0, -150.0, 0.0), 0.8, Color(0.62, 0.74, 1.0)],
	]:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = lamp[0]
		light.light_energy = lamp[1]
		light.light_color = lamp[2]
		light.shadow_enabled = false
		vp.add_child(light)
	var cam := Camera3D.new()
	cam.fov = 24.0
	cam.position = Vector3(0.0, 0.10, 1.12)
	cam.near = 0.05
	vp.add_child(cam)
	cam.look_at_from_position(cam.position, Vector3.ZERO, Vector3.UP)
	cam.current = true
	return vp


## Dress the stand in this kit. kind is "bowl" or "disc".
func wear(kit: Dictionary, kind: String = "bowl") -> void:
	var fresh := _look.hash() != kit.hash()
	_look = kit.duplicate()
	_bowl.visible = kind == "bowl"
	if _disc != null:
		_disc.free()
		_disc = null
	if kind == "disc":
		_disc = _turned(_vp, kit)
	else:
		_dress(_bowl, kit)
	if fresh:
		_hop = 1.0


## The disc you flick, stood on its edge so you can see its face.
func _turned(vp: SubViewport, kit: Dictionary) -> Node3D:
	var holder := Node3D.new()
	vp.add_child(holder)
	var disc := TableDisc.new()
	holder.add_child(disc)
	disc.dress(true, kit)
	disc.get_node("Shade").visible = false
	holder.scale = Vector3.ONE * DISC_UP
	holder.basis = _on_edge(0.30)
	return holder


func _on_edge(yaw: float) -> Basis:
	return (Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI * 0.5 - 0.16)).scaled(Vector3.ONE * DISC_UP)


func _dress(bowl: Node3D, kit: Dictionary) -> void:
	var holder := bowl.find_child("ClubBowl", true, false) as Node3D
	if holder == null:
		return
	if kit.has("special"):
		BowlScript.apply_special_finish(holder, str(kit["special"]))
		for mesh in holder.find_children("*", "MeshInstance3D", true, false):
			(mesh as MeshInstance3D).material_override.set_shader_parameter("dress", 1.0)
		return
	BowlScript.clear_special_mark(holder)
	var mine := kit.duplicate()
	if str(mine.get("bowl_skin", "")) == "club":
		mine["bowl_skin"] = "both"
	BowlKit.paint_holder(holder, mine)
	for mesh in holder.find_children("*", "MeshInstance3D", true, false):
		var paint := (mesh as MeshInstance3D).material_override as ShaderMaterial
		if paint != null:
			paint.set_shader_parameter("dress", 1.0)


## Turn a side to the front and hold it there. "" lets it go.
func show_face(side: String) -> void:
	_face = side


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_drag = event.pressed
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_face = ""
		_spin += event.relative.x * 0.012
		_tilt = clampf(_tilt + event.relative.y * 0.008, -0.9, 0.9)
		_speed = clampf(event.relative.x * 0.5, -7.0, 7.0)


func _process(delta: float) -> void:
	# Parked off the side of the screen between pages.
	var on := is_visible_in_tree() and get_global_rect().intersects(get_viewport_rect())
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	if not on:
		return
	if _face != "":
		_spin = lerp_angle(_spin, PI * 0.5 if _face == "b" else -PI * 0.5, 1.0 - exp(-delta * 6.0))
		_tilt = lerpf(_tilt, 0.0, 1.0 - exp(-delta * 6.0))
	elif not _drag:
		# It carries on from your finger, then swings back to show its rings.
		_spin += _speed * delta
		_speed = lerpf(_speed, 0.0, 1.0 - exp(-delta * 1.8))
		_clock += delta
		if absf(_speed) < 0.6:
			_spin = lerp_angle(_spin, FACE - 0.12 + sin(_clock * 0.55) * 0.42, 1.0 - exp(-delta * 1.6))
		_tilt = lerpf(_tilt, 0.0, 1.0 - exp(-delta * 1.4))
	_hop = maxf(0.0, _hop - delta * 2.6)
	var lift := sin(_hop * PI) * 0.035
	_bowl.position.y = lift
	_bowl.rotation = Vector3(0.0, _spin, 0.0)
	_bowl._spin.basis = Basis(Vector3.RIGHT.rotated(Vector3.UP, -_spin), _tilt)
	if _disc != null:
		_disc.basis = _on_edge(sin(_spin) * 0.55) * Basis(Vector3.UP, _spin)
		_disc.position = Vector3(0.0, lift, 0.0)


func key_of(kit: Dictionary, slot: int = -1) -> String:
	if kit.has("special"):
		return "special_%s" % kit["special"]
	if kit.has("disc"):
		return "disc_%s_%d" % [kit["disc_skin"], kit["disc_color"]]
	var skin := str(kit.get("bowl_skin", "both"))
	if BowlKit.WRAPS.has(skin) or skin == "galaxy":
		# The pattern covers the colour, so one picture does for all of them.
		return skin
	var out := "%s_%d" % [skin, int(kit.get("bowl_color", 0))]
	if BowlKit.is_photo_skin(skin):
		out += "_painted_%d" % (slot if slot >= 0 else BowlKit.active_slot)
	return out


## Somebody has been at it with a brush. Take the painted ones again.
func repaint() -> void:
	for key in _shots.keys():
		if "_painted_" in str(key):
			_shots.erase(key)


## A picture of a bowl, or null while it is being taken. photographed says
## when to look again.
func photo(kit: Dictionary, slot: int = -1, later: bool = false) -> Texture2D:
	var key := key_of(kit, slot)
	if _shots.has(key):
		return _shots[key]
	for job in _queue:
		if job[0] == key:
			if not later:
				# Somebody is looking at it now, so say when it is done.
				job[3] = false
			return null
	# What you are looking at goes ahead of what you might look at next.
	var spot := _queue.size()
	while not later and spot > 1 and bool(_queue[spot - 1][3]):
		spot -= 1
	_queue.insert(spot, [key, kit.duplicate(), slot, later])
	if not _busy:
		_busy = true
		_develop()
	return null


## Take the ones every page needs before anybody opens it.
func warm(color: int) -> void:
	for item in BowlKit.SKINS:
		# The fancy ones wait until somebody goes to look at them.
		if BowlKit.FANCY.has(item["id"]):
			continue
		if not BowlKit.is_photo_skin(str(item["id"])) and not str(item["id"]) in ["both", "club"]:
			photo({"bowl_skin": item["id"], "bowl_color": color}, -1, true)
	for row in ClubEconomy.SPECIALS:
		photo({"special": row["id"]}, -1, true)


func _develop() -> void:
	while not _queue.is_empty():
		var job: Array = _queue[0]
		var held := BowlKit.active_slot
		if int(job[2]) >= 0:
			BowlKit.active_slot = int(job[2])
		var flat := (job[1] as Dictionary).has("disc")
		_sitter.visible = not flat
		if flat:
			_sitter_disc = _turned(_studio, job[1])
		else:
			_dress(_sitter, job[1])
		BowlKit.active_slot = held
		# A special is shown large in the shop, so it gets a finer picture.
		_studio.size = Vector2i.ONE * (SHOT * 3 / 2 if (job[1] as Dictionary).has("special") else SHOT)
		# The badge on a special sits nearer the front than the rings do.
		_sitter.rotation = Vector3(0.0, FACE + (0.95 if (job[1] as Dictionary).has("special") else 0.0), 0.0)
		_studio.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		if not is_inside_tree():
			return
		var image := _studio.get_texture().get_image()
		image.generate_mipmaps()
		_shots[job[0]] = ImageTexture.create_from_image(image)
		if _sitter_disc != null:
			_sitter_disc.free()
			_sitter_disc = null
		_queue.pop_front()
		if bool(job[3]):
			# One at a time and well apart, never under a finger.
			_studio.render_target_update_mode = SubViewport.UPDATE_DISABLED
			await get_tree().create_timer(0.25).timeout
			while Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
				await get_tree().process_frame
		else:
			if _queue.is_empty() or bool(_queue[0][3]):
				photographed.emit()
	_studio.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_busy = false
