class_name RinkView
extends Node3D

## Long lawn-bowls rink. The playing surface is 68 m by 12 m.
## Banks rebound unless ditch mode is on. Then a narrow ditch at each side
## and at the far end can take a bowl, and two spare jacks sit on the back bank.

const DITCH_W := 0.88
## Crystal Mark 2 m mark, plus extra grass so a knock toward the
## ditch has room before it falls in. Law 9.2 / 56.5 use this T.
const TEE_FROM_DITCH := 8.0
const ArenaScene := preload("res://scripts/premium/arena_scene.gd")
const SHORT_MIN := 14.0
const SHORT_MAX := 28.0
const LONG_MIN := 44.0
const NEAR_Z := 0.0
const DISC_Z := -1.65
const SURFACE_Y := 0.0
## A match rink is 68 m by 12 m. The long green stretches both.
var LENGTH := 68.0
var HALF_WIDTH := 6.0
var FAR_Z := -68.0


func prepare_span(next_length: float, next_half: float) -> void:
	LENGTH = next_length
	HALF_WIDTH = next_half
	FAR_Z = -next_length


func tee_z() -> float:
	return FAR_Z + TEE_FROM_DITCH

var head: Node3D
var _camera: Camera3D
var pose_lock := false
## Chase rides behind the running bowl. Behind stays on the mat and looks up the green.
var chase := true
var overview := false
var reveal := false
var _overview_look := Vector3(0.0, 0.0, -22.0)
var _overview_pan := Vector2.ZERO
var _overview_high := 24.5
var _reveal_span := 8.0
var _reveal_near := 6.5
## Above zero the camera comes right down over the jack for the tape.
var _reveal_reach := 0.0
var _aiming := false
var _shot_pos := Vector3(0.0, 0.0, -4.0)
var _shot_vel := Vector3.ZERO
var _shot_live := false
var _follow := Vector3(0.0, 0.0, -4.0)
var _follow_on := false
var _mat := Vector3(0.0, 0.0, -4.05)
var _head := Vector3(0.0, 0.0, -22.0)
var _head_hold := false
var _head_gap := 0.0
var _cam_pos := Vector3(0.0, 0.62, -1.95)
var _cam_look := Vector3(0.0, 0.15, -20.0)
var _cam_fov := 42.0
var _cam_vel := Vector3.ZERO
var _look_vel := Vector3.ZERO
var _spring_vel := Vector3.ZERO
var _cam_ready := false
var _rebound_frame: Node3D
var _ditch_frame: Node3D
var _spare_dots: Array[MeshInstance3D] = []

var _grass_shader: Shader
var _wood_shader: Shader
var _path_shader: Shader
var _wood_mat: ShaderMaterial
var _path_mat: ShaderMaterial
var _leaf_mats: Array[StandardMaterial3D] = []
var _bloom_mats: Array[StandardMaterial3D] = []
var _round_crowns: Array[Node3D] = []
var _pine_crowns: Array[Node3D] = []
var _bloom_crowns: Array[Node3D] = []
var _flood_beams: Array[MeshInstance3D] = []
var _pylon_lamps: Array[SpotLight3D] = []
var _trunk_mat: StandardMaterial3D
var _flower_mats: Array[StandardMaterial3D] = []
var _stem_mat: StandardMaterial3D
var _white_line: StandardMaterial3D
var _gold: StandardMaterial3D
var _lawn_tex: Texture2D
var _env: Environment
var _sky_mat: ProceduralSkyMaterial
var _sun: DirectionalLight3D
var _fill: DirectionalLight3D
var _rain: GPUParticles3D
var _rain_mat: StandardMaterial3D
var _rain_mesh: BoxMesh
var _rain_floor: GPUParticlesCollisionBox3D
var _green_mat: ShaderMaterial
var _world: WorldEnvironment
var _grass_a := Color(0.40, 0.82, 0.20)
var _grass_b := Color(0.16, 0.60, 0.16)
var _floods: Array[SpotLight3D] = []
var _outdoor_dress: Node3D
var _indoor_hall: Node3D
var _indoor_lid: Node3D
var _cloud_bits: Array = []
var arena_indoor := false
var arena_pace := 1.0
var _arena_id := "club"
var _club_wall: StandardMaterial3D
var _club_trim: StandardMaterial3D
var _club_roof: StandardMaterial3D
var _club_door: StandardMaterial3D
var _club_sign: Label3D
var _indoor_wall: StandardMaterial3D
var _indoor_trim: StandardMaterial3D
var _indoor_roof: StandardMaterial3D
var _indoor_seat: StandardMaterial3D
var _indoor_glow: StandardMaterial3D
var _indoor_sign: Label3D
var _indoor_lamps: Array[OmniLight3D] = []
var _hill_mats: Array[StandardMaterial3D] = []
var _rail_cap: StandardMaterial3D
var _theme_sea: Node3D
var _theme_stands: Node3D
var _theme_dunes: Node3D
var _theme_pylons: Node3D
var _theme_orchard: Node3D
var _clubhouse: Node3D
var _pavilion: Node3D
var _marquee: Node3D


## The banks, the lights and the short grass. Not on the long green.
var arena_set
var _hills: Array = []
var _sky_top := Color(0.34, 0.60, 0.95)
var _sky_low := Color(0.62, 0.80, 0.96)
var _sun_tint := Color(1.0, 0.96, 0.88)
var _sun_power := 1.22
var _fill_power := 0.48
var _air := Color(0.82, 0.90, 0.98)
var _haze := Color(0.76, 0.86, 0.95)
var _shove := Vector2.ZERO


func _packed() -> bool:
	return LENGTH <= 120.0


## A heavy knock moves the lens a touch.
func kick(amount: float) -> void:
	_shove += Vector2(randf_range(-1.0, 1.0), randf_range(-0.8, 0.2)) * 0.05 * clampf(amount, 0.0, 1.0)


func cheer(level: float, seconds: float = 1.8) -> void:
	if arena_set != null and not arena_indoor:
		arena_set.react(level, seconds)


func _ready() -> void:
	_grass_shader = load("res://shaders/grass.gdshader")
	_lawn_tex = load("res://assets/premium/match/turf.webp")
	_wood_shader = load("res://shaders/wood.gdshader")
	_path_shader = load("res://shaders/path.gdshader")
	_prepare_materials()
	_outdoor_dress = Node3D.new()
	_outdoor_dress.name = "OutdoorDress"
	add_child(_outdoor_dress)
	_build_environment()
	_build_lights()
	_build_camera()
	_build_grounds()
	_build_playing_surface()
	_build_surrounds()
	_build_clubhouse()
	_build_pavilion()
	_build_marquee()
	_build_indoor_hall()
	_build_theme_bits()
	if _packed():
		arena_set = ArenaScene.new()
		arena_set.name = "ArenaSet"
		_outdoor_dress.add_child(arena_set)
		arena_set.raise(HALF_WIDTH, DITCH_W, FAR_Z)
	_build_head()


var _mark: Node3D


func place_mark(at: Vector3) -> void:
	if _mark == null:
		_mark = Node3D.new()
		_mark.name = "MysteryMark"
		add_child(_mark)
		var cloth := _lit(Color(0.82, 0.16, 0.18), 0.48)
		_cylinder(_mark, Vector3(0.0, 0.85, 0.0), 0.035, 1.7, _gold, Vector3.ZERO, 8, false)
		_box(_mark, Vector3(0.32, 1.55, 0.0), Vector3(0.58, 0.32, 0.03), cloth, Vector3.ZERO, false)
		_cylinder(_mark, Vector3(0.0, 0.02, 0.0), 0.62, 0.025, _gold, Vector3.ZERO, 18, false)
	_mark.position = Vector3(at.x, 0.0, at.z)
	_mark.visible = true


func has_mark() -> bool:
	return _mark != null and _mark.visible


func place_head(jack_xz: Vector2) -> void:
	if head == null:
		return
	head.position = Vector3(jack_xz.x, SURFACE_Y, jack_xz.y)
	head.visible = true


func set_head_visible(show_head: bool) -> void:
	if head != null:
		head.visible = show_head


func _prepare_materials() -> void:
	_wood_mat = ShaderMaterial.new()
	_wood_mat.shader = _wood_shader
	_path_mat = ShaderMaterial.new()
	_path_mat.shader = _path_shader
	_trunk_mat = _lit(Color(0.40, 0.26, 0.14), 0.86)
	_stem_mat = _lit(Color(0.22, 0.48, 0.20), 0.8)
	var greens := [
		Color(0.20, 0.72, 0.28),
		Color(0.12, 0.55, 0.22),
		Color(0.32, 0.82, 0.30),
		Color(0.16, 0.62, 0.24),
	]
	for green in greens:
		_leaf_mats.append(_lit(green, 0.9))
	for petal in [Color(0.98, 0.72, 0.82), Color(0.96, 0.94, 0.96), Color(0.92, 0.45, 0.62)]:
		_bloom_mats.append(_lit(petal, 0.55))
	var petals := [
		Color(0.94, 0.32, 0.46),
		Color(0.98, 0.82, 0.28),
		Color(0.97, 0.97, 0.95),
		Color(0.64, 0.38, 0.86),
		Color(1.0, 0.55, 0.22),
	]
	for petal in petals:
		_flower_mats.append(_lit(petal, 0.55))
	_white_line = _lit(Color(0.80, 0.86, 0.80), 0.9)
	_gold = _lit(Color(0.95, 0.78, 0.32), 0.38, 0.45, Color(1.0, 0.86, 0.4), 0.15)


func _build_environment() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.34, 0.60, 0.95)
	sky_mat.sky_horizon_color = Color(0.62, 0.80, 0.96)
	sky_mat.sky_curve = 0.38
	sky_mat.ground_bottom_color = Color(0.15, 0.32, 0.18)
	sky_mat.ground_horizon_color = Color(0.66, 0.78, 0.64)
	sky_mat.ground_curve = 0.05
	sky_mat.sun_angle_max = 26.0
	sky_mat.sun_curve = 0.07
	sky.sky_material = sky_mat
	env.sky = sky
	_world = world
	_env = env
	_sky_mat = sky_mat
	# A fixed fill, not the sky. Sky ambient darkens when the lens looks
	# down at the head, and that dim stayed into the next end.
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.82, 0.90, 0.98)
	env.ambient_light_energy = 0.62
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = false
	env.glow_intensity = 0.06
	env.glow_strength = 0.22
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.45
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_density = 0.00048 if LENGTH > 200.0 else 0.0026
	env.fog_light_color = Color(0.76, 0.86, 0.95)
	env.fog_aerial_perspective = 0.28
	env.fog_sun_scatter = 0.12
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.0
	env.adjustment_contrast = 1.04
	env.adjustment_saturation = 1.06
	world.environment = env
	add_child(world)

	var cloud_mat := ShaderMaterial.new()
	cloud_mat.shader = load("res://shaders/cloud.gdshader")
	var clouds := [
		[Vector3(-7.0, 16.0, -8.0), Vector2(16.0, 5.2)],
		[Vector3(8.5, 17.5, -18.0), Vector2(18.0, 4.6)],
		[Vector3(-2.0, 18.5, -30.0), Vector2(14.0, 4.0)],
		[Vector3(6.0, 15.5, 2.0), Vector2(12.0, 3.6)],
	]
	for cloud in clouds:
		var quad := QuadMesh.new()
		quad.size = cloud[1]
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		mi.position = cloud[0]
		mi.material_override = cloud_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_cloud_bits.append(mi)


func _build_lights() -> void:
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.light_energy = 1.22
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.28
	sun.shadow_bias = 0.02
	sun.shadow_normal_bias = 0.8
	sun.shadow_blur = 1.2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 18.0
	sun.look_at_from_position(Vector3.ZERO, Vector3(0.28, -1.2, -0.18), Vector3.UP)
	add_child(sun)
	_sun = sun

	var fill := DirectionalLight3D.new()
	fill.name = "Fill"
	fill.light_color = Color(0.70, 0.80, 1.0)
	fill.light_energy = 0.48
	fill.shadow_enabled = false
	fill.look_at_from_position(Vector3.ZERO, Vector3(-0.35, -0.9, -0.25), Vector3.UP)
	add_child(fill)
	_fill = fill
	_build_floods()
	_build_rain()


func _build_floods() -> void:
	_floods.clear()
	# Towers down both sides. Each one washes the grass in front of it.
	# Nothing is aimed at the head.
	var stations: Array[Vector3] = [
		Vector3(-6.6, 11.5, -8.0),
		Vector3(6.6, 11.5, -8.0),
		Vector3(-6.6, 11.5, -30.0),
		Vector3(6.6, 11.5, -30.0),
		Vector3(-6.6, 11.5, -52.0),
		Vector3(6.6, 11.5, -52.0),
	]
	for origin in stations:
		var lamp := SpotLight3D.new()
		lamp.light_color = Color(1.0, 0.92, 0.72)
		lamp.light_energy = 0.0
		lamp.spot_range = 34.0
		lamp.spot_attenuation = 0.55
		lamp.spot_angle = 74.0
		lamp.shadow_enabled = false
		var aim := Vector3(origin.x * 0.2, 0.04, origin.z - 11.0)
		_aim_node(lamp, origin, aim)
		add_child(lamp)
		_floods.append(lamp)
		_fixture(lamp)
		_flood_beams.append(_beam_on(lamp, 0.7, 0.18, 6.5, 0.045))


const Surfaces := preload("res://scripts/premium/surfaces.gd")


