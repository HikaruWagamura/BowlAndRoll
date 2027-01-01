extends Node3D

## What the six special bowls look and sound like on the green. It only ever
## watches the match. Nothing in here can move a bowl, so two phones always
## agree about the head.

const SpecialBowls := preload("res://scripts/specials.gd")
const SPRITE := preload("res://shaders/fx_sprite.gdshader")
const TRAIL := preload("res://shaders/fx_trail.gdshader")
const GHOST := preload("res://shaders/fx_ghost.gdshader")
const CRYSTAL := preload("res://shaders/fx_crystal.gdshader")
const SHEET := preload("res://assets/premium/special/sprites.png")
const FLOW := preload("res://assets/premium/special/flow.png")

## Pictures on the sheet, left to right and down.
enum {GLOW, SHOCK, FIRE, SMOKE, STREAK, EMBER, FLAKE, FROST, SCORCH, RETICLE, PULL, SHARD, STAR, ARC, RING, WISP}
## Face the camera, lie on the grass, or stretch along the way it flies.
enum {FACE, FLAT, FLY}
const MOST := 170
const STEP := 0.10

const LOOKS := {
	"explode": {"tint": Color("#FF5A12"), "core": Color("#FFE08A"), "life": 0.42, "wide": 0.17, "solid": 0.35, "rough": 1.0, "drift": 2.0, "gain": 1.0},
	"speed": {"tint": Color("#FF4A10"), "core": Color("#FFF0B0"), "life": 0.60, "wide": 0.23, "solid": 0.30, "rough": 0.9, "drift": 4.0, "gain": 1.25},
	"precision": {"tint": Color("#18C8F0"), "core": Color("#E8FFFF"), "life": 1.10, "wide": 0.055, "solid": 0.15, "rough": 0.05, "drift": 0.0, "gain": 0.95},
	"phantom": {"tint": Color("#7A2CFF"), "core": Color("#D9B8FF"), "life": 0.95, "wide": 0.20, "solid": 0.60, "rough": 1.1, "drift": 0.6, "gain": 0.80},
	"magnet": {"tint": Color("#F08A10"), "core": Color("#FFD070"), "life": 0.42, "wide": 0.085, "solid": 0.75, "rough": 0.5, "drift": 3.0, "gain": 0.9},
	"freeze": {"tint": Color("#BFEFFF"), "core": Color("#FFFFFF"), "life": 3.40, "wide": 0.19, "solid": 0.75, "rough": 1.0, "drift": 0.0, "gain": 0.62},
}


class Bit:
	var cell := 0
	var mode := 0
	var at := Vector3.ZERO
	var go := Vector3.ZERO
	var fall := 0.0
	var drag := 0.0
	var big_a := 0.1
	var big_b := 0.1
	var slow := 2.0
	var long := 1.0
	var turn := 0.0
	var spin := 0.0
	var age := 0.0
	var life := 1.0
	var tint := Color.WHITE
	var tint_b := Color.WHITE
	var show := 1.0
	var fade_in := 0.0
	var fade_out := 0.5
	var solid := 0.0
	var burn := false
	var heat := 1.0
	var owner_id := 0
	## How steeply the ground under a flat one rises, going away.
	var climb := 0.0


var disc
var jack
var feel
var rink
var ident := ""
var _bits: Array[Bit] = []
var _cloud: MultiMeshInstance3D
var _buffer := PackedFloat32Array()
var _ribbon: MeshInstance3D
var _lines: ImmediateMesh
var _ribbon_mat: ShaderMaterial
var _path: Array = []
var _ran := 0.0
var _last := Vector3.ZERO
var _ghosts: Array = []
var _been: Array = []
var _live := false
var _armed := false
var _clock := 0.0
var _struck := -1.0
var _drip := 0.0
var _charge := 1.0
var _start_gap := 1.0
var _sight := 0.0
var _jobs: Array = []
var _frozen: Array = []
var _warming := 0
var _rng := RandomNumberGenerator.new()


func setup(next_disc, next_jack, next_feel, next_rink) -> void:
	disc = next_disc
	jack = next_jack
	feel = next_feel
	rink = next_rink


func _ready() -> void:
	name = "SpecialFx"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_rng.randomize()
	var paint := ShaderMaterial.new()
	paint.shader = SPRITE
	paint.set_shader_parameter("sheet", SHEET)
	paint.render_priority = 3
	var card := QuadMesh.new()
	card.material = paint
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = card
	many.instance_count = MOST
	many.visible_instance_count = 0
	_buffer.resize(MOST * 20)
	_cloud = MultiMeshInstance3D.new()
	_cloud.multimesh = many
	_cloud.custom_aabb = AABB(Vector3(-400, -5, -900), Vector3(800, 30, 1800))
	_cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_cloud)
	_lines = ImmediateMesh.new()
	_ribbon_mat = ShaderMaterial.new()
	_ribbon_mat.shader = TRAIL
	_ribbon_mat.set_shader_parameter("flow", FLOW)
	_ribbon_mat.render_priority = 2
	_ribbon = MeshInstance3D.new()
	_ribbon.mesh = _lines
	_ribbon.custom_aabb = _cloud.custom_aabb
	_ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ribbon)
	_warming = 3


