extends Control

## One nine-patch plate. The art is drawn at twice the canvas size so edges
## stay sharp on a phone, and its shadow hangs outside the box.

var _box: StyleBox
var _spill := 0.0


func dress(box: StyleBox, spill: float) -> void:
	_box = box
	_spill = spill
	mouse_filter = MOUSE_FILTER_IGNORE
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _draw() -> void:
	if _box == null:
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(0.5, 0.5))
	var edge := Vector2(_spill, _spill) * 2.0
	draw_style_box(_box, Rect2(-edge, size * 2.0 + edge * 2.0))
	draw_set_transform(Vector2.ZERO)