func apply_look(grass: Dictionary, light: Dictionary) -> void:
	if grass.has("metres"):
		if _green_mat != null:
			Surfaces.dress(_green_mat, grass)
	elif not grass.is_empty():
		_grass_a = grass.get("a", _grass_a)
		_grass_b = grass.get("b", _grass_b)
		if _green_mat != null:
			_green_mat.shader = _grass_shader
			var pattern := int(grass.get("pattern", 0))
			var carpet := grass.has("pile")
			_green_mat.set_shader_parameter("stripe_a", _grass_a)
			_green_mat.set_shader_parameter("stripe_b", _grass_b)
			_green_mat.set_shader_parameter("stripe_width", float(grass.get("width", 0.46)) * (3.0 if pattern == 0 and not carpet else 1.0))
			_green_mat.set_shader_parameter("pattern_mode", pattern)
			_green_mat.set_shader_parameter("carpet_surface", carpet)
			_green_mat.set_shader_parameter("pile", float(grass.get("pile", 0.70)))
			_green_mat.set_shader_parameter("use_grass_tex", not carpet and _lawn_tex != null)
	if light.is_empty():
		return
	if arena_indoor:
		return
	var night := float(light.get("sky", 0.0))
	if _sky_mat != null:
		_sky_mat.sky_top_color = Color(0.34, 0.60, 0.95).lerp(Color(0.04, 0.06, 0.14), night)
		_sky_mat.sky_horizon_color = Color(0.62, 0.80, 0.96).lerp(Color(0.16, 0.18, 0.28), night)
	if _sun != null:
		_sun.light_energy = float(light.get("sun", 1.22))
		_sun.light_color = Color(1.0, 0.96, 0.88).lerp(Color(0.55, 0.62, 0.82), night)
	if _fill != null:
		_fill.light_energy = lerpf(0.48, 0.28, night)
	var flood_on := bool(light.get("flood", false))
	_set_floods(6.4 if flood_on else 0.0)


func apply_arena(arena: Dictionary) -> void:
	if arena.is_empty():
		arena = {"id": "club", "indoor": false, "pace": 1.0, "theme": "club"}
	_arena_id = str(arena.get("id", "club"))
	arena_indoor = bool(arena.get("indoor", false))
	arena_pace = float(arena.get("pace", 1.0))
	if _outdoor_dress != null:
		_outdoor_dress.visible = not arena_indoor
	if _indoor_hall != null:
		_indoor_hall.visible = arena_indoor
	if _green_mat != null:
		_green_mat.set_shader_parameter("room", 0.56 if arena_indoor else 0.42)
	for cloud in _cloud_bits:
		if cloud != null:
			cloud.visible = not arena_indoor
	if _rain != null and arena_indoor:
		_rain.emitting = false
	var theme := str(arena.get("theme", "club"))
	if arena_indoor:
		_hide_theme_props()
		_paint_indoor_air(theme)
		return
	_paint_outdoor_theme(theme)


func _paint_indoor_air(theme: String) -> void:
	if _sky_mat != null:
		_sky_mat.sky_top_color = Color(0.10, 0.12, 0.18)
		_sky_mat.sky_horizon_color = Color(0.22, 0.26, 0.34)
	if _sun != null:
		_sun.light_energy = 0.18
		_sun.light_color = Color(0.82, 0.86, 0.94)
	if _fill != null:
		_fill.light_energy = 0.55
	if _env != null:
		_env.fog_density = 0.0012
		_env.fog_light_color = Color(0.55, 0.62, 0.72)
		_env.ambient_light_color = Color(0.70, 0.76, 0.86)
		_env.adjustment_brightness = 1.02
		_env.adjustment_saturation = 0.92
	_set_floods(0.0)
	_set_glow(theme == "night_in")
	var lamp_energy := 2.6
	var sign := "INDOOR  CARPET"
	match theme:
		"royal_in":
			_paint_indoor_hall(Color(0.16, 0.18, 0.32), Color(0.78, 0.62, 0.22), Color(0.08, 0.10, 0.16), Color(0.14, 0.16, 0.28), Color(1.0, 0.86, 0.45))
			lamp_energy = 3.1
			sign = "ROYAL  INDOOR"
		"gym":
			_paint_indoor_hall(Color(0.92, 0.90, 0.84), Color(0.18, 0.48, 0.28), Color(0.78, 0.76, 0.70), Color(0.22, 0.28, 0.22), Color(0.95, 0.96, 0.90))
			if _sky_mat != null:
				_sky_mat.sky_top_color = Color(0.22, 0.26, 0.32)
			lamp_energy = 3.4
			sign = "CLUB  GYM"
		"expo":
			_paint_indoor_hall(Color(0.18, 0.18, 0.20), Color(0.86, 0.86, 0.88), Color(0.08, 0.08, 0.10), Color(0.12, 0.12, 0.14), Color(0.92, 0.94, 1.0))
			lamp_energy = 2.2
			sign = "EXHIBITION"
		"night_in":
			_paint_indoor_hall(Color(0.10, 0.12, 0.18), Color(0.28, 0.46, 0.72), Color(0.06, 0.08, 0.12), Color(0.10, 0.12, 0.20), Color(0.55, 0.72, 1.0))
			if _sun != null:
				_sun.light_energy = 0.08
			lamp_energy = 1.8
			sign = "NIGHT  HALL"
		_:
			_paint_indoor_hall(Color(0.88, 0.90, 0.94), Color(0.16, 0.28, 0.46), Color(0.12, 0.16, 0.22), Color(0.18, 0.22, 0.32), Color(0.95, 0.96, 1.0))
	for lamp in _indoor_lamps:
		lamp.light_energy = lamp_energy
		for child in lamp.get_children():
			if child is SpotLight3D:
				child.light_energy = lamp_energy
			elif child is MeshInstance3D and bool(child.get_meta("beam", false)):
				child.visible = lamp_energy > 0.4
	if _indoor_sign != null:
		_indoor_sign.text = sign


func _paint_outdoor_theme(theme: String) -> void:
	_air = Color(0.82, 0.90, 0.98)
	_haze = Color(0.76, 0.86, 0.95)
	if _env != null:
		_env.fog_density = 0.00048 if LENGTH > 200.0 else (0.0004 if theme == "club" else 0.0009)
		_env.ambient_light_color = _air
		_env.fog_light_color = _haze
	_aim_sun(theme == "club")
	_paint_theme(theme)
	if _sky_mat != null:
		_sky_top = _sky_mat.sky_top_color
		_sky_low = _sky_mat.sky_horizon_color
	if _sun != null:
		_sun_tint = _sun.light_color
		_sun_power = _sun.light_energy
	if _fill != null:
		_fill_power = _fill.light_energy
	if _env != null:
		_air = _env.ambient_light_color
		_haze = _env.fog_light_color
	if arena_set != null:
		arena_set.light(theme)
		_theme_stands.visible = false
		for beam in _flood_beams:
			if beam != null:
				beam.visible = false
		for hill in _hills:
			hill.visible = theme != "club" and theme != "night"
		_clubhouse.visible = _clubhouse.visible and theme != "club" and theme != "night"
	for cloud in _cloud_bits:
		if cloud != null:
			cloud.visible = theme != "club" and theme != "night" and theme != "pine_night"


## Low and warm in the evening, high the rest of the day.
func _aim_sun(evening: bool) -> void:
	if _sun == null:
		return
	_sun.shadow_opacity = 0.46 if evening else 0.30
	_sun.look_at_from_position(Vector3.ZERO, Vector3(0.62, -0.92, -0.30) if evening else Vector3(0.28, -1.2, -0.18), Vector3.UP)


