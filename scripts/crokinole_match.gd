extends Node3D

signal goal_cleared
signal match_decided(you_won: bool)

## FlickDisc round board. Eight discs each, cream versus brown. Pull and
## the five bars stay. Legal shots, 20s, and the round score follow the
## posted rules.

const Metrics = preload("res://scripts/table_metrics.gd")
const LevelScript = preload("res://scripts/crokinole_levels.gd")
const ScoreScript = preload("res://scripts/crokinole_score.gd")
const BrainScript = preload("res://scripts/crokinole_brain.gd")
const PuckScript = preload("res://scripts/puck.gd")
const FeelScript = preload("res://scripts/feel.gd")
const TableScene := preload("res://scripts/premium/table_scene.gd")
const DashScript := preload("res://scripts/premium/aim_dash.gd")
const TableDisc := preload("res://scripts/premium/table_disc.gd")
## Down at the hole when a disc drops.
const CLOSE_EYE := Vector3(0.05, 0.72, 1.24)
const CLOSE_LOOK := Vector3(0.0, 0.10, -0.24)

var disc
var ui
var level_manager: Node
var score_manager: Node
var camera: Camera3D
var pucks_root: Node3D
var pucks: Array = []
var active_puck
var current_level_index := 0
var current_level: Dictionary
var discs_left := 0
var resolving := false
var match_you := 0
var match_them := 0
var end_applied := false
var last_award_you := 0
var last_award_them := 0
var match_target := 4
var start_level := 0
var goal := ""
var goal_sent := false
var match_reported := false
var player_tint := Color("#d4222a")
var feel
var _said_wait := 0.0
var table
var dash
var _rack: Array = []
var _rack_seat: Node3D
var _close_want := 0.0
var _kick := Vector3.ZERO
var _slow := 1.0
var gesture
var fan
var cue
var _cue_compare := false
var place_x := 0.0
var aim_lock := 0.0
var opponent_left := 0
var ai_turn := false
var _ai_token := 0
var end_number := 1
var shooting_puck
var required_hit := false
var required_inner := false
var shot_hit_opp := false
var shot_hit_speed := 0.0
var shot_struck: Array = []
var _test_hold_turns := false
var brain := BrainScript.new()
var _line_glow: MeshInstance3D
## The lens. It sits behind your disc, leans in as you pull, follows the
## shot, and stands back for their turn and the count.
var _eye := Vector3.ZERO
var _look := Vector3.ZERO
var _zoom := 44.0
var _view_yaw := 0.0
var _eye_set := false
var whole_board := false
## Where the first aim arrow sits along the cue path. The disc rim is at
## 0.10 of it, so this leaves about a disc of bare board in between.
const CUE_START := 0.34
## The same gap for the arrow of light, in table units from the disc centre.
const CUE_CLEAR := 0.125
const LENS := {
	"aim": {"back": 1.12, "up": 0.98, "fov": 50.0, "ahead": 0.66},
	"pull": {"back": 0.84, "up": 0.66, "fov": 50.0, "ahead": 0.66},
}
const PULL_BACK := 0.42
const AIM_CONE := 0.58
const CURSOR_SPAN := 0.09

func _ready() -> void:
	disc = get_node("Shooter")
	ui = get_node("UI")
	level_manager = LevelScript.new()
	score_manager = ScoreScript.new()
	add_child(level_manager)
	add_child(score_manager)
	pucks_root = Node3D.new()
	pucks_root.name = "Pucks"
	add_child(pucks_root)
	feel = FeelScript.new()
	feel.name = "Feel"
	add_child(feel)
	_setup_view()
	table = get_node("Board").get("table")
	feel.murmur(true)
	disc.aim_changed.connect(_on_disc_aim_changed)
	disc.bias_changed.connect(_on_disc_bias_changed)
	disc.shot_started.connect(_on_disc_shot_started)
	ui.reset_requested.connect(_on_reset_requested)
	ui.next_level_requested.connect(_on_next_level_requested)
	ui.board_view.connect(func(on: bool) -> void: whole_board = on)
	ui.bias_cycle_requested.connect(_on_bias_cycle_requested)
	_wire_shot()
	if OS.get_cmdline_user_args().has("--crokshot") or OS.get_cmdline_user_args().has("--kitshot"):
		get_tree().root.set_meta("flickdisc_kit", {
			"bowl_skin": "camo",
			"bowl_color": 6,
			"disc_skin": "camo",
			"disc_color": 0,
		})
	_load_level(start_level)
	if OS.get_cmdline_user_args().has("--cuetest"):
		call_deferred("_cuetest")
	elif OS.get_cmdline_user_args().has("--crokshot"):
		call_deferred("_crokshot")
	elif OS.get_cmdline_user_args().has("--crokrules"):
		call_deferred("_crokrules")


func _process(delta: float) -> void:
	if gesture != null:
		gesture.advance(delta)
	_live_view(delta)
	_move_lens(delta)
	_sync_fan()

func _setup_view() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#0B1028")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#FFEFE0")
	environment.ambient_light_energy = 0.62
	environment.sky = TableScene.mirror()
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	# The board's light is in its picture, so nothing here may bend it.
	environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	# Same last step as the lawn, set to change nothing. Some phones keep the
	# lawn's final picture on screen when the next game skips this step.
	environment.adjustment_enabled = true
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	preload("res://scripts/premium/pace.gd").watch(self)

	camera = Camera3D.new()
	camera.name = "Camera3D"
	camera.near = 0.04
	camera.far = 24.0
	camera.current = true
	add_child(camera)
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_frame_table()
	get_viewport().size_changed.connect(_frame_table)
	_line_glow = MeshInstance3D.new()
	_line_glow.mesh = _shooting_line()
	_line_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_line_glow)

	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-58.0, -32.0, 0.0)
	key.light_color = Color("#fff1de")
	key.light_energy = 0.85
	key.shadow_enabled = false
	add_child(key)


func _frame_table() -> void:
	_eye_set = false


## Where the whole board fits, on any phone.
func _board_eye(half: float, lift: float, look: Vector3) -> Vector3:
	var view := get_viewport().get_visible_rect().size
	var tall := tan(deg_to_rad(44.0 * 0.5))
	var wide := tall * view.x / maxf(view.y, 1.0)
	var back := maxf(half / wide, half * 1.6 / tall) + 0.45
	return look + Vector3(0.0, sin(deg_to_rad(lift)), cos(deg_to_rad(lift))) * back


## A shorter screen has less room above the card, so look a touch lower.
func _short_phone() -> float:
	var view := get_viewport().get_visible_rect().size
	return clampf((2.1 - view.y / maxf(view.x, 1.0)) * 0.42, 0.0, 0.16)