## Draw one of everything under the turf, so the phone has it all ready
## before the first special is bowled.
func _warm() -> void:
	var eye := get_viewport().get_camera_3d()
	if eye == null:
		return
	_warming -= 1
	if _warming == 2:
		var under := eye.global_position - eye.global_basis.z * 7.0
		under.y = -0.6
		_put(GLOW, FACE, under, 0.05, 0.05, 0.1, Color(0, 0, 0))
		_path = [[under, 0.0, 0.0], [under + Vector3(0.1, 0, 0.1), 0.0, 0.1]]
		var ice := _grow_ice(self, 0.01)
		ice.global_position = under
		ice.scale = Vector3.ONE * 0.05
		get_tree().create_timer(0.5).timeout.connect(ice.queue_free)
		_call_ghosts()
		for ghost in _ghosts:
			ghost.visible = true
			ghost.global_position = under
	elif _warming == 0:
		for ghost in _ghosts:
			ghost.visible = false
		_path.clear()


func busy() -> bool:
	return _live or _armed or not _bits.is_empty() or not _path.is_empty() or not _jobs.is_empty() or _warming > 0


# ---- What the match tells us ------------------------------------------------

## Picked from the tray, or put back.
func arm(next: String) -> void:
	ident = next
	_armed = next != ""
	_charge = 1.0
	if next == "" or disc == null:
		return
	_dress_trail()
	var at := _centre()
	var tint: Color = LOOKS[next]["tint"]
	_flat(RING, at, 0.24, 1.30, 0.50, tint, 0.9)
	_flat(GLOW, at, 1.30, 0.90, 0.70, tint, 0.85)
	_put(STAR, FACE, at + Vector3(0, 0.1, 0.1), 0.35, 1.05, 0.30, tint)
	for i in 16:
		var ang := TAU * i / 16.0
		var out := Vector3(cos(ang), 0.0, sin(ang))
		var bit := _put(_mote(), FLY if next in ["explode", "speed"] else FACE, at + out * 0.27 + Vector3(0, -0.12, 0), 0.05, 0.02, _rng.randf_range(0.45, 0.8), tint)
		bit.go = out * 0.35 + Vector3(0, _rng.randf_range(0.7, 1.5), 0)
		bit.fall = 1.2
		bit.drag = 1.5
	_charge = 2.3
	_say("arm", 0.0)


func send() -> void:
	if disc == null or str(disc.special) == "" or disc.delivering_jack:
		return
	ident = str(disc.special)
	_armed = false
	_live = true
	_charge = 2.0
	_path.clear()
	_been.clear()
	_ran = 0.0
	_last = disc.global_position
	_dress_trail()
	var at := _centre()
	var tint: Color = LOOKS[ident]["tint"]
	_flat(RING, at, 0.3, 1.1, 0.35, tint, 0.7)
	match ident:
		"speed":
			_put(STAR, FACE, at + Vector3(0, 0, 0.15), 1.4, 0.5, 0.20, Color("#FFD070"))
			_flat(SHOCK, at, 0.3, 2.4, 0.42, Color("#FF9A3C"), 0.9)
			for i in 12:
				_flame(at + Vector3(_rng.randf_range(-0.15, 0.15), -0.1, 0.1), Vector3(_rng.randf_range(-1.1, 1.1), _rng.randf_range(0.2, 0.9), _rng.randf_range(0.8, 2.6)), 0.28, 0.6)
			_say("speed", 0.0)
		"phantom":
			_call_ghosts()
			_say("phantom", -2.0)
		"precision":
			_sight = 0.01
			_start_gap = maxf(_gap(), 1.0)
			_say("precision", -2.0)


## The bowl met something.
func knock(speed: float, hit_bank: bool) -> void:
	for item in _frozen:
		if not is_instance_valid(item[0]) or hit_bank:
			continue
		if disc != null and item[0].global_position.distance_to(disc.global_position) < 0.52:
			_chip(item[0])
	if not _live or hit_bank or speed < 0.5:
		return
	var at := _centre()
	match ident:
		"speed":
			# Two bowls struck together are one smash.
			if _clock - _struck < 0.09:
				return
			_struck = _clock
			var way: Vector3 = disc.velocity
			way.y = 0.0
			way = way.normalized() if way.length() > 0.1 else Vector3.FORWARD
			_put(STAR, FACE, at + way * 0.2 + Vector3(0, 0.1, 0), 1.7, 0.7, 0.18, Color("#FFE0A0"))
			_flat(SHOCK, at + way * 0.2, 0.3, 3.2, 0.45, Color("#FFB050"), 1.0)
			for i in 22:
				var spark := _put(STREAK, FLY, at + way * 0.2, 0.05, 0.02, _rng.randf_range(0.25, 0.6), Color("#FFC860"), Color("#FF4A10"))
				spark.go = (way * _rng.randf_range(1.0, 4.5) + Vector3(_rng.randf_range(-3.0, 3.0), _rng.randf_range(0.6, 3.4), 0.0))
				spark.fall = 7.0
				spark.long = 5.0
			_shake(2)
			_say("smash", 0.0)
			_buzz(40)
		"phantom":
			for i in 6:
				_wisp(at)
		"precision", "magnet", "freeze":
			_flat(RING, at, 0.2, 0.9, 0.3, LOOKS[ident]["tint"], 0.8)