func _paint_theme(theme: String) -> void:
	_hide_theme_props()
	_set_night_air(false)
	if _theme_sea != null:
		_theme_sea.visible = theme == "coast" or theme == "harbour"
	if _theme_stands != null:
		_theme_stands.visible = theme == "stadium" or theme == "showground"
	_show_house(theme)
	if _theme_dunes != null:
		_theme_dunes.visible = theme == "desert"
	if _theme_orchard != null:
		_theme_orchard.visible = theme == "orchard"
	var crowns := "round"
	if theme == "alpine" or theme == "pine_night":
		crowns = "pine"
	elif theme == "orchard":
		crowns = "bloom"
	_show_crowns(crowns)
	if theme == "pine_night":
		_set_pylons(true)
	_set_floods(0.0)
	_set_glow(theme == "night" or theme == "pine_night" or theme == "stadium")
	if _sun != null:
		_sun.light_energy = 1.22
		_sun.light_color = Color(1.0, 0.96, 0.88)
	if _fill != null:
		_fill.light_energy = 0.48
		_fill.light_color = Color(0.70, 0.80, 1.0)
	if _sky_mat != null:
		_sky_mat.ground_bottom_color = Color(0.15, 0.32, 0.18)
		_sky_mat.ground_horizon_color = Color(0.66, 0.78, 0.64)
	if _sky_mat == null:
		return
	match theme:
		"coast":
			_sky_mat.sky_top_color = Color(0.42, 0.70, 0.96)
			_sky_mat.sky_horizon_color = Color(0.78, 0.88, 0.96)
			if _sun != null:
				_sun.light_energy = 1.28
				_sun.light_color = Color(1.0, 0.94, 0.82)
			_paint_leaves([Color(0.18, 0.62, 0.38), Color(0.10, 0.48, 0.30), Color(0.28, 0.72, 0.40), Color(0.14, 0.52, 0.32)])
			_paint_hills([Color(0.42, 0.58, 0.66), Color(0.36, 0.52, 0.58), Color(0.48, 0.64, 0.70)])
			_paint_clubhouse(Color(0.94, 0.92, 0.86), Color(0.82, 0.78, 0.70), Color(0.18, 0.38, 0.52), Color(0.28, 0.36, 0.44), "COASTAL  GREEN")
			_paint_trim(Color(0.86, 0.74, 0.52), Color(0.68, 0.52, 0.30), Color(0.94, 0.86, 0.68))
		"garden":
			_sky_mat.sky_top_color = Color(0.40, 0.68, 0.92)
			_sky_mat.sky_horizon_color = Color(0.70, 0.86, 0.72)
			_paint_leaves([Color(0.16, 0.78, 0.28), Color(0.10, 0.58, 0.20), Color(0.34, 0.86, 0.32), Color(0.12, 0.66, 0.24)])
			_paint_hills([Color(0.36, 0.58, 0.32), Color(0.28, 0.50, 0.26), Color(0.42, 0.62, 0.36)])
			_paint_clubhouse(Color(0.96, 0.94, 0.90), Color(0.88, 0.82, 0.74), Color(0.42, 0.28, 0.22), Color(0.48, 0.26, 0.18), "GARDEN  CLUB")
			_paint_trim(Color(0.78, 0.62, 0.40), Color(0.58, 0.42, 0.24), Color(0.90, 0.80, 0.58))
		"stadium":
			_sky_mat.sky_top_color = Color(0.22, 0.32, 0.48)
			_sky_mat.sky_horizon_color = Color(0.48, 0.56, 0.64)
			_set_floods(1.6)
			_paint_leaves([Color(0.14, 0.42, 0.22), Color(0.08, 0.30, 0.16), Color(0.22, 0.50, 0.24), Color(0.10, 0.36, 0.18)])
			_paint_hills([Color(0.28, 0.32, 0.38), Color(0.22, 0.26, 0.32), Color(0.32, 0.36, 0.42)])
			_paint_clubhouse(Color(0.18, 0.20, 0.24), Color(0.28, 0.30, 0.34), Color(0.12, 0.12, 0.14), Color(0.10, 0.10, 0.12), "CHAMPIONSHIP")
			_paint_trim(Color(0.55, 0.48, 0.38), Color(0.38, 0.32, 0.24), Color(0.78, 0.72, 0.58))
		"night":
			_sky_mat.sky_top_color = Color(0.01, 0.02, 0.06)
			_sky_mat.sky_horizon_color = Color(0.05, 0.07, 0.12)
			_sky_mat.ground_bottom_color = Color(0.02, 0.03, 0.04)
			_sky_mat.ground_horizon_color = Color(0.06, 0.08, 0.10)
			_set_night_air(true)
			if _sun != null:
				_sun.light_energy = 0.02
				_sun.light_color = Color(0.35, 0.42, 0.62)
			if _fill != null:
				_fill.light_energy = 0.42
			_set_floods(4.2)
			_paint_leaves([Color(0.10, 0.28, 0.16), Color(0.06, 0.18, 0.12), Color(0.14, 0.34, 0.18), Color(0.08, 0.22, 0.14)])
			_paint_hills([Color(0.16, 0.20, 0.28), Color(0.12, 0.16, 0.22), Color(0.18, 0.22, 0.30)])
			_paint_clubhouse(Color(0.22, 0.24, 0.30), Color(0.32, 0.30, 0.28), Color(0.10, 0.12, 0.18), Color(0.28, 0.16, 0.12), "NIGHT  GREEN")
			_paint_trim(Color(0.42, 0.34, 0.24), Color(0.28, 0.22, 0.16), Color(0.70, 0.62, 0.42))
		"alpine":
			_sky_mat.sky_top_color = Color(0.46, 0.66, 0.88)
			_sky_mat.sky_horizon_color = Color(0.82, 0.88, 0.92)
			if _sun != null:
				_sun.light_energy = 1.12
				_sun.light_color = Color(0.92, 0.94, 1.0)
			_paint_leaves([Color(0.08, 0.32, 0.22), Color(0.06, 0.22, 0.16), Color(0.12, 0.40, 0.26), Color(0.08, 0.28, 0.20)])
			_paint_hills([Color(0.62, 0.68, 0.74), Color(0.52, 0.58, 0.64), Color(0.72, 0.76, 0.80)])
			_paint_clubhouse(Color(0.92, 0.94, 0.96), Color(0.78, 0.80, 0.84), Color(0.28, 0.32, 0.38), Color(0.32, 0.24, 0.20), "ALPINE  GREEN")
			_paint_trim(Color(0.70, 0.66, 0.58), Color(0.50, 0.46, 0.38), Color(0.90, 0.88, 0.82))
		"desert":
			_sky_mat.sky_top_color = Color(0.62, 0.72, 0.88)
			_sky_mat.sky_horizon_color = Color(0.92, 0.78, 0.56)
			if _sun != null:
				_sun.light_energy = 1.36
				_sun.light_color = Color(1.0, 0.90, 0.72)
			_paint_leaves([Color(0.42, 0.48, 0.22), Color(0.32, 0.36, 0.16), Color(0.50, 0.52, 0.24), Color(0.36, 0.40, 0.18)])
			_paint_hills([Color(0.78, 0.62, 0.38), Color(0.70, 0.52, 0.30), Color(0.84, 0.68, 0.44)])
			_paint_clubhouse(Color(0.86, 0.70, 0.52), Color(0.74, 0.56, 0.38), Color(0.48, 0.28, 0.18), Color(0.42, 0.22, 0.14), "DESERT  RINK")
			_paint_trim(Color(0.82, 0.64, 0.40), Color(0.62, 0.44, 0.26), Color(0.92, 0.80, 0.58))
		"harbour":
			_sky_mat.sky_top_color = Color(0.36, 0.52, 0.70)
			_sky_mat.sky_horizon_color = Color(0.62, 0.72, 0.80)
			_paint_leaves([Color(0.16, 0.40, 0.28), Color(0.10, 0.30, 0.22), Color(0.22, 0.48, 0.32), Color(0.12, 0.34, 0.24)])
			_paint_hills([Color(0.38, 0.46, 0.52), Color(0.30, 0.38, 0.44), Color(0.44, 0.52, 0.58)])
			_paint_clubhouse(Color(0.62, 0.68, 0.74), Color(0.48, 0.52, 0.58), Color(0.22, 0.26, 0.32), Color(0.18, 0.20, 0.24), "HARBOUR  GREEN")
			_paint_trim(Color(0.58, 0.56, 0.52), Color(0.40, 0.38, 0.34), Color(0.78, 0.76, 0.70))
		"county":
			_sky_mat.sky_top_color = Color(0.38, 0.62, 0.90)
			_sky_mat.sky_horizon_color = Color(0.70, 0.82, 0.92)
			_paint_leaves([Color(0.18, 0.58, 0.24), Color(0.12, 0.44, 0.18), Color(0.26, 0.68, 0.28), Color(0.14, 0.50, 0.20)])
			_paint_hills([Color(0.40, 0.52, 0.36), Color(0.32, 0.44, 0.30), Color(0.46, 0.56, 0.40)])
			_paint_clubhouse(Color(0.90, 0.86, 0.78), Color(0.72, 0.42, 0.28), Color(0.32, 0.28, 0.24), Color(0.36, 0.20, 0.14), "COUNTY  GROUND")
			_paint_trim(Color(0.80, 0.68, 0.46), Color(0.60, 0.48, 0.30), Color(0.92, 0.84, 0.66))
		"village":
			_sky_mat.sky_top_color = Color(0.40, 0.64, 0.92)
			_sky_mat.sky_horizon_color = Color(0.78, 0.84, 0.72)
			_paint_leaves([Color(0.22, 0.68, 0.26), Color(0.14, 0.50, 0.20), Color(0.32, 0.76, 0.30), Color(0.16, 0.56, 0.22)])
			_paint_hills([Color(0.44, 0.56, 0.34), Color(0.36, 0.48, 0.28), Color(0.50, 0.60, 0.38)])
			_paint_clubhouse(Color(0.72, 0.42, 0.28), Color(0.86, 0.78, 0.66), Color(0.52, 0.18, 0.14), Color(0.32, 0.18, 0.12), "VILLAGE  GREEN")
			_paint_trim(Color(0.76, 0.58, 0.36), Color(0.56, 0.40, 0.22), Color(0.90, 0.78, 0.54))
		"pine_night":
			_sky_mat.sky_top_color = Color(0.01, 0.015, 0.04)
			_sky_mat.sky_horizon_color = Color(0.08, 0.06, 0.04)
			_sky_mat.ground_bottom_color = Color(0.02, 0.03, 0.03)
			_sky_mat.ground_horizon_color = Color(0.06, 0.05, 0.04)
			_set_night_air(true)
			if _sun != null:
				_sun.light_energy = 0.015
				_sun.light_color = Color(0.32, 0.38, 0.55)
			if _fill != null:
				_fill.light_energy = 0.03
			_set_floods(3.6)
			_paint_leaves([Color(0.05, 0.20, 0.12), Color(0.04, 0.14, 0.09), Color(0.08, 0.26, 0.14), Color(0.06, 0.18, 0.10)])
			_paint_hills([Color(0.18, 0.22, 0.28), Color(0.46, 0.50, 0.56), Color(0.12, 0.16, 0.20)])
			_paint_clubhouse(Color(0.16, 0.18, 0.22), Color(0.28, 0.26, 0.22), Color(0.08, 0.10, 0.12), Color(0.24, 0.14, 0.10), "PINE  NIGHT")
			_paint_trim(Color(0.36, 0.28, 0.18), Color(0.22, 0.16, 0.10), Color(0.62, 0.54, 0.32))
		"orchard":
			_sky_mat.sky_top_color = Color(0.48, 0.70, 0.94)
			_sky_mat.sky_horizon_color = Color(0.96, 0.82, 0.86)
			if _sun != null:
				_sun.light_energy = 1.18
				_sun.light_color = Color(1.0, 0.94, 0.88)
			_paint_hills([Color(0.62, 0.46, 0.52), Color(0.78, 0.62, 0.66), Color(0.50, 0.58, 0.36)])
			_paint_clubhouse(Color(0.96, 0.90, 0.88), Color(0.86, 0.62, 0.66), Color(0.55, 0.28, 0.36), Color(0.42, 0.22, 0.24), "ORCHARD  GREEN")
			_paint_trim(Color(0.78, 0.58, 0.48), Color(0.58, 0.38, 0.32), Color(0.94, 0.82, 0.78))
		"meadow":
			_sky_mat.sky_top_color = Color(0.46, 0.72, 0.94)
			_sky_mat.sky_horizon_color = Color(0.78, 0.88, 0.70)
			if _sun != null:
				_sun.light_energy = 1.2
				_sun.light_color = Color(1.0, 0.96, 0.86)
			_paint_leaves([Color(0.28, 0.74, 0.30), Color(0.16, 0.56, 0.22), Color(0.40, 0.82, 0.34), Color(0.20, 0.62, 0.24)])
			_paint_hills([Color(0.48, 0.64, 0.36), Color(0.38, 0.54, 0.28), Color(0.56, 0.70, 0.40)])
			_paint_clubhouse(Color(0.86, 0.72, 0.48), Color(0.62, 0.46, 0.26), Color(0.36, 0.28, 0.18), Color(0.40, 0.24, 0.14), "WIDE  MEADOW")
			_paint_trim(Color(0.74, 0.56, 0.32), Color(0.54, 0.38, 0.20), Color(0.90, 0.76, 0.48))
		"common":
			_sky_mat.sky_top_color = Color(0.42, 0.66, 0.94)
			_sky_mat.sky_horizon_color = Color(0.86, 0.90, 0.84)
			if _sun != null:
				_sun.light_energy = 1.24
			_paint_leaves([Color(0.24, 0.66, 0.28), Color(0.14, 0.48, 0.20), Color(0.34, 0.76, 0.32), Color(0.18, 0.56, 0.22)])
			_paint_hills([Color(0.52, 0.64, 0.42), Color(0.42, 0.54, 0.34), Color(0.60, 0.70, 0.48)])
			_paint_trim(Color(0.82, 0.78, 0.70), Color(0.62, 0.58, 0.50), Color(0.94, 0.92, 0.86))
		"showground":
			_sky_mat.sky_top_color = Color(0.32, 0.52, 0.86)
			_sky_mat.sky_horizon_color = Color(0.95, 0.78, 0.42)
			if _sun != null:
				_sun.light_energy = 1.3
				_sun.light_color = Color(1.0, 0.92, 0.72)
			_paint_leaves([Color(0.20, 0.58, 0.24), Color(0.12, 0.42, 0.18), Color(0.30, 0.68, 0.26), Color(0.16, 0.48, 0.20)])
			_paint_hills([Color(0.46, 0.42, 0.28), Color(0.36, 0.34, 0.22), Color(0.54, 0.48, 0.30)])
			_paint_trim(Color(0.72, 0.28, 0.22), Color(0.48, 0.18, 0.16), Color(0.95, 0.82, 0.36))
		_:
			_sky_mat.sky_top_color = Color(0.36, 0.34, 0.62)
			_sky_mat.sky_horizon_color = Color(0.88, 0.60, 0.52)
			_sky_mat.ground_horizon_color = Color(0.62, 0.50, 0.50)
			if _sun != null:
				_sun.light_energy = 1.30
				_sun.light_color = Color(1.0, 0.84, 0.62)
			if _fill != null:
				_fill.light_energy = 0.42
				_fill.light_color = Color(0.72, 0.70, 1.0)
			if _env != null:
				_env.ambient_light_color = Color(0.88, 0.82, 0.92)
				_env.fog_light_color = Color(0.62, 0.46, 0.50)
			_paint_leaves([Color(0.16, 0.40, 0.20), Color(0.10, 0.32, 0.17), Color(0.24, 0.48, 0.22), Color(0.13, 0.36, 0.18)])
			_paint_hills([Color(0.42, 0.42, 0.50), Color(0.36, 0.40, 0.44), Color(0.46, 0.45, 0.54)])
			_paint_clubhouse(Color(0.95, 0.93, 0.88), Color(0.86, 0.84, 0.78), Color(0.28, 0.36, 0.48), Color(0.42, 0.24, 0.16), "BOWL & ROLL")
			_paint_trim(Color(0.86, 0.74, 0.50), Color(0.68, 0.52, 0.30), Color(0.94, 0.86, 0.68))


func _paint_leaves(colors: Array) -> void:
	for i in mini(_leaf_mats.size(), colors.size()):
		_leaf_mats[i].albedo_color = colors[i]


func _paint_hills(colors: Array) -> void:
	for i in mini(_hill_mats.size(), colors.size()):
		_hill_mats[i].albedo_color = Color(colors[i]).darkened(0.42)


func _paint_clubhouse(wall: Color, trim: Color, roof: Color, door: Color, sign: String) -> void:
	if _club_wall != null:
		_club_wall.albedo_color = wall
	if _club_trim != null:
		_club_trim.albedo_color = trim
	if _club_roof != null:
		_club_roof.albedo_color = roof
	if _club_door != null:
		_club_door.albedo_color = door
	if _club_sign != null:
		_club_sign.text = sign


func _paint_indoor_hall(wall: Color, trim: Color, roof: Color, seat: Color, glow: Color) -> void:
	if _indoor_wall != null:
		_indoor_wall.albedo_color = wall
	if _indoor_trim != null:
		_indoor_trim.albedo_color = trim
	if _indoor_roof != null:
		_indoor_roof.albedo_color = roof
	if _indoor_seat != null:
		_indoor_seat.albedo_color = seat
	if _indoor_glow != null:
		_indoor_glow.albedo_color = glow
		_indoor_glow.emission = glow


func _paint_trim(base: Color, grain: Color, cap: Color) -> void:
	if _wood_mat != null:
		_wood_mat.set_shader_parameter("base_color", base)
		_wood_mat.set_shader_parameter("grain_color", grain)
	if _rail_cap != null:
		_rail_cap.albedo_color = cap


func _build_rain() -> void:
	var rain := GPUParticles3D.new()
	rain.name = "Rain"
	rain.amount = 240
	rain.lifetime = 0.72
	# Preprocess filled the sky with cyan streaks on the first frame.
	# Rain fades in as it falls, so a wet match does not flash blue.
	rain.preprocess = 0.0
	rain.explosiveness = 0.0
	rain.visibility_aabb = AABB(Vector3(-18.0, -4.0, FAR_Z - 4.0), Vector3(36.0, 28.0, LENGTH + 12.0))
	rain.position = Vector3(0.0, 14.0, FAR_Z * 0.45)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.012, 0.42, 0.012)
	_rain_mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.78, 0.86, 0.96, 0.42)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# A drop right by the lens would be a white post. Let those fade out.
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	mat.distance_fade_min_distance = 1.6
	mat.distance_fade_max_distance = 5.0
	mesh.material = mat
	_rain_mat = mat
	rain.draw_pass_1 = mesh
	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_shape_scale = Vector3(10.0, 0.4, maxf(LENGTH * 0.5, 20.0))
	proc.direction = Vector3(0.0, -1.0, 0.0)
	proc.spread = 3.0
	proc.initial_velocity_min = 12.0
	proc.initial_velocity_max = 20.0
	proc.gravity = Vector3(0.0, -6.0, 0.0)
	proc.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
	proc.collision_bounce = 0.0
	rain.process_material = proc
	rain.emitting = false
	add_child(rain)
	_rain = rain
	var floor := GPUParticlesCollisionBox3D.new()
	floor.name = "RainFloor"
	floor.size = Vector3(maxf(HALF_WIDTH * 2.0, 12.0) + 10.0, 0.5, LENGTH + 12.0)
	floor.position = Vector3(0.0, -0.24, FAR_Z * 0.5)
	add_child(floor)
	_rain_floor = floor


