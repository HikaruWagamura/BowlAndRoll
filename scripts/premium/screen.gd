extends Control

## One premium page. It draws itself again whenever its data or the window
## changes, so there is never a stale label to chase.

const Kit := preload("res://scripts/premium/premium_kit.gd")
const Ranked := preload("res://scripts/premium/ranked_data.gd")
const Career := preload("res://scripts/career.gd")
const Economy := preload("res://scripts/economy.gd")
const NAV_TALL := 80.0

var menu
var W := 390.0
var H := 844.0
var T := 0.0
var B := 0.0
var col: Control
var _content: Control
var _scroll_at := 0


func attach(owner_menu) -> void:
	menu = owner_menu
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func relayout(view: Vector2, pad: Vector2) -> void:
	W = maxf(390.0, view.x / Kit.S)
	H = view.y / Kit.S
	T = clampf(pad.x / Kit.S - 6.0, 0.0, 40.0)
	B = pad.y / Kit.S
	if visible:
		rebuild()


func rebuild() -> void:
	_scroll_at = 0
	if _content != null and is_instance_valid(_content):
		var hold := _content.get_parent() as ScrollContainer
		if hold != null:
			_scroll_at = hold.scroll_vertical
	_content = null
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var night := ColorRect.new()
	night.color = Kit.NIGHT
	night.mouse_filter = MOUSE_FILTER_IGNORE
	Kit.put(self, night, 0, 0, W, H)
	build()


func build() -> void:
	pass


## A picture across the whole width, however wide the screen is.
func backdrop(path: String, y: float, tall: float, how: String = "cover") -> TextureRect:
	return Kit.art(self, Kit.tex(path), 0, y, W, tall * W / 390.0 if how == "cover" else tall, how)


## The 390 wide column everything else sits in. Tablets get it centred.
func column() -> Control:
	col = Kit.area(self, (W - 390.0) * 0.5, 0, 390, H)
	return col


func head(title: String, sub: String, back: Callable, pill_icon: String = "", pill_text: String = "", on_pill := Callable()) -> void:
	var y := T + 14.0
	Kit.icon_button(col, "back", "Back", 14, y, 46, back)
	var room := 302.0
	if pill_text != "":
		var w := Kit.width_of(pill_text, 14.0, "extra") + 46.0
		room = 390.0 - 14.0 - w - 8.0 - 71.0
		Kit.pill(col, pill_icon, pill_text, 376, y + 5.0)
		if on_pill.is_valid():
			Kit.button(col, "", 376.0 - w, y, w, 46, on_pill, pill_text)
	Kit.text(col, title, 71, y - 1.0, room, 28, 23)
	Kit.text(col, sub, 71, y + 25.0, room, 20, 13, Kit.SOFT, "bold")


func tabs(y: float, names: Array, current: String, pick: Callable) -> void:
	Kit.plate(col, "track", 14, y, 362, 52)
	var each := (362.0 - 8.0) / float(names.size())
	for i in names.size():
		var ident := str(names[i][0])
		var on := ident == current
		var hit := Kit.button(col, "", 18.0 + each * i, y + 4.0, each, 44, pick.bind(ident), str(names[i][1]))
		if on:
			Kit.plate(hit.face, "tab_on", 0, 0, each - (4.0 if i < names.size() - 1 else 0.0), 44)
		var label := Kit.text(hit.face, str(names[i][1]), 0, 0, each - 4.0, 44, 15, Color("#0B1D52") if on else Color("#C6D6FF"), "extra", HORIZONTAL_ALIGNMENT_CENTER)
		if on:
			label.remove_theme_color_override("font_shadow_color")


## Everything below y scrolls. bottom is what must stay clear.
func scroll_area(y: float, bottom: float, tall: float, full: bool = false) -> Control:
	_content = Kit.scroller(self, 0.0 if full else (W - 390.0) * 0.5, y, W if full else 390.0, H - bottom - y, tall)
	return _content


func scroll_ready() -> void:
	if _content != null:
		Kit.scroll_done(_content, _scroll_at)


func nav_room() -> float:
	return NAV_TALL + B


func form_chips(parent: Node, marks: Array, right: float, y: float, side: float) -> void:
	var x := right - marks.size() * (side + 7.0) + 7.0
	for mark in marks:
		var kind := str(mark)
		var plate_name: String = {"W": "chip_w", "L": "chip_l", "D": "chip_d"}.get(kind, "chip_none")
		Kit.plate(parent, plate_name, x, y, side, side)
		if plate_name != "chip_none":
			Kit.text(parent, kind, x, y, side, side, side * 0.45, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
		x += side + 7.0


func your_bowl() -> String:
	return menu.profile.bowl_ident() if menu != null and menu.profile != null else "royal"