## The head goes up.
func blast(at: Vector3) -> void:
	var on := Vector3(at.x, 0.0, at.z)
	var reach := SpecialBowls.EXPLODE_RADIUS
	_charge = 3.0
	_put(STAR, FACE, on + Vector3(0, 0.35, 0), 4.6, 2.4, 0.16, Color("#FFF0C0"))
	_put(GLOW, FACE, on + Vector3(0, 0.35, 0), 2.2, 3.6, 0.34, Color("#FF9030")).show = 1.0
	_flat(GLOW, on, 2.0, reach * 2.3, 0.55, Color("#FF7A1C"), 0.8)
	# The front of the blast runs out to just where it stops pushing.
	_flat(SHOCK, on, 0.4, reach * 2.3, 0.50, Color("#FFD9A0"), 1.0).slow = 3.0
	_flat(SHOCK, on, 0.2, reach * 1.5, 0.66, Color("#FF6A1A"), 0.8).slow = 2.6
	var scorch := _flat(SCORCH, on, 1.9, 2.25, 6.5, Color(0.045, 0.022, 0.012), 0.72)
	scorch.solid = 1.0
	scorch.heat = 0.0
	scorch.fade_out = 0.45
	_flat(GLOW, on, 2.4, 1.9, 1.1, Color("#FF7A18"), 0.8).fade_out = 1.0
	for i in 18:
		var far := sqrt(_rng.randf()) * 0.95
		var way := _rng.randf() * TAU
		var coal := _flat(EMBER, on + Vector3(cos(way) * far, 0.0, sin(way) * far), 0.20, 0.10, _rng.randf_range(1.0, 2.6), Color("#FF9A30"), 1.0)
		coal.tint_b = Color("#E03A06")
		coal.fade_in = 0.08
	for i in 12:
		var ang := TAU * i / 12.0 + _rng.randf() * 0.4
		var out := Vector3(cos(ang), _rng.randf_range(0.25, 1.25), sin(ang)).normalized()
		_flame(on + Vector3(0, 0.16, 0) + out * 0.15, out * _rng.randf_range(1.6, 3.4), _rng.randf_range(0.55, 0.95), _rng.randf_range(0.42, 0.72))
	for i in 6:
		var ang := TAU * i / 6.0 + _rng.randf()
		var smoke := _put(SMOKE, FACE, on + Vector3(cos(ang) * 0.3, 0.3, sin(ang) * 0.3), 0.6, 1.5, _rng.randf_range(0.8, 1.3), Color(0.30, 0.25, 0.24), Color(0.52, 0.49, 0.50))
		smoke.age = -0.10 - _rng.randf() * 0.1
		smoke.go = Vector3(cos(ang) * 1.1, _rng.randf_range(0.7, 1.5), sin(ang) * 1.1)
		smoke.drag = 1.6
		smoke.solid = 0.9
		smoke.show = 0.42
		smoke.heat = 0.35
		smoke.burn = true
		smoke.fade_in = 0.12
		smoke.spin = _rng.randf_range(-0.5, 0.5)
	for i in 34:
		var ang := _rng.randf() * TAU
		var spark := _put(EMBER if i % 3 == 0 else STREAK, FACE if i % 3 == 0 else FLY, on + Vector3(0, 0.2, 0), _rng.randf_range(0.05, 0.10), 0.02, _rng.randf_range(0.6, 1.25), Color("#FFD060"), Color("#FF3A08"))
		spark.go = Vector3(cos(ang), 0, sin(ang)) * _rng.randf_range(1.2, 5.2) + Vector3(0, _rng.randf_range(2.0, 5.2), 0)
		spark.fall = 8.5
		spark.drag = 0.6
		spark.long = 3.2
	_shake(5)
	_say("explode", 1.0)
	_buzz(90)


## It has come to rest. `body` is the bowl that stays on the green.
func rest(body: Node3D, ditched: bool) -> void:
	if not _live:
		return
	_live = false
	_sight = 0.0
	for ghost in _ghosts:
		ghost.visible = false
	var at := Vector3(body.global_position.x, 0.0, body.global_position.z)
	if ident == "explode":
		tell(body, 0.12 if disc != null and disc.get("_exploded") == true else 1.0)
	if ditched:
		return
	match ident:
		"freeze":
			_freeze(body, at)
		"magnet":
			_magnet(at)
		"precision":
			_flat(RETICLE, at, 1.5, 0.62, 1.1, Color("#40E0FF"), 1.0).slow = 5.0
			_later(0.22, func() -> void:
				_flat(RING, at, 0.45, 1.8, 0.5, Color("#9CF4FF"), 1.0)
				_put(STAR, FACE, at + Vector3(0, 0.3, 0.1), 1.0, 0.4, 0.28, Color("#B8F8FF")))
		"phantom":
			for i in 9:
				_wisp(at + Vector3(0, 0.15, 0))
			_flat(RING, at, 1.5, 0.3, 0.45, Color("#9A5CFF"), 0.7)