func apply_weather(weather) -> void:
	if weather == null:
		return
	if arena_indoor:
		if _rain != null:
			_rain.emitting = false
		return
	var wet := float(weather.rain_amount())
	if wet > 0.04:
		if _sky_mat != null:
			_sky_mat.sky_top_color = _sky_top.lerp(Color(0.18, 0.22, 0.28), wet * 0.8)
			_sky_mat.sky_horizon_color = _sky_low.lerp(Color(0.38, 0.42, 0.46), wet * 0.8)
		if _env != null:
			var base_fog := 0.00048 if LENGTH > 200.0 else 0.0026
			_env.fog_density = lerpf(base_fog, 0.0065, wet)
			_env.fog_light_color = _haze.lerp(Color(0.48, 0.52, 0.56), wet)
			_env.ambient_light_color = _air.lerp(Color(0.60, 0.64, 0.68), wet)
			_env.adjustment_brightness = lerpf(1.0, 0.90, wet)
			_env.adjustment_saturation = lerpf(1.06, 0.82, wet)
		if _sun != null:
			_sun.light_energy = lerpf(_sun_power, minf(0.52, _sun_power), wet)
			_sun.light_color = _sun_tint.lerp(Color(0.70, 0.74, 0.80), wet)
		if _fill != null:
			_fill.light_energy = lerpf(_fill_power, minf(0.34, _fill_power), wet)
		if arena_set != null:
			arena_set.wet(wet)
	if _green_mat != null:
		_green_mat.set_shader_parameter("wet", wet)
		_green_mat.set_shader_parameter("stripe_a", _grass_a.lerp(Color(0.30, 0.68, 0.24), wet))
		_green_mat.set_shader_parameter("stripe_b", _grass_b.lerp(Color(0.14, 0.51, 0.17), wet))
	if _rain != null:
		var heavy := wet >= 0.7
		if _rain_mesh != null:
			_rain_mesh.size = Vector3(0.022, 0.78, 0.022) if heavy else Vector3(0.008, 0.28, 0.008)
		if _rain_mat != null:
			_rain_mat.albedo_color = Color(0.93, 0.96, 1.0, 0.62) if heavy else Color(0.78, 0.86, 0.96, 0.28)
		_rain.amount = 180 if wet < 0.7 else 360
		_rain.emitting = wet > 0.05
		if _rain_floor != null:
			_rain_floor.size = Vector3(maxf(HALF_WIDTH * 2.0, 12.0) + 10.0, 0.5, LENGTH + 12.0)
			_rain_floor.position = Vector3(0.0, -0.24, FAR_Z * 0.5)
		tick_weather(weather)


func tick_weather(weather) -> void:
	if weather == null or _rain == null or not _rain.emitting:
		return
	var proc: ParticleProcessMaterial = _rain.process_material
	if proc == null:
		return
	var wet := float(weather.rain_amount())
	# Match-level slant only. Per-frame gusts made the rain chatter
	# across the grass. Keep the fall mostly downward so drops die on
	# the green instead of skating over it.
	var heading: Vector2 = weather.dir
	if heading.length() < 0.001:
		heading = Vector2(1.0, 0.0)
	var slant: Vector2 = heading.normalized() * float(weather.base_mph) * 0.028
	if slant.length() > 0.42:
		slant = slant.limit_length(0.42)
	proc.direction = Vector3(slant.x, -1.0, slant.y).normalized()
	proc.initial_velocity_min = 11.0 + wet * 6.0
	proc.initial_velocity_max = 18.0 + wet * 10.0


func _build_camera() -> void:
	var camera := Camera3D.new()
	camera.name = "GameCamera"
	camera.fov = 42.0
	camera.near = 0.08
	camera.far = 1800.0 if LENGTH > 200.0 else 240.0
	# Close to the mat so the bowl reads as a puck you can take hold of.
	# The head camera below is unchanged.
	camera.fov = 48.0
	camera.position = _cam_pos
	camera.look_at_from_position(camera.position, _cam_look, Vector3.UP)
	camera.current = true
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(camera)
	_camera = camera


func note_delivery(pos: Vector3, vel: Vector3, live: bool, mat: Vector3, head_at: Vector3, aiming: bool = false) -> void:
	if live and not _follow_on:
		_follow = pos
		_follow_on = true
	elif not live:
		_follow_on = false
	_shot_pos = pos
	_shot_vel = vel
	_shot_live = live
	_mat = mat
	_aiming = aiming
	if not _head_hold:
		_head = head_at


func _process(delta: float) -> void:
	if _camera == null or pose_lock:
		return
	var goal_pos := Vector3.ZERO
	var goal_look := Vector3.ZERO
	var goal_fov := 48.0
	var response := 5.0
	if overview:
		var look := _overview_look + Vector3(_overview_pan.x, 0.0, _overview_pan.y)
		if reveal:
			var lift := clampf(_reveal_span * 1.08, 7.4, 15.5)
			var back := clampf(maxf(_reveal_span * 0.82, _reveal_near), 6.2, 14.0)
			goal_pos = look + Vector3(0.0, lift, back)
			if _reveal_reach > 0.0:
				lift = _reveal_reach * 0.88
				back = _reveal_reach * 0.47
				goal_pos = look + Vector3(0.0, lift, back)
			goal_look = look + Vector3(0.0, 0.06, 0.0)
			goal_fov = 46.0
			response = 3.2
		else:
			# Nearly straight down, as close as it can get with the head in shot.
			goal_pos = look + Vector3(0.0, _overview_high, _overview_high * 0.30)
			goal_look = look
			goal_fov = 48.0
			response = 3.4
	elif _head_hold:
		goal_look = _head + Vector3(0.0, 0.18, 0.0)
		if _head_gap > 12.0:
			var lift := clampf(_head_gap * 0.22, 4.0, 36.0)
			var back := clampf(_head_gap * 0.28, 6.0, 42.0)
			goal_pos = _head + Vector3(0.0, lift, back)
			goal_fov = clampf(30.0 + _head_gap * 0.035, 34.0, 58.0)
		else:
			goal_pos = _head + Vector3(0.35, 3.5, 5.2)
			goal_fov = 36.0
		response = 2.7
	elif _aiming and not _shot_live:
		# Stay on the centre line while the bowl draws back. Following the
		# stone's tiny sideways hold made the whole green jitter on aim.
		var stand := _stand(_shot_pos.z - _mat.z)
		goal_pos = stand[0]
		goal_look = stand[1]
		goal_fov = 42.0
		response = 7.0
	elif _shot_live and chase:
		# Ride behind a smoothed follow point. Raw physics X used to hitch
		# the green; interpolation is on now, so track across tightly and
		# look at the live stone so a draw cannot slip off the right.
		var along := 1.0 - exp(-9.0 * delta)
		var across := 1.0 - exp(-7.5 * delta)
		if not _follow_on:
			_follow = _shot_pos
			_follow_on = true
		_follow.x = lerpf(_follow.x, _shot_pos.x, across)
		_follow.y = lerpf(_follow.y, _shot_pos.y, along)
		_follow.z = lerpf(_follow.z, _shot_pos.z, along)
		var long_green := LENGTH > 200.0
		var side := clampf(absf(_follow.x) / (8.0 if long_green else 2.8), 0.0, 1.0)
		var sunk := clampf(-_follow.y / 0.16, 0.0, 1.0)
		var x_cap := HALF_WIDTH * 0.92 if long_green else HALF_WIDTH - 0.4
		var cam_x := clampf(_follow.x, -x_cap, x_cap)
		var hold_x := _shot_pos.x
		if long_green:
			var run := clampf((_mat.z - _follow.z) / 28.0, 0.0, 1.0)
			var lift := maxf(maxf(side, sunk), run)
			var trail := lerpf(2.8, 12.0, lift)
			var height := lerpf(1.15, 7.0, lift)
			var ahead := lerpf(8.0, 6.0, lift)
			goal_pos = Vector3(cam_x, height, _follow.z + trail)
			goal_look = Vector3(hold_x, 0.12, _follow.z - ahead)
			response = 3.6
		else:
			goal_pos = Vector3(cam_x, 1.08, _follow.z + 2.65)
			goal_look = Vector3(hold_x, 0.14, _follow.z - 4.8)
			var to_head := _follow.distance_to(_head)
			if to_head < 10.0:
				var ease := 1.0 - clampf(to_head / 10.0, 0.0, 1.0)
				# Down and in as it reaches the head, so the last metre fills
				# the screen and the crowd stands up behind it.
				goal_pos.y = lerpf(1.08, 0.94, ease)
				goal_pos.z = _follow.z + lerpf(2.65, 2.75, ease)
				goal_look.z = _follow.z - lerpf(4.8, 3.6, ease)
			response = 3.4
		goal_fov = 42.0
	elif _shot_live:
		# Stay behind the mat and watch the bowl run away down the line.
		goal_pos = Vector3(0.0, 0.72, _mat.z + 2.35)
		goal_look = Vector3(_shot_pos.x * 0.35, 0.15, _shot_pos.z)
		goal_fov = 42.0
		response = 5.0
	else:
		var stand := _stand()
		goal_pos = stand[0]
		goal_look = stand[1]
		goal_fov = 42.0
		# An easy walk back from the head, then firm once you are there.
		response = 3.0
	goal_pos.y = maxf(goal_pos.y, 0.42)
	goal_look.y = maxf(goal_look.y, 0.12)
	var x_limit := HALF_WIDTH * 0.92 if LENGTH > 200.0 else HALF_WIDTH - 0.35
	goal_pos.x = clampf(goal_pos.x, -x_limit, x_limit)
	# Do not clamp the look. The running bowl has to stay in the middle
	# even when the lens itself is a step behind.
	var gap := _cam_pos.distance_to(goal_pos)
	# Catch a lagging chase without whipping the lens at release.
	if _shot_live and chase and gap > 10.0:
		response = 4.6
	if not _cam_ready:
		_cam_pos = goal_pos
		_cam_look = goal_look
		_cam_vel = Vector3.ZERO
		_look_vel = Vector3.ZERO
		_cam_fov = goal_fov
		_cam_ready = true
	var blend := 1.0 - exp(-response * delta)
	# A spring keeps its speed when the view changes, so one shot flows into
	# the next. Twice the response follows a moving bowl at the same distance.
	_cam_pos = _spring(_cam_pos, goal_pos, _cam_vel, response * 2.0, delta)
	_cam_vel = _spring_vel
	_cam_look = _spring(_cam_look, goal_look, _look_vel, response * 2.0, delta)
	_look_vel = _spring_vel
	_cam_fov = lerpf(_cam_fov, goal_fov, blend)
	_cam_pos.y = maxf(_cam_pos.y, 0.42)
	_shove = _shove.lerp(Vector2.ZERO, 1.0 - exp(-10.0 * delta))
	_camera.position = _cam_pos + Vector3(_shove.x, _shove.y, 0.0)
	# Looking down from over the hall, the roof comes off.
	if _indoor_lid != null:
		_indoor_lid.visible = _cam_pos.y < 6.3
	_camera.fov = _cam_fov
	var toward := _cam_look - _cam_pos
	if toward.length() > 0.5 and absf(toward.normalized().dot(Vector3.UP)) < 0.96:
		_camera.look_at(_cam_look, Vector3.UP)


## One step of a spring that never overshoots from rest. Exact at any frame rate.
func _spring(now: Vector3, goal: Vector3, vel: Vector3, firm: float, delta: float) -> Vector3:
	var gap := now - goal
	var push := (vel + gap * firm) * delta
	var fall := exp(-firm * delta)
	_spring_vel = (vel - push * firm) * fall
	return goal + (gap + push) * fall


## Where you stand. pulled is how far the bowl has been drawn back, and you
## step back with it, so it never slides off the bottom of the screen.
func _stand(pulled: float = 0.0) -> Array:
	var back := clampf(pulled, 0.0, 2.0)
	# Low enough to feel how long the green is.
	var at := Vector3(0.0, 0.84 + back * 0.12, _mat.z + 3.0 + back * 1.15)
	var look := Vector3(_mat.x * 0.12, 0.12, at.z - (at.y - 0.12) / 0.092)
	return [at, look]


func view_camera() -> Camera3D:
	return _camera


## The idle mat camera, held still. Same place you stand before a delivery.
func hold_mat_view() -> void:
	pose_lock = true
	overview = false
	reveal = false
	_head_hold = false
	_shot_live = false
	_aiming = false
	var stand := _stand()
	_cam_pos = stand[0]
	_cam_look = stand[1]
	_cam_vel = Vector3.ZERO
	_look_vel = Vector3.ZERO
	_cam_fov = 42.0
	_cam_ready = true
	if _camera == null:
		return
	_camera.current = true
	_camera.position = _cam_pos
	_camera.fov = _cam_fov
	var toward := _cam_look - _cam_pos
	if toward.length() > 0.5:
		_camera.look_at(_cam_look, Vector3.UP)


func focus_head(at: Vector3) -> void:
	# Rise off the chase so the head, the jack, and the bowl that just finished are in one frame.
	_head = at
	_head_gap = 0.0
	_head_hold = true


