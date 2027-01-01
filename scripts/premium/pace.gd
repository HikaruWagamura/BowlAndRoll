extends Node

## Keeps the game quick on any phone. It watches the
## frame rate during a match, and gives up looks a step at a time until the
## game runs smoothly. What it learns is kept for next time.

const NOTE := "user://smooth.cfg"
## smooth edges, shadows, sharpness of the 3D. Sharpness goes last, because a
## soft picture looks worse than a plain one.
const STEPS := [
	[true, true, 1.0],
	[true, false, 1.0],
	[false, false, 1.0],
	[false, false, 0.85],
	[false, false, 0.70],
]

static var step := -1
var arena: Node
var _warm := 0.0
var _spent := 0.0
var _frames := 0


static func _start() -> void:
	if step >= 0:
		return
	step = 0
	if OS.has_feature("mobile"):
		var note := ConfigFile.new()
		if note.load(NOTE) == OK:
			step = clampi(int(note.get_value("pace", "step", 0)), 0, STEPS.size() - 1)


## Call for any 3D scene shown on the main screen.
static func watch(owner_arena: Node, on_screen: bool = true) -> void:
	_start()
	if not on_screen:
		return
	var made: Node = load("res://scripts/premium/pace.gd").new()
	made.name = "Pace"
	made.arena = owner_arena
	owner_arena.add_child(made)


## Throw away the last game's 3D picture, so it can never show behind the next
## one. Changing both settings makes the phone build its picture again, and
## the next game puts them back in apply().
static func clear_view(view: Window) -> void:
	view.scaling_3d_scale = 0.5
	view.msaa_3d = Viewport.MSAA_DISABLED


func _ready() -> void:
	# The menus hold greens of their own in little rooms. Leave those alone.
	if get_viewport() != get_tree().root:
		set_process(false)
		return
	apply.call_deferred()


func apply() -> void:
	if not is_inside_tree():
		return
	var now: Array = STEPS[step]
	var view := get_tree().root
	view.scaling_3d_scale = now[2]
	view.msaa_3d = Viewport.MSAA_2X if now[0] else Viewport.MSAA_DISABLED
	if not now[1]:
		for sun in view.find_children("*", "DirectionalLight3D", true, false):
			sun.shadow_enabled = false


func _process(delta: float) -> void:
	if OS.get_cmdline_user_args().size() > 0:
		return
	_warm += delta
	if _warm < 1.6 or delta > 0.4:
		return
	_frames += 1
	_spent += delta
	if _spent < 1.2:
		return
	var rate := float(_frames) / _spent
	_frames = 0
	_spent = 0.0
	if rate >= 52.0:
		return
	if step >= STEPS.size() - 1:
		set_process(false)
		return
	step += 1
	_warm = 0.8
	apply()
	var note := ConfigFile.new()
	note.set_value("pace", "step", step)
	note.save(NOTE)
