extends Node

signal warm_rolled(gap: float)

## The live green behind the menus. One real rink at dusk, your own bowl on
## it, and one camera that glides between a shot for each screen.
## It only draws while a menu is open.

const RinkScript := preload("res://scripts/rink_view.gd")
const BowlScript := preload("res://scripts/bowl.gd")
const BoardScript := preload("res://scripts/board_renderer.gd")
const Kit := preload("res://scripts/kit.gd")
const SKY := preload("res://shaders/menu_sky.gdshader")

## Where the bowls sit. Close to the clubhouse, so it stands tall behind them.
const SPOT := Vector3(0.0, 0.0, -25.0)

const SHOTS := {
	"home": {"eye": 0.36, "back": 2.6, "fov": 38.0, "sway": 0.12, "at": 0.45},
	"splash": {"eye": 0.42, "back": 4.4, "fov": 44.0, "sway": 0.22, "at": 0.66},
	"rink": {"eye": 0.52, "back": 3.9, "fov": 42.0, "sway": 0.40, "at": 0.31},
	"lobby": {"eye": 0.40, "back": 3.7, "fov": 38.0, "sway": 0.12, "at": 0.34},
	"versus": {"eye": 0.40, "back": 3.7, "fov": 38.0, "sway": 0.08, "at": 0.34},
	"search": {"eye": 0.74, "back": 3.1, "fov": 42.0, "sway": 0.06, "at": 0.58},
	"studio": {"eye": 0.52, "back": 2.05, "fov": 38.0, "sway": 0.0, "at": 0.25},
	"wide": {"eye": 1.2, "back": 6.4, "fov": 50.0, "sway": 0.40, "at": 0.60},
	"board": {"eye": 1.75, "back": 2.9, "fov": 40.0, "sway": 0.18, "at": 0.30},
	"disc": {"eye": 0.42, "back": 2.05, "fov": 38.0, "sway": 0.0, "at": 0.25},
}
## How far round the bowl sits when a painted face looks at you.
const FACE_YAW := PI * 0.5

var _vp: SubViewport
var _rink: RinkView
var _half := -1.0
var _props: Node3D
var _cam: Camera3D
var _you: Node3D
var _them: Node3D
var _jack: Node3D
var _disc: MeshInstance3D
var _board: Node3D
var _key: SpotLight3D
var _sky: ShaderMaterial
var _open := false
var _still := false
var _clock := 0.0
var _arena := ""
var _tint := 1
var _mode := "home"
var _pos := Vector3(0.0, 0.5, 4.0)
var _fov := 46.0
var _goal: Dictionary = SHOTS["splash"]
var _at := 0.66
var _at_now := 0.66
var _lean := 0.0
var _shown := ""
var _wet := 0.0
var _warm := false
var _chase := 0.0
var _rolling := false
var _rest := 0.0
var _go := Vector3.ZERO
var _jack_go := Vector3.ZERO
var _jack_at := Vector3(0.3, 0.0, -4.0)
var _you_at := Vector3.ZERO
var _them_at := Vector3(6.0, 0.0, 0.0)
var _spin := 0.0
var _spin_speed := 0.5
var _tilt := 0.0
var _drag := false


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_sky = ShaderMaterial.new()
	_sky.shader = SKY
	_vp = SubViewport.new()
	_vp.name = "StageViewport"
	_vp.own_world_3d = true
	_vp.gui_disable_input = true
	_vp.msaa_3d = Viewport.MSAA_2X
	_vp.size = Vector2i(540, 960)
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vp)
	_props = Node3D.new()
	_props.name = "Props"
	_props.position = SPOT
	_vp.add_child(_props)
	_cam = Camera3D.new()
	_cam.near = 0.05
	_cam.far = 240.0
	_props.add_child(_cam)
	_key = SpotLight3D.new()
	_key.light_color = Color(1.0, 0.95, 0.88)
	_key.light_energy = 1.5
	_key.spot_range = 9.0
	_key.spot_angle = 34.0
	_key.spot_attenuation = 0.7
	_key.shadow_enabled = false
	_props.add_child(_key)
	_key.look_at_from_position(SPOT + Vector3(-1.8, 2.6, 2.4), SPOT + Vector3(0.0, 0.15, 0.0), Vector3.UP)
	_you = BowlScript.new()
	_props.add_child(_you)
	_you.setup_disc(0, -1.0, 0)
	_them = BowlScript.new()
	_props.add_child(_them)
	_them.setup_disc(1, 1.0, 1)
	_jack = BowlScript.new()
	_props.add_child(_jack)
	_jack.setup_jack()
	_jack.present(0.0)
	_jack.scale = Vector3.ONE * 0.62
	_props.add_child(_motes())
	_disc = MeshInstance3D.new()
	_disc.mesh = preload("res://scripts/table_metrics.gd").turned_disc()
	_disc.visible = false
	_props.add_child(_disc)
	set_arena("club")