func focus_pair(a: Vector3, b: Vector3) -> void:
	_head = (a + b) * 0.5
	_head_gap = a.distance_to(b)
	_head_hold = true


func release_head() -> void:
	_head_hold = false
	_head_gap = 0.0


## span is how wide the head lies, in metres.
func enter_overview(head_at: Vector3, span: float = 12.0) -> void:
	overview = true
	reveal = false
	_head_hold = false
	_overview_look = Vector3(head_at.x, 0.0, head_at.z)
	_overview_pan = Vector2.ZERO
	_overview_high = clampf(span / 0.40, 9.0, 26.0)


func enter_reveal(center: Vector3, span: float, near_pad: float = 6.5) -> void:
	overview = true
	reveal = true
	_head_hold = false
	_overview_look = Vector3(center.x, 0.0, center.z)
	_overview_pan = Vector2.ZERO
	_reveal_span = clampf(span, 7.0, 16.0)
	_reveal_near = clampf(near_pad, 6.0, 14.0)
	_reveal_reach = 0.0


## Close enough to read the tape. metres is the longer of the two measures.
func enter_measure(at: Vector3, metres: float) -> void:
	enter_reveal(at, 7.0)
	_reveal_reach = clampf((metres * 2.3 + 0.75) / 0.4, 3.2, 14.0)


func pan_overview(delta_xz: Vector2) -> void:
	_overview_pan.x = clampf(_overview_pan.x + delta_xz.x, -10.0, 10.0)
	_overview_pan.y = clampf(_overview_pan.y + delta_xz.y, -14.0, 14.0)


func exit_overview() -> void:
	overview = false
	reveal = false
	_overview_pan = Vector2.ZERO


func reset_view() -> void:
	# New end, same light as the first. Do not ease back from the head
	# shot — that high look made the green read as a dark shadow.
	_head_hold = false
	_head_gap = 0.0
	_shot_live = false
	_aiming = false
	overview = false
	reveal = false
	_overview_pan = Vector2.ZERO
	# Snap the idle mat so the first frame is the green, not a sky flash
	# while _cam_ready is still false.
	var stand := _stand()
	_cam_pos = stand[0]
	_cam_look = stand[1]
	_cam_vel = Vector3.ZERO
	_look_vel = Vector3.ZERO
	_cam_fov = 42.0
	_cam_ready = true
	if _camera == null:
		return
	_camera.current = true
	_camera.position = _cam_pos
	_camera.fov = _cam_fov
	var toward := _cam_look - _cam_pos
	if toward.length() > 0.5:
		_camera.look_at(_cam_look, Vector3.UP)


func _build_grounds() -> void:
	var outfield := _grass_material(
		Color(0.34, 0.78, 0.22),
		Color(0.20, 0.58, 0.16),
		1.35,
		40.0,
		0.05,
		true,
		1.6
	)
	# The ditch has to stay open. One big plane used to cover the trench, so a
	# bowl that fell in disappeared under the grass.
	var outer := HALF_WIDTH + DITCH_W
	var world_half := maxf(50.0, HALF_WIDTH + 36.0)
	var side_span := world_half - outer
	var side_x := (world_half + outer) * 0.5
	var depth := LENGTH + 80.0
	var mid_z := -LENGTH * 0.5
	_outfield_quad(outfield, Vector3(-side_x, -0.04, mid_z), Vector2(side_span, depth))
	_outfield_quad(outfield, Vector3(side_x, -0.04, mid_z), Vector2(side_span, depth))
	_outfield_quad(outfield, Vector3(0.0, -0.04, FAR_Z - 36.0), Vector2(outer * 2.0, 48.0))
	_outfield_quad(outfield, Vector3(0.0, -0.04, 16.0), Vector2(outer * 2.0, 20.0))

	var hill_x := HALF_WIDTH + 14.0
	_hill(Vector3(-hill_x, -4.5, FAR_Z - 28.0), 16.0, Color(0.45, 0.58, 0.62))
	_hill(Vector3(2.0, -6.0, FAR_Z - 36.0), 18.0, Color(0.40, 0.55, 0.50))
	_hill(Vector3(hill_x, -5.0, FAR_Z - 26.0), 15.0, Color(0.50, 0.62, 0.66))


func _build_playing_surface() -> void:
	var surface := MeshInstance3D.new()
	surface.name = "PlayingGreen"
	var plane := PlaneMesh.new()
	# Extra green behind the mat. The delivery camera looks down at the bowl,
	# and the near edge used to read as a dark strip under it.
	var near_extra := 8.0
	plane.size = Vector2(HALF_WIDTH * 2.0, LENGTH + near_extra)
	surface.mesh = plane
	surface.position = Vector3(0.0, SURFACE_Y, -LENGTH * 0.5 + near_extra * 0.5)
	_green_mat = _grass_material(
		Color(0.40, 0.82, 0.20),
		Color(0.16, 0.60, 0.16),
		1.4,
		HALF_WIDTH,
		0.1,
		true,
		1.1
	)
	surface.material_override = _green_mat
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(surface)

	_timber_frame()
	_build_ditch_option()
	_markings()


func _timber_frame() -> void:
	var rail_h := 0.15
	var rail_w := 0.26
	var y := rail_h * 0.5
	var side_len := LENGTH + 0.36
	var side_z := -LENGTH * 0.5
	# The near bank always rebounds. Side and far banks are the rebound option.
	var end_w := HALF_WIDTH * 2.0 + rail_w * 1.7
	_box(self, Vector3(0.0, y, 0.12), Vector3(end_w, rail_h, rail_w), _wood_mat)
	_rebound_frame = Node3D.new()
	_rebound_frame.name = "ReboundBanks"
	add_child(_rebound_frame)
	_box(_rebound_frame, Vector3(HALF_WIDTH + rail_w * 0.35, y, side_z), Vector3(rail_w, rail_h, side_len), _wood_mat)
	_box(_rebound_frame, Vector3(-HALF_WIDTH - rail_w * 0.35, y, side_z), Vector3(rail_w, rail_h, side_len), _wood_mat)
	_box(_rebound_frame, Vector3(0.0, y, FAR_Z - 0.12), Vector3(end_w, rail_h, rail_w), _wood_mat)
	_rail_cap = _lit(Color(0.94, 0.86, 0.68), 0.55)
	var cap := _rail_cap
	var cap_y := rail_h + 0.012
	_box(_rebound_frame, Vector3(HALF_WIDTH + rail_w * 0.35, cap_y, side_z), Vector3(rail_w * 0.72, 0.025, side_len), cap, Vector3.ZERO, false)
	_box(_rebound_frame, Vector3(-HALF_WIDTH - rail_w * 0.35, cap_y, side_z), Vector3(rail_w * 0.72, 0.025, side_len), cap, Vector3.ZERO, false)


func _build_ditch_option() -> void:
	_ditch_frame = Node3D.new()
	_ditch_frame.name = "DitchOption"
	_ditch_frame.visible = false
	add_child(_ditch_frame)
	var ditch_mat := _lit(Color(0.14, 0.10, 0.07), 0.98)
	var side_len := LENGTH + DITCH_W
	var side_z := -LENGTH * 0.5 - DITCH_W * 0.35
	# The floor sits below the green so a bowl that crosses the line is visibly down.
	var floor_y := -0.42
	var floor_h := 0.36
	_box(_ditch_frame, Vector3(HALF_WIDTH + DITCH_W * 0.5, floor_y, side_z), Vector3(DITCH_W, floor_h, side_len), ditch_mat, Vector3.ZERO, false)
	_box(_ditch_frame, Vector3(-HALF_WIDTH - DITCH_W * 0.5, floor_y, side_z), Vector3(DITCH_W, floor_h, side_len), ditch_mat, Vector3.ZERO, false)
	_box(_ditch_frame, Vector3(0.0, floor_y, FAR_Z - DITCH_W * 0.5), Vector3(HALF_WIDTH * 2.0 + DITCH_W * 2.0, floor_h, DITCH_W), ditch_mat, Vector3.ZERO, false)
	var rail_h := 0.15
	var rail_w := 0.22
	var y := rail_h * 0.5
	var outer := HALF_WIDTH + DITCH_W + rail_w * 0.5
	_box(_ditch_frame, Vector3(outer, y, side_z), Vector3(rail_w, rail_h, side_len), _wood_mat)
	_box(_ditch_frame, Vector3(-outer, y, side_z), Vector3(rail_w, rail_h, side_len), _wood_mat)
	var end_w := HALF_WIDTH * 2.0 + DITCH_W * 2.0 + rail_w * 2.0
	_box(_ditch_frame, Vector3(0.0, y, FAR_Z - DITCH_W - rail_w * 0.45), Vector3(end_w, rail_h, rail_w), _wood_mat)
	_build_spare_dots()


func _build_spare_dots() -> void:
	var plank := _lit(Color(0.62, 0.46, 0.28), 0.6)
	var spot_z := FAR_Z - DITCH_W - 0.08
	_box(_ditch_frame, Vector3(0.0, 0.18, spot_z), Vector3(1.7, 0.04, 0.36), plank, Vector3.ZERO, false)
	for side in [-0.48, 0.48]:
		var dot := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 0.2
		mesh.height = 0.4
		mesh.radial_segments = 16
		mesh.rings = 10
		dot.mesh = mesh
		dot.position = Vector3(side, 0.42, spot_z)
		var mat := _lit(Color(0.98, 0.82, 0.28), 0.28, 0.55, Color(0.7, 0.48, 0.1), 0.2)
		dot.material_override = mat
		_ditch_frame.add_child(dot)
		_spare_dots.append(dot)


func set_ditch_mode(enabled: bool) -> void:
	if _rebound_frame != null:
		_rebound_frame.visible = not enabled
	if _ditch_frame != null:
		_ditch_frame.visible = enabled


func reset_spares() -> void:
	for dot in _spare_dots:
		dot.visible = true


func take_spare() -> int:
	for dot in _spare_dots:
		if dot.visible:
			dot.visible = false
			break
	return spares_remaining()


func spares_remaining() -> int:
	var count := 0
	for dot in _spare_dots:
		if dot.visible:
			count += 1
	return count


func _markings() -> void:
	var y := 0.018
	var line_h := 0.012
	if _packed():
		# Painted on the turf by the grass itself, not laid on top.
		var span := Vector4(HALF_WIDTH - 0.16, 0.0, FAR_Z, 1.0)
		_green_mat.set_shader_parameter("chalk_lines", span)
		_green_mat.set_shader_parameter("chalk_tee", tee_z())
	else:
		_long_lines(y, line_h)
	# Corner pegs.
	for corner in [Vector2(HALF_WIDTH - 0.08, -0.35), Vector2(-HALF_WIDTH + 0.08, -0.35), Vector2(HALF_WIDTH - 0.08, FAR_Z + 0.35), Vector2(-HALF_WIDTH + 0.08, FAR_Z + 0.35)]:
		_cylinder(self, Vector3(corner.x, 0.22, corner.y), 0.035, 0.44, _white_line, Vector3.ZERO, 8, false)
		_sphere(self, Vector3(corner.x, 0.46, corner.y), 0.05, _gold, 8, false)


func _long_lines(y: float, line_h: float) -> void:
	# Side strings.
	_box(self, Vector3(HALF_WIDTH - 0.16, y, -LENGTH * 0.5), Vector3(0.045, line_h, LENGTH - 0.7), _white_line, Vector3.ZERO, false)
	_box(self, Vector3(-HALF_WIDTH + 0.16, y, -LENGTH * 0.5), Vector3(0.045, line_h, LENGTH - 0.7), _white_line, Vector3.ZERO, false)
	# End lines.
	_box(self, Vector3(0.0, y, -0.55), Vector3(HALF_WIDTH * 2.0 - 0.45, line_h, 0.045), _white_line, Vector3.ZERO, false)
	_box(self, Vector3(0.0, y, FAR_Z + 0.55), Vector3(HALF_WIDTH * 2.0 - 0.45, line_h, 0.045), _white_line, Vector3.ZERO, false)
	# Dashed center line. Gaps keep the stripe from turning into a solid wall.
	var dash_z := -6.2
	var dash_step := 8.0 if LENGTH > 120.0 else 1.18
	var dash_len := 2.4 if LENGTH > 120.0 else 0.58
	while dash_z > FAR_Z + 1.2:
		_box(self, Vector3(0.0, y, dash_z), Vector3(0.04, line_h, dash_len), _white_line, Vector3.ZERO, false)
		dash_z -= dash_step
	if LENGTH > 120.0:
		var post := 100.0
		while post < LENGTH - 30.0:
			var post_z := -post
			_cylinder(self, Vector3(HALF_WIDTH - 1.1, 0.55, post_z), 0.07, 1.1, _white_line, Vector3.ZERO, 8, false)
			_sphere(self, Vector3(HALF_WIDTH - 1.1, 1.15, post_z), 0.09, _gold, 8, false)
			var tag := _label("%d m" % int(post), 0.7)
			tag.position = Vector3(HALF_WIDTH - 1.1, 1.7, post_z)
			tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			add_child(tag)
			post += 100.0
	# 2-metre T on the centre line. Short, long, and dead jacks sit here.
	var tee := tee_z()
	_box(self, Vector3(0.0, y, tee), Vector3(1.2, line_h, 0.08), _white_line, Vector3.ZERO, false)
	_box(self, Vector3(0.0, y, tee + 0.42), Vector3(0.08, line_h, 0.84), _white_line, Vector3.ZERO, false)