func _move_lens(delta: float) -> void:
	if camera == null:
		return
	var eye := Vector3.ZERO
	var look := Vector3.ZERO
	var fov := 44.0
	var pace := 4.2
	var phase := str(gesture.phase) if gesture != null else "busy"
	var mine: bool = active_puck != null and not ai_turn and not end_applied
	if _close_want > 0.5:
		eye = CLOSE_EYE
		look = CLOSE_LOOK
		fov = 46.0
		pace = 5.0
	elif end_applied or whole_board and not resolving:
		look = Vector3(0.0, 0.0, 0.34)
		eye = _board_eye(1.225, 61.0, look)
		_view_yaw = 0.0
		pace = 3.0 if end_applied else 6.0
	elif mine and not resolving:
		# Hold the angle while a finger slides the disc, or the board would
		# turn under it and run away.
		if phase != "slide" and phase != "pull":
			_view_yaw = lerp_angle(_view_yaw, place_x, 1.0 - exp(-delta * 7.0))
		var lens: Dictionary = LENS["pull" if phase == "pull" else "aim"]
		var tight := 0.0
		var pan := 0.0
		if phase == "pull":
			tight = float(gesture.direct_power) * 0.14
			pan = _pull_angle() * 0.40
			pace = 5.5
		var at := _rest_pos()
		var out := Vector3(sin(_view_yaw), 0.0, cos(_view_yaw))
		eye = at + out * (float(lens["back"]) - tight) + Vector3(0.0, float(lens["up"]) - tight * 0.6, 0.0)
		look = at + (-out).rotated(Vector3.UP, pan) * (float(lens["ahead"]) - _short_phone())
		fov = lens["fov"]
	elif mine and shooting_puck != null:
		# Up and over with the shot, down to where it is going to matter.
		var at: Vector3 = shooting_puck.global_position if not bool(shooting_puck.removed) and not bool(shooting_puck.sunk) else Vector3.ZERO
		var out := Vector3(sin(_view_yaw), 0.0, cos(_view_yaw))
		look = at.lerp(Vector3.ZERO, 0.55)
		eye = look + out * 1.75 + Vector3(0.0, 1.95, 0.0)
		fov = 48.0
		pace = 2.6
	else:
		# Their shot, watched from your chair.
		look = Vector3(0.0, 0.0, 0.05)
		eye = Vector3(0.0, 2.45, 2.75)
		fov = 46.0
		pace = 2.4
	if not _eye_set:
		_eye_set = true
		_eye = eye
		_look = look
		_zoom = fov
	var k := 1.0 - exp(-delta * pace)
	_eye = _eye.lerp(eye, k)
	_look = _look.lerp(look, k)
	_zoom = lerpf(_zoom, fov, k)
	camera.fov = _zoom
	# Close in, your spares would only peep round the card. It has the count.
	if not _rack.is_empty() and _rack_seat != null:
		_rack_seat.visible = _eye.y > 1.5
	camera.look_at_from_position(_eye + _kick, _look + _kick * 0.4, Vector3.UP)


## The pull, as an angle off the line to the hole. Small corrections turn
## the shot less than the finger does, so a thin aim can be held. A wide
## pull still reaches the sides.
func _pull_angle() -> float:
	var raw: float = atan2(-gesture.direct_aim.x, -gesture.direct_aim.z)
	return raw * lerpf(0.5, 1.0, clampf(absf(raw) / 0.85, 0.0, 1.0))


func _pull_aim() -> Vector3:
	return Vector3(0.0, 0.0, -1.0).rotated(Vector3.UP, _view_yaw + _pull_angle())


## Your quarter of the outer line, lit while it is your turn.
func _shooting_line() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var inner := Metrics.start_radius() - 0.012
	var outer := inner + 0.024
	for i in 40:
		var a := lerpf(-PI * 0.25, PI * 0.25, float(i) / 40.0)
		var b := lerpf(-PI * 0.25, PI * 0.25, float(i + 1) / 40.0)
		var q := [Vector3(sin(a) * inner, 0.004, cos(a) * inner), Vector3(sin(b) * inner, 0.004, cos(b) * inner), Vector3(sin(b) * outer, 0.004, cos(b) * outer), Vector3(sin(a) * outer, 0.004, cos(a) * outer)]
		for k in [0, 1, 2, 0, 2, 3]:
			tool.add_vertex(q[k])
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.97, 0.86, 0.75)
	tool.set_material(mat)
	return tool.commit()


## The hiss of whatever is moving quickest, and the knock dying away.
func _live_view(delta: float) -> void:
	_kick = _kick.lerp(Vector3.ZERO, 1.0 - exp(-11.0 * delta))
	feel.set_slide((_quickest() if resolving else 0.0) / Metrics.MAX_SPEED)


## A disc that is about to drop, or just miss, gets a held breath.
func _pace_now() -> float:
	for puck in pucks:
		if puck.removed or puck.sunk or puck.in_ditch or not puck.moving:
			continue
		var gap: float = puck.flat().length()
		var speed: float = Vector2(puck.velocity.x, puck.velocity.z).length()
		if gap < Metrics.HOLE_RADIUS * 3.2 and speed < 1.15 and speed > 0.06:
			return 0.36
	return 1.0


func _physics_process(delta: float) -> void:
	_said_wait = maxf(0.0, _said_wait - delta)
	if not resolving:
		return
	_slow = lerpf(_slow, _pace_now(), 0.35)
	var remaining := delta * _slow
	while remaining > 0.00001:
		var step := minf(1.0 / 120.0, remaining)
		_substep(step)
		remaining -= step
	if _all_stopped():
		resolving = false
		_on_table_settled()


## Speed of the fastest disc still on the wood.
func _quickest() -> float:
	var best := 0.0
	for puck in pucks:
		if puck.on_playing_surface() and puck.moving:
			best = maxf(best, puck.velocity.length())
	return best


func _substep(delta: float) -> void:
	for puck in pucks:
		if puck.removed or puck.sunk or not puck.moving:
			continue
		var drag: float = Metrics.DITCH_DRAG if bool(puck.in_ditch) else Metrics.SURFACE_DRAG
		puck.velocity = puck.velocity.move_toward(Vector3.ZERO, drag * delta)
		puck.position += puck.velocity * delta
		puck.spin(delta)
		_update_surface(puck)
		if Vector2(puck.velocity.x, puck.velocity.z).length() <= Metrics.STOP_SPEED:
			puck.velocity = Vector3.ZERO
			puck.stop_timer += delta
			if puck.stop_timer >= 0.08:
				puck.moving = false
				puck.shot_bias = 0.0
		else:
			puck.stop_timer = 0.0
	for _iteration in 4:
		_solve_pegs()
		_solve_pucks()
		_solve_rail()
	_solve_holes()

func _update_surface(puck) -> void:
	if puck.removed or puck.sunk:
		return
	var distance: float = puck.flat().length()
	if not puck.in_ditch and distance > Metrics.SURFACE_RADIUS - Metrics.DISC_RADIUS * 0.25:
		puck.enter_ditch()
		feel.board("drop", maxf(0.7, puck.velocity.length()))
		if puck == shooting_puck and ui != null:
			ui.slap("out")
	if puck.in_ditch:
		puck.position.y = Metrics.DITCH_Y
	else:
		puck.position.y = Metrics.DISC_CENTER_Y