## Pollen in the last of the sun.
func _motes() -> CPUParticles3D:
	var motes := CPUParticles3D.new()
	motes.amount = 26
	motes.lifetime = 7.0
	motes.preprocess = 7.0
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = Vector3(1.5, 0.7, 1.6)
	motes.position = Vector3(0.0, 0.75, -0.6)
	motes.direction = Vector3(0.4, 0.6, 0.1)
	motes.spread = 60.0
	motes.gravity = Vector3.ZERO
	motes.initial_velocity_min = 0.02
	motes.initial_velocity_max = 0.09
	motes.scale_amount_min = 0.5
	motes.scale_amount_max = 1.2
	var fade := Gradient.new()
	fade.set_color(0, Color(1.0, 0.86, 0.5, 0.0))
	fade.set_color(1, Color(1.0, 0.86, 0.5, 0.0))
	fade.add_point(0.5, Color(1.0, 0.86, 0.5, 0.85))
	motes.color_ramp = fade
	var dot := QuadMesh.new()
	dot.size = Vector2(0.022, 0.022)
	var glow := GradientTexture2D.new()
	glow.width = 32
	glow.height = 32
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1.0, 0.5)
	glow.gradient = Gradient.new()
	glow.gradient.set_color(0, Color.WHITE)
	glow.gradient.set_color(1, Color(1, 1, 1, 0))
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = glow
	dot.material = mat
	motes.mesh = dot
	return motes


func texture() -> Texture2D:
	return _vp.get_texture()


## Open or close the stage. Closed, it costs nothing.
func set_open(on: bool) -> void:
	if _open == on:
		return
	_open = on
	_refresh_mode()


## Weak phones, or MATCH EFFECTS off: hold one frame instead of a live view.
func set_still(on: bool) -> void:
	_still = on
	_refresh_mode()


## Only the walk-on and the warm-up move. Every other page has one picture
## taken for it, so the menus answer at once and the phone stays cool.
func _resting() -> bool:
	return _still or not (_mode in ["search", "versus"])


func _refresh_mode() -> void:
	set_process(_open and not _resting())
	if _vp == null:
		return
	if not _open:
		_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	elif _resting():
		_snap()
		_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	else:
		_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS


func set_view(view: Vector2, soft: bool) -> void:
	# A blurred page does not need the pixels.
	var wide := 108.0 if soft else 720.0
	var want := Vector2i(int(wide), int(round(wide * view.y / maxf(view.x, 1.0))))
	if _vp.size != want:
		_vp.size = want
		_refresh_mode()


func set_arena(ident: String) -> void:
	if ident == _arena:
		return
	_arena = ident
	var arena: Dictionary = ClubEconomy.arena_of(ident)
	var half := ClubEconomy.half_of(arena)
	if _rink == null or not is_equal_approx(_half, half):
		if _rink != null:
			_vp.remove_child(_rink)
			_rink.free()
		_half = half
		_rink = RinkScript.new()
		_rink.prepare_span(68.0, half)
		_vp.add_child(_rink)
		_vp.move_child(_rink, 0)
		_rink.set_head_visible(false)
	_rink.apply_look(ClubEconomy.surface_of({"arena": ident, "grass": "championship", "carpet": "carpet_blue", "light": "day"}), ClubEconomy.light_of("day"))
	_rink.apply_arena(arena)
	set_rain(_wet)
	_rink.hold_mat_view()
	_rink.set_process(false)
	for mi in _rink.find_children("*", "MeshInstance3D", true, false):
		if (mi as MeshInstance3D).material_override == _rink._white_line:
			mi.visible = false
	_cam.current = true
	_dusk(arena)
	_refresh_mode()