## A new end: the green is clean again.
func wipe() -> void:
	_live = false
	_armed = false
	ident = ""
	_sight = 0.0
	_jobs.clear()
	_frozen.clear()
	_path.clear()
	_bits.clear()
	for ghost in _ghosts:
		ghost.visible = false
	set_process(true)


# ---- The big moments --------------------------------------------------------

func _magnet(at: Vector3) -> void:
	var gold := Color("#FFAE22")
	var heart := at
	if jack != null and jack.visible:
		heart = Vector3(jack.global_position.x, 0.0, jack.global_position.z)
	_say("magnet", -1.0)
	_flat(RING, at, 0.3, 1.1, 0.4, gold, 0.9)
	# Waves close in on the jack, and the last one lands as the bowls arrive.
	for i in 5:
		var wave := _flat(PULL if i % 2 == 0 else RING, heart, SpecialBowls.MAGNET_RADIUS * 2.2, 0.35, 0.72, gold, 0.95)
		wave.age = -0.18 - 0.14 * i
		wave.slow = -2.0
		wave.fade_in = 0.35
		wave.fade_out = 0.12
		wave.spin = 1.4
	_arc(at, heart, gold)
	for i in 20:
		var ang := _rng.randf() * TAU
		var far := _rng.randf_range(0.9, SpecialBowls.MAGNET_RADIUS)
		var filing := _put(STREAK, FLY, heart + Vector3(cos(ang) * far, 0.05 + _rng.randf() * 0.12, sin(ang) * far), 0.045, 0.03, 0.55, gold)
		filing.age = -0.25 - _rng.randf() * 0.5
		filing.go = -Vector3(cos(ang), 0, sin(ang)) * (far - 0.25) / 0.55
		filing.long = 4.0
		filing.fade_in = 0.2
	_later(1.10, func() -> void:
		_put(STAR, FACE, heart + Vector3(0, 0.15, 0), 1.6, 0.6, 0.30, Color("#FFE8A0"))
		_flat(SHOCK, heart, 0.2, 2.2, 0.5, gold, 0.9)
		_shake(1)
		_buzz(30))


func _arc(a: Vector3, b: Vector3, tint: Color) -> void:
	var gap := b - a
	var far := gap.length()
	if far < 0.35 or far > 6.0:
		return
	for k in 5:
		var bolt := _put(ARC, FLY, a.lerp(b, 0.5) + Vector3(0, 0.14, 0), 0.42, 0.28, 0.13, tint)
		bolt.age = -0.15 * k
		bolt.go = gap.normalized() * 0.001
		bolt.long = -far


func _freeze(body: Node3D, at: Vector3) -> void:
	_say("freeze", 0.0)
	_buzz(35)
	var bed := _flat(FROST, at, 0.35, 1.75, 600.0, Color("#CFF3FF"), 0.92)
	bed.solid = 0.85
	bed.slow = 420.0
	bed.fade_out = 0.004
	bed.turn = _rng.randf() * TAU
	bed.owner_id = body.get_instance_id()
	_flat(SHOCK, at, 0.3, 2.3, 0.55, Color("#BDEEFF"), 0.9)
	_flat(GLOW, at, 1.0, 2.0, 0.9, Color("#58C4FF"), 0.7)
	_put(STAR, FACE, at + Vector3(0, 0.25, 0.1), 0.6, 1.5, 0.28, Color("#E4FAFF"))
	for i in 7:
		var ang := TAU * i / 7.0
		var mist := _put(SMOKE, FACE, at + Vector3(cos(ang) * 0.3, 0.10, sin(ang) * 0.3), 0.35, 0.95, _rng.randf_range(0.9, 1.5), Color(0.80, 0.94, 1.0))
		mist.go = Vector3(cos(ang) * 0.7, 0.16, sin(ang) * 0.7)
		mist.drag = 1.8
		mist.solid = 0.7
		mist.show = 0.30
		mist.burn = true
		mist.fade_in = 0.15
	for i in 14:
		var ang := _rng.randf() * TAU
		var flake := _put(FLAKE, FACE, at + Vector3(cos(ang) * 0.3, 0.2, sin(ang) * 0.3), 0.09, 0.05, _rng.randf_range(0.9, 1.7), Color("#E8FAFF"))
		flake.go = Vector3(cos(ang) * 0.8, _rng.randf_range(0.7, 1.7), sin(ang) * 0.8)
		flake.fall = 1.5
		flake.drag = 1.3
		flake.spin = _rng.randf_range(-3.0, 3.0)
	var ice := _grow_ice(body, 0.55)
	ice.position = Vector3.ZERO
	_frozen.append([body, 0])