func _solve_pegs() -> void:
	for puck in pucks:
		if puck.removed or puck.sunk or puck.in_ditch:
			continue
		var spot: Vector2 = puck.flat()
		for peg in Metrics.peg_positions():
			var peg_flat := Vector2(peg.x, peg.z)
			var offset := spot - peg_flat
			var distance := offset.length()
			var minimum := Metrics.DISC_RADIUS + Metrics.PEG_RADIUS
			if distance >= minimum or distance <= 0.0001:
				continue
			var normal := offset / distance
			spot = peg_flat + normal * minimum
			puck.set_flat(spot)
			var velocity := Vector2(puck.velocity.x, puck.velocity.z)
			var into := velocity.dot(normal)
			if into < 0.0:
				velocity -= normal * into * (1.0 + Metrics.PEG_RESTITUTION)
				puck.velocity = Vector3(velocity.x, 0.0, velocity.y)
				_hit(-into, "peg")
				puck.moving = true
				puck.stop_timer = 0.0

func _solve_pucks() -> void:
	for index in pucks.size():
		var first = pucks[index]
		if first.removed or first.sunk:
			continue
		for other_index in range(index + 1, pucks.size()):
			var second = pucks[other_index]
			if second.removed or second.sunk:
				continue
			if first.in_ditch != second.in_ditch:
				continue
			var delta: Vector2 = second.flat() - first.flat()
			var distance := delta.length()
			var minimum := Metrics.DISC_RADIUS * 2.0
			if distance >= minimum or distance <= 0.0001:
				continue
			var normal := delta / distance
			var overlap := minimum - distance
			first.set_flat(first.flat() - normal * overlap * 0.5)
			second.set_flat(second.flat() + normal * overlap * 0.5)
			var relative := Vector2(first.velocity.x - second.velocity.x, first.velocity.z - second.velocity.z)
			var approach := relative.dot(normal)
			if approach > 0.0:
				# Discs knocking together down in the ditch are out of play. That
				# is not a hit, and it does not take anything off.
				var live: bool = not bool(first.in_ditch)
				if live:
					_mark_struck(first)
					_mark_struck(second)
				var opposite: bool = live and bool(first.is_player) != bool(second.is_player)
				if opposite:
					shot_hit_opp = true
					shot_hit_speed = maxf(shot_hit_speed, approach)
				_hit(approach, "disc" if opposite else "own")
				var impulse := approach * (1.0 + Metrics.DISC_RESTITUTION) * 0.5
				first.velocity -= Vector3(normal.x, 0.0, normal.y) * impulse
				second.velocity += Vector3(normal.x, 0.0, normal.y) * impulse
				_graze(first, second, normal, impulse)
				first.moving = true
				second.moving = true
				first.stop_timer = 0.0
				second.stop_timer = 0.0

## Wood drags on wood, so a thin hit throws the struck disc off line a touch
## and leaves both of them turning.
func _graze(first, second, normal: Vector2, impulse: float) -> void:
	var along := Vector2(-normal.y, normal.x)
	var slip := Vector2(first.velocity.x - second.velocity.x, first.velocity.z - second.velocity.z).dot(along)
	slip += (float(first.whirl) + float(second.whirl)) * Metrics.DISC_RADIUS
	var drag := signf(slip) * minf(absf(slip) / 6.0, Metrics.GRAZE * impulse)
	first.velocity -= Vector3(along.x, 0.0, along.y) * drag
	second.velocity += Vector3(along.x, 0.0, along.y) * drag
	first.whirl -= drag * 2.0 / Metrics.DISC_RADIUS
	second.whirl -= drag * 2.0 / Metrics.DISC_RADIUS


func _solve_rail() -> void:
	var limit := Metrics.DITCH_OUTER - Metrics.DISC_RADIUS
	for puck in pucks:
		if puck.removed or puck.sunk:
			continue
		var spot: Vector2 = puck.flat()
		if puck.in_ditch and spot.length() < Metrics.SURFACE_RADIUS + Metrics.DISC_RADIUS and spot.length() > 0.0001:
			# The board stands proud of the ditch. Nothing rolls back under it.
			var out := spot.normalized()
			spot = spot.lerp(out * (Metrics.SURFACE_RADIUS + Metrics.DISC_RADIUS), 0.35)
			puck.set_flat(spot)
			var back := Vector2(puck.velocity.x, puck.velocity.z)
			var inward := back.dot(out)
			if inward < 0.0:
				back -= out * inward
				puck.velocity = Vector3(back.x, 0.0, back.y)
		if spot.length() <= limit or spot.length() <= 0.0001:
			continue
		var normal := spot.normalized()
		puck.set_flat(normal * limit)
		if not puck.in_ditch:
			puck.enter_ditch()
		var velocity := Vector2(puck.velocity.x, puck.velocity.z)
		var outward := velocity.dot(normal)
		if outward > 0.0:
			velocity -= normal * outward * (1.0 + Metrics.RAIL_RESTITUTION)
			if outward > 0.25:
				feel.board("rail", outward)
			puck.velocity = Vector3(velocity.x, 0.0, velocity.y)
			puck.moving = true
			puck.stop_timer = 0.0

func _solve_holes() -> void:
	for puck in pucks:
		if puck.removed or puck.sunk or puck.in_ditch:
			continue
		var speed: float = Vector2(puck.velocity.x, puck.velocity.z).length()
		# The cup is only a little wider than the disc, so the centre has to be over it.
		if puck.flat().length() <= Metrics.HOLE_CATCH and speed < Metrics.HOLE_SPEED:
			puck.sink_into_hole()
			feel.board("hole", 3.0)
			if table != null:
				table.twenty()
			if puck == shooting_puck and ui != null:
				ui.slap("hole")

func _all_stopped() -> bool:
	for puck in pucks:
		if puck.removed:
			continue
		if puck.moving and not puck.sunk:
			return false
	return true

func _side_total(player_side: bool) -> int:
	var total := 0
	for puck in pucks:
		if puck.removed:
			continue
		if bool(puck.is_player) != player_side:
			continue
		total += int(puck.ring_points())
	return total

func _side_items(player_side: bool) -> Array:
	var items: Array = []
	for puck in pucks:
		if puck.removed:
			continue
		if bool(puck.is_player) != player_side:
			continue
		var value: int = puck.ring_points()
		if value > 0:
			items.append(value)
	items.sort()
	items.reverse()
	return items

func _sum(items: Array) -> int:
	var total := 0
	for value in items:
		total += int(value)
	return total

func _pointer_hits_disc(screen_position: Vector2) -> bool:
	if active_puck == null or resolving or disc.shot_in_progress or camera == null:
		return false
	var disc_screen := camera.unproject_position(active_puck.global_position)
	var edge_screen := camera.unproject_position(active_puck.global_position + Vector3(Metrics.DISC_RADIUS * 2.8, 0.0, 0.0))
	var grab_radius := maxf(disc_screen.distance_to(edge_screen), 96.0)
	return disc_screen.distance_to(screen_position) <= grab_radius

func _board_point(screen_position: Vector2) -> Vector3:
	var origin := camera.project_ray_origin(screen_position)
	var direction := camera.project_ray_normal(screen_position)
	if absf(direction.y) < 0.00001:
		return active_puck.global_position if active_puck != null else Vector3.ZERO
	var distance := (0.0 - origin.y) / direction.y
	if distance < 0.0:
		return active_puck.global_position if active_puck != null else Vector3.ZERO
	return origin + direction * distance