## Last light. Outdoor greens keep their own trees and clubhouse, but the
## sun is low and warm so white type and glass read on top.
func _dusk(arena: Dictionary) -> void:
	var theme := str(arena.get("theme", "club"))
	_rink._env.sky.sky_material = _rink._sky_mat
	if theme != "club":
		# Every other rink keeps its own sky and light, turned down a touch
		# so the page still reads. What you see is what you will play on.
		_rink._env.adjustment_brightness *= 0.86
		return
	var env: Environment = _rink._env
	env.sky.sky_material = _sky
	env.ambient_light_color = Color(0.56, 0.62, 0.86)
	env.ambient_light_energy = 0.36
	env.fog_light_color = Color(0.34, 0.26, 0.42)
	env.fog_density = 0.0030
	env.fog_sky_affect = 0.0
	env.adjustment_saturation = 1.14
	env.glow_intensity = 0.45
	env.glow_strength = 0.9
	env.glow_hdr_threshold = 1.0
	_rink._sun.light_color = Color(1.0, 0.74, 0.50)
	_rink._sun.light_energy = 0.42
	_rink._sun.shadow_opacity = 0.6
	_rink._sun.look_at_from_position(Vector3.ZERO, Vector3(0.80, -0.55, -0.30), Vector3.UP)
	_rink._fill.light_color = Color(0.40, 0.52, 1.0)
	_rink._fill.light_energy = 0.30
	_rink._green_mat.set_shader_parameter("stripe_a", Color(0.16, 0.66, 0.30))
	_rink._green_mat.set_shader_parameter("stripe_b", Color(0.05, 0.42, 0.20))
	# Somebody left the clubhouse lights on.
	for house in [_rink._clubhouse, _rink._pavilion]:
		if house == null:
			continue
		for mi in house.find_children("*", "MeshInstance3D", true, false):
			var mat := (mi as MeshInstance3D).material_override as StandardMaterial3D
			if mat != null and mat.emission_enabled and mat.albedo_color.b > mat.albedo_color.r and mat.roughness < 0.3:
				mat.emission = Color(1.0, 0.70, 0.32)
				mat.emission_energy_multiplier = 1.5


## Repaint your bowl after a change in the studio.
func repaint() -> void:
	_you.paint(0, -1.0, 0)
	var kit := Kit.from_meta(get_tree()).duplicate()
	if not Kit.uses_custom_disc(kit):
		kit["disc_skin"] = "both"
	Kit.paint_disc(_disc, kit)
	_refresh_mode()


func set_rival_color(color: Color) -> void:
	for mi in _them.find_children("*", "MeshInstance3D", true, false):
		var mat := (mi as MeshInstance3D).material_override as ShaderMaterial
		if mat != null:
			mat.set_shader_parameter("color_a", color)
			mat.set_shader_parameter("look", 1)


func go(mode: String, cut: bool = false) -> void:
	_mode = mode
	_goal = SHOTS.get(mode, SHOTS["wide"])
	_at = _goal["at"]
	_shown = ""
	var bowls := mode != "board" and mode != "disc"
	_you.visible = bowls
	_them.visible = bowls
	_jack.visible = bowls and mode != "versus"
	_disc.visible = mode == "disc"
	_rink.visible = mode != "board"
	if mode == "board" and _board == null:
		_set_table()
	if _board != null:
		_board.visible = mode == "board"
	match mode:
		"lobby", "versus":
			_you_at = Vector3(-0.29, 0.0, 0.2)
			_them_at = Vector3(0.31, 0.0, -0.25)
			_spin_speed = 0.5
		"search":
			_you_at = Vector3.ZERO
			_them_at = Vector3(5.0, 0.0, -0.25)
			_spin_speed = 0.4
		"studio":
			_you_at = Vector3.ZERO
			_them_at = Vector3(5.0, 0.0, 0.0)
			_spin_speed = 0.6
		_:
			_you_at = Vector3.ZERO
			_them_at = Vector3(5.0, 0.0, -2.0)
			_spin_speed = 0.45
	if cut:
		_snap()
	_refresh_mode()


## Where the bowl should sit down the screen, 0 at the top and 1 at the foot.
## Layouts call this with the gap they left, so it is never behind a button.
func frame_at(part: float) -> void:
	_at = clampf(part, 0.08, 0.9)
	if _resting():
		_refresh_mode()


