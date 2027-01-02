extends Control

## One premium page. It draws itself again whenever its data or the window
## changes, so there is never a stale label to chase.

const Kit := preload("res://scripts/premium/premium_kit.gd")
const Ranked := preload("res://scripts/premium/ranked_data.gd")
const Career := preload("res://scripts/career.gd")
const Economy := preload("res://scripts/economy.gd")
const NAV_TALL := 88.0
const SHINE := preload("res://shaders/shine.gdshader")

var menu
var W := 390.0
var H := 844.0
var T := 0.0
var B := 0.0
var col: Control
var hall_k := 1.0
var kept: Array = []
var _content: Control
var _scroll_at := 0
var _shape := Vector4.ZERO
var _late := 0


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
		freshen()


## Show the page as it was at once, and bring it up to date a moment later.
func freshen() -> void:
	var shape := Vector4(W, H, T, B)
	if get_child_count() == 0 or shape != _shape:
		_shape = shape
		rebuild()
	else:
		_late += 1
		var turn := _late
		await get_tree().process_frame
		if turn == _late and visible:
			rebuild()


func rebuild() -> void:
	_scroll_at = 0
	if _content != null and is_instance_valid(_content):
		var hold := _content.get_parent() as ScrollContainer
		if hold != null:
			_scroll_at = hold.scroll_vertical
	_content = null
	# The turning bowl and anything you type in outlive a redraw.
	var typing: Control = null
	for node in kept + ([menu.stand] if menu.stand != null and is_ancestor_of(menu.stand) else []):
		if node is LineEdit and node.has_focus():
			typing = node
		if node.get_parent() != null:
			node.get_parent().remove_child(node)
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var night := ColorRect.new()
	night.color = Kit.NIGHT
	night.mouse_filter = MOUSE_FILTER_IGNORE
	Kit.put(self, night, 0, 0, W, H)
	build()
	if typing != null and typing.is_inside_tree():
		typing.grab_focus()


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


## A streak of light across a painted button every few seconds. Give each one a
## different delay, so they never all go at once.
func shine(art: TextureRect, delay: float = 0.0, strength: float = 0.45) -> void:
	var made := ShaderMaterial.new()
	made.shader = SHINE
	made.set_shader_parameter("delay", delay)
	made.set_shader_parameter("strength", strength)
	art.material = made


