class_name SplashDial
extends Control

## Gold club dial. Splash fills it; match load spins a short arc.

@export var progress := 0.0:
	set(value):
		progress = clampf(value, 0.0, 1.0)
		queue_redraw()

@export var spinning := false:
	set(value):
		spinning = value
		set_process(spinning)
		queue_redraw()

var _spin := -PI * 0.5

const GOLD := Color("#FFC63D")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(spinning)
	queue_redraw()


func _process(delta: float) -> void:
	if not spinning:
		return
	_spin += delta * 2.35
	queue_redraw()


func _draw() -> void:
	# A thin track with one bowl running round it.
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.42
	if r < 8.0:
		return
	draw_arc(c, r, 0.0, TAU, 72, Color(1, 1, 1, 0.16), 4.0, true)
	var start := -PI * 0.5
	var sweep := TAU * progress
	if spinning:
		start = _spin
		sweep = TAU * 0.30
	var stop := start + sweep
	if sweep > 0.01:
		draw_arc(c, r, start, stop, 64, GOLD, 4.0, true)
	var head := c + Vector2(cos(stop), sin(stop)) * r
	draw_circle(head, 8.0, Color("#E5303B"), true, -1.0, true)
	draw_circle(head + Vector2(-2.4, -2.6), 2.4, Color(1, 1, 1, 0.75), true, -1.0, true)
