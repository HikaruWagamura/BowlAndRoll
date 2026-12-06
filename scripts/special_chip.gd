class_name SpecialChip
extends Control

## One special bowl under the four bias stones. The graphic is the bowl,
## not a text box. Tap to arm it for this end.

signal picked(ident: String)

const FONT := preload("res://assets/fonts/Inter-Bold.ttf")
const TAGS := {
	"special": "SPECIAL",
	"explode": "FIRE",
	"precision": "LINE",
	"speed": "FAST",
	"phantom": "GHOST",
	"magnet": "PULL",
	"freeze": "ICE",
}

var ident := ""
var count := 0
var selected := false
var fill := Color("#E12A32")
var band := Color("#1A1208")
var emit := Color("#E85A12")


func _ready() -> void:
	custom_minimum_size = Vector2(64.0, 70.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	gui_input.connect(_on_gui_input)


func _process(_delta: float) -> void:
	if selected:
		queue_redraw()


func set_special(next: String, n: int, on: bool) -> void:
	ident = next if next != "" else "special"
	count = n
	selected = on and n > 0
	if ident == "special" or n <= 0:
		fill = Color(0.38, 0.40, 0.48)
		band = Color(0.72, 0.74, 0.80)
		emit = Color(0.62, 0.64, 0.70)
	else:
		var look: Dictionary = SpecialBowls.look(ident)
		fill = look.get("body", Color("#E12A32"))
		band = look.get("band", Color("#1A1208"))
		emit = look.get("emit", fill)
	queue_redraw()


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if ident != "" and count > 0:
			picked.emit(ident)
		accept_event()


func _draw() -> void:
	if size.x < 8.0:
		return
	var centre := Vector2(size.x * 0.5, 28.0)
	var pulse := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.006) if selected else 0.0
	var radius := 24.0 + pulse * 1.6 if selected else 22.0
	_bowl(centre, radius)
	var ring := Color("#F5C84B") if selected else Color(1.0, 0.85, 0.95, 0.32)
	draw_arc(centre, radius + 1.6, 0.0, TAU, 40, ring, 2.6 if selected else 1.2, true)
	if selected:
		draw_arc(centre, radius + 5.0, 0.0, TAU, 40, Color(1.0, 0.55, 0.12, 0.42 + pulse * 0.35), 1.8, true)
	var label := str(TAGS.get(ident, ident.substr(0, 4).to_upper()))
	var font_size := 8 if label.length() > 4 else 9
	var wide := FONT.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var ink := Color("#FFF6FF") if selected else Color(0.96, 0.98, 1.0, 0.92)
	var outline := Color(0.12, 0.02, 0.10, 0.88)
	var text_at := Vector2(centre.x - wide * 0.5, centre.y + 4.0)
	draw_string_outline(FONT, text_at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 4, outline)
	draw_string(FONT, text_at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, ink)
	var num := str(count)
	var num_wide := FONT.get_string_size(num, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	var num_at := Vector2(centre.x - num_wide * 0.5, 11.0)
	draw_string_outline(FONT, num_at, num, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 4, outline)
	draw_string(FONT, num_at, num, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, ink)


func _bowl(centre: Vector2, radius: float) -> void:
	draw_circle(centre + Vector2(0.0, 2.0), radius + 1.5, Color(0.10, 0.02, 0.16, 0.50))
	draw_circle(centre, radius, fill.darkened(0.28))
	draw_circle(centre + Vector2(-radius * 0.12, -radius * 0.16), radius * 0.86, fill)
	draw_circle(centre + Vector2(-radius * 0.32, -radius * 0.34), radius * 0.26, fill.lightened(0.42))
	draw_arc(centre, radius * 0.92, 0.3, 2.2, 16, Color(1, 1, 1, 0.35), maxf(1.2, radius * 0.08), true)
	match ident:
		"explode":
			for ray in 6:
				var ang := float(ray) / 6.0 * TAU - 0.4
				var dir := Vector2(cos(ang), sin(ang))
				draw_line(centre + dir * radius * 0.22, centre + dir * radius * 0.92, emit, maxf(1.6, radius * 0.08), true)
			draw_circle(centre, radius * 0.22, Color(1.0, 0.78, 0.12))
		"precision":
			draw_arc(centre, radius * 0.62, 0.0, TAU, 28, band, maxf(1.4, radius * 0.08), true)
			draw_arc(centre, radius * 0.34, 0.0, TAU, 24, emit, maxf(1.2, radius * 0.06), true)
			draw_circle(centre, radius * 0.08, Color(1, 1, 1))
		"speed":
			for streak in 3:
				var y := centre.y - radius * 0.28 + float(streak) * radius * 0.28
				draw_line(Vector2(centre.x - radius * 1.15, y), Vector2(centre.x - radius * 0.55, y), emit, maxf(2.0, radius * 0.1), true)
			draw_colored_polygon(PackedVector2Array([
				centre + Vector2(radius * 0.05, -radius * 0.32),
				centre + Vector2(radius * 0.62, 0.0),
				centre + Vector2(radius * 0.05, radius * 0.32),
			]), band)
		"phantom":
			draw_arc(centre + Vector2(-radius * 0.18, radius * 0.04), radius * 1.08, 2.4, 5.2, 18, emit, maxf(2.0, radius * 0.1), true)
			draw_arc(centre, radius * 0.48, 0.8, 4.6, 16, band, maxf(1.6, radius * 0.1), true)
		"magnet":
			draw_circle(centre + Vector2(-radius * 0.26, 0.0), radius * 0.14, Color(0.85, 0.12, 0.14))
			draw_circle(centre + Vector2(radius * 0.26, 0.0), radius * 0.14, Color(0.15, 0.35, 0.85))
			draw_line(centre + Vector2(0.0, -radius * 0.38), centre + Vector2(0.0, radius * 0.38), band, maxf(1.5, radius * 0.08), true)
		"freeze":
			draw_colored_polygon(PackedVector2Array([
				centre + Vector2(0.0, -radius * 0.62),
				centre + Vector2(radius * 0.14, -radius * 0.08),
				centre + Vector2(0.0, radius * 0.12),
				centre + Vector2(-radius * 0.14, -radius * 0.08),
			]), Color(0.95, 0.98, 1.0, 0.92))
			draw_circle(centre + Vector2(radius * 0.22, radius * 0.18), radius * 0.1, band)
		_:
			draw_circle(centre, radius * 0.22, emit)