## A small red tag. It pops in, so the eye goes to it.
func badge(parent: Control, x: float, y: float, words: String) -> void:
	var w := maxf(24.0, Kit.width_of(words, 12.5) + 16.0)
	var tag := Kit.area(parent, x - w * 0.5, y, w, 24)
	var back := Panel.new()
	var skin := StyleBoxFlat.new()
	skin.bg_color = Color("#F0263F")
	skin.border_color = Color.WHITE
	skin.set_border_width_all(2)
	skin.set_corner_radius_all(17)
	skin.anti_aliasing_size = 1.0
	back.add_theme_stylebox_override("panel", skin)
	back.mouse_filter = MOUSE_FILTER_IGNORE
	Kit.put(tag, back, 0, 0, w, 24)
	Kit.text(tag, words, 0, 0, w, 23, 12.5, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
	tag.pivot_offset = Vector2(w, 24) * 0.5 * Kit.S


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


## Your bowl for a small picture. A plain colour has its own painting. Anything
## else is a photograph of the bowl itself.
func your_bowl() -> String:
	return menu.bowl_face() if menu != null and menu.profile != null else "royal"


## The hall with the light on. low is where its grass should sit.
func hall(low: float, dim: float = 1.0) -> void:
	# Always big enough to reach the top of the screen.
	hall_k = maxf(W / 390.0, low / 421.0)
	var y := low - 421.0 * hall_k
	Kit.art(self, Kit.tex("scenes/hall.webp"), (W - 390.0 * hall_k) * 0.5, y, 390.0 * hall_k, 500.0 * hall_k, "cover").modulate = Color(dim, dim, dim)
	Kit.fade(self, 0, 0, W, T + 130.0, Color(0.02, 0.04, 0.125, 0.86), Color(0.02, 0.04, 0.125, 0))
	Kit.fade(self, 0, y + 352.0 * hall_k, W, 150.0 * hall_k, Color(Kit.NIGHT, 0), Kit.NIGHT)


## The turning bowl, standing with its foot at y.
func stand_bowl(foot: float, side: float, kit: Dictionary, kind: String = "bowl") -> void:
	Kit.art(self, Kit.tex("ui/shadow.png"), W * 0.5 - side * 0.42, foot - side * 0.12, side * 0.84, side * 0.24, "fill")
	if menu.stand.get_parent() != null:
		menu.stand.get_parent().remove_child(menu.stand)
	# The camera leaves a little air round the bowl.
	var box := side * 1.19
	Kit.put(self, menu.stand, (W - box) * 0.5, foot - side - (box - side) * 0.5, box, box)
	menu.stand.wear(kit, kind)


## A row of choices with the one you picked lit up.
func choice(parent: Node, names: Array, current: int, x: float, y: float, w: float, h: float, pick: Callable) -> void:
	Kit.plate(parent, "track", x, y, w, h)
	var each := (w - 6.0) / float(names.size())
	for i in names.size():
		var hit := Kit.button(parent, "", x + 3.0 + each * i, y + 3.0, each, h - 6.0, pick.bind(i), str(names[i]))
		if i == current:
			Kit.plate(hit.face, "lit", 0, 0, each, h - 6.0)
		Kit.text(hit.face, str(names[i]), 0, 0, each, h - 6.0, 15 if names.size() < 5 else 14, Kit.WHITE if i == current else Color("#A9BCEB"), "extra", HORIZONTAL_ALIGNMENT_CENTER)


## A strip you press to go somewhere, with a picture at the front.
func strip(parent: Node, y: float, h: float, title: String, sub: String, go: Callable, plate_name: String = "card") -> Button:
	var hit := Kit.button(parent, plate_name, 14, y, 362, h, go, title)
	Kit.icon(hit.face, "right", 330, h * 0.5 - 11.0, 22, Color("#FFD866"))
	Kit.text(hit.face, title, 18, h * 0.5 - 23.0, 300, 24, 17)
	Kit.text(hit.face, sub, 18, h * 0.5 + 1.0, 300, 20, 13, Color("#C9D8FF"), "bold")
	return hit


## lift keeps it clear of the tab bar on pages that have one.
func dim_sheet(tall: float, title: String, close: Callable, lift: float = 0.0) -> Control:
	var shade := ColorRect.new()
	shade.color = Color(0.01, 0.02, 0.07, 0.78)
	Kit.put(self, shade, 0, 0, W, H)
	shade.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			close.call()
	)
	var sheet := Kit.area(self, (W - 390.0) * 0.5, H - maxf(B, lift) - tall - 12.0, 390, tall)
	sheet.mouse_filter = MOUSE_FILTER_STOP
	Kit.plate(sheet, "card", 10, 0, 370, tall)
	Kit.text(sheet, title, 28, 14, 300, 30, 22)
	return sheet


## A sheet of named choices with one button to shut it.
func option_sheet(title: String, rows: Array, close: Callable, done: String = "Done", on_done := Callable()) -> void:
	var sheet := dim_sheet(62.0 + rows.size() * 54.0 + 72.0, title, close)
	var y := 56.0
	for row in rows:
		Kit.text(sheet, str(row[0]), 28, y, 86, 44, 15, Kit.SOFT, "extra")
		choice(sheet, row[1], int(row[2]), 112, y, 252, 44, row[3])
		y += 54.0
	Kit.big_button(sheet, done, 24, y + 4.0, 342, 52, on_done if on_done.is_valid() else close)


## One player on a card in their colour: bowl, name, rating, and no spare room.
func versus_card(parent: Node, x: float, y: float, h: float, plate_name: String, bowl: String, who: String, rating: int, line: String, stranger: String = "") -> Control:
	var node := _player_card(parent, x, y, h, plate_name)
	var side := card_bowl(h)
	Kit.bowl(node, bowl, 86.0 - side * 0.5, CARD_PAD, side, stranger)
	var low := _card_name(node, who, h)
	Kit.foil(Kit.text(node, str(rating), 6, low - 3.0, 160, 38, 32, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER))
	# The badge and the rank sit under the number as one centred line.
	var words := line if line != "" else str(Ranked.ClubRating.division_name(rating))
	var wide := Kit.width_of(words, 15.0, "extra") + 2.0
	var left := (172.0 - wide - 27.0) * 0.5
	Kit.crest(node, Ranked.tier(rating), left - 3.0, low + 33.0, 30)
	Kit.text(node, words, left + 27.0, low + 37.0, wide + 4.0, 22, 15, Kit.WHITE, "extra")
	return node


