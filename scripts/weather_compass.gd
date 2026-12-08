class_name WeatherCompass
extends Control
## Brass club compass for wind heading and a quiet rain pip — an object, not a chip.

var mph := 0.0
var heading := 0.0
var rain := 0


func set_weather(weather: Dictionary) -> void:
	mph = float(weather.get("wind", 0.0))
	heading = float(weather.get("compass", 0.0))
	rain = int(weather.get("rain", 0))
	queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.46
	draw_circle(c, r + 2.4, Color("#6B4A24"))
	draw_circle(c, r + 0.6, Color("#C4A46A"))
	draw_circle(c, r * 0.92, Color("#24160C"))
	draw_arc(c, r * 0.72, 0.0, TAU, 48, Color("#C4A46A", 0.35), 1.1, true)
	for i in 12:
		var a := float(i) * TAU / 12.0 - PI * 0.5
		var inner := r * (0.78 if i % 3 == 0 else 0.84)
		var outer := r * 0.90
		draw_line(c + Vector2(cos(a), sin(a)) * inner, c + Vector2(cos(a), sin(a)) * outer, Color("#E8D7B0"), 1.2, true)
	var n := Vector2(cos(deg_to_rad(heading) - PI * 0.5), sin(deg_to_rad(heading) - PI * 0.5))
	var tip := c + n * r * 0.70
	var tail := c - n * r * 0.38
	draw_line(tail, tip, Color("#E8D7B0"), 2.2, true)
	draw_circle(tip, 3.2, Color("#C45A3A"))
	draw_circle(c, 3.4, Color("#C4A46A"))
	if rain > 0:
		draw_circle(c + Vector2(r * 0.42, r * 0.42), 3.6, Color("#6FA8C8") if rain == 1 else Color("#3A6A88"))
