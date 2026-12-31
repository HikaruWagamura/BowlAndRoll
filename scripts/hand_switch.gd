class_name HandSwitch
extends Control

## Forehand / backhand. Shows your bowl and the side it will swing out on.
## Tap to flip the hand.

signal chosen(forehand: bool)

const BendMark := preload("res://scripts/premium/bend_mark.gd")
const PremiumKit := preload("res://scripts/premium/premium_kit.gd")

var forehand := true
var portrait: Texture2D
var _caption: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_caption = Label.new()
	_caption.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_caption.offset_top = -24.0
	_caption.offset_bottom = -5.0
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.add_theme_font_override("font", PremiumKit.EXTRA)
	_caption.add_theme_font_size_override("font_size", 15)
	_caption.add_theme_color_override("font_color", Color("#fff6ff"))
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_caption)
	var hit := Button.new()
	hit.name = "HandHit"
	hit.set_anchors_preset(Control.PRESET_FULL_RECT)
	hit.flat = true
	hit.focus_mode = Control.FOCUS_NONE
	hit.mouse_filter = Control.MOUSE_FILTER_STOP
	hit.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	hit.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	hit.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	hit.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	hit.pressed.connect(_toggle)
	add_child(hit)
	_apply_hand()


func set_forehand(on: bool) -> void:
	forehand = on
	_apply_hand()


func _toggle() -> void:
	set_forehand(not forehand)
	chosen.emit(forehand)


func wear(photo: Texture2D) -> void:
	portrait = photo
	queue_redraw()


func _draw() -> void:
	BendMark.plate(self, size - Vector2(0, 3), false, PremiumKit.box("navy"), 20.0 * PremiumKit.S)
	var side := 1.0 if forehand else -1.0
	var mid := size.x * 0.5
	var foot := size.y - 45.0
	# Out on the hand you chose, then back in to the jack.
	BendMark.draw(self, Vector2(mid - side * 8.0, foot), Vector2(mid - side * 8.0, 14.0), side * 21.0, 5.0, Color("#FFE08A"), 5.0)
	if portrait != null:
		draw_texture_rect(portrait, Rect2(Vector2(mid - side * 8.0 - 17.0, foot - 15.0), Vector2(34.0, 34.0)), false)


func _apply_hand() -> void:
	queue_redraw()
	if _caption != null:
		_caption.text = "Forehand" if forehand else "Backhand"
