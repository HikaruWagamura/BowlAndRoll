class_name WeatherCompass
extends Control
## Wind heading. 0° is down the green (the jack, marked N). No rain pip.
## A filled arrow is the wind. The mph sits in the dial with a tiny flag.

const HUD_FONT := preload("res://assets/fonts/Inter-Bold.ttf")
const SHOUT_FONT := preload("res://assets/fonts/Anton-Regular.ttf")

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
	var ring := Color("#5CFFF2")
	var face := Color("#0A1628")
	var gold := Color("#F5C84B")
	var cream := Color("#FFF6E8")
	var navy := Color("#071018")
	draw_circle(c, r + 2.2, ring)
	draw_circle(c, r + 0.5, gold)
	draw_circle(c, r * 0.92, face)
	draw_arc(c, r * 0.68, 0.0, TAU, 56, Color(ring, 0.28), 1.15, true)
	for i in 12:
		var a := float(i) * TAU / 12.0 - PI * 0.5
		var inner := r * (0.70 if i % 3 == 0 else 0.80)
		var outer := r * 0.88
		var tick := gold if i % 3 == 0 else Color(cream, 0.42)
		draw_line(c + Vector2(cos(a), sin(a)) * inner, c + Vector2(cos(a), sin(a)) * outer, tick, 2.2 if i % 3 == 0 else 1.1, true)
	var card := HUD_FONT if HUD_FONT != null else ThemeDB.fallback_font
	_letter(card, c + Vector2(0.0, -r * 0.52), "N", gold, 13)
	_letter(card, c + Vector2(r * 0.50, 1.0), "E", Color(cream, 0.82), 10)
	_letter(card, c + Vector2(-r * 0.52, 1.0), "W", Color(cream, 0.82), 10)
	if not still:
		var n := Vector2(cos(deg_to_rad(heading) - PI * 0.5), sin(deg_to_rad(heading) - PI * 0.5))
		var perp := Vector2(-n.y, n.x)
		var tip := c + n * r * 0.66
		var left := c + n * r * 0.12 + perp * r * 0.28
		var right := c + n * r * 0.12 - perp * r * 0.28
		var waist := c - n * r * 0.04
		var tail_l := c - n * r * 0.38 + perp * r * 0.10
		var tail_r := c - n * r * 0.38 - perp * r * 0.10
		var shaft := PackedVector2Array([waist, tail_r, tail_l])
		var head := PackedVector2Array([tip, right, left])
		draw_colored_polygon(shaft, gold)
		draw_colored_polygon(head, gold)
		var rim := PackedVector2Array([tip, right, tail_r, tail_l, left, tip])
		draw_polyline(rim, navy, 1.7, true)
		draw_polyline(PackedVector2Array([tip, right, left, tip]), ring, 1.15, true)
		draw_circle(c, r * 0.11, gold)
		draw_circle(c, r * 0.055, cream)
	else:
		draw_circle(c, r * 0.11, Color(cream, 0.42))
		draw_circle(c, r * 0.045, Color(cream, 0.85))
	_wind_readout(c, r, still, gold, cream, navy)


func _wind_readout(c: Vector2, r: float, still: bool, gold: Color, cream: Color, navy: Color) -> void:
	var font: Font = SHOUT_FONT if SHOUT_FONT != null else ThemeDB.fallback_font
	var text := "STILL" if still else str(int(round(mph)))
	var px := 9 if still else 14
	var box := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
	var flag_w := 8.0
	var gap := 3.0
	var total := flag_w + gap + box.x
	var base := Vector2(c.x - total * 0.5, c.y + r * 0.46)
	_flag(base + Vector2(0.0, -8.0), still, gold, cream)
	var at := base + Vector2(flag_w + gap, box.y * 0.32)
	draw_string(font, at + Vector2(1.0, 1.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, navy)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, cream if still else gold)


func _flag(at: Vector2, limp: bool, gold: Color, cream: Color) -> void:
	var pole := at + Vector2(1.2, 0.0)
	draw_line(pole, pole + Vector2(0.0, 11.0), cream, 1.35, true)
	draw_circle(pole + Vector2(0.0, 11.2), 1.05, cream)
	if limp:
		draw_colored_polygon(PackedVector2Array([
			pole + Vector2(0.0, 0.4),
			pole + Vector2(6.5, 3.2),
			pole + Vector2(5.6, 7.4),
			pole + Vector2(0.0, 6.6),
		]), Color(gold, 0.55))
		return
	draw_colored_polygon(PackedVector2Array([
		pole + Vector2(0.0, 0.2),
		pole + Vector2(8.6, 1.4),
		pole + Vector2(8.6, 6.2),
		pole + Vector2(0.0, 7.4),
	]), gold)


func _letter(font: Font, at: Vector2, text: String, color: Color, px: int) -> void:
	var box := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
	draw_string(font, at + Vector2(-box.x * 0.5, box.y * 0.28), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)
