extends "res://scripts/premium/screen.gd"

## The way in. The hall lights come up, two bowls run in to the jack, and the
## name lights up in the ring. Then you go through the ring to the club.
##
## It waits in the dark until the phone has finished its heavy lifting. Nothing
## else is allowed to start until it is over, or it would stutter.

const BowlScript := preload("res://scripts/bowl.gd")
const LIGHTS := preload("res://shaders/hall_lights.gdshader")
const REVEAL := preload("res://shaders/logo_reveal.gdshader")
const TIPS: PackedStringArray = [
	"The nearest bowl to the white jack wins the end.",
	"Pull back further for more weight.",
	"Aim wide. Your bowl curves in as it slows.",
	"In Crock & Hole, straight in the hole is worth 20.",
	"Finish in the weekly top five to win gold.",
	"Drag your bowl on the Bowls page to spin it.",
]
const ROLL_FROM := 0.15
const KISS := 2.15
const LEAVE := 3.75
const FADE := 0.62
const R := 0.2
const JACK_R := 0.115

var _run := false
var _going := false
var _ready_frames := 0
var _held := 0.0
var _t := 0.0
var _gone := 0.0
var _kissed := false
var _named := false
var _world: Control
var _hall: TextureRect
var _mark: TextureRect
var _halo: TextureRect
var _view: TextureRect
var _vp: SubViewport
var _bowls: Array = []
var _shades: Array = []
var _jack: MeshInstance3D
var _ring_at := Vector2.ZERO
var _home := Rect2()
## How far along the path each step is, so the bowls turn as far as they travel.
var _track := PackedFloat32Array()


func start() -> void:
	_run = true
	_going = false
	_ready_frames = 0
	_held = 0.0
	_t = 0.0
	_gone = 0.0
	_kissed = false
	_named = false
	modulate.a = 1.0
	z_index = 0
	rebuild()


func build() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	_world = Kit.area(self, 0, 0, W, H)
	var k := clampf(H / 676.0, 1.04, 1.25)
	var top := H * 0.765 - 430.0 * k
	_ring_at = Vector2(W * 0.5, top + 207.5 * k)
	_hall = Kit.art(_world, Kit.tex("scenes/hall.webp"), 0, 0, W, H, "fill")
	var lamps := ShaderMaterial.new()
	lamps.shader = LIGHTS
	lamps.set_shader_parameter("night", Kit.NIGHT)
	lamps.set_shader_parameter("frame", Vector4((W - 390.0 * k) * 0.5 / W, top / H, 390.0 * k / W, 500.0 * k / H))
	_hall.material = lamps
	_halo = Kit.art(_world, Kit.tex("ui/halo.png"), _ring_at.x - 250.0, _ring_at.y - 210.0, 500, 420, "fill")
	_build_table(top + 434.0 * k)
	var wide := minf(W - 36.0, 268.0 * k)
	var tall := wide / 1.507
	_mark = Kit.art(self, menu.logo_tex, _ring_at.x - wide * 0.5, _ring_at.y - tall * 0.5, wide, tall)
	_home = Rect2(_mark.position, _mark.size)
	var chrome := ShaderMaterial.new()
	chrome.shader = REVEAL
	_mark.material = chrome
	_world.pivot_offset = _ring_at * Kit.S
	var hit := Kit.button(self, "", 0, 0, W, H, _leave, "Go in")
	hit.mouse_filter = MOUSE_FILTER_STOP
	_pose()


## The real bowls, seen from the same height the hall was painted from.
func _build_table(foot: float) -> void:
	_bowls.clear()
	_shades.clear()
	_measure()
	var from := foot - H * 0.34
	var high := H - from
	var sharp := 1.3
	_vp = menu.stand._room(Vector2i(int(W * Kit.S * sharp), int(high * Kit.S * sharp)))
	_vp.get_parent().remove_child(_vp)
	_vp.msaa_3d = Viewport.MSAA_2X
	_vp.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_world.add_child(_vp)
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var mine: Dictionary = menu.profile.kit()
	var pair := [{"bowl_skin": "both", "bowl_color": 0}, mine]
	if int(mine.get("bowl_color", 0)) == 0:
		pair[0]["bowl_color"] = 10
	for i in 2:
		var bowl = BowlScript.new()
		_vp.add_child(bowl)
		bowl.setup_disc(0, -1.0, 0)
		menu.stand._dress(bowl, pair[i])
		_bowls.append(bowl)
		_shades.append(_shade(0.62))
	_jack = MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = JACK_R
	ball.height = JACK_R * 2.0
	_jack.mesh = ball
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.60, 0.59, 0.56)
	white.roughness = 0.30
	_jack.material_override = white
	_vp.add_child(_jack)
	_shades.append(_shade(0.36))
	var cam: Camera3D = _vp.find_children("*", "Camera3D", true, false)[0]
	# A bowl at rest is this many points across, whatever the phone.
	var across := clampf(H * 0.118, 82.0, 100.0)
	var span := high / across * R * 2.0
	cam.position = Vector3(0.0, 1.62, 5.4)
	cam.fov = rad_to_deg(2.0 * atan(span * 0.5 / cam.position.length()))
	# Tip it until the green is under the jack.
	var want := (foot - from) / high
	var low := -3.0
	var top := 3.0
	for i in 24:
		var mid := (low + top) * 0.5
		cam.look_at_from_position(cam.position, Vector3(0.0, mid, 0.0), Vector3.UP)
		var seen: Vector3 = cam.transform.affine_inverse() * Vector3.ZERO
		var y := 0.5 - 0.5 * (seen.y / -seen.z) / tan(deg_to_rad(cam.fov) * 0.5)
		if y > want:
			top = mid
		else:
			low = mid
	_view = Kit.art(_world, _vp.get_texture(), 0, from, W, high, "fill")