func _wire_shot() -> void:
	var shot := preload("res://scripts/shot_gesture.gd").new()
	shot.name = "ShotGesture"
	shot.camera = camera
	shot.hit_test = _pointer_hits_disc
	shot.board_point = _board_point
	shot.slide_test = _on_shooting_line
	shot.place_at.connect(_on_place_at)
	shot.aim_set.connect(_on_aim_set)
	shot.kept_aim.connect(_on_aim_kept)
	shot.opened_take.connect(_on_take_opened)
	shot.cancelled_pull.connect(_on_pull_cancelled)
	shot.fired.connect(_on_shot_fired)
	add_child(shot)
	gesture = shot
	gesture.direct = true
	gesture.direct_runup = 0.16
	# Full weight on a shorter pull so the finger never runs off the phone.
	gesture.direct_pull_px = 168.0
	fan = preload("res://scripts/shot_fan.gd").new()
	fan.name = "ShotFan"
	ui.add_child(fan)
	cue = preload("res://scripts/aim_cue.gd").new()
	cue.name = "AimCue"
	cue.set_heads(3)
	cue.set_style(0)
	# Start well clear of the disc, with bare board between, so the
	# arrows never blend into it. Three arrows sit as a short pace cue;
	# four and five stretch further up the line.
	cue.set_path_start(CUE_START)
	cue.set_path_end(0.64)
	# Chevrons, table-sized. Lawn bars are metres; the round board
	# is not, so keep them at a locked board scale.
	cue.set_size_scale(0.34)
	add_child(cue)
	dash = DashScript.new()
	dash.name = "AimDash"
	add_child(dash)
	dash.on_wood()


func _on_place_at(spot: Vector3) -> void:
	var want := clampf(atan2(spot.x, maxf(spot.z, 0.02)), -PI * 0.25, PI * 0.25)
	if not _spot_free(_spot_on_arc(want, true), active_puck):
		return
	place_x = want
	_snap_disc()
	ui.show_sliding()


## A touch on your own line, clear of the disc, moves the disc there.
func _on_shooting_line(screen: Vector2) -> bool:
	if active_puck == null or resolving or bool(disc.shot_in_progress):
		return false
	var at := _board_point(screen)
	var flat := Vector2(at.x, at.z)
	if absf(flat.length() - Metrics.start_radius()) > 0.17 or absf(atan2(at.x, at.z)) > PI * 0.25 + 0.08:
		return false
	var here := camera.unproject_position(active_puck.global_position)
	var rim := camera.unproject_position(active_puck.global_position + camera.global_basis.x * Metrics.DISC_RADIUS)
	return here.distance_to(screen) > maxf(46.0, here.distance_to(rim) * 1.7)


func _on_aim_set(amount: float) -> void:
	aim_lock = amount
	ui.show_sliding()


func _on_aim_kept() -> void:
	ui.show_aim_ready()


func _on_take_opened() -> void:
	_snap_disc()
	ui.show_take()
	ui.show_power(0.0)
	if feel != null:
		feel.tap()


func _on_pull_cancelled() -> void:
	_snap_disc()
	ui.show_take()
	ui.show_power(0.0)


func _on_shot_fired(power: float, _needle: float) -> void:
	_snap_disc()
	if gesture != null and gesture.direct:
		disc.fire_at(_pull_aim(), power)
		return
	disc.fire_at(_aim_from(0.0), power)


func _snap_disc() -> void:
	if active_puck == null:
		return
	active_puck.set_flat(_spot_on_arc(place_x, true))
	active_puck.rotation.y = 0.0
	disc.global_position = active_puck.global_position
	if gesture != null:
		gesture.anchor = disc.global_position


func _spot_on_arc(angle: float, south: bool) -> Vector2:
	var r := Metrics.start_radius()
	var a := clampf(angle, -PI * 0.25, PI * 0.25)
	if south:
		return Vector2(sin(a) * r, cos(a) * r)
	return Vector2(sin(a) * r, -cos(a) * r)


func _rest_flat() -> Vector2:
	return _spot_on_arc(place_x, true)


func _rest_pos() -> Vector3:
	var at := _rest_flat()
	return Vector3(at.x, 0.02, at.y)


func _pull_flat(_power: float) -> Vector2:
	# Power is colour on the five bars. The disc stays on the start arc.
	return _rest_flat()


func _aim_from(needle: float) -> Vector3:
	var at := _spot_on_arc(place_x, true)
	var toward := Vector2(-at.x, -at.y)
	if toward.length() < 0.001:
		toward = Vector2(0.0, -1.0)
	var base := Vector3(toward.x, 0.0, toward.y).normalized()
	var turn := aim_lock * AIM_CONE + needle * CURSOR_SPAN
	return base.rotated(Vector3.UP, -turn)


func _facing(origin: Vector3, aim: Vector3) -> float:
	if camera == null:
		return -PI * 0.5
	var from := camera.unproject_position(origin)
	var toward := camera.unproject_position(origin + aim * 0.45)
	var delta := toward - from
	if delta.length() < 3.0:
		return -PI * 0.5
	return delta.angle()


func _sync_fan() -> void:
	if gesture == null or fan == null or camera == null:
		return
	if _cue_compare:
		return
	if gesture.direct:
		_sync_direct()
		return
	var placed := _rest_pos()
	gesture.anchor = placed
	var phase := str(gesture.phase)
	var live: bool = active_puck != null and not resolving and not bool(disc.shot_in_progress) and phase != "busy"
	var pulling: bool = phase == "pull"
	var power: float = gesture.read_power() if pulling else 0.0
	if live:
		active_puck.set_flat(_pull_flat(power))
		active_puck.rotation.y = 0.0
		disc.global_position = active_puck.global_position
		if pulling:
			ui.show_aiming(power)
			ui.show_power(power)
			if feel != null:
				feel.aim(power)
		else:
			ui.show_power(0.0)
	var live_pos: Vector3 = placed
	if active_puck != null:
		live_pos = active_puck.global_position
	var cursor_at := camera.unproject_position(live_pos + Vector3(0.0, 0.06, 0.0))
	fan.present(cursor_at, power, 0.0, false, -PI * 0.5, 80.0)
	_paint_cue(live, pulling, power, _aim_from(0.0))
	fan.set_dots(PackedVector2Array(), false)
	fan.set_line(Vector2.ZERO, Vector2.ZERO, false)
	fan.set_aim(Vector2.ZERO, Vector2.ZERO, false)
	fan.set_disc(cursor_at, false)


