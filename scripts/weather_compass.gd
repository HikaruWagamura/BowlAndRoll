class_name WeatherCompass
extends Control
## Wind heading. 0° is down the green (the jack). No rain pip.
## One filled arrow. No NESW, ticks, or flag — just which way it flicks.

var mph := 0.0
var heading := 0.0


func set_weather(weather: Dictionary) -> void:
	mph = float(weather.get("wind", 0.0))
	heading = float(weather.get("compass", 0.0))
	queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.48
	var still := mph < 0.4
	var ring := Color("#BFD2FF")
	var face := Color("#0A1628")
	var gold := Color("#F5C84B")
	var cream := Color("#FFF6E8")
	draw_circle(c, r, Color(face, 0.55))
	draw_arc(c, r, 0.0, TAU, 40, Color(ring, 0.35), 1.5, true)
	if still:
		draw_circle(c, r * 0.14, Color(cream, 0.38))
		draw_circle(c, r * 0.06, cream)
		return
	var n := Vector2(cos(deg_to_rad(heading) - PI * 0.5), sin(deg_to_rad(heading) - PI * 0.5))
	var perp := Vector2(-n.y, n.x)
	var tip := c + n * r * 0.78
	var left := c - n * r * 0.18 + perp * r * 0.50
	var right := c - n * r * 0.18 - perp * r * 0.50
	var waist := c - n * r * 0.02
	var tail_l := c - n * r * 0.62 + perp * r * 0.16
	var tail_r := c - n * r * 0.62 - perp * r * 0.16
	draw_colored_polygon(PackedVector2Array([waist, tail_r, tail_l]), gold)
	draw_colored_polygon(PackedVector2Array([tip, right, left]), gold)
	draw_circle(c, r * 0.08, cream)
