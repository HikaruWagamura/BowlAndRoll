class_name TouchScroll
extends ScrollContainer

## Finger-drag scrolling for hub pages. Shop cards, profile rows, and
## gear blocks are full-width STOP panels, so a drag never reached the
## scroller. Children PASS the event, and this node moves the page.

const DEADZONE := 24

var _drag_frame := -1


func _ready() -> void:
	scroll_deadzone = DEADZONE
	horizontal_scroll_mode = SCROLL_MODE_DISABLED
	if vertical_scroll_mode == SCROLL_MODE_DISABLED:
		vertical_scroll_mode = SCROLL_MODE_SHOW_NEVER
	mouse_filter = MOUSE_FILTER_STOP
	_watch(self)


func _watch(node: Node) -> void:
	if node is Control and node != self:
		_pass_control(node as Control)
	if node is Container and not node.child_entered_tree.is_connected(_on_child):
		node.child_entered_tree.connect(_on_child)
	for child in node.get_children():
		_watch(child)


func _on_child(node: Node) -> void:
	_watch(node)


func _pass_control(node: Control) -> void:
	if node is LineEdit or node is TextEdit or node is OptionButton or node is SpinBox:
		return
	if node.has_meta("hold_touch"):
		# A pad you draw on keeps the finger. The page must not slide under it.
		node.mouse_filter = MOUSE_FILTER_STOP
		return
	node.mouse_filter = MOUSE_FILTER_PASS
	if node is BaseButton:
		(node as BaseButton).action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
		(node as BaseButton).focus_mode = FOCUS_NONE


func _gui_input(event: InputEvent) -> void:
	var delta_y := 0.0
	if event is InputEventScreenDrag:
		delta_y = (event as InputEventScreenDrag).relative.y
	elif event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if motion.button_mask & MOUSE_BUTTON_MASK_LEFT:
			delta_y = motion.relative.y
	else:
		return
	if absf(delta_y) < 0.5:
		return
	var frame := Engine.get_process_frames()
	if frame == _drag_frame:
		return
	_drag_frame = frame
	scroll_vertical -= int(round(delta_y))
	accept_event()
