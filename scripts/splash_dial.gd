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

const GOLD := Color("#F5C84B")
const GOLD_GLOW := Color("#FFE08A")
const HEAD := Color("#FFF6D0")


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
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.40
	if r < 8.0:
		return
	var track_w := clampf(r * 0.18, 7.0, 11.0)
	draw_arc(c, r, 0.0, TAU, 72, Color(0.05, 0.08, 0.16, 0.96), track_w + 2.0, true)
	draw_arc(c, r, 0.0, TAU, 72, Color(0.10, 0.16, 0.28, 0.98), track_w, true)
	draw_arc(c, r - track_w * 0.85, 0.0, TAU, 48, Color(0.03, 0.05, 0.10, 0.55), 2.0, true)
	var start := -PI * 0.5
	var sweep := TAU * progress
	if spinning:
		start = _spin
		sweep = TAU * 0.28
	if sweep <= 0.01:
		_draw_gem(c, r * 0.16)
		return
	var stop := start + sweep
	draw_arc(c, r, start, stop, 64, Color(1.0, 0.84, 0.32, 0.22), track_w + 10.0, true)
	draw_arc(c, r, start, stop, 64, GOLD, track_w, true)
	draw_arc(c, r, start, stop, 64, GOLD_GLOW, track_w * 0.42, true)
	var head := c + Vector2(cos(stop), sin(stop)) * r
	draw_circle(head, track_w * 0.72, Color(1.0, 0.86, 0.38, 0.55))
	draw_circle(head, track_w * 0.48, HEAD)
	_draw_gem(c, r * 0.16)


func _draw_gem(c: Vector2, gem_r: float) -> void:
	draw_circle(c, gem_r + 3.0, Color(0.96, 0.72, 0.18, 0.28))
	draw_circle(c, gem_r, GOLD)
	draw_circle(c, gem_r * 0.45, HEAD)
