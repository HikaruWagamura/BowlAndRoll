extends Node

## Keeps the game quick on any phone. It starts light on a phone, watches the
## frame rate during a match, and gives up looks a step at a time until the
## game runs smoothly. What it learns is kept for next time.

const NOTE := "user://pace.cfg"
## share of the short grass, sharpness of the 3D, smooth edges, glow, shadows
const STEPS := [
	[1.0, 1.0, true, true, true],
	[0.65, 0.82, true, false, true],
	[0.35, 0.72, true, false, true],
	[0.0, 0.68, false, false, true],
	[0.0, 0.58, false, false, false],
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
		step = 1
		var note := ConfigFile.new()
		if note.load(NOTE) == OK:
			step = clampi(int(note.get_value("pace", "step", 1)), 1, STEPS.size() - 1)


static func grass() -> float:
	_start()
	return STEPS[step][0]


## Call for any 3D scene shown on the main screen.
static func watch(owner_arena: Node, on_screen: bool = true) -> void:
	_start()
	if not on_screen:
		return
	var made: Node = load("res://scripts/premium/pace.gd").new()
	made.name = "Pace"
	made.arena = owner_arena
	owner_arena.add_child(made)


func _ready() -> void:
	# The menus hold greens of their own in little rooms. Leave those alone.
	if get_viewport() != get_tree().root:
		set_process(false)
		if arena.has_method("thin"):
			arena.thin(grass())
		return
	apply.call_deferred()


func apply() -> void:
	if not is_inside_tree():
		return
	var now: Array = STEPS[step]
	var view := get_tree().root
	view.scaling_3d_scale = now[1]
	view.msaa_3d = Viewport.MSAA_2X if now[2] else Viewport.MSAA_DISABLED
	if not now[3]:
		for world in view.find_children("*", "WorldEnvironment", true, false):
			if world.environment != null:
				world.environment.glow_enabled = false
	if not now[4]:
		for sun in view.find_children("*", "DirectionalLight3D", true, false):
			sun.shadow_enabled = false
	if arena.has_method("thin"):
		arena.thin(now[0])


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