func _build_surrounds() -> void:
	var dress := _outdoor_dress if _outdoor_dress != null else self
	var path_w := 0.72
	var path_x := HALF_WIDTH + DITCH_W + 0.95
	var path_len := LENGTH + 1.4
	_box(dress, Vector3(path_x, 0.025, -LENGTH * 0.5 + 0.2), Vector3(path_w, 0.05, path_len), _path_mat, Vector3.ZERO, false)
	_box(dress, Vector3(-path_x, 0.025, -LENGTH * 0.5 + 0.2), Vector3(path_w, 0.05, path_len), _path_mat, Vector3.ZERO, false)
	# Approach from the far ditch up to the clubhouse door.
	_box(dress, Vector3(0.0, 0.03, FAR_Z - DITCH_W - 1.9), Vector3(2.1, 0.05, 2.0), _path_mat, Vector3.ZERO, false)

	var hedge := _leaf_mats[1]
	var packed := _packed()
	if not packed:
		_hedge(HALF_WIDTH + DITCH_W + 1.45, -2.4, FAR_Z + 1.0, hedge)
		_hedge(-HALF_WIDTH - DITCH_W - 1.45, -2.4, FAR_Z + 1.0, hedge)

	var rng := RandomNumberGenerator.new()
	rng.seed = 4041
	# The trees stand behind the banks.
	var tree_x := HALF_WIDTH + DITCH_W + (8.0 if packed else 1.85)
	var tree_count := 22 if LENGTH > 120.0 else 16
	var tree_gap := (LENGTH - 10.0) / float(tree_count) if LENGTH > 120.0 else 3.9
	for i in tree_count:
		var z := -4.2 - float(i) * tree_gap
		var scale_a := rng.randf_range(0.86, 1.16)
		var scale_b := rng.randf_range(0.86, 1.16)
		_tree(dress, Vector3(tree_x, 0.0, z), scale_a, rng)
		_tree(dress, Vector3(-tree_x, 0.0, z + 0.8), scale_b, rng)
		if packed:
			continue
		if i % 2 == 0:
			_bench(dress, Vector3(path_x - 0.05, 0.0, z + 1.5), 1.0)
			_bench(dress, Vector3(-path_x + 0.05, 0.0, z + 1.2), -1.0)
		if i % 3 == 0:
			_lamp(dress, Vector3(tree_x - 0.55, 0.0, z - 1.1))
			_lamp(dress, Vector3(-tree_x + 0.55, 0.0, z - 0.6))
		_flowers(dress, Vector3(path_x + 0.28, 0.0, z + 0.4), rng)
		_flowers(dress, Vector3(-path_x - 0.28, 0.0, z - 0.2), rng)

	# Outer row fills the upper corners once the green narrows.
	if HALF_WIDTH < 8.0 and not packed:
		for i in 6:
			var z := -14.0 - float(i) * 5.2
			_tree(dress, Vector3(9.4, 0.0, z), rng.randf_range(1.05, 1.35), rng)
			_tree(dress, Vector3(-9.6, 0.0, z + 1.6), rng.randf_range(1.05, 1.35), rng)

	if packed:
		return
	var banner_x := HALF_WIDTH + DITCH_W + 0.35
	var near_banner := "THE LONG\nGREEN" if LENGTH > 200.0 else "FLICK\nDISC"
	var far_banner := "FIND THE\nMARK" if LENGTH > 200.0 else "DRAW\nTHE LINE"
	_banner(dress, Vector3(banner_x, 0.0, -LENGTH * 0.18), near_banner, Color(0.10, 0.32, 0.18))
	_banner(dress, Vector3(-banner_x, 0.0, -LENGTH * 0.18), near_banner, Color(0.10, 0.32, 0.18))
	_banner(dress, Vector3(banner_x, 0.0, -LENGTH * 0.36), far_banner, Color(0.11, 0.32, 0.58))
	_banner(dress, Vector3(-banner_x, 0.0, -LENGTH * 0.36), far_banner, Color(0.11, 0.32, 0.58))

	_flowers(dress, Vector3(1.35, 0.0, FAR_Z - 1.3), rng)
	_flowers(dress, Vector3(-1.35, 0.0, FAR_Z - 1.5), rng)
	_flowers(dress, Vector3(1.5, 0.0, -0.15), rng)
	_flowers(dress, Vector3(-1.55, 0.0, -0.05), rng)


func _build_clubhouse() -> void:
	var club := Node3D.new()
	club.name = "Clubhouse"
	club.position = Vector3(0.0, 0.0, FAR_Z - (10.5 if _packed() else 5.6))
	if _packed():
		club.scale = Vector3.ONE * 1.4
	_clubhouse = club
	if _outdoor_dress != null:
		_outdoor_dress.add_child(club)
	else:
		add_child(club)

	_club_wall = _lit(Color(0.95, 0.93, 0.88), 0.72)
	_club_trim = _lit(Color(0.86, 0.84, 0.78), 0.65)
	_club_roof = _lit(Color(0.28, 0.36, 0.48), 0.55, 0.08)
	_club_roof.cull_mode = BaseMaterial3D.CULL_DISABLED
	_club_door = _lit(Color(0.42, 0.24, 0.16), 0.6)
	var wall := _club_wall
	var trim := _club_trim
	var roof_mat := _club_roof
	var glass := _lit(Color(0.16, 0.28, 0.40), 0.18, 0.35, Color(0.45, 0.65, 0.85), 0.28)
	var door_mat := _club_door
	var step_mat := _lit(Color(0.78, 0.76, 0.70), 0.8)

	_box(club, Vector3(0.0, 0.22, 0.0), Vector3(9.4, 0.44, 6.4), trim)
	_box(club, Vector3(0.0, 2.05, 0.0), Vector3(8.5, 3.3, 5.5), wall)

	var roof := MeshInstance3D.new()
	roof.mesh = _roof_mesh(9.6, 6.6, 1.85)
	roof.position = Vector3(0.0, 3.72, 0.0)
	roof.material_override = roof_mat
	club.add_child(roof)
	# Gold eaves line.
	_box(club, Vector3(0.0, 3.78, 2.85), Vector3(9.3, 0.08, 0.16), _gold, Vector3.ZERO, false)

	# Clock gable on the front face (+Z, toward the mat).
	_box(club, Vector3(0.0, 4.55, 2.55), Vector3(2.3, 1.7, 0.55), wall)
	_clock(club, Vector3(0.0, 4.72, 2.9))

	var front_z := 2.78
	_box(club, Vector3(0.0, 1.25, front_z), Vector3(1.25, 2.15, 0.12), door_mat)
	_box(club, Vector3(0.0, 2.42, front_z + 0.04), Vector3(1.45, 0.1, 0.28), _wood_mat)
	for i in 3:
		var tread := 2.95 + float(i) * 0.32
		_box(club, Vector3(0.0, 0.1 + float(i) * 0.07, tread), Vector3(1.9 - float(i) * 0.08, 0.14, 0.36), step_mat, Vector3.ZERO, false)

	var window_xs := [-2.7, -1.55, 1.55, 2.7]
	for wx in window_xs:
		_box(club, Vector3(wx, 1.35, front_z), Vector3(0.78, 1.05, 0.1), glass, Vector3.ZERO, false)
		_box(club, Vector3(wx, 2.85, front_z), Vector3(0.78, 0.72, 0.1), glass, Vector3.ZERO, false)
		_box(club, Vector3(wx, 0.72, front_z + 0.16), Vector3(0.95, 0.16, 0.28), trim)
		_flowers(club, Vector3(wx, 0.88, front_z + 0.28), _seeded_rng(int(absf(wx) * 10.0)))

	# Side windows so the building has volume when the angle isn't dead-on.
	for side in [-1.0, 1.0]:
		_box(club, Vector3(4.28 * side, 1.5, 0.4), Vector3(0.1, 1.1, 0.8), glass, Vector3.ZERO, false)
		_box(club, Vector3(4.28 * side, 1.5, -1.3), Vector3(0.1, 1.1, 0.8), glass, Vector3.ZERO, false)

	var plaque := _lit(Color(0.10, 0.22, 0.38), 0.45, 0.1)
	_box(club, Vector3(0.0, 3.15, front_z + 0.02), Vector3(4.4, 0.62, 0.08), plaque, Vector3.ZERO, false)
	_club_sign = _label("BOWL & ROLL", 0.34)
	_club_sign.position = Vector3(0.0, 3.15, front_z + 0.1)
	club.add_child(_club_sign)

	_cylinder(club, Vector3(3.4, 4.5, -1.6), 0.28, 1.5, _lit(Color(0.55, 0.32, 0.26), 0.7), Vector3.ZERO, 10)
	_pot(club, Vector3(-1.7, 0.0, 3.15))
	_pot(club, Vector3(1.7, 0.0, 3.15))

	# Flagpoles flank the approach.
	for side in [-1.0, 1.0]:
		var pole_pos := Vector3(side * 3.6, 0.0, 4.4)
		_cylinder(club, pole_pos + Vector3(0.0, 1.7, 0.0), 0.035, 3.4, _gold, Vector3.ZERO, 8)
		var flag_mat := _lit(Color(0.12, 0.34, 0.62) if side > 0.0 else Color(0.75, 0.18, 0.22), 0.55)
		_box(club, pole_pos + Vector3(side * 0.38, 3.05, 0.0), Vector3(0.7, 0.42, 0.03), flag_mat, Vector3.ZERO, false)

	# Trees nestled behind the building.
	var rng := _seeded_rng(9)
	for i in 5:
		var side := -1.0 if i < 2 or i == 4 else 1.0
		var x := side * rng.randf_range(5.5, 8.5)
		var z := rng.randf_range(-1.5, 2.5)
		_tree(club, Vector3(x, 0.0, z), rng.randf_range(1.1, 1.45), rng)


func _build_head() -> void:
	head = Node3D.new()
	head.name = "Head"
	add_child(head)

	var sheet := MeshInstance3D.new()
	var flat := PlaneMesh.new()
	flat.size = Vector2(3.2, 3.2)
	sheet.mesh = flat
	sheet.position.y = 0.026
	_target = ShaderMaterial.new()
	_target.shader = preload("res://shaders/head_target.gdshader")
	sheet.material_override = _target
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	head.add_child(sheet)


## Whose bowl is nearest: 0 nobody yet, 1 yours, 2 theirs.
func lead_with(who: int) -> void:
	if _target == null:
		return
	_target.set_shader_parameter("held", 0.0 if who == 0 else 1.0)
	_target.set_shader_parameter("lead", [Color(1.0, 0.93, 0.74), Color(0.36, 0.80, 1.0), Color(1.0, 0.46, 0.36)][clampi(who, 0, 2)])


## Bits of turf off a heavy knock.
func spray(at: Vector3, amount: float) -> void:
	if arena_indoor:
		return
	if _bits == null:
		_bits = CPUParticles3D.new()
		_bits.emitting = false
		_bits.one_shot = true
		_bits.explosiveness = 0.95
		_bits.amount = 34
		_bits.lifetime = 0.75
		_bits.direction = Vector3(0.0, 1.0, -0.6)
		_bits.spread = 62.0
		_bits.gravity = Vector3(0.0, -6.5, 0.0)
		_bits.angular_velocity_min = -500.0
		_bits.angular_velocity_max = 500.0
		_bits.angle_max = 360.0
		_bits.scale_amount_min = 0.5
		_bits.scale_amount_max = 1.3
		var bit := QuadMesh.new()
		bit.size = Vector2(0.006, 0.030)
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		paint.vertex_color_use_as_albedo = true
		bit.material = paint
		_bits.mesh = bit
		var mix := Gradient.new()
		mix.colors = PackedColorArray([_grass_a.darkened(0.25), _grass_b.lightened(0.10)])
		_bits.color_initial_ramp = mix
		add_child(_bits)
	var hard := clampf(amount, 0.0, 1.0)
	_bits.position = Vector3(at.x, 0.03, at.z)
	_bits.initial_velocity_min = 0.6 + hard * 0.8
	_bits.initial_velocity_max = 1.4 + hard * 1.8
	_bits.restart()
	_bits.emitting = true


var _target: ShaderMaterial
var _bits: CPUParticles3D


func _hedge(x: float, z_start: float, z_end: float, mat: Material) -> void:
	var dress := _outdoor_dress if _outdoor_dress != null else self
	var length := absf(z_end - z_start)
	var z := (z_start + z_end) * 0.5
	_box(dress, Vector3(x, 0.42, z), Vector3(0.46, 0.78, length), mat)
	_cylinder(dress, Vector3(x, 0.86, z), 0.24, length, mat, Vector3(PI * 0.5, 0.0, 0.0), 8)