func _chip(body: Node3D) -> void:
	var now := Time.get_ticks_msec()
	for item in _frozen:
		if item[0] == body:
			if now - int(item[1]) < 260:
				return
			item[1] = now
	var at := Vector3(body.global_position.x, 0.18, body.global_position.z)
	_put(STAR, FACE, at, 1.0, 0.4, 0.2, Color("#E4FAFF"))
	for i in 14:
		var shard := _put(SHARD, FACE, at, _rng.randf_range(0.05, 0.11), 0.04, _rng.randf_range(0.4, 0.8), Color("#8ADFFF"))
		shard.go = Vector3(_rng.randf_range(-2.0, 2.0), _rng.randf_range(1.0, 2.8), _rng.randf_range(-1.4, 1.8))
		shard.fall = 8.0
		shard.spin = _rng.randf_range(-12.0, 12.0)
		shard.turn = _rng.randf() * TAU
		shard.solid = 0.8
	_say("chip", -1.0)


## Cut ice pushing up out of the turf. One mesh, so it costs one draw.
func _grow_ice(onto: Node3D, secs: float) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = _ice_mesh()
	many.instance_count = 15
	var at: Array = []
	for i in 15:
		var ang := TAU * i / 15.0 + _rng.randf_range(-0.14, 0.14)
		var out := Vector3(cos(ang), 0.0, sin(ang))
		# Low at the front, so the bowl is never hidden.
		var tall := _rng.randf_range(0.10, 0.22) * (0.62 if out.z > 0.3 else 1.0)
		var tip := Basis(out.cross(Vector3.UP).normalized(), -_rng.randf_range(0.25, 0.7)) * Basis(Vector3.UP, _rng.randf() * TAU)
		at.append([out * _rng.randf_range(0.20, 0.27), tip, Vector3(tall * 0.30, tall, tall * 0.30), _rng.randf() * 0.35])
		many.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), out * 0.2))
	var node := MultiMeshInstance3D.new()
	node.name = "Ice"
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	node.multimesh = many
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	onto.add_child(node)
	var rise := node.create_tween()
	rise.tween_method(func(t: float) -> void:
		for i in at.size():
			var k := clampf((t - float(at[i][3])) / 0.65, 0.0, 1.0)
			var size := 1.0 + 2.2 * pow(k - 1.0, 3.0) + 1.2 * pow(k - 1.0, 2.0)
			many.set_instance_transform(i, Transform3D(at[i][1] * Basis.from_scale(at[i][2] * maxf(size, 0.001)), at[i][0] + Vector3(0, 0.012, 0)))
	, 0.0, 1.0, secs)
	return node


static var _ice: ArrayMesh


static func _ice_mesh() -> ArrayMesh:
	if _ice != null:
		return _ice
	var spots := PackedVector3Array()
	var leans := PackedVector3Array()
	for i in 6:
		var a := TAU * i / 6.0
		var b := TAU * (i + 1) / 6.0
		var p := Vector3(cos(a) * 0.5, 0.0, sin(a) * 0.5)
		var q := Vector3(cos(b) * 0.5, 0.0, sin(b) * 0.5)
		var neck := Vector3(0.0, 0.66, 0.0)
		var tip := Vector3(0.10, 1.0, 0.04)
		for tri in [[p, p * 0.82 + neck, q], [q, p * 0.82 + neck, q * 0.82 + neck], [p * 0.82 + neck, tip, q * 0.82 + neck]]:
			var face: Vector3 = (tri[1] - tri[0]).cross(tri[2] - tri[0]).normalized()
			if face.dot((p + q) * 0.5) < 0.0:
				face = -face
			for v in tri:
				spots.append(v)
				leans.append(face)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = spots
	arrays[Mesh.ARRAY_NORMAL] = leans
	_ice = ArrayMesh.new()
	_ice.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var cut := ShaderMaterial.new()
	cut.shader = CRYSTAL
	_ice.surface_set_material(0, cut)
	return _ice


# ---- While it runs ----------------------------------------------------------

func _process(delta: float) -> void:
	_clock += delta
	if _warming > 0:
		_warm()
	if not busy():
		if _cloud.multimesh.visible_instance_count != 0:
			_cloud.multimesh.visible_instance_count = 0
		if _lines.get_surface_count() > 0:
			_lines.clear_surfaces()
		return
	for i in range(_jobs.size() - 1, -1, -1):
		_jobs[i][0] -= delta
		if _jobs[i][0] <= 0.0:
			var job: Callable = _jobs[i][1]
			_jobs.remove_at(i)
			job.call()
	if disc != null and (_live or _armed):
		_charge = lerpf(_charge, 1.55 if _live else 1.25, 1.0 - exp(-delta * 3.0))
		if _live and ident == "explode" and disc.get("_exploded") == true:
			_charge = lerpf(_charge, 0.12, 1.0 - exp(-delta * 5.0))
		tell(disc, _charge)
		if _live:
			_run(delta)
		else:
			_idle(delta)
	_draw_path(delta)
	_draw_bits(delta)