func _sync_direct() -> void:
	var placed := _rest_pos()
	gesture.anchor = placed
	var phase := str(gesture.phase)
	var live: bool = active_puck != null and not resolving and not bool(disc.shot_in_progress) and phase != "busy"
	var pulling: bool = live and phase == "pull"
	var power: float = gesture.direct_power if pulling else 0.0
	if live:
		if pulling:
			# Stay on the start arc in the middle of the south quadrant.
			# Pull only aims and colours the pace arrows; it must not drag
			# the disc into the ditch.
			active_puck.set_flat(_rest_flat())
			active_puck.rotation.y = 0.0
			disc.global_position = active_puck.global_position
			ui.show_aiming(power)
			ui.show_power(power)
			if feel != null:
				feel.aim(power)
		else:
			active_puck.set_flat(_rest_flat())
			active_puck.rotation.y = 0.0
			disc.global_position = active_puck.global_position
			ui.show_power(0.0)
	if _line_glow != null:
		_line_glow.visible = live and not pulling
	disc.held = pulling or not live
	var live_pos: Vector3 = placed
	if active_puck != null:
		live_pos = active_puck.global_position
	var cursor_at := camera.unproject_position(live_pos + Vector3(0.0, 0.06, 0.0))
	fan.present(cursor_at, power, 0.0, false, -PI * 0.5, 80.0)
	var aim: Vector3 = _pull_aim() if pulling else _aim_from(0.0)
	_paint_cue(live, pulling, power, aim)
	fan.set_dots(PackedVector2Array(), false)
	fan.set_line(Vector2.ZERO, Vector2.ZERO, false)
	fan.set_aim(Vector2.ZERO, Vector2.ZERO, false)
	fan.set_disc(cursor_at, false)


func _pace_heads(power: float) -> int:
	# Three arrows is the starting pace. Four then five as the pull
	# asks for a faster shot.
	if power >= 0.76:
		return 5
	if power >= 0.46:
		return 4
	return 3


func _layout_pace_cue(heads: int) -> void:
	if cue == null:
		return
	cue.set_heads(heads)
	cue.set_path_start(CUE_START)
	if heads <= 3:
		cue.set_path_end(0.64)
	elif heads == 4:
		cue.set_path_end(0.82)
	else:
		cue.set_path_end(0.98)


func _paint_cue(live: bool, pulling: bool, power: float, aim: Vector3) -> void:
	if cue == null:
		return
	if not live:
		cue.clear()
		dash.clear()
		return
	cue.clear()
	# Pearls up the line, starting clear of the disc. They fade out before
	# they could say where the shot ends.
	var from := _rest_pos()
	from.y = 0.0
	var toward := Vector3(aim.x, 0.0, aim.z).normalized()
	var reach := _open_run(from, toward, 0.70 if pulling else 0.36)
	dash.lay(PackedVector3Array([from, from + toward * 0.72]), CUE_CLEAR, reach, 0.0125, 0.078, 0.004, 0.70)


## How far the pearls may go before a disc or a peg stands in the way.
func _open_run(from: Vector3, toward: Vector3, most: float) -> float:
	var start := Vector2(from.x, from.z)
	var along := Vector2(toward.x, toward.z)
	var reach := most
	for puck in pucks:
		if puck == active_puck or not puck.on_playing_surface():
			continue
		reach = _stop_at(puck.flat() - start, along, Metrics.DISC_RADIUS + 0.014, reach)
	for peg in Metrics.peg_positions():
		reach = _stop_at(Vector2(peg.x, peg.z) - start, along, Metrics.PEG_RADIUS + 0.016, reach)
	return reach


func _stop_at(gap: Vector2, along: Vector2, wide: float, reach: float) -> float:
	var ahead := gap.dot(along)
	var off := absf(gap.cross(along))
	if ahead <= 0.0 or off >= wide:
		return reach
	return minf(reach, ahead - sqrt(wide * wide - off * off))


func _clear_pucks() -> void:
	if gesture != null:
		gesture.busy()
	for puck in pucks:
		puck.queue_free()
	pucks.clear()
	active_puck = null
	disc.bind_puck(null)

func _spawn_puck(player_disc: bool, spot: Vector2):
	var puck = PuckScript.new()
	var tint_color := Metrics.YOU_TINT if player_disc else Metrics.THEM_TINT
	var kit_index := 0
	for other in pucks:
		if bool(other.is_player) == player_disc:
			kit_index += 1
	puck.setup(player_disc, tint_color, kit_index)
	puck.set_flat(spot)
	puck.add_to_group("crokinole_puck")
	pucks_root.add_child(puck)
	puck.reset_physics_interpolation()
	pucks.append(puck)
	return puck

func _spot_free(spot: Vector2, except = null) -> bool:
	if spot.length() > Metrics.start_radius() + 0.004:
		return false
	for peg in Metrics.peg_positions():
		if spot.distance_to(Vector2(peg.x, peg.z)) < Metrics.PEG_RADIUS + Metrics.DISC_RADIUS + 0.02:
			return false
	for puck in pucks:
		if puck == except or puck.removed or puck.sunk or puck.in_ditch:
			continue
		if spot.distance_to(puck.flat()) < Metrics.DISC_RADIUS * 2.05:
			return false
	return true

func _start_spot() -> Vector2:
	var angles := [0.0, 0.12, -0.12, 0.22, -0.22, 0.35, -0.35]
	for angle in angles:
		var candidate := _spot_on_arc(float(angle), true)
		if _spot_free(candidate):
			return candidate
	return _spot_on_arc(0.0, true)

func _begin_ready() -> void:
	place_x = 0.0
	aim_lock = 0.0
	_snap_disc()
	if gesture != null:
		gesture.arm()
		var at := _spot_on_arc(place_x, true)
		gesture.anchor = Vector3(at.x, 0.02, at.y)
	ui.show_touch(end_number, discs_left, _side_total(true), _side_total(false), match_you, match_them, opponent_left, _rule_prompt(false))


func _arm_next_disc(_announce := true) -> void:
	if discs_left <= 0:
		if gesture != null:
			gesture.busy()
		active_puck = null
		disc.bind_puck(null)
		return
	active_puck = _spawn_puck(true, _spot_on_arc(0.0, true))
	disc.bind_puck(active_puck)
	_show_board()
	_begin_ready()

func _load_level(level_index: int) -> void:
	var clamped := clampi(level_index, 0, level_manager.get_level_count() - 1)
	if end_applied:
		match_you = maxi(0, match_you - last_award_you)
		match_them = maxi(0, match_them - last_award_them)
	current_level_index = clamped
	current_level = level_manager.get_level(current_level_index)
	_start_round()

func _start_round() -> void:
	resolving = false
	end_applied = false
	last_award_you = 0
	last_award_them = 0
	_ai_token += 1
	ai_turn = false
	shooting_puck = null
	discs_left = Metrics.DISCS_PER_PLAYER
	opponent_left = Metrics.DISCS_PER_PLAYER
	_clear_pucks()
	# The first shot swaps sides every round, so the last disc does too.
	if end_number % 2 == 1:
		_arm_next_disc()
	else:
		_show_board()
		_begin_opponent_shot()

func _on_disc_aim_changed(_direction: Vector3, power_ratio: float) -> void:
	if gesture == null or str(gesture.phase) != "pull":
		return
	if feel != null:
		feel.aim(power_ratio)
	if power_ratio > 0.0:
		ui.show_aiming(power_ratio)
		ui.show_power(power_ratio)

func _on_disc_bias_changed(bias_ratio: float) -> void:
	ui.show_bias(bias_ratio)
	if disc.is_aiming:
		ui.show_aiming(disc.power_ratio)

func _on_bias_cycle_requested() -> void:
	pass