func _tree(parent: Node3D, pos: Vector3, scale: float, rng: RandomNumberGenerator) -> void:
	var leaf: StandardMaterial3D = _leaf_mats[rng.randi() % _leaf_mats.size()]
	var shade: StandardMaterial3D = _leaf_mats[(rng.randi() + 1) % _leaf_mats.size()]
	var trunk_h := 1.25 * scale
	_cylinder(parent, pos + Vector3(0.0, trunk_h * 0.5, 0.0), 0.09 * scale, trunk_h, _trunk_mat, Vector3.ZERO, 8)
	var round := Node3D.new()
	round.position = pos
	parent.add_child(round)
	var crown_y := trunk_h + 0.15 * scale
	_sphere(round, Vector3(0.0, crown_y + 0.55 * scale, 0.0), 0.78 * scale, leaf, 12)
	_sphere(round, Vector3(0.0, crown_y + 0.28 * scale, 0.0), 0.95 * scale, leaf, 12)
	_sphere(round, Vector3(0.4 * scale, crown_y + 0.22 * scale, 0.12 * scale), 0.58 * scale, leaf, 10)
	_sphere(round, Vector3(-0.38 * scale, crown_y + 0.26 * scale, -0.08 * scale), 0.55 * scale, shade, 10)
	_round_crowns.append(round)
	var pine := Node3D.new()
	pine.position = pos
	pine.visible = false
	parent.add_child(pine)
	var needle := _leaf_mats[rng.randi() % _leaf_mats.size()]
	_cone(pine, Vector3(0.0, trunk_h + 0.72 * scale, 0.0), 0.78 * scale, 1.55 * scale, needle)
	_cone(pine, Vector3(0.0, trunk_h + 1.4 * scale, 0.0), 0.54 * scale, 1.25 * scale, needle)
	_cone(pine, Vector3(0.0, trunk_h + 1.98 * scale, 0.0), 0.30 * scale, 0.95 * scale, needle)
	_pine_crowns.append(pine)
	var bloom := Node3D.new()
	bloom.position = pos
	bloom.visible = false
	parent.add_child(bloom)
	var pink: Material = _bloom_mats[rng.randi() % _bloom_mats.size()]
	var white: Material = _bloom_mats[mini(1, _bloom_mats.size() - 1)]
	var puff_y := trunk_h * 0.72
	_sphere(bloom, Vector3(0.0, puff_y + 0.35 * scale, 0.0), 0.72 * scale, pink, 10)
	_sphere(bloom, Vector3(0.32 * scale, puff_y + 0.15 * scale, 0.08 * scale), 0.48 * scale, white, 8)
	_sphere(bloom, Vector3(-0.28 * scale, puff_y + 0.22 * scale, -0.06 * scale), 0.42 * scale, pink, 8)
	_bloom_crowns.append(bloom)


func _bench(parent: Node3D, pos: Vector3, side_sign: float) -> void:
	var leg := _lit(Color(0.28, 0.18, 0.12), 0.6)
	_box(parent, pos + Vector3(0.0, 0.46, 0.0), Vector3(0.46, 0.07, 1.2), _wood_mat)
	_box(parent, pos + Vector3(0.18 * side_sign, 0.7, 0.0), Vector3(0.06, 0.4, 1.2), _wood_mat)
	for dz in [-0.46, 0.46]:
		for dx in [-0.16, 0.16]:
			_box(parent, pos + Vector3(dx, 0.22, dz), Vector3(0.06, 0.44, 0.06), leg, Vector3.ZERO, false)


func _lamp(parent: Node3D, pos: Vector3) -> void:
	var metal := _lit(Color(0.22, 0.24, 0.28), 0.35, 0.55)
	var glow := _lit(Color(1.0, 0.92, 0.7), 0.3, 0.0, Color(1.0, 0.86, 0.45), 1.4)
	_cylinder(parent, pos + Vector3(0.0, 1.15, 0.0), 0.04, 2.3, metal, Vector3.ZERO, 8)
	_sphere(parent, pos + Vector3(0.0, 2.35, 0.0), 0.13, glow, 8, false)


func _flowers(parent: Node3D, pos: Vector3, rng: RandomNumberGenerator) -> void:
	for i in 5:
		var offset := Vector3(rng.randf_range(-0.16, 0.16), 0.0, rng.randf_range(-0.16, 0.16))
		var petal: StandardMaterial3D = _flower_mats[rng.randi() % _flower_mats.size()]
		_cylinder(parent, pos + offset + Vector3(0.0, 0.08, 0.0), 0.012, 0.16, _stem_mat, Vector3.ZERO, 5, false)
		_sphere(parent, pos + offset + Vector3(0.0, 0.18, 0.0), 0.055, petal, 6, false)


func _banner(parent: Node3D, pos: Vector3, title: String, tint: Color) -> void:
	var brass := _lit(Color(0.78, 0.64, 0.30), 0.4, 0.45)
	var cloth := _lit(tint, 0.62)
	_cylinder(parent, pos + Vector3(0.0, 1.35, 0.0), 0.04, 2.7, brass, Vector3.ZERO, 8)
	_sphere(parent, pos + Vector3(0.0, 2.75, 0.0), 0.07, _gold, 8, false)
	_box(parent, pos + Vector3(0.0, 1.9, -0.02), Vector3(0.92, 1.5, 0.03), _gold, Vector3.ZERO, false)
	_box(parent, pos + Vector3(0.0, 1.9, 0.0), Vector3(0.78, 1.36, 0.035), cloth, Vector3.ZERO, false)
	var label := _label(title, 0.22)
	label.position = pos + Vector3(0.0, 1.9, 0.045)
	parent.add_child(label)


func _pot(parent: Node3D, pos: Vector3) -> void:
	var pot := _lit(Color(0.62, 0.28, 0.22), 0.7)
	_cylinder(parent, pos + Vector3(0.0, 0.22, 0.0), 0.22, 0.32, pot, Vector3.ZERO, 10, false)
	_sphere(parent, pos + Vector3(0.0, 0.5, 0.0), 0.32, _leaf_mats[0], 8)


func _outfield_quad(mat: Material, pos: Vector3, size: Vector2) -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = size
	ground.mesh = plane
	ground.position = pos
	ground.material_override = mat
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)


func _hill(pos: Vector3, radius: float, color: Color) -> void:
	var dress := _outdoor_dress if _outdoor_dress != null else self
	var mat := _lit(color, 1.0)
	_hill_mats.append(mat)
	_hills.append(_sphere(dress, pos, radius, mat, 12, false))


func _build_indoor_hall() -> void:
	_indoor_hall = Node3D.new()
	_indoor_hall.name = "IndoorHall"
	_indoor_hall.visible = false
	add_child(_indoor_hall)
	_indoor_lid = Node3D.new()
	_indoor_hall.add_child(_indoor_lid)
	_indoor_wall = _lit(Color(0.88, 0.90, 0.94), 0.72)
	_indoor_trim = _lit(Color(0.16, 0.28, 0.46), 0.48)
	_indoor_roof = _lit(Color(0.12, 0.16, 0.22), 0.9)
	_indoor_seat = _lit(Color(0.18, 0.22, 0.32), 0.6)
	_indoor_glow = _lit(Color(0.95, 0.96, 1.0), 0.28, 0.0, Color(0.85, 0.90, 1.0), 0.8)
	var wall := _indoor_wall
	var trim := _indoor_trim
	var roof := _indoor_roof
	var seat := _indoor_seat
	var glow := _indoor_glow
	var hw := HALF_WIDTH + 4.4
	var near_z := 3.2
	var far_z := FAR_Z - 3.4
	var span := absf(far_z - near_z)
	var mid := (near_z + far_z) * 0.5
	_box(_indoor_hall, Vector3(hw, 3.5, mid), Vector3(0.38, 7.0, span), wall)
	_box(_indoor_hall, Vector3(-hw, 3.5, mid), Vector3(0.38, 7.0, span), wall)
	_box(_indoor_hall, Vector3(0.0, 3.5, near_z), Vector3(hw * 2.0, 7.0, 0.42), wall)
	_box(_indoor_hall, Vector3(0.0, 3.5, far_z), Vector3(hw * 2.0, 7.0, 0.42), wall)
	_box(_indoor_lid, Vector3(0.0, 7.05, mid), Vector3(hw * 2.0 + 0.8, 0.28, span + 1.0), roof)
	for side in [-1.0, 1.0]:
		for i in 7:
			var z := -8.0 - float(i) * 7.2
			_box(_indoor_hall, Vector3(side * (HALF_WIDTH + 1.55), 0.62, z), Vector3(1.5, 1.24, 5.4), seat)
			_box(_indoor_hall, Vector3(side * (HALF_WIDTH + 1.85), 1.28, z), Vector3(0.9, 0.18, 5.4), trim)
	for i in 5:
		var z := -10.0 - float(i) * 11.0
		_box(_indoor_lid, Vector3(0.0, 6.55, z), Vector3(4.6, 0.12, 0.42), glow, Vector3.ZERO, false)
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(0.0, 6.2, z)
		lamp.light_color = Color(0.94, 0.96, 1.0)
		lamp.light_energy = 2.6
		lamp.omni_range = 16.0
		lamp.shadow_enabled = false
		_indoor_hall.add_child(lamp)
		_indoor_lamps.append(lamp)
		var down := SpotLight3D.new()
		down.light_color = Color(1.0, 0.96, 0.88)
		down.light_energy = 0.0
		down.spot_range = 8.5
		down.spot_angle = 46.0
		down.spot_attenuation = 0.4
		down.shadow_enabled = false
		down.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		lamp.add_child(down)
		_beam_on(down, 1.15, 0.62, 4.4, 0.16)
	_indoor_sign = _label("INDOOR  CARPET", 0.42)
	_indoor_sign.position = Vector3(0.0, 5.4, near_z + 0.28)
	_indoor_hall.add_child(_indoor_sign)


func _build_theme_bits() -> void:
	var dress := _outdoor_dress if _outdoor_dress != null else self
	_theme_sea = Node3D.new()
	_theme_sea.name = "ThemeSea"
	_theme_sea.visible = false
	dress.add_child(_theme_sea)
	var water := _lit(Color(0.18, 0.46, 0.70), 0.16, 0.08, Color(0.32, 0.62, 0.88), 0.18)
	_box(_theme_sea, Vector3(0.0, -1.6, FAR_Z - 28.0), Vector3(90.0, 0.5, 52.0), water)
	_box(_theme_sea, Vector3(22.0, -1.2, FAR_Z - 18.0), Vector3(18.0, 0.4, 22.0), water)
	_theme_stands = Node3D.new()
	_theme_stands.name = "ThemeStands"
	_theme_stands.visible = false
	dress.add_child(_theme_stands)
	var stand := _lit(Color(0.16, 0.18, 0.22), 0.62)
	var seat := _lit(Color(0.72, 0.18, 0.18), 0.5)
	for side in [-1.0, 1.0]:
		for i in 5:
			var z := -8.0 - float(i) * 8.4
			_box(_theme_stands, Vector3(side * (HALF_WIDTH + 2.6), 1.1, z), Vector3(2.4, 2.2, 7.6), stand)
			_box(_theme_stands, Vector3(side * (HALF_WIDTH + 2.85), 2.05, z), Vector3(1.8, 0.16, 7.6), seat)
	_theme_dunes = Node3D.new()
	_theme_dunes.name = "ThemeDunes"
	_theme_dunes.visible = false
	dress.add_child(_theme_dunes)
	var sand := _lit(Color(0.82, 0.66, 0.40), 1.0)
	_sphere(_theme_dunes, Vector3(-16.0, -3.2, FAR_Z - 18.0), 9.0, sand, 10, false)
	_sphere(_theme_dunes, Vector3(14.0, -2.8, FAR_Z - 22.0), 8.0, sand, 10, false)
	_sphere(_theme_dunes, Vector3(4.0, -4.0, FAR_Z - 30.0), 11.0, sand, 10, false)
	_theme_pylons = Node3D.new()
	_theme_pylons.name = "ThemePylons"
	_theme_pylons.visible = false
	dress.add_child(_theme_pylons)
	var side_x := HALF_WIDTH + (6.8 if _packed() else 1.35)
	for z in [-8.0, -28.0, -48.0]:
		_flood_tower(_theme_pylons, Vector3(side_x, 0.0, z), Vector3(0.3, 0.2, z - 8.0))
		_flood_tower(_theme_pylons, Vector3(-side_x, 0.0, z + 3.5), Vector3(-0.3, 0.2, z - 4.0))
	_theme_orchard = Node3D.new()
	_theme_orchard.name = "ThemeOrchard"
	_theme_orchard.visible = false
	dress.add_child(_theme_orchard)
	var blossom := _lit(Color(0.96, 0.72, 0.80), 0.7)
	var petal_bank := _lit(Color(0.86, 0.55, 0.64), 0.75)
	_sphere(_theme_orchard, Vector3(-11.0, 1.6, FAR_Z - 6.0), 4.2, blossom, 10, false)
	_sphere(_theme_orchard, Vector3(8.0, 1.2, FAR_Z - 8.0), 3.6, petal_bank, 10, false)
	_sphere(_theme_orchard, Vector3(0.0, 2.4, FAR_Z - 12.0), 5.0, blossom, 10, false)
	_box(_theme_orchard, Vector3(0.0, 0.35, FAR_Z - 2.2), Vector3(16.0, 0.7, 2.4), petal_bank, Vector3.ZERO, false)


func _flood_tower(parent: Node3D, base: Vector3, aim: Vector3) -> void:
	var steel := _lit(Color(0.16, 0.17, 0.20), 0.4, 0.6)
	var head_y := 7.4
	_cylinder(parent, base + Vector3(0.0, head_y * 0.5, 0.0), 0.07, head_y, steel, Vector3.ZERO, 8)
	_box(parent, base + Vector3(0.0, 0.06, 0.0), Vector3(0.7, 0.1, 0.7), steel, Vector3.ZERO, false)
	var lamp := SpotLight3D.new()
	lamp.light_color = Color(1.0, 0.95, 0.78)
	lamp.light_energy = 0.0
	lamp.spot_range = 20.0
	lamp.spot_angle = 62.0
	lamp.spot_attenuation = 1.5
	lamp.shadow_enabled = false
	parent.add_child(lamp)
	_aim_node(lamp, base + Vector3(0.0, head_y, 0.0), aim)
	_fixture(lamp)
	_beam_on(lamp, 0.55, 0.16, 5.5, 0.04)
	_pylon_lamps.append(lamp)