## On the mat, waiting for you.
func _idle(delta: float) -> void:
	if disc.shot_in_progress or not disc.visible:
		return
	_drip += delta
	if _drip < 0.13:
		return
	_drip = 0.0
	var at := _centre()
	var ang := _rng.randf() * TAU
	var mote := _put(_mote(), FACE, at + Vector3(cos(ang) * 0.24, -0.14, sin(ang) * 0.24), 0.055, 0.02, 0.9, LOOKS[ident]["tint"])
	mote.go = Vector3(0, _rng.randf_range(0.25, 0.5), 0)
	mote.fade_in = 0.25
	mote.spin = 1.5


func _run(delta: float) -> void:
	var at := _centre()
	var moved := at - _last
	moved.y = 0.0
	var step := moved.length()
	var speed := step / maxf(delta, 0.001)
	_last = at
	if disc.in_ditch:
		return
	_ran += step
	var spent: bool = disc.get("_exploded") == true
	if step > 0.0004 and not spent:
		if _path.is_empty() or _ran - float(_path[-1][2]) > STEP:
			_path.append([Vector3(at.x, 0.034, at.z), 0.0, _ran])
			if _path.size() > 90:
				_path.pop_front()
	_drip += delta
	var under := Vector3(at.x, 0.0, at.z)
	match ident:
		"explode":
			if spent:
				if _drip > 0.10:
					_drip = 0.0
					_smoke(at, 0.22, 0.25)
				return
			if _drip > 0.035 and speed > 0.25:
				_drip = 0.0
				_flame(at + Vector3(_rng.randf_range(-0.08, 0.08), _rng.randf_range(-0.05, 0.10), 0.05), Vector3(_rng.randf_range(-0.3, 0.3), _rng.randf_range(0.4, 0.9), 0.0), 0.24, 0.38)
				if _rng.randf() < 0.5:
					_cinder(at)
		"speed":
			if _drip > 0.022 and speed > 0.4:
				_drip = 0.0
				_flame(at + Vector3(_rng.randf_range(-0.12, 0.12), _rng.randf_range(-0.10, 0.12), 0.08), moved.normalized() * minf(speed, 9.0) * 0.25 + Vector3(0, 0.35, 0), 0.30, 0.34)
				_cinder(at)
		"phantom":
			_haunt(delta, speed)
			if _drip > 0.09 and speed > 0.2:
				_drip = 0.0
				_wisp(at)
		"freeze":
			if _drip > 0.05 and speed > 0.2:
				_drip = 0.0
				var flake := _put(FLAKE, FACE, at + Vector3(_rng.randf_range(-0.2, 0.2), _rng.randf_range(-0.12, 0.15), 0.1), 0.055, 0.03, 0.8, Color("#EAFBFF"))
				flake.go = Vector3(_rng.randf_range(-0.4, 0.4), _rng.randf_range(0.2, 0.7), 0.0)
				flake.fall = 1.0
				flake.spin = _rng.randf_range(-4.0, 4.0)
		"magnet":
			if _drip > 0.16 and speed > 0.2:
				_drip = 0.0
				var ring := _flat(PULL, under, 1.15, 0.42, 0.42, Color("#FFAE22"), 0.65)
				ring.fade_in = 0.3
				ring.spin = 2.0
		"precision":
			if _sight > 0.0:
				_sight = minf(1.0, _sight + delta * 2.5)
				var near := clampf(_gap() / _start_gap, 0.0, 1.0)
				if jack != null and jack.visible:
					var mark := _flat(RETICLE, Vector3(jack.global_position.x, 0.0, jack.global_position.z), lerpf(0.75, 2.3, sqrt(near)), 0.0, 0.0, Color("#3CDCFF"), 0.9 * _sight)
					mark.big_b = mark.big_a
					mark.turn = near * 9.0 + _clock * 0.25
					mark.life = 0.0001
	var glow := _flat(GLOW, under, 0.95, 0.95, 0.0, LOOKS[ident]["tint"], 0.55 * clampf(speed * 1.5, 0.35, 1.0) * (0.3 if spent else 1.0))
	glow.life = 0.0001


func _call_ghosts() -> void:
	if not _ghosts.is_empty():
		return
	for i in 3:
		var ghost := MeshInstance3D.new()
		ghost.visible = false
		ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mist := ShaderMaterial.new()
		mist.shader = GHOST
		mist.set_shader_parameter("show", [0.62, 0.36, 0.18][i])
		ghost.material_override = mist
		var skin := _skin_of(disc)
		if skin != null:
			ghost.mesh = skin.mesh
		add_child(ghost)
		_ghosts.append(ghost)


## Three fading copies run along behind, on the line it really took.
func _haunt(delta: float, speed: float) -> void:
	var skin := _skin_of(disc)
	if skin == null:
		return
	_been.append([skin.get_global_transform_interpolated(), _clock])
	while _been.size() > 2 and _clock - float(_been[0][1]) > 0.6:
		_been.pop_front()
	for i in _ghosts.size():
		var ghost: MeshInstance3D = _ghosts[i]
		ghost.mesh = skin.mesh
		var back := 0.16 * (i + 1)
		var spot = null
		for item in _been:
			if _clock - float(item[1]) >= back:
				spot = item[0]
			else:
				break
		ghost.visible = spot != null and speed > 0.55
		if spot != null:
			ghost.global_transform = spot
			ghost.material_override.set_shader_parameter("show", [0.62, 0.36, 0.18][i] * clampf(speed - 0.5, 0.0, 1.0))