func _on_disc_shot_started() -> void:
	if gesture != null:
		gesture.busy()
	discs_left -= 1
	_begin_shot_rules(active_puck)
	resolving = true
	_flick_feel(disc.power_ratio)
	ui.show_power(0.0)
	ui.show_in_motion()
	_show_board()

func _on_table_settled() -> void:
	disc.mark_shot_finished()
	var foul := _apply_shot_rules()
	_clear_outer_line()
	var shot_points := 0
	var sunk := false
	var ditched := false
	if shooting_puck != null:
		shot_points = int(shooting_puck.ring_points())
		sunk = bool(shooting_puck.sunk) and foul == ""
		ditched = bool(shooting_puck.in_ditch) or bool(shooting_puck.removed)
	if feel != null:
		feel.settled(0.2 if sunk or shot_points >= 15 else 2.5)
	ui.show_landed(shot_points, sunk, ditched, foul)
	_show_board()
	_check_shot_goal()
	_crowd_says(shot_points, sunk, ditched, foul)
	if sunk and not _test_hold_turns:
		var token := _ai_token
		# That disc is spent. Nothing can fire it again while we watch.
		active_puck = null
		disc.bind_puck(null)
		await _show_twenty()
		if not is_inside_tree() or token != _ai_token:
			return
	# Lifted off once the hole has had its moment. A struck disc that dropped
	# on a legal shot is kept as well.
	if foul == "":
		_park_twenties()
	if _test_hold_turns:
		return
	if ai_turn:
		ai_turn = false
		if discs_left > 0:
			_arm_next_disc(false)
		else:
			_present_end()
			active_puck = null
			disc.bind_puck(null)
		return
	active_puck = null
	disc.bind_puck(null)
	if opponent_left > 0:
		_begin_opponent_shot()
		return
	if discs_left > 0:
		_arm_next_disc(false)
	else:
		_present_end()


func _crowd_says(shot_points: int, sunk: bool, ditched: bool, foul: String) -> void:
	if feel == null or table == null:
		return
	var yours: bool = shooting_puck != null and bool(shooting_puck.is_player)
	if sunk:
		feel.swell(1.0 if yours else 0.6)
	elif foul != "" or ditched:
		if yours:
			feel.crowd.play("ooh")
	elif shot_points >= 15:
		table.react(0.55 if yours else 0.25)
		feel.swell(0.5 if yours else 0.25)


## Down to the hole for a moment, then back to your seat.
func _show_twenty() -> void:
	var token := _ai_token
	_close_want = 1.0
	if gesture != null:
		gesture.busy()
	ui.shout_twenty(shooting_puck != null and bool(shooting_puck.is_player))
	await get_tree().create_timer(1.75).timeout
	_close_want = 0.0
	if token == _ai_token and is_inside_tree():
		await get_tree().create_timer(0.45).timeout


## A disc left touching the outer line is out. It goes in the ditch before
## the next shot, so it cannot block or be the disc you have to hit.
func _clear_outer_line() -> void:
	for puck in pucks:
		if not puck.on_playing_surface() or not bool(puck.played):
			continue
		if Metrics.on_outer_line(puck.flat().length()):
			puck.in_ditch = true
			puck.carry_to(_ditch_spot(puck))
			feel.board("drop", 0.9)


## The nearest clear place in the ditch.
func _ditch_spot(puck) -> Vector2:
	var base: float = puck.flat().angle() if puck.flat().length() > 0.05 else (PI * 0.5 if bool(puck.is_player) else -PI * 0.5)
	var r := (Metrics.SURFACE_RADIUS + Metrics.DITCH_OUTER) * 0.5
	for i in 40:
		var turn := ceilf(float(i) * 0.5) * 0.11 * (1.0 if i % 2 == 0 else -1.0)
		var spot := Vector2.from_angle(base + turn) * r
		var clear := true
		for other in pucks:
			if other != puck and (bool(other.in_ditch) or bool(other.removed)) and other.flat().distance_to(spot) < Metrics.DISC_RADIUS * 2.0:
				clear = false
		if clear:
			return spot
	return Vector2.from_angle(base) * r


func _begin_opponent_shot() -> void:
	_ai_token += 1
	var token := _ai_token
	ai_turn = true
	if gesture != null:
		gesture.busy()
	ui.show_opponent()
	await get_tree().create_timer(0.45).timeout
	if token != _ai_token or not is_inside_tree():
		return
	var plan: Dictionary = await _ai_plan()
	if token != _ai_token or not is_inside_tree():
		return
	opponent_left = maxi(0, opponent_left - 1)
	# Set the disc down where it will play from, let you see it, then flick.
	var puck = _spawn_puck(false, plan["from"])
	_show_board()
	await get_tree().create_timer(0.35).timeout
	if token != _ai_token or not is_inside_tree():
		return
	puck.velocity = Vector3(plan["aim"].x, 0.0, plan["aim"].y) * Metrics.launch_speed(plan["power"])
	puck.moving = true
	puck.played = true
	puck.shot_bias = 0.0
	puck.stop_timer = 0.0
	_begin_shot_rules(puck)
	resolving = true
	_flick_feel(plan["power"])
	_show_board()


## Look over the table, a few shots a frame, and play the best of them with
## a wobble that suits the level.
func _ai_plan() -> Dictionary:
	var skill: Dictionary = BrainScript.SKILL[0 if start_level <= 0 else (2 if start_level >= 4 else 1)]
	var spots: Array[Vector2] = []
	var mine: Array[bool] = []
	for puck in pucks:
		if puck.on_playing_surface() and bool(puck.played):
			spots.append(puck.flat())
			mine.append(not bool(puck.is_player))
	brain.set_table(spots, mine)
	var starts: Array[Vector2] = []
	for angle in [0.0, 0.38, -0.38, 0.72, -0.72]:
		var at := _spot_on_arc(angle + randf_range(-0.10, 0.10), false)
		if _spot_free(at):
			starts.append(at)
	if starts.is_empty():
		starts.append(_spot_on_arc(0.0, false))
	var looks := brain.options(starts, int(skill["looks"]))
	var best: Array = looks[0]
	var best_score := -INF
	for i in looks.size():
		var score := brain.weigh(looks[i][0], looks[i][2], looks[i][1]) + randf() * 0.5
		if score > best_score:
			best_score = score
			best = looks[i]
		if i % 3 == 2 and not _test_hold_turns:
			await get_tree().process_frame
			if not is_inside_tree():
				break
	var wobble := 0.0 if _test_hold_turns else 1.0
	var aim: Vector2 = (best[2] - best[0]).normalized().rotated(randfn(0.0, float(skill["aim"]) * 0.7) * wobble)
	return {"from": best[0], "aim": aim, "power": clampf(best[1] + randfn(0.0, float(skill["power"])) * wobble, 0.2, 1.0), "target": best[2], "score": best_score}

func _surface_pucks(player_side: bool, except = null) -> Array:
	var found: Array = []
	for puck in pucks:
		if puck == except or puck.removed:
			continue
		if bool(puck.is_player) != player_side:
			continue
		if not puck.on_playing_surface():
			continue
		found.append(puck)
	return found

