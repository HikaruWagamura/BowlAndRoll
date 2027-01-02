extends Button

## A button that goes down when it is pushed, lights up under the finger, and
## springs back. Put its words and pictures in face, so they move with it.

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
	face.pivot_offset = size * 0.5
	if _plate != null:
		_plate.size = size


func _sink(down: bool) -> void:
	if not is_inside_tree():
		return
	if _move != null:
		_move.kill()
	_move = create_tween().set_parallel(true)
	# A wide button gives by the same few points as a small one.
	var give := 1.0 - minf(0.05, 9.0 / maxf(size.x, 1.0))
	if down:
		_move.tween_property(face, "position:y", SINK, 0.05)
		_move.tween_property(face, "scale", Vector2(give, give), 0.06)
		_move.tween_property(face, "modulate", Color(1.16, 1.14, 1.08), 0.05)
		return
	_move.tween_property(face, "position:y", 0.0, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_move.tween_property(face, "scale", Vector2.ONE, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_move.tween_property(face, "modulate", Color.WHITE, 0.22)
