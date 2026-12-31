extends Button

## A button that goes down when it is pushed. Put its words and pictures in
## face, so they move with it.

const PlateScript := preload("res://scripts/premium/plate.gd")
const SINK := 5.0

var face: Control
var _plate: Control
var _move: Tween


func dress(box: StyleBox, spill: float) -> void:
	focus_mode = FOCUS_NONE
	action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
	for state in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	face = Control.new()
	face.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(face)
	if box != null:
		_plate = PlateScript.new()
		_plate.dress(box, spill)
		face.add_child(_plate)
	button_down.connect(_sink.bind(true))
	button_up.connect(_sink.bind(false))


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED or what == NOTIFICATION_READY:
		fit()


## Sizes set before the button is in the tree do not send a resize.
func fit() -> void:
	if face == null:
		return
	face.size = size
	if _plate != null:
		_plate.size = size


func _sink(down: bool) -> void:
	if not is_inside_tree():
		return
	if _move != null:
		_move.kill()
	_move = create_tween().set_parallel(true)
	_move.tween_property(face, "position:y", SINK if down else 0.0, 0.05 if down else 0.12)
	_move.tween_property(face, "modulate", Color(0.86, 0.86, 0.9) if down else Color.WHITE, 0.05 if down else 0.12)