## The camera leans in and settles back.
func punch() -> void:
	_lean = 1.0


## Rolls at the jack while a match is being found.
func warm_up(on: bool) -> void:
	_warm = on
	_rolling = false
	_rest = 0.0
	if on:
		_new_jack()


func _new_jack() -> void:
	_jack_at = Vector3(randf_range(-0.75, 0.75), 0.0, randf_range(-5.4, -2.6))
	_jack_go = Vector3.ZERO


func can_flick() -> bool:
	return _warm and not _rolling and _rest <= 0.0 and _you.position.length() < 0.15


## Pull back in pixels. The bowl goes the other way.
func flick(pull: Vector2) -> bool:
	if not can_flick() or pull.y < 4.0:
		return false
	var pace := clampf(pull.length() / 170.0, 0.0, 1.0)
	_go = Vector3(-pull.x, 0.0, -maxf(pull.y, absf(pull.x) * 0.6)).normalized() * lerpf(1.2, 4.6, pace)
	_rolling = true
	return true


## Where your bowl is on the screen, 0 to 1 each way.
func bowl_on_screen() -> Vector2:
	return _cam.unproject_position(_you.global_position + Vector3(0.0, 0.2, 0.0)) / Vector2(_vp.size)


## The other player's bowl comes in from the right.
func roll_in() -> void:
	_them.position = Vector3(3.2, 0.0, -0.9)


func _step_warm(delta: float) -> void:
	_go = _go.move_toward(Vector3.ZERO, 1.35 * delta)
	_jack_go = _jack_go.move_toward(Vector3.ZERO, 1.1 * delta)
	var step := _go * delta
	_you.position += step
	_jack_at += _jack_go * delta
	if step.length() > 0.00001:
		_you.roll_basis = BowlScript.roll_basis_by(_you.roll_basis, step, 0.2)
	_you.present(0.0)
	var gap := _jack_at - _you.position
	if gap.length() < 0.30 and _go.dot(gap) > 0.0:
		var n := gap.normalized()
		var hit := _go.dot(n)
		_jack_go += n * hit * 1.25
		_go -= n * hit * 0.35
	if _go.length() < 0.01 and _jack_go.length() < 0.01:
		_rolling = false
		_rest = 1.3
		warm_rolled.emit(maxf(0.0, (_jack_at - _you.position).length() - 0.30))


func set_rain(wet: float) -> void:
	_wet = wet
	if _rink == null or _rink._rain == null:
		return
	var on := wet > 0.05 and not _rink.arena_indoor and not _still
	if on:
		# The match spreads its rain down the whole green. Here it falls
		# where the camera is.
		var heavy := wet >= 0.7
		_rink._rain.amount = 420 if heavy else 200
		_rink._rain.position = SPOT + Vector3(0.0, 7.0, -3.0)
		(_rink._rain.process_material as ParticleProcessMaterial).emission_shape_scale = Vector3(4.0, 0.4, 7.0)
		_rink._rain_mesh.size = Vector3(0.014, 0.55, 0.014) if heavy else Vector3(0.008, 0.30, 0.008)
		_rink._rain_mat.albedo_color = Color(0.86, 0.92, 1.0, 0.5 if heavy else 0.3)
	_rink._rain.emitting = on


func show_face(side: String) -> void:
	_shown = side


## The round board in its games room, only built if somebody picks it.
func _set_table() -> void:
	_board = BoardScript.new()
	_props.add_child(_board)
	var lamp := SpotLight3D.new()
	lamp.light_color = Color(1.0, 0.86, 0.66)
	lamp.light_energy = 5.0
	lamp.spot_range = 8.0
	lamp.spot_angle = 46.0
	lamp.shadow_enabled = true
	_board.add_child(lamp)
	lamp.position = Vector3(0.4, 3.2, 0.7)
	lamp.rotation_degrees = Vector3(-78.0, 0.0, 0.0)


func _snap() -> void:
	_pos = Vector3(0.0, _goal["eye"], _goal["back"])
	_fov = _goal["fov"]
	_at_now = _at
	_you.position = _you_at
	_them.position = _them_at
	_you.roll_basis = Basis.IDENTITY
	_them.roll_basis = Basis.IDENTITY
	_you.present(0.0)
	_them.present(0.0)
	_place()


func hold(on: bool) -> void:
	_drag = on