# ---- Small pieces -----------------------------------------------------------

func _mote() -> int:
	return FLAKE if ident == "freeze" else EMBER


func _flame(at: Vector3, go: Vector3, size: float, life: float) -> void:
	var bit := _put(FIRE, FACE, at, size * 0.55, size * 1.35, life, Color("#FF9A1E"), Color("#D81E04"))
	bit.go = go
	bit.drag = 2.4
	bit.solid = 0.55
	bit.burn = true
	bit.heat = 1.25
	bit.turn = _rng.randf() * TAU
	bit.spin = _rng.randf_range(-1.6, 1.6)
	bit.fade_out = 0.25


func _cinder(at: Vector3) -> void:
	var bit := _put(EMBER, FACE, at, 0.07, 0.02, _rng.randf_range(0.4, 0.9), Color("#FFC850"), Color("#FF3A08"))
	bit.go = Vector3(_rng.randf_range(-0.7, 0.7), _rng.randf_range(0.5, 1.5), _rng.randf_range(0.0, 0.6))
	bit.fall = 1.4


func _smoke(at: Vector3, size: float, show: float) -> void:
	var bit := _put(SMOKE, FACE, at, size, size * 2.2, 1.0, Color(0.40, 0.36, 0.36))
	bit.go = Vector3(_rng.randf_range(-0.15, 0.15), 0.55, 0.0)
	bit.solid = 0.9
	bit.show = show
	bit.burn = true
	bit.heat = 0.3
	bit.turn = _rng.randf() * TAU


func _wisp(at: Vector3) -> void:
	var bit := _put(WISP, FACE, at + Vector3(_rng.randf_range(-0.16, 0.16), _rng.randf_range(-0.08, 0.14), 0.05), 0.34, 0.85, _rng.randf_range(0.7, 1.2), Color("#A468FF"), Color("#4A12B8"))
	bit.go = Vector3(_rng.randf_range(-0.25, 0.25), _rng.randf_range(0.2, 0.55), 0.0)
	bit.solid = 0.5
	bit.heat = 0.25
	bit.burn = true
	bit.fade_in = 0.2
	bit.turn = _rng.randf_range(-0.7, 0.7)
	bit.spin = _rng.randf_range(-0.8, 0.8)


func _flat(cell: int, at: Vector3, a: float, b: float, life: float, tint: Color, show: float) -> Bit:
	var bit := _put(cell, FLAT, Vector3(at.x, 0.030, at.z), a, b, life, tint)
	bit.show = show
	bit.fade_out = 0.6
	bit.solid = 0.12 if cell == GLOW else 0.45
	bit.heat = 0.25 if cell == GLOW else 1.0
	return bit


func _put(cell: int, mode: int, at: Vector3, a: float, b: float, life: float, tint: Color, tint_b := Color(0, 0, 0, 0)) -> Bit:
	var bit := Bit.new()
	bit.cell = cell
	bit.mode = mode
	bit.at = at
	bit.big_a = a
	bit.big_b = b
	bit.life = maxf(life, 0.0001)
	bit.tint = tint
	bit.tint_b = tint if tint_b.a <= 0.0 else tint_b
	if _bits.size() < MOST:
		_bits.append(bit)
	return bit


func _later(secs: float, job: Callable) -> void:
	_jobs.append([secs, job])


func _centre() -> Vector3:
	var at: Vector3 = disc.get_global_transform_interpolated().origin
	return at + Vector3(0.0, 0.18, 0.0)


func _gap() -> float:
	if jack == null or disc == null:
		return 1.0
	return Vector2(jack.global_position.x - disc.global_position.x, jack.global_position.z - disc.global_position.z).length()


static func _skin_of(body) -> MeshInstance3D:
	if body == null or body.get("_spin") == null:
		return null
	var holder: Node = body._spin.get_node_or_null("ClubBowl")
	if holder == null or holder.get_child_count() == 0:
		return null
	return holder.get_child(0) as MeshInstance3D


## How brightly this bowl burns.
static func tell(body, charge: float) -> void:
	var skin := _skin_of(body)
	if skin != null and skin.material_override is ShaderMaterial:
		skin.material_override.set_shader_parameter("charge", charge)
		skin.material_override.set_shader_parameter("hand", 1.0 if cos(skin.get_parent().rotation.y) < 0.0 else -1.0)


func _dress_trail() -> void:
	var look: Dictionary = LOOKS.get(ident, LOOKS["explode"])
	for key in ["tint", "core", "solid", "rough", "drift", "gain"]:
		_ribbon_mat.set_shader_parameter(key, look[key])


func _say(kind: String, db: float) -> void:
	if feel != null and feel.has_method("special"):
		feel.special(kind, db)


func _buzz(ms: int) -> void:
	if feel != null:
		feel._vibrate(ms)


func _shake(times: int) -> void:
	if rink != null:
		for i in times:
			rink.kick(1.0)