func _mark_struck(puck) -> void:
	if puck == null or puck in shot_struck:
		return
	shot_struck.append(puck)


func _begin_shot_rules(puck) -> void:
	shooting_puck = puck
	shot_hit_opp = false
	shot_hit_speed = 0.0
	shot_struck.clear()
	required_hit = false
	required_inner = false
	if puck != null:
		puck.played = true
		puck.mark_start()
		var foes := _surface_pucks(not bool(puck.is_player), puck)
		required_hit = foes.size() > 0
		required_inner = foes.size() == 0
	for other in pucks:
		other.mark_start()
	if ui != null:
		ui.reset_callouts()

func _shot_touched_opponent() -> bool:
	if shot_hit_opp:
		return true
	if shooting_puck == null:
		return false
	for puck in pucks:
		# A disc shoved about in the ditch is out of play. That is no hit.
		if puck == shooting_puck or puck.removed or puck.in_ditch:
			continue
		if bool(puck.is_player) == bool(shooting_puck.is_player):
			continue
		if puck in shot_struck:
			return true
		if puck.displaced_from_start() > Metrics.MOVE_THRESHOLD:
			return true
	return false

func _apply_shot_rules() -> String:
	if shooting_puck == null:
		return ""
	if required_inner and not _inner_satisfied():
		_take_off_struck()
		if ui != null:
			ui.slap("foul")
		return "not_inner"
	if required_hit and not _shot_touched_opponent():
		_take_off_struck()
		if ui != null:
			ui.slap("foul")
		return "no_hit"
	return ""


func _inner_satisfied() -> bool:
	if shooting_puck != null and shooting_puck.in_15_or_20():
		return true
	for puck in shot_struck:
		if puck != null and puck.in_15_or_20():
			return true
	return false


func _take_off_struck() -> void:
	if shooting_puck != null:
		shooting_puck.take_off()
		shooting_puck.carry_to(_ditch_spot(shooting_puck))
	for puck in shot_struck:
		if puck == null or puck == shooting_puck:
			continue
		puck.take_off()
		puck.carry_to(_ditch_spot(puck))


func _park_twenties() -> void:
	var you_n := 0
	var them_n := 0
	for puck in pucks:
		if puck == null or not bool(puck.sunk) or bool(puck.removed):
			continue
		if bool(puck.is_player):
			puck.park_twenty(you_n)
			you_n += 1
		else:
			puck.park_twenty(them_n)
			them_n += 1


func _rule_prompt(for_opponent: bool) -> String:
	var foes := _surface_pucks(for_opponent)
	if foes.size() > 0:
		return "THEIR DISC IS ON  ·  YOU MUST HIT IT"
	return "BOARD CLEAR  ·  REACH 15 OR THE 20"

func _show_board() -> void:
	_fill_rack()
	ui.show_match_status(end_number, discs_left, _side_total(true), _side_total(false), match_you, match_them, opponent_left)

## The discs you have not played yet, waiting along the rail in front of you.
func _fill_rack() -> void:
	if table == null:
		return
	if _rack.is_empty():
		var rail := (Metrics.DITCH_OUTER + 17.1 * Metrics.INCH) * 0.5
		_rack_seat = Node3D.new()
		table.add_child(_rack_seat)
		for yours in [true, false]:
			var line: Array = []
			for i in Metrics.DISCS_PER_PLAYER - 1:
				var spare = TableDisc.new()
				if yours:
					_rack_seat.add_child(spare)
				else:
					table.add_child(spare)
				spare.dress(yours, FlickKit.from_meta(get_tree()))
				spare.position = Vector3((float(i) - 3.0) * Metrics.DISC_RADIUS * 2.2, 0.079 + Metrics.DISC_CENTER_Y, rail if yours else -rail)
				line.append(spare)
			_rack.append(line)
	var waiting: int = discs_left - (1 if active_puck != null and not resolving else 0)
	for i in _rack[0].size():
		_rack[0][i].visible = i < waiting
	for i in _rack[1].size():
		_rack[1][i].visible = i < opponent_left


func _present_end() -> void:
	var you_items := _side_items(true)
	var them_items := _side_items(false)
	var you := _sum(you_items)
	var them := _sum(them_items)
	var award_you := 0
	var award_them := 0
	if you > them:
		award_you = 2
	elif them > you:
		award_them = 2
	else:
		award_you = 1
		award_them = 1
	if not end_applied:
		match_you += award_you
		match_them += award_them
		last_award_you = award_you
		last_award_them = award_them
		end_applied = true
	var has_next := _has_next()
	if feel != null:
		feel.settled(0.4)
	ui.show_end_overview(end_number, "CROCK & HOLE", you_items, them_items, award_you, award_them, match_you, match_them, Metrics.ROUNDS_PER_GAME, has_next)
	_show_board()
	_check_shot_goal()
	_check_match_winner()

func _flick_feel(power: float) -> void:
	feel.board("flick", 1.0 + power * 3.0)


func _hit(speed: float, kind: String = "disc") -> void:
	feel.board("peg" if kind == "peg" else "click", speed)
	if kind != "peg":
		if speed > 1.1:
			var hard := clampf((speed - 1.1) / 2.6, 0.0, 1.0)
			_kick += Vector3(randf_range(-1.0, 1.0), randf_range(-0.6, 0.6), -1.2) * 0.012 * (0.35 + hard)
		if table != null and speed > 1.6:
			table.react(0.30)
		if speed > 2.8 and _said_wait <= 0.0:
			_said_wait = 0.5
			feel.rib("knock", true)
	if ui == null:
		return
	if kind == "peg":
		ui.slap("peg")
	elif kind == "disc":
		ui.slap("disc", speed)


func _check_shot_goal() -> void:
	if goal_sent or (goal != "hole" and goal != "fifteen"):
		return
	for puck in pucks:
		if not bool(puck.is_player):
			continue
		var met := false
		if goal == "hole" and bool(puck.sunk):
			met = true
		elif goal == "fifteen" and int(puck.ring_points()) >= 15:
			met = true
		if met:
			goal_sent = true
			goal_cleared.emit()
			return


## Four rounds make a game. Level after four, another round settles it.
func _has_next() -> bool:
	return end_number < Metrics.ROUNDS_PER_GAME or match_you == match_them


func _check_match_winner() -> void:
	if _has_next():
		return
	if match_reported:
		return
	match_reported = true
	match_decided.emit(match_you > match_them)


func _on_reset_requested() -> void:
	_load_level(current_level_index)

func _on_next_level_requested() -> void:
	if not _has_next():
		match_you = 0
		match_them = 0
		match_reported = false
		end_number = 1
	else:
		end_number += 1
	end_applied = false
	last_award_you = 0
	last_award_them = 0
	_start_round()


