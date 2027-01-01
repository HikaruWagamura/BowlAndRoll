class_name BiasChip
extends Control

## One of the four bowls you can send: a photograph of the bowl, and the road
## it takes to the jack.

signal picked(index: int)

const NAMES := ["Draw", "Wide", "Wider", "Widest"]
const BULGE := [2.0, 5.0, 8.5, 12.0]
const BendMark := preload("res://scripts/premium/bend_mark.gd")
const PremiumKit := preload("res://scripts/premium/premium_kit.gd")

var index := 0
var selected := false
var portrait: Texture2D
var team := 0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	custom_minimum_size = Vector2(64.0, 70.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	gui_input.connect(_on_gui_input)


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
	BendMark.plate(self, size - Vector2(0, 3), selected, PremiumKit.box("navy"), 20.0 * PremiumKit.S)
	BendMark.draw(self, Vector2(46.0, 48.0), Vector2(46.0, 10.0), float(BULGE[index % BULGE.size()]), 3.4, Color("#FFE08A") if selected else Color(0.86, 0.93, 1.0), 3.6)
	if portrait != null:
		draw_texture_rect(portrait, Rect2(Vector2(1.0, 5.0), Vector2(45.0, 45.0)), false)
	var label: String = NAMES[index % NAMES.size()]
	var wide := PremiumKit.EXTRA.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	draw_string(PremiumKit.EXTRA, Vector2((size.x - wide) * 0.5, size.y - 9.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#FFE08A") if selected else Color.WHITE)
