class_name CrokinolePuck
extends Node3D

## One crokinole button. The match steps every puck together so pegs and
## other buttons can carom them.

const Metrics = preload("res://scripts/table_metrics.gd")
const Kit := preload("res://scripts/kit.gd")
const DiscScript := preload("res://scripts/premium/table_disc.gd")

var velocity := Vector3.ZERO
var moving := false
var sunk := false
var in_ditch := false
var removed := false
var is_player := true
var shot_bias := 0.0
var stop_timer := 0.0
## Turning, in radians a second. It dies with the disc.
var whirl := 0.0
var played := false
var start_flat := Vector2.ZERO

var tint := Color("#d4222a")
var _visual: Node3D
var _disc
var _drop: Tween

func setup(player_disc: bool, disc_tint: Color = Color("#d4222a"), _kit_index: int = 0) -> void:
	is_player = player_disc
	tint = disc_tint
	_build_visual()

func flat() -> Vector2:
	return Vector2(position.x, position.z)

func set_flat(spot: Vector2) -> void:
	position = Vector3(spot.x, Metrics.sit_y(in_ditch), spot.y)

func ring_points() -> int:
	if removed:
		return 0
	if is_player and not played:
		return 0
	if moving and not sunk:
		return 0
	if in_ditch:
		return 0
	if sunk:
		return 20
	return Metrics.points_for(flat().length(), false)

func on_playing_surface() -> bool:
	return not removed and not sunk and not in_ditch

func in_15_or_20() -> bool:
	if removed or in_ditch:
		return false
	if sunk:
		return true
	return Metrics.touches_15(flat().length())


func park_twenty(index: int) -> void:
	if _drop != null:
		_drop.kill()
	sunk = true
	moving = false
	in_ditch = false
	removed = false
	velocity = Vector3.ZERO
	scale = Vector3.ONE
	reset_physics_interpolation.call_deferred()
	if _disc != null:
		_disc.lift_out()
	# Twenties are kept on the slanted rail: yours near you, theirs opposite.
	var side := 1.0 if is_player else -1.0
	var rail := (Metrics.DITCH_OUTER + 17.1 * Metrics.INCH) * 0.5
	var out := Vector3(1.0, 0.0, 1.0).normalized() * side
	var along := Vector3(1.0, 0.0, -1.0).normalized() * side
	position = out * rail + along * (float(index) - 3.0) * Metrics.DISC_RADIUS * 2.16
	position.y = 0.079 + Metrics.DISC_CENTER_Y

## Over the edge and down into the gutter.
func enter_ditch() -> void:
	in_ditch = true
	position.y = Metrics.DITCH_Y
	if _disc != null:
		_disc.fall(Metrics.DISC_CENTER_Y - Metrics.DITCH_Y)


func displaced_from_start() -> float:
	return flat().distance_to(start_flat)

func mark_start() -> void:
	start_flat = flat()

func take_off() -> void:
	if removed:
		return
	if _drop != null:
		_drop.kill()
	if _disc != null:
		_disc.lift_out()
	removed = true
	moving = false
	played = true
	sunk = false
	in_ditch = false
	velocity = Vector3.ZERO


## Lift the disc, carry it over the edge and set it in the ditch.
func carry_to(spot: Vector2) -> void:
	var from := position
	var to := Vector3(spot.x, Metrics.sit_y(true), spot.y)
	scale = Vector3.ONE
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_method(func(k: float) -> void:
		position = from.lerp(to, k) + Vector3(0.0, sin(k * PI) * 0.16, 0.0)
	, 0.0, 1.0, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func points() -> int:
	if not is_player:
		return 0
	return ring_points()

func spin(delta: float) -> void:
	if _visual == null:
		return
	whirl *= pow(0.35, delta)
	_visual.rotation.y += whirl * delta


func sink_into_hole() -> void:
	if sunk:
		return
	sunk = true
	moving = false
	var heading := velocity
	velocity = Vector3.ZERO
	shot_bias = 0.0
	var drop := create_tween()
	_drop = drop
	drop.set_parallel(true)
	drop.tween_property(self, "position:x", 0.0, 0.10)
	drop.tween_property(self, "position:z", 0.0, 0.10)
	if _disc != null:
		_disc.sink(heading)

func _build_visual() -> void:
	_visual = Node3D.new()
	add_child(_visual)
	_disc = DiscScript.new()
	_visual.add_child(_disc)
	# The disc you made in the studio is the disc you play.
	_disc.dress(is_player, Kit.from_meta(Engine.get_main_loop() as SceneTree))
