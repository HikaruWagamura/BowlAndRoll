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
	var r := minf(size.x, size.y) * 0.49
	# A turned metal bezel round a dark face.
	draw_circle(c + Vector2(0, 1.5), r, Color(0, 0.01, 0.08, 0.5), true, -1.0, true)
	draw_circle(c, r, Color("#7E9BE8"), true, -1.0, true)
	draw_circle(c, r * 0.91, Color("#16296E"), true, -1.0, true)
	draw_circle(c, r * 0.84, Color("#050C2C"), true, -1.0, true)
	draw_circle(c + Vector2(0, -r * 0.20), r * 0.60, Color(0.20, 0.34, 0.86, 0.22), true, -1.0, true)
	for i in 12:
		var way := Vector2.from_angle(TAU * float(i) / 12.0)
		draw_line(c + way * r * (0.66 if i % 3 == 0 else 0.72), c + way * r * 0.80, Color(0.74, 0.83, 1.0, 0.85 if i % 3 == 0 else 0.38), 1.5, true)
	if mph < 0.4:
		draw_circle(c, r * 0.20, Color("#FFC53A"), true, -1.0, true)
		draw_circle(c - Vector2(r, r) * 0.05, r * 0.10, Color("#FFF3C4"), true, -1.0, true)
		return
	var n := Vector2.from_angle(deg_to_rad(heading) - PI * 0.5)
	var side := n.orthogonal()
	var tip := c + n * r * 0.74
	var notch := c - n * r * 0.30
	var left := c - n * r * 0.60 + side * r * 0.42
	var right := c - n * r * 0.60 - side * r * 0.42
	var drop := Vector2(0, 1.8)
	draw_colored_polygon(PackedVector2Array([tip + drop, left + drop, notch + drop, right + drop]), Color(0, 0, 0.05, 0.55))
	# Two faces, one in the light.
	draw_colored_polygon(PackedVector2Array([tip, left, notch]), Color("#FFE9A0"))
	draw_colored_polygon(PackedVector2Array([tip, notch, right]), Color("#F0A01C"))
	draw_polyline(PackedVector2Array([tip, left, notch, right, tip]), Color("#FFF3C4"), 1.0, true)