func _crokshot() -> void:
	DisplayServer.window_set_size(Vector2i(1080, 2400))
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	await _dump_cue_shot("crok_lounge")
	if active_puck == null:
		_arm_next_disc()
	_snap_disc()
	await RenderingServer.frame_post_draw
	if camera != null and active_puck != null:
		var disc_y := camera.unproject_position(active_puck.global_position).y
		var view_h := get_viewport().get_visible_rect().size.y
		print("CROKSHOT disc_y=%.1f view=%.0f room=%.1f" % [disc_y, view_h, view_h - disc_y])
	await _dump_cue_shot("crok_hole_open")
	for step in [
		{"power": 0.28, "file": "crok_pace_3"},
		{"power": 0.58, "file": "crok_pace_4"},
		{"power": 0.92, "file": "crok_pull_room"},
	]:
		var power: float = step["power"]
		if gesture != null and active_puck != null:
			gesture.direct = true
			gesture.anchor = active_puck.global_position
			gesture.direct_aim = Vector3(0.0, 0.0, -1.0)
			gesture.direct_power = power
			gesture.direct_hold = active_puck.global_position
			gesture._raw_aim = Vector3(0.0, 0.0, -1.0)
			gesture._raw_power = power
			gesture._raw_hold = active_puck.global_position
			gesture.phase = "pull"
		_snap_disc()
		disc.preview_take(Vector3(0.0, 0.0, -1.0), power)
		if cue != null:
			_layout_pace_cue(_pace_heads(power))
			cue.present(disc.cue_points(power), power)
		ui.show_power(power)
		ui.show_aiming(power)
		await get_tree().process_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		await _dump_cue_shot(str(step["file"]))
	_test_hold_turns = true
	if gesture != null:
		gesture.busy()
	_snap_disc()
	disc.fire_at(Vector3(0.0, 0.0, -1.0), 0.56)
	var waited := 0.0
	while waited < 2.4:
		await get_tree().process_frame
		waited += get_process_delta_time()
		if shooting_puck != null and bool(shooting_puck.sunk):
			break
	await RenderingServer.frame_post_draw
	await _dump_cue_shot("crok_hole_drop")
	var dropped: bool = shooting_puck != null and bool(shooting_puck.sunk)
	print("CROKSHOT hole_drop=%s" % dropped)
	print("CROKSHOT done")
	get_tree().quit(0)


func _crokrules() -> void:
	_test_hold_turns = true
	await get_tree().process_frame
	await get_tree().process_frame
	if active_puck == null:
		_arm_next_disc()
	ui.status_label.text = _rule_prompt(false)
	if ui != null:
		ui.show_rules(true)
	_show_board()
	await RenderingServer.frame_post_draw
	await _dump_cue_shot("crok_rules")
	if ui != null:
		ui.show_rules(false)
	_show_board()
	await RenderingServer.frame_post_draw
	await _dump_cue_shot("crok_board_clear")
	var foe = _spawn_puck(false, Vector2(0.62, 0.18))
	foe.played = true
	foe.mark_start()
	_begin_ready()
	print("RULETEST start required_hit=%s required_inner=%s foes=%d" % [true, false, _surface_pucks(false, active_puck).size()])
	_snap_disc()
	disc.fire_at(Vector3(0.0, 0.0, -1.0), 0.62)
	await _wait_settled(8.0)
	var miss_off: bool = active_puck != null and bool(active_puck.removed)
	print("RULETEST miss_removed=%s hit=%s foul_expected=true foe_live=%s" % [miss_off, shot_hit_opp, foe.on_playing_surface()])
	await get_tree().create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	await _dump_cue_shot("crok_no_hit")
	end_applied = false
	_start_round()
	await get_tree().process_frame
	if active_puck == null:
		_arm_next_disc()
	var target_foe = _spawn_puck(false, Vector2(0.0, 0.22))
	target_foe.played = true
	_begin_ready()
	_snap_disc()
	disc.fire_at(Vector3(0.0, 0.0, -1.0), 0.78)
	await get_tree().create_timer(0.42).timeout
	await RenderingServer.frame_post_draw
	await _dump_cue_shot("crok_hit")
	await _wait_settled(8.0)
	var hit_ok: bool = shot_hit_opp
	var stayed: bool = active_puck != null and not bool(active_puck.removed)
	print("RULETEST hit=%s stayed=%s" % [hit_ok, stayed])
	end_applied = false
	_start_round()
	await get_tree().process_frame
	if active_puck == null:
		_arm_next_disc()
	active_puck.played = true
	active_puck.set_flat(Vector2(0.55, 0.38))
	var plan: Dictionary = await _ai_plan()
	var target: Vector2 = plan["target"]
	print("RULETEST ai_target_x=%.3f ai_power=%.2f toward_player=%s" % [target.x, plan["power"], target.x > 0.2])
	ui.slap("disc", 2.4)
	ui.status_label.text = "THEIR DISC IS ON  ·  YOU MUST HIT IT"
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	await _dump_cue_shot("crok_callout_bighit")
	await get_tree().create_timer(0.8).timeout
	print("RULETEST done miss_ok=%s hit_ok=%s ai_ok=%s" % [miss_off, hit_ok, target.x > 0.2])
	get_tree().quit(0)


func _wait_settled(timeout: float = 8.0) -> void:
	var elapsed := 0.0
	while elapsed < timeout:
		if not resolving and _all_stopped():
			return
		await get_tree().process_frame
		elapsed += get_process_delta_time()
	if resolving:
		resolving = false
		_on_table_settled()


func _cuetest() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	_cue_compare = true
	if gesture != null:
		gesture.busy()
	if active_puck == null:
		_arm_next_disc()
	_snap_disc()
	ui.status_label.text = ""
	var steps := [
		{"power": 0.18, "aim": Vector3(0.0, 0.0, -1.0), "file": "crok_blocks_light", "title": "CROCK & HOLE  ·  LIGHT  ·  STRAIGHT"},
		{"power": 0.52, "aim": Vector3(0.12, 0.0, -1.0), "file": "crok_blocks_mid", "title": "CROCK & HOLE  ·  MID  ·  STRAIGHT"},
		{"power": 0.94, "aim": Vector3(0.0, 0.0, -1.0), "file": "crok_blocks_ahead", "title": "CROCK & HOLE  ·  FULL  ·  STRAIGHT"},
		{"power": 0.94, "aim": Vector3(-0.18, 0.0, -1.0), "file": "crok_blocks_left", "title": "CROCK & HOLE  ·  FULL  ·  AIM LEFT"},
	]
	for step in steps:
		var aim: Vector3 = step["aim"]
		var power: float = float(step["power"])
		disc.preview_take(aim.normalized(), power)
		if cue != null:
			_layout_pace_cue(_pace_heads(power))
			cue.present(disc.cue_points(power), power)
		ui.status_label.text = str(step["title"])
		await get_tree().create_timer(1.4).timeout
		await _dump_cue_shot(str(step["file"]))
		await get_tree().create_timer(0.6).timeout
	print("CROK CUETEST done")
	get_tree().quit(0)


func _dump_cue_shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var tex: Texture2D = get_viewport().get_texture()
	if tex == null:
		return
	var img := tex.get_image()
	if img == null:
		return
	DirAccess.make_dir_recursive_absolute("/tmp/cue_compare")
	DirAccess.make_dir_recursive_absolute("/opt/cursor/artifacts")
	img.save_png("/tmp/cue_compare/%s.png" % name)
	img.save_png("/opt/cursor/artifacts/%s.png" % name)
	print("CUE_SHOT %s" % name)