func mystery_card(parent: Node, x: float, y: float, h: float, words: String) -> Control:
	var node := _player_card(parent, x, y, h, "tier_national")
	var side := card_bowl(h)
	Kit.bowl(node, "black", 86.0 - side * 0.5, CARD_PAD, side).modulate = Color(0.30, 0.10, 0.14)
	Kit.foil(Kit.text(node, "?", 86.0 - side * 0.5, CARD_PAD - 4.0, side, side, side * 0.58, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER))
	var low := _card_name(node, words, h)
	Kit.text(node, "A live player", 6, low + 8.0, 160, 26, 17, Kit.GOLD, "extra", HORIZONTAL_ALIGNMENT_CENTER)
	return node


const CARD_PAD := 12.0


## The bowl takes all the room the name and rating do not need.
func card_bowl(h: float) -> float:
	return clampf(h - CARD_PAD - 110.0, 90.0, 148.0)


## Where VS goes: between the bowls, where they curve away from each other.
func versus_y(h: float, tall: float) -> float:
	return CARD_PAD + card_bowl(h) * 0.84 - tall * 0.5


func _player_card(parent: Node, x: float, y: float, h: float, plate_name: String) -> Control:
	var node := Kit.area(parent, x, y, 172, h)
	Kit.plate(node, plate_name, 0, 0, 172, h)
	var blue := plate_name == "tier_international"
	var face := Kit.picture(node, null, 3, 3, 166, h - 7.0, 19)
	Kit.fade(face, 0, 0, 166, h, Color("#4C8DFF") if blue else Color("#FF4C62"), Color("#0E2FB4") if blue else Color("#A00A28"))
	var side := card_bowl(h)
	Kit.art(face, Kit.tex("ui/halo.png"), 83.0 - side * 0.85, CARD_PAD - side * 0.38, side * 1.7, side * 1.7)
	return node


## Puts the name straight under the bowl. Gives back where the rating goes.
func _card_name(node: Control, who: String, h: float) -> float:
	var size := 27.0
	while size > 14.0 and Kit.width_of(who, size) > 158.0:
		size -= 1.0
	var top := CARD_PAD + card_bowl(h)
	# Whatever is left over is shared out, not dumped in one place.
	var spare := maxf(0.0, h - top - 104.0) / 3.0
	Kit.text(node, who, 6, top + spare, 160, 36, size, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
	return top + 36.0 + spare * 2.0


## The white jack, cut from the painted tile.
func jack(parent: Node, x: float, y: float, side: float) -> Control:
	var cut := AtlasTexture.new()
	cut.atlas = Kit.tex("tiles/t_solo.webp")
	cut.region = Rect2(282, 206, 122, 122)
	return Kit.picture(parent, cut, x, y, side, side, side * 0.5, Color("#D8D6D0"))


func burst(parent: Node, x: float, y: float, many: int) -> void:
	var out := CPUParticles2D.new()
	out.texture = Kit.tex("match/spark.webp")
	out.position = Vector2(x, y) * Kit.S
	out.one_shot = true
	out.explosiveness = 0.95
	out.amount = many
	out.lifetime = 0.9
	out.spread = 180.0
	out.gravity = Vector2(0, 520)
	out.initial_velocity_min = 140.0
	out.initial_velocity_max = 140.0 + float(many) * 9.0
	out.scale_amount_min = 0.10
	out.scale_amount_max = 0.42
	out.color = Color(1.0, 0.82, 0.36)
	parent.add_child(out)
	out.emitting = true


## Somewhere to type, dressed like the rest of the page.
func dress_edit(edit: LineEdit, centred: bool = false) -> void:
	var skin := StyleBoxFlat.new()
	skin.bg_color = Color("#050B22")
	skin.border_color = Color(0.36, 0.5, 0.92, 0.7)
	skin.set_border_width_all(2)
	skin.set_corner_radius_all(int(17 * Kit.S))
	skin.content_margin_left = 22
	skin.content_margin_right = 22 if centred else 14
	for state in ["normal", "focus"]:
		edit.add_theme_stylebox_override(state, skin)
	edit.add_theme_font_override("font", Kit.EXTRA)
	edit.add_theme_font_size_override("font_size", 30 if centred else 23)
	edit.custom_minimum_size = Vector2.ZERO
