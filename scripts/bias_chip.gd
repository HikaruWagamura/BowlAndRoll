class_name BiasChip
extends Control

## One bias bowl under the power bar. The name sits on the stone so you
## can tell NARROW from HOOK without opening a selected badge.

signal picked(index: int)

const NAMES := ["Draw", "Wide", "Wider", "Widest"]
const HOOK := [0.18, 0.44, 0.72, 1.0]
const FONT := preload("res://assets/fonts/Inter-Bold.ttf")

var index := 0
var selected := false
var portrait: Texture2D
var team := 0


func _ready() -> void:
	custom_minimum_size = Vector2(64.0, 70.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	gui_input.connect(_on_gui_input)


func _process(_delta: float) -> void:
	if selected:
		queue_redraw()


func set_chip(bias: int, team_index: int, tex: Texture2D, on: bool) -> void:
	index = bias
	team = team_index
	portrait = tex
	selected = on
	queue_redraw()


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		picked.emit(index)
		accept_event()


func _draw() -> void:
	var pulse := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.006) if selected else 0.0
	var card := StyleBoxFlat.new()
	card.bg_color = Color(0.04, 0.08, 0.20, 0.82)
	card.border_color = Color("#FFD252") if selected else Color(0.6, 0.74, 1.0, 0.28)
	card.set_border_width_all(3 if selected else 1)
	card.set_corner_radius_all(18)
	card.shadow_color = Color(1.0, 0.78, 0.28, 0.22 + 0.25 * pulse) if selected else Color(0, 0, 0, 0.3)
	card.shadow_size = 8 if selected else 5
	draw_style_box(card, Rect2(Vector2(1.0, 1.0), size - Vector2(2.0, 3.0)))
	var centre := Vector2(size.x * 0.5, 27.0)
	var radius := 21.0
	if portrait != null:
		draw_texture_rect(portrait, Rect2(centre - Vector2(radius, radius), Vector2(radius, radius) * 2.0), false)
	else:
		draw_circle(centre, radius, Color(0.82, 0.08, 0.14) if team % 2 == 0 else Color(0.14, 0.34, 0.88))
	var label: String = NAMES[index % NAMES.size()]
	var wide := FONT.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	draw_string(FONT, Vector2((size.x - wide) * 0.5, size.y - 8.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)


func _draw_hook(origin: Vector2) -> void:
	var bend: float = float(HOOK[index % HOOK.size()])
	var color := Color("#F5C84B") if selected else Color(0.75, 0.85, 1.0, 0.7)
	var points := PackedVector2Array()
	for i in 7:
		var t := float(i) / 6.0
		var along := lerpf(-9.0, 9.0, t)
		var side: float = -bend * 7.0 * sin(t * PI)
		points.append(origin + Vector2(along, side))
	draw_polyline(points, color, 2.2 if selected else 1.4, true)