func _draw_path(delta: float) -> void:
	_lines.clear_surfaces()
	if _path.is_empty():
		return
	var look: Dictionary = LOOKS.get(ident, LOOKS["explode"])
	var life: float = look["life"]
	for item in _path:
		item[1] += delta
	while not _path.is_empty() and float(_path[0][1]) > life:
		_path.pop_front()
	var spots: Array = _path
	if _live and not _path.is_empty() and disc.get("_exploded") != true:
		var at := _centre()
		spots = _path.duplicate()
		spots.append([Vector3(at.x, 0.034, at.z), 0.0, _ran + 0.001])
	if spots.size() < 2:
		return
	_lines.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, _ribbon_mat)
	var side := Vector3.RIGHT
	for i in spots.size():
		var here: Vector3 = spots[i][0]
		var way: Vector3 = spots[mini(i + 1, spots.size() - 1)][0] - spots[maxi(i - 1, 0)][0]
		if way.length() > 0.0005:
			side = way.normalized().cross(Vector3.UP)
		var left := clampf(1.0 - float(spots[i][1]) / life, 0.0, 1.0)
		var wide: float = look["wide"] * (0.55 + 0.45 * left if ident != "freeze" else 1.0)
		for edge in [-1.0, 1.0]:
			_lines.surface_set_color(Color(1, 1, 1, left))
			_lines.surface_set_uv(Vector2(float(spots[i][2]), edge * 0.5 + 0.5))
			_lines.surface_add_vertex(here + side * wide * edge)
	_lines.surface_end()


func _draw_bits(delta: float) -> void:
	var eye := get_viewport().get_camera_3d()
	if eye == null:
		return
	var right := eye.global_basis.x
	var up := eye.global_basis.y
	var back := eye.global_basis.z
	var n := 0
	# What lies on the grass goes down first.
	for layer in 2:
		for bit in _bits:
			if (bit.mode == FLAT) != (layer == 0) or n >= MOST:
				continue
			bit.age += delta
			if bit.age < 0.0 or (bit.age >= bit.life and bit.life > 0.001):
				continue
			if bit.life < 0.001:
				bit.age = 0.0
			var t := bit.age / bit.life
			if bit.mode != FLAT:
				bit.go *= maxf(0.0, 1.0 - bit.drag * delta)
				bit.go.y -= bit.fall * delta
				bit.at += bit.go * delta
				if bit.at.y < 0.03 and bit.fall > 0.0:
					bit.at.y = 0.03
					bit.go *= Vector3(0.6, -0.3, 0.6)
			bit.turn += bit.spin * delta
			# Above zero it bursts out and settles. Below zero it gathers pace.
			var grow := 1.0 - pow(1.0 - t, bit.slow) if bit.slow > 0.0 else pow(t, -bit.slow)
			var size := lerpf(bit.big_a, bit.big_b, grow)
			var x := right
			var y := up
			var wide := size
			if bit.mode == FLAT:
				x = Vector3.RIGHT
				y = Vector3(0.0, bit.climb, -1.0)
			elif bit.mode == FLY:
				var fly := bit.go - back * bit.go.dot(back)
				if fly.length() > 0.00001:
					x = fly.normalized()
					y = back.cross(x)
				wide = -bit.long if bit.long < 0.0 else size * bit.long
			if bit.turn != 0.0 and bit.mode != FLY:
				var c := cos(bit.turn)
				var s := sin(bit.turn)
				var turned := x * c + y * s
				y = y * c - x * s
				x = turned
			x *= wide
			y *= size
			var show := bit.show
			if bit.fade_in > 0.0:
				show *= clampf(t / bit.fade_in, 0.0, 1.0)
			if bit.fade_out > 0.0:
				show *= clampf((1.0 - t) / bit.fade_out, 0.0, 1.0)
			var tint := bit.tint.lerp(bit.tint_b, t)
			var o := n * 20
			_buffer[o] = x.x
			_buffer[o + 1] = y.x
			_buffer[o + 2] = back.x
			_buffer[o + 3] = bit.at.x
			_buffer[o + 4] = x.y
			_buffer[o + 5] = y.y
			_buffer[o + 6] = back.y
			_buffer[o + 7] = bit.at.y
			_buffer[o + 8] = x.z
			_buffer[o + 9] = y.z
			_buffer[o + 10] = back.z
			_buffer[o + 11] = bit.at.z
			_buffer[o + 12] = tint.r
			_buffer[o + 13] = tint.g
			_buffer[o + 14] = tint.b
			_buffer[o + 15] = show
			_buffer[o + 16] = bit.cell
			_buffer[o + 17] = bit.solid
			_buffer[o + 18] = t if bit.burn else 0.0
			_buffer[o + 19] = bit.heat
			n += 1
	var many := _cloud.multimesh
	if n > 0:
		many.buffer = _buffer
	many.visible_instance_count = n
	# Marks that follow something are put down afresh every frame.
	var kept := 0
	for bit in _bits:
		if bit.life < 0.001 or bit.age >= bit.life:
			continue
		if bit.owner_id != 0 and not is_instance_id_valid(bit.owner_id):
			continue
		_bits[kept] = bit
		kept += 1
	_bits.resize(kept)