func turn(by: Vector2) -> void:
	_shown = ""
	_spin += by.x * 0.012
	_tilt = clampf(_tilt + by.y * 0.008, -0.9, 0.9)
	_spin_speed = clampf(by.x * 0.5, -7.0, 7.0)
	if _resting():
		_place()
		_vp.render_target_update_mode = SubViewport.UPDATE_ONCE


func _process(delta: float) -> void:
	_clock += delta
	var ease_in := 1.0 - exp(-delta * 3.4)
	_pos = _pos.lerp(Vector3(0.0, _goal["eye"], _goal["back"]), ease_in)
	_at_now = lerpf(_at_now, _at, ease_in)
	_lean = lerpf(_lean, 0.0, 1.0 - exp(-delta * 4.5))
	_fov = lerpf(_fov, _goal["fov"], ease_in)
	if _rolling:
		_step_warm(delta)
	elif _rest > 0.0:
		_rest -= delta
		if _rest <= 0.0 and _warm:
			_new_jack()
	else:
		_roll(_you, _you_at, delta)
	_roll(_them, _them_at, delta)
	if _shown != "":
		var want := FACE_YAW if _shown == "b" else -FACE_YAW
		_spin = lerp_angle(_spin, want, 1.0 - exp(-delta * 5.0))
		_tilt = lerpf(_tilt, 0.0, 1.0 - exp(-delta * 5.0))
	elif not _drag:
		_spin += _spin_speed * delta
		_spin_speed = lerpf(_spin_speed, 0.6 if _spin_speed >= 0.0 else -0.6, 1.0 - exp(-delta * 1.6))
		_tilt = lerpf(_tilt, 0.0, 1.0 - exp(-delta * 1.2))
	_place()


## Bowls travel by rolling. They do not slide.
func _roll(bowl: Node3D, to: Vector3, delta: float) -> void:
	var from := bowl.position
	bowl.position = from.lerp(to, 1.0 - exp(-delta * 3.0))
	var step := bowl.position - from
	if step.length() > 0.0004:
		bowl.roll_basis = BowlScript.roll_basis_by(bowl.roll_basis, step, 0.2)
	else:
		bowl.roll_basis = bowl.roll_basis.slerp(Basis.IDENTITY, 1.0 - exp(-delta * 3.0)).orthonormalized()
	bowl.present(0.0)


func _place() -> void:
	var sway: float = _goal["sway"]
	var drift := Vector3(sin(_clock * 0.23) * sway, sin(_clock * 0.31) * sway * 0.16, 0.0)
	var eye := _pos + drift
	eye.z -= _lean * 0.55
	if _warm:
		_chase = lerpf(_chase, minf(0.0, _you.position.z) * 0.42, 0.06)
	else:
		_chase = lerpf(_chase, 0.0, 0.06)
	eye.z += _chase
	_cam.position = eye
	_cam.fov = _fov
	# Pitch the lens so the bowl lands at the asked height on the screen.
	var half := tan(deg_to_rad(_fov * 0.5))
	var under := atan2(eye.y - 0.2, eye.z - _chase)
	var pitch := under - atan((_at_now - 0.5) * 2.0 * half)
	_cam.rotation = Vector3(-pitch, atan2(drift.x, eye.z) * 0.8, 0.0)
	_you.rotation = Vector3(0.0, _spin, 0.0)
	_you._spin.basis = Basis(Vector3.RIGHT.rotated(Vector3.UP, -_spin), _tilt) * _you.roll_basis
	_them.rotation.y = -_clock * 0.5
	if _disc.visible:
		# Stood on edge, facing you, with a slow tilt so the rim catches light.
		var face := Basis(Vector3.RIGHT, PI * 0.5 - 0.22 + _tilt) * Basis(Vector3.UP, _spin)
		_disc.basis = Basis(Vector3.UP, sin(_clock * 0.7) * 0.42) * face
		_disc.position = Vector3(0.0, 0.24, 0.0)
	if _board != null and _board.visible:
		_board.rotation.y = sin(_clock * 0.16) * 0.22
	if _warm:
		_jack.position = _jack.position.lerp(_jack_at, 0.5 if _rolling else 0.12)
	else:
		_jack.position = Vector3(0.44, 0.0, -0.9) if _mode != "versus" and _mode != "lobby" else Vector3(0.0, 0.0, -1.5)
