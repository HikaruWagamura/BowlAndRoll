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

const BendMark := preload("res://scripts/premium/bend_mark.gd")
const PremiumKit := preload("res://scripts/premium/premium_kit.gd")
var portrait: Texture2D
var ident := ""
var count := 0
var selected := false
var fill := Color("#E12A32")
var band := Color("#1A1208")
var emit := Color("#E85A12")


func _ready() -> void:
	custom_minimum_size = Vector2(56.0, 62.0)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_STOP
	gui_input.connect(_on_gui_input)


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


func wear(photo: Texture2D) -> void:
	portrait = photo
	queue_redraw()


func _draw() -> void:
	if size.x < 8.0:
		return
	BendMark.plate(self, size - Vector2(0, 3), selected, PremiumKit.box("navy"), 20.0 * PremiumKit.S)
	var mid := size.x * 0.5
	if ident == "special":
		var star := PremiumKit.tex("ui/i_star.png")
		if star != null:
			draw_texture_rect(star, Rect2(Vector2(mid - 15.0, 11.0), Vector2(30.0, 30.0)), false, Color("#FFD767"))
	elif portrait != null:
		draw_texture_rect(portrait, Rect2(Vector2(mid - 21.0, 4.0), Vector2(42.0, 42.0)), false)
	var label := str(TAGS.get(ident, ident)).to_lower().capitalize()
	var wide := PremiumKit.EXTRA.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	draw_string(PremiumKit.EXTRA, Vector2(mid - wide * 0.5, size.y - 9.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#FFE08A") if selected else Color.WHITE)
	if count > 0:
		var num := str(count)
		var num_wide := PremiumKit.BLACK.get_string_size(num, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		var pill := StyleBoxFlat.new()
		pill.bg_color = Color("#FFC93C")
		pill.set_corner_radius_all(9)
		var box := Rect2(Vector2(size.x - num_wide - 11.0, -4.0), Vector2(num_wide + 13.0, 18.0))
		draw_style_box(pill, box)
		draw_string(PremiumKit.BLACK, box.position + Vector2(6.5, 13.5), num, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, PremiumKit.GOLD_INK)