func _shade(across: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var quad := PlaneMesh.new()
	quad.size = Vector2(across, across * 0.8)
	node.mesh = quad
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_texture = Kit.tex("ui/shadow.png")
	paint.albedo_color = Color(0, 0, 0, 0.9)
	node.material_override = paint
	_vp.add_child(node)
	return node


## From the back of the green, out wide, then curling in to the jack.
func _path(part: float, side: float) -> Vector3:
	var a := Vector3(0.20, R, -0.52)
	var b := Vector3(0.74, R, -0.66)
	var c := Vector3(0.86, R, 0.06)
	var d := Vector3(R + JACK_R - 0.025, R, 0.03)
	var q := 1.0 - part
	var p := a * q * q * q + b * 3.0 * q * q * part + c * 3.0 * q * part * part + d * part * part * part
	return Vector3(p.x * side, p.y, p.z)


func _measure() -> void:
	_track.resize(65)
	_track[0] = 0.0
	for i in 64:
		_track[i + 1] = _track[i] + _path(float(i) / 64.0, 1.0).distance_to(_path(float(i + 1) / 64.0, 1.0))


## The spot this share of the way along, by distance and not by sums.
func _along(share: float) -> float:
	var want := share * _track[64]
	for i in 64:
		if _track[i + 1] >= want:
			var step := maxf(_track[i + 1] - _track[i], 0.00001)
			return (float(i) + (want - _track[i]) / step) / 64.0
	return 1.0


func _process(delta: float) -> void:
	if not _run or _mark == null:
		return
	if not _going and menu.screen != "splash":
		_stop()
		return
	if _t <= 0.0 and not _hold(delta):
		return
	_t += minf(delta, 0.1)
	if _going:
		_gone += minf(delta, 0.1)
	elif _t >= LEAVE or (menu._effects_off() and _t > 1.0):
		_leave()
	_pose()
	if _going and _gone >= FADE:
		_stop()


## Sit in the dark until frames come quickly. True when it is time to go.
func _hold(delta: float) -> bool:
	_held += delta
	_ready_frames += 1
	if _ready_frames == 2:
		# Lay the club out now, so that going in costs nothing.
		menu.premium["home"].rebuild()
		_calm = 0
	elif _ready_frames > 2:
		_calm = _calm + 1 if delta < 0.045 and not menu.stand._busy else 0
	if _calm >= 6 or _held > 1.8:
		return true
	return false


var _calm := 0


func _pose() -> void:
	var still: bool = menu._effects_off()
	var t := LEAVE if still and _t > 0.0 else _t
	var waiting := _t <= 0.0
	var lamps := _hall.material as ShaderMaterial
	lamps.set_shader_parameter("rise", _soft(t, 0.0, 1.25) * 1.25)
	lamps.set_shader_parameter("ring", _soft(t, 0.35, 1.55) * 1.10)
	var since := t - KISS
	var pulse := 0.0 if since < 0.0 else exp(-since * 2.6) * minf(1.0, since * 14.0)
	lamps.set_shader_parameter("pulse", pulse)
	# While it waits, everything is drawn once at next to nothing, so that no
	# part of it is new to the phone when its moment comes.
	var glow := lerpf(0.10, 1.0, _soft(t, 0.05, 1.1))
	_view.modulate = Color(glow, glow, glow, 0.01 if waiting else 1.0)
	_halo.modulate = Color(1.0, 0.76, 0.38, 0.01 if waiting else 0.10 * _soft(t, 1.0, 2.0) + 0.55 * pulse)
	var run := clampf((t - ROLL_FROM) / (KISS - ROLL_FROM), 0.0, 1.0)
	# Off quickly, and dying all the way in, as a bowl does.
	var part := 1.0 if waiting else 1.0 - pow(1.0 - run, 1.9)
	for i in 2:
		_roll(i, part)
	# Nothing on the green moves after this, so stop drawing it afresh.
	if since > 1.2 and _vp.render_target_update_mode == SubViewport.UPDATE_ALWAYS:
		_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	# The jack takes the knock, lifts a hair and settles.
	var hop := 0.0 if since < 0.0 else absf(sin(since * 9.0)) * exp(-since * 5.5) * 0.10
	_jack.position = Vector3(0.0, JACK_R + hop, 0.06)
	_shades[2].position = Vector3(0.0, 0.006, 0.05)
	var name_at := _soft(t, KISS - 0.10, KISS + 0.95)
	(_mark.material as ShaderMaterial).set_shader_parameter("sweep", 1.2 if waiting else name_at * 1.2)
	_mark.modulate.a = 0.01 if waiting else 1.0
	var out := _soft(_gone, 0.0, FADE)
	# A slow drift in all the way, then on through the ring.
	_world.scale = Vector2.ONE * (1.0 + 0.05 * _soft(t, 0.0, LEAVE) + 0.50 * out)
	_world.modulate.a = 1.0 - _soft(_gone, 0.05, FADE)
	for child in get_children():
		if child is ColorRect:
			child.modulate.a = _world.modulate.a
	var size_now := 0.94 + 0.08 * _soft(t, KISS - 0.10, LEAVE)
	var here := Rect2(_home.get_center() - _home.size * size_now * 0.5, _home.size * size_now)
	if _going:
		# The name is the one thing that stays. It goes to its place at home.
		var goal := _home_mark()
		if goal != null:
			goal.self_modulate.a = 0.0
			var to := Rect2(goal.global_position - global_position, goal.size * goal.get_global_transform().get_scale())
			here = Rect2(here.position.lerp(to.position, out), here.size.lerp(to.size, out))
		else:
			_mark.modulate.a = 1.0 - out
	_mark.position = here.position
	_mark.size = here.size
	if t >= KISS and not _kissed and not waiting:
		_kissed = true
		if not still:
			burst(_world, W * 0.5, _view.position.y / Kit.S + _view.size.y / Kit.S * 0.5, 26)
		if menu.feel != null and not _going:
			menu.feel.contact(0.8, true, false)
	if t >= KISS + 0.25 and not _named and not waiting:
		_named = true
		if menu.feel != null and not _going:
			menu.feel.ding()


func _roll(i: int, share: float) -> void:
	var side := -1.0 if i == 0 else 1.0
	var part := _along(share)
	var at := _path(part, side)
	var ahead := _path(minf(part + 0.01, 1.0), side) - _path(minf(part, 0.99), side)
	var way := Vector3(ahead.x, 0.0, ahead.z).normalized()
	# It runs on its rim, so the rings face out to the side. As it curls in,
	# they come round to face you.
	var axle := Vector3.UP.cross(way).normalized()
	var bowl: Node3D = _bowls[i]
	bowl.position = at
	bowl.basis = Basis(axle, Vector3.UP, axle.cross(Vector3.UP))
	bowl._spin.basis = Basis(Vector3.RIGHT, -(1.0 - share) * _track[64] / R)
	_shades[i].position = Vector3(at.x, 0.004, at.z + 0.02)


func _home_mark() -> TextureRect:
	var page: Control = menu.premium["home"]
	if not page.visible:
		return null
	for node in page.find_children("*", "TextureRect", true, false):
		if node.texture == menu.logo_tex and not node.is_queued_for_deletion():
			return node
	return null


func _soft(t: float, from: float, to: float) -> float:
	var x := clampf((t - from) / (to - from), 0.0, 1.0)
	return x * x * x * (x * (x * 6.0 - 15.0) + 10.0)


func _leave() -> void:
	if _going or menu.screen != "splash":
		return
	_going = true
	_gone = 0.0
	if _t <= 0.0:
		_t = 0.001
	menu._enter_hub()
	# The club is already underneath. This fades off the top of it.
	visible = true
	z_index = 200
	for child in get_children():
		if child is BaseButton:
			child.visible = false
	mouse_filter = MOUSE_FILTER_IGNORE


func _stop() -> void:
	_run = false
	visible = false
	var goal := _home_mark()
	if goal != null:
		goal.self_modulate.a = 1.0
	modulate.a = 1.0
	z_index = 0
	for child in get_children():
		child.queue_free()
	_mark = null
	_bowls.clear()
	_shades.clear()
	menu._settle_in()
