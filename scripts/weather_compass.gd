class_name WeatherCompass
extends Control
## Wind heading only. 0° is down the green (the jack, marked N). No rain pip.

var mph := 0.0
var heading := 0.0


func set_weather(weather: Dictionary) -> void:
	mph = float(weather.get("wind", 0.0))
	heading = float(weather.get("compass", 0.0))
	queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.47
	var still := mph < 0.4
	var ring := Color("#5CFFF2")
	var face := Color("#0A1628")
	var gold := Color("#F5C84B")
	var cream := Color("#FFF6E8")
	draw_circle(c, r + 1.8, ring)
	draw_circle(c, r + 0.2, gold)
	draw_circle(c, r * 0.93, face)
	draw_arc(c, r * 0.62, 0.0, TAU, 48, Color(ring, 0.22), 1.0, true)
	for i in 12:
		var a := float(i) * TAU / 12.0 - PI * 0.5
		var inner := r * (0.72 if i % 3 == 0 else 0.82)
		var outer := r * 0.90
		var tick := gold if i % 3 == 0 else Color(cream, 0.45)
		draw_line(c + Vector2(cos(a), sin(a)) * inner, c + Vector2(cos(a), sin(a)) * outer, tick, 1.5 if i % 3 == 0 else 1.0, true)
	var font := ThemeDB.fallback_font
	_letter(font, c + Vector2(0.0, -r * 0.46), "N", gold, 11)
	_letter(font, c + Vector2(r * 0.46, 0.0), "E", Color(cream, 0.78), 9)
	_letter(font, c + Vector2(0.0, r * 0.50), "S", Color(cream, 0.78), 9)
	_letter(font, c + Vector2(-r * 0.48, 0.0), "W", Color(cream, 0.78), 9)
	if still:
		draw_circle(c, 3.6, Color(cream, 0.55))
		return
	var n := Vector2(cos(deg_to_rad(heading) - PI * 0.5), sin(deg_to_rad(heading) - PI * 0.5))
	var tip := c + n * r * 0.58
	var tail := c - n * r * 0.28
	draw_line(tail, tip, cream, 2.2, true)
	draw_circle(tip, 2.4, gold)
	draw_circle(c, 3.2, gold)
	draw_circle(c, 1.6, cream)


func _letter(font: Font, at: Vector2, text: String, color: Color, px: int) -> void:
	var box := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
	draw_string(font, at + Vector2(-box.x * 0.5, box.y * 0.28), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)