func _fixture(lamp: Node3D) -> void:
	var glow := _lit(Color(1.0, 0.94, 0.72), 0.2, 0.0, Color(1.0, 0.86, 0.42), 2.8)
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.62, 0.14, 0.36)
	mi.mesh = box
	mi.position = Vector3(0.0, 0.1, 0.12)
	mi.material_override = glow
	mi.visible = false
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lamp.add_child(mi)


func _cone(parent: Node3D, pos: Vector3, radius: float, height: float, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.02
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 7
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


func _beam_on(lamp: Node3D, width: float, height: float, length: float, alpha: float) -> MeshInstance3D:
	var beam := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(width, height, length)
	beam.mesh = box
	beam.position = Vector3(0.0, 0.0, -length * 0.48)
	beam.material_override = _shaft_material(alpha)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.visible = false
	beam.set_meta("beam", true)
	lamp.add_child(beam)
	return beam


func _shaft_material(alpha: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = Color(1.0, 0.94, 0.74, alpha)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.90, 0.62)
	mat.emission_energy_multiplier = 1.5
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.disable_receive_shadows = true
	return mat


func _aim_node(node: Node3D, origin: Vector3, target: Vector3) -> void:
	var up := Vector3.UP
	var dir := target - origin
	if dir.length() < 0.05:
		return
	if absf(dir.normalized().dot(Vector3.UP)) > 0.92:
		up = Vector3(0.0, 0.0, 1.0)
	node.look_at_from_position(origin, target, up)


func _set_night_air(on: bool) -> void:
	if _env == null:
		return
	if on:
		_env.ambient_light_color = Color(0.16, 0.19, 0.30)
		_env.ambient_light_energy = 0.40
		_env.fog_light_color = Color(0.05, 0.06, 0.10)
		_env.fog_density = 0.0016
		_env.adjustment_brightness = 0.86
		return
	_env.ambient_light_color = Color(0.82, 0.90, 0.98)
	_env.ambient_light_energy = 0.62
	_env.fog_light_color = Color(0.76, 0.86, 0.95)
	_env.fog_density = 0.00048 if LENGTH > 200.0 else 0.0026
	_env.adjustment_brightness = 1.0


func _set_floods(energy: float) -> void:
	for lamp in _floods:
		lamp.light_energy = energy
		for child in lamp.get_children():
			if child is MeshInstance3D:
				child.visible = energy > 0.4


func _set_pylons(on: bool) -> void:
	if _theme_pylons != null:
		_theme_pylons.visible = on
	for lamp in _pylon_lamps:
		lamp.light_energy = 1.6 if on else 0.0
		for child in lamp.get_children():
			if child is MeshInstance3D:
				child.visible = on


func _set_glow(strong: bool) -> void:
	if _env == null:
		return
	_env.glow_intensity = 0.12 if strong else 0.06
	_env.glow_hdr_threshold = 1.2 if strong else 1.45


func _show_crowns(kind: String) -> void:
	for node in _round_crowns:
		if node != null:
			node.visible = kind == "round"
	for node in _pine_crowns:
		if node != null:
			node.visible = kind == "pine"
	for node in _bloom_crowns:
		if node != null:
			node.visible = kind == "bloom"


func _show_house(theme: String) -> void:
	var which := "club"
	if theme == "common":
		which = "pavilion"
	elif theme == "showground":
		which = "marquee"
	if _clubhouse != null:
		_clubhouse.visible = which == "club"
	if _pavilion != null:
		_pavilion.visible = which == "pavilion"
	if _marquee != null:
		_marquee.visible = which == "marquee"


func _build_pavilion() -> void:
	_pavilion = Node3D.new()
	_pavilion.name = "Pavilion"
	_pavilion.visible = false
	_pavilion.position = Vector3(0.0, 0.0, FAR_Z - (11.0 if _packed() else 6.2))
	_pavilion.scale = Vector3.ONE * (1.3 if _packed() else 1.0)
	var dress := _outdoor_dress if _outdoor_dress != null else self
	dress.add_child(_pavilion)
	var wall := _lit(Color(0.96, 0.95, 0.90), 0.7)
	var roof := _lit(Color(0.22, 0.28, 0.34), 0.55)
	var post := _lit(Color(0.93, 0.93, 0.90), 0.4)
	var glass := _lit(Color(0.55, 0.72, 0.82), 0.2, 0.1, Color(0.6, 0.78, 0.9), 0.15)
	_box(_pavilion, Vector3(0.0, 0.35, 0.0), Vector3(18.0, 0.5, 5.2), wall)
	_box(_pavilion, Vector3(0.0, 2.15, -0.4), Vector3(16.4, 2.4, 4.2), wall)
	_box(_pavilion, Vector3(0.0, 3.5, 0.0), Vector3(18.6, 0.22, 6.0), roof)
	_box(_pavilion, Vector3(0.0, 1.7, 1.85), Vector3(12.0, 1.3, 0.08), glass, Vector3.ZERO, false)
	for x in [-7.2, -3.6, 0.0, 3.6, 7.2]:
		_box(_pavilion, Vector3(x, 1.7, 2.15), Vector3(0.18, 3.2, 0.18), post, Vector3.ZERO, false)
	var sign := _label("THE  COMMON", 0.42)
	# In front of the middle post, which used to stand across the O.
	sign.position = Vector3(0.0, 2.85, 2.30)
	_pavilion.add_child(sign)


func _build_marquee() -> void:
	_marquee = Node3D.new()
	_marquee.name = "Marquee"
	_marquee.visible = false
	_marquee.position = Vector3(0.0, 0.0, FAR_Z - (11.5 if _packed() else 6.4))
	_marquee.scale = Vector3.ONE * (1.4 if _packed() else 1.0)
	var dress := _outdoor_dress if _outdoor_dress != null else self
	dress.add_child(_marquee)
	var cream := _lit(Color(0.96, 0.93, 0.84), 0.62)
	var red := _lit(Color(0.72, 0.16, 0.18), 0.55)
	var pole := _lit(Color(0.82, 0.68, 0.28), 0.35, 0.4)
	_box(_marquee, Vector3(0.0, 0.08, 0.0), Vector3(16.0, 0.12, 7.0), cream)
	for i in 8:
		var stripe: Material = red if i % 2 == 0 else cream
		var x := -7.0 + float(i) * 2.0
		_box(_marquee, Vector3(x, 2.6, 0.0), Vector3(2.0, 0.12, 7.4), stripe)
		_box(_marquee, Vector3(x, 1.5, 3.55), Vector3(2.0, 2.2, 0.08), stripe, Vector3.ZERO, false)
	for x in [-7.4, 7.4]:
		_cylinder(_marquee, Vector3(x, 1.6, 3.3), 0.08, 3.2, pole, Vector3.ZERO, 8)
		_cylinder(_marquee, Vector3(x, 1.6, -3.3), 0.08, 3.2, pole, Vector3.ZERO, 8)
	var sign := _label("SHOWGROUND", 0.46)
	sign.position = Vector3(0.0, 3.15, 3.7)
	_marquee.add_child(sign)


func _hide_theme_props() -> void:
	if _theme_sea != null:
		_theme_sea.visible = false
	if _theme_stands != null:
		_theme_stands.visible = false
	if _theme_dunes != null:
		_theme_dunes.visible = false
	if _theme_orchard != null:
		_theme_orchard.visible = false
	_set_pylons(false)


func _label(text: String, height_m: float) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font_size = 96
	label.pixel_size = height_m / 96.0
	label.modulate = Color(0.98, 0.97, 0.93)
	label.outline_modulate = Color(0.05, 0.10, 0.18)
	label.outline_size = 18
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	label.double_sided = false
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return label


func _grass_material(stripe_a: Color, stripe_b: Color, stripe_width: float, half_width: float, depth_fade: float, cut: bool = false, cut_scale: float = 1.15) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = _grass_shader
	mat.set_shader_parameter("noise_tex", preload("res://assets/premium/match/noise.png"))
	mat.set_shader_parameter("stripe_a", stripe_a)
	mat.set_shader_parameter("stripe_b", stripe_b)
	mat.set_shader_parameter("stripe_width", stripe_width)
	mat.set_shader_parameter("half_width", half_width)
	mat.set_shader_parameter("depth_fade", depth_fade)
	if cut and _lawn_tex != null:
		mat.set_shader_parameter("grass_tex", _lawn_tex)
		mat.set_shader_parameter("grass_tex_scale", cut_scale)
		mat.set_shader_parameter("use_grass_tex", true)
	return mat


func _lit(color: Color, roughness: float, metallic: float = 0.0, emission: Color = Color(0, 0, 0), emission_energy: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	if emission_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = emission
		mat.emission_energy_multiplier = emission_energy
	return mat


func _box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO, shadows: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = rot
	mi.material_override = mat
	if not shadows:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _cylinder(parent: Node3D, pos: Vector3, radius: float, height: float, mat: Material, rot: Vector3 = Vector3.ZERO, segments: int = 16, shadows: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = segments
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = rot
	mi.material_override = mat
	if not shadows:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _sphere(parent: Node3D, pos: Vector3, radius: float, mat: Material, segments: int = 12, shadows: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = segments
	mesh.rings = maxi(4, segments / 2)
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = mat
	if not shadows:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _ring(parent: Node3D, outer_r: float, inner_r: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _annulus(inner_r, outer_r, 56)
	mi.position = Vector3(0.0, 0.03, 0.0)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _annulus(inner_r: float, outer_r: float, segments: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in segments:
		var a0 := TAU * float(i) / float(segments)
		var a1 := TAU * float(i + 1) / float(segments)
		var i0 := Vector3(cos(a0) * inner_r, 0.0, sin(a0) * inner_r)
		var i1 := Vector3(cos(a1) * inner_r, 0.0, sin(a1) * inner_r)
		var o0 := Vector3(cos(a0) * outer_r, 0.0, sin(a0) * outer_r)
		var o1 := Vector3(cos(a1) * outer_r, 0.0, sin(a1) * outer_r)
		_flat_tri(st, i0, o0, o1)
		_flat_tri(st, i0, o1, i1)
	return st.commit()


func _flat_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	st.set_normal(Vector3.UP)
	st.add_vertex(a)
	st.set_normal(Vector3.UP)
	st.add_vertex(b)
	st.set_normal(Vector3.UP)
	st.add_vertex(c)


func _roof_mesh(width: float, depth: float, rise: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := width * 0.5
	var hd := depth * 0.5
	var fl := Vector3(-hw, 0.0, hd)
	var fr := Vector3(hw, 0.0, hd)
	var bl := Vector3(-hw, 0.0, -hd)
	var br := Vector3(hw, 0.0, -hd)
	var rl := Vector3(-hw, rise, 0.0)
	var rr := Vector3(hw, rise, 0.0)
	_shaded_tri(st, fl, fr, rr)
	_shaded_tri(st, fl, rr, rl)
	_shaded_tri(st, br, bl, rl)
	_shaded_tri(st, br, rl, rr)
	_shaded_tri(st, bl, fl, rl)
	_shaded_tri(st, fr, br, rr)
	return st.commit()


func _shaded_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var normal := (b - a).cross(c - a).normalized()
	st.set_normal(normal)
	st.add_vertex(a)
	st.set_normal(normal)
	st.add_vertex(b)
	st.set_normal(normal)
	st.add_vertex(c)


func _clock(parent: Node3D, pos: Vector3) -> void:
	var rim_mat := _lit(Color(0.14, 0.17, 0.22), 0.4, 0.25)
	var face_mat := _lit(Color(0.98, 0.96, 0.90), 0.4)
	var hand_mat := _lit(Color(0.12, 0.13, 0.16), 0.35)
	var rim := CylinderMesh.new()
	rim.top_radius = 0.46
	rim.bottom_radius = 0.46
	rim.height = 0.08
	rim.radial_segments = 28
	var rim_mi := MeshInstance3D.new()
	rim_mi.mesh = rim
	rim_mi.position = pos
	rim_mi.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	rim_mi.material_override = rim_mat
	rim_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(rim_mi)
	var face := CylinderMesh.new()
	face.top_radius = 0.36
	face.bottom_radius = 0.36
	face.height = 0.02
	face.radial_segments = 28
	var face_mi := MeshInstance3D.new()
	face_mi.mesh = face
	face_mi.position = pos + Vector3(0.0, 0.0, 0.05)
	face_mi.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	face_mi.material_override = face_mat
	face_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(face_mi)
	# 10:10, so the hands don't read as a letter.
	var minute := MeshInstance3D.new()
	var minute_box := BoxMesh.new()
	minute_box.size = Vector3(0.045, 0.24, 0.015)
	minute.mesh = minute_box
	minute.position = pos + Vector3(-0.06, 0.07, 0.08)
	minute.rotation_degrees = Vector3(0.0, 0.0, 40.0)
	minute.material_override = hand_mat
	minute.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(minute)
	var hour := MeshInstance3D.new()
	var hour_box := BoxMesh.new()
	hour_box.size = Vector3(0.05, 0.16, 0.015)
	hour.mesh = hour_box
	hour.position = pos + Vector3(0.05, 0.04, 0.08)
	hour.rotation_degrees = Vector3(0.0, 0.0, -50.0)
	hour.material_override = hand_mat
	hour.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(hour)


func _seeded_rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng
