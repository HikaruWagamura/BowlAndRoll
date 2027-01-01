extends "res://scripts/premium/screen.gd"

## Your bowls. The real one turns on the stand, the set of four sits either
## side of it, and everything below changes it as you watch.

const BowlKit := preload("res://scripts/kit.gd")
const Studio := preload("res://scripts/bowl_studio.gd")
const LEFT_OUT: PackedStringArray = ["club", "split"]
const STAMPS: PackedStringArray = ["smile", "star", "heart", "ring"]
var _stamp_art := {}


func attach(owner_menu) -> void:
	super(owner_menu)
	menu.stand.photographed.connect(func() -> void:
		if visible:
			menu._redraw_soon()
	)


func build() -> void:
	var profile = menu.profile
	var bowls: bool = menu.kit_tab == "bowl"
	var paint: bool = bowls and menu.kit_pane == 2
	var kit: Dictionary = profile.kit()
	var pal: Dictionary = BowlKit.palette(profile.bowl_color if bowls else profile.disc_index)
	var room := H - nav_room() - T
	# Short phones get a smaller stand, never a smaller paint box.
	var foot := T + clampf(room * 0.46, 236.0, 352.0) - (20.0 if paint else 0.0)
	var side := clampf(foot - T - 84.0, 140.0, 232.0)
	hall(foot + 4.0)
	stand_bowl(foot, side, kit, "bowl" if bowls else "disc")
	column()
	var look: String = menu.Ui.plain(str(BowlKit.skin(profile.bowl_skin if bowls else profile.disc_skin)["name"]))
	var words := str(pal["name"]) if look in ["Solid", "Club"] else ("Painted by you" if BowlKit.is_photo_skin(profile.bowl_skin) and bowls else look)
	if look == "Half / Half":
		words = "Two-tone, %s" % str(pal["name"]).to_lower()
	head("Your bowls" if bowls else "Your discs", words, menu._show.bind("home"))
	_kinds(bowls)
	if bowls:
		_set_of_four(foot)
	var y := foot + 26.0
	var names := ["Colour", "Finish", "Paint"] if bowls else ["Colour", "Finish"]
	choice(col, names, menu.kit_pane, 14, y, 362, 46, func(i: int) -> void:
		menu.kit_pane = i
		if i != 2:
			menu.stand.show_face("")
		menu._tap()
		menu._paint_kit()
	)
	y += 54.0
	var bottom := nav_room() + 70.0
	match menu.kit_pane:
		0:
			_colours(y, bottom, profile.bowl_color if bowls else profile.disc_index)
		1:
			_finishes(y, bottom, bowls)
		_:
			_paint_box(y, bottom)
	scroll_ready()
	Kit.fade(self, 0, H - bottom - 18.0, W, 20, Color(Kit.NIGHT, 0), Kit.NIGHT)
	Kit.big_button(col, "Play with this bowl" if bowls else "Play with this disc", 14, H - bottom + 6.0, 362, 54, _play)


func _play() -> void:
	menu.rink = "lawn" if menu.kit_tab == "bowl" else "crokinole"
	menu._open_setup("classic")


## Bowl or disc, by picture.
func _kinds(bowls: bool) -> void:
	var y := T + 14.0
	Kit.plate(col, "track", 270, y, 106, 46)
	for i in 2:
		var on := bowls == (i == 0)
		var hit := Kit.button(col, "", 273.0 + 50.0 * i, y + 3.0, 50, 40, _pick_kind.bind(i), "Bowls" if i == 0 else "Discs")
		if on:
			Kit.plate(hit.face, "lit", 0, 0, 50, 40)
		var image: Texture2D = Kit.bowl_tex(your_bowl()) if i == 0 else menu.disc_picture(menu.profile.disc_skin, menu.profile.disc_index)
		Kit.art(hit.face, image, 9, 4, 32, 32).modulate.a = 1.0 if on else 0.55


func _pick_kind(i: int) -> void:
	menu._tap()
	menu.kit_tab = "disc" if i == 1 else "bowl"
	menu.kit_pane = mini(menu.kit_pane, 1 if i == 1 else 2)
	menu._paint_kit()


## Four bowls to a set. Each keeps its own look.
func _set_of_four(foot: float) -> void:
	for i in 4:
		var on: bool = int(menu.profile.bowl_slot) == i
		var x := 14.0 if i % 2 == 0 else 310.0
		var y := foot - (150.0 if i < 2 else 66.0)
		var hit := Kit.button(col, "", x, y, 66, 72, _pick_slot.bind(i), "Bowl %d of your set" % (i + 1))
		Kit.art(hit.face, Kit.tex("scenes/pad_%s.webp" % ("now" if on else "next")), 0, 30, 66, 50)
		var kit := {"bowl_skin": menu.profile.slot_skin(i), "bowl_color": menu.profile.slot_color(i)}
		var image: Texture2D = menu.bowl_picture(kit, i)
		if image == null:
			# Its picture is being taken. Show the colour until it is ready.
			image = menu.bowl_picture({"bowl_skin": "both", "bowl_color": kit["bowl_color"]})
		Kit.art(hit.face, image, 9, 0, 48, 48)
		if on:
			Kit.text(hit.face, "Playing", -8, 68, 82, 18, 12, Kit.GOLD, "extra", HORIZONTAL_ALIGNMENT_CENTER)


func _pick_slot(i: int) -> void:
	menu._tap()
	menu.studio.pick_slot(i)


func _colours(y: float, bottom: float, current: int) -> void:
	var each := 362.0 / 6.0
	var rows := ceilf(BowlKit.PALETTES.size() / 6.0)
	var content := scroll_area(y, bottom, rows * each + 14.0)
	for i in BowlKit.PALETTES.size():
		var x := 14.0 + each * float(i % 6)
		var top := 4.0 + each * floorf(i / 6.0)
		var hit := Kit.button(content, "", x, top, each, each, menu._pick_swatch.bind(i), str(BowlKit.PALETTES[i]["name"]))
		if i == current:
			_ring(hit.face, each * 0.5, each * 0.5, each * 0.47)
		if menu.kit_tab == "bowl":
			Kit.bowl(hit.face, str(BowlKit.PALETTES[i]["id"]), 7, 6, each - 14.0)
		else:
			Kit.art(hit.face, menu.disc_picture("both", i), 4, 4, each - 8.0, each - 8.0)
		if not menu.profile.may_colour(i, menu.kit_tab != "bowl"):
			_lock(hit.face, each - 21.0, each - 23.0)


func _lock(parent: Control, x: float, y: float) -> void:
	var dot := Kit.area(parent, x, y, 19, 19)
	dot.draw.connect(func() -> void: dot.draw_circle(dot.size * 0.5, dot.size.x * 0.5, Color(0.03, 0.06, 0.18, 0.92), true, -1.0, true))
	Kit.icon(dot, "lock", 4, 4, 11, Kit.GOLD)


func _ring(parent: Control, x: float, y: float, r: float) -> void:
	var node := Kit.area(parent, x - r, y - r, r * 2.0, r * 2.0)
	node.draw.connect(func() -> void:
		var c := node.size * 0.5
		node.draw_circle(c, c.x, Color(1.0, 0.80, 0.30, 0.24), true, -1.0, true)
		node.draw_arc(c, c.x - 2.0, 0.0, TAU, 48, Kit.GOLD, 3.5, true)
	)


func _finishes(y: float, bottom: float, bowls: bool) -> void:
	var ids: Array = []
	for item in BowlKit.SKINS:
		var ident := str(item["id"])
		if not BowlKit.is_photo_skin(ident) and not LEFT_OUT.has(ident) and (bowls or not BowlKit.FANCY.has(ident)):
			ids.append(ident)
	if bowls:
		ids.insert(1, "split")
	# Yours first, then the ones still for sale.
	ids = ids.filter(menu.profile.may_wear) + ids.filter(func(ident: String) -> bool: return not menu.profile.may_wear(ident))
	var tall := 104.0
	var rows := ceilf(ids.size() / 3.0)
	var content := scroll_area(y, bottom, rows * (tall + 8.0) + 12.0)
	var profile = menu.profile
	var current := str(profile.bowl_skin if bowls else profile.disc_skin)
	if current == "club":
		current = "both"
	for i in ids.size():
		var ident := str(ids[i])
		var hit := Kit.button(content, "", 14.0 + 122.0 * float(i % 3), 4.0 + (tall + 8.0) * floorf(i / 3.0), 118, tall, _pick_finish.bind(ident), ident)
		if ident == current:
			Kit.plate(hit.face, "ring_gold", 0, 0, 118, tall)
		Kit.plate(hit.face, "card", 0, 0, 118, tall)
		Kit.art(hit.face, Kit.tex("ui/halo.png"), 9, -8, 100, 100).modulate = Color(0.5, 0.7, 1.0, 0.8)
		var image: Texture2D
		if bowls:
			image = menu.bowl_picture({"bowl_skin": ident, "bowl_color": profile.bowl_color})
		else:
			image = menu.disc_picture(ident, profile.disc_index)
		if image != null:
			Kit.art(hit.face, image, 23, 4, 72, 72)
		var shown := "Two-tone" if ident == "split" else ("Classic" if ident == "both" else str(menu.Ui.plain(str(BowlKit.skin(ident)["name"]))))
		Kit.text(hit.face, shown, 3, tall - 28.0, 112, 22, 14 if shown.length() < 13 else 12.5, Kit.WHITE, "extra", HORIZONTAL_ALIGNMENT_CENTER)
		if not profile.may_wear(ident):
			var price := str(int(menu.ClubEconomy.product_of(BowlKit.sold_as(ident)).get("gold", 0)))
			var wide := Kit.width_of(price, 12.0, "extra") + 25.0
			var tag := Kit.area(hit.face, 113.0 - wide, 4, wide, 20)
			tag.draw.connect(func() -> void:
				var r := tag.size.y * 0.5
				var ink := Color(0.03, 0.06, 0.18)
				tag.draw_circle(Vector2(r, r), r, ink, true, -1.0, true)
				tag.draw_circle(Vector2(tag.size.x - r, r), r, ink, true, -1.0, true)
				tag.draw_rect(Rect2(r, 0.0, tag.size.x - r * 2.0, tag.size.y), ink)
			)
			Kit.coin(hit.face, 117.0 - wide, 7, 13)
			Kit.text(hit.face, price, 132.0 - wide, 4, wide, 19, 12, Kit.GOLD, "extra")


func _pick_finish(ident: String) -> void:
	menu._tap()
	if menu.kit_tab == "bowl":
		# A finish covers the whole bowl. Faces are painted on the next tab.
		menu.studio.coverage = "whole"
	menu._pick_skin(ident)


## What painting is, and what it costs, for anyone who has not bought it.
func _paint_offer(y: float, bottom: float) -> void:
	var content := scroll_area(y, bottom, 300.0)
	Kit.plate(content, "card", 14, 6, 362, 270)
	Kit.art(content, _stamp_picture("smile"), 84, 24, 70, 70)
	Kit.art(content, _stamp_picture("heart"), 160, 24, 70, 70)
	Kit.art(content, _stamp_picture("star"), 236, 24, 70, 70)
	Kit.text(content, "Paint your own", 14, 104, 362, 30, 22, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
	Kit.wrap(Kit.text(content, "Draw on each side, add stamps, or put a photo on your bowls. Pay once and it is yours to change for good.", 40, 136, 310, 60, 14, Kit.SOFT, "bold")).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Kit.big_button(content, "Unlock for %d gold" % menu.ClubEconomy.PAINT_GOLD, 32, 206, 326, 54, menu._offer.bind("bowl_paint", null, menu._paint_kit))


func _paint_box(y: float, bottom: float) -> void:
	if not menu.profile.may_paint():
		_paint_offer(y, bottom)
		return
	var studio = menu.studio
	var content := scroll_area(y, bottom, 392.0)
	for i in 2:
		var side := "b" if i == 1 else "a"
		var on: bool = studio.face == side
		var x := 20.0 + 182.0 * i
		if on:
			_ring(content, x + 84.0, 90.0, 85.0)
		var pad := Kit.art(content, studio.face_tex_b if i == 1 else studio.face_tex, x + 4.0, 10, 160, 160)
		pad.set_meta("hold_touch", true)
		pad.gui_input.connect(_on_pad.bind(side, pad))
		var tag := "Left face" if i == 0 else "Right face"
		Kit.text(content, tag, x, 172, 168, 20, 13, Kit.GOLD if on else Kit.SOFT, "extra", HORIZONTAL_ALIGNMENT_CENTER)
	var top := 198.0
	var each := 362.0 / float(Studio.INKS.size())
	for i in Studio.INKS.size():
		var tint: Color = Studio.INKS[i]
		var hit := Kit.button(content, "", 14.0 + each * i, top, each, 38, _pick_ink.bind(tint), "Paint colour")
		var on: bool = studio.ink.is_equal_approx(tint) and studio.tool != "erase"
		var dot := Kit.area(hit.face, 0, 0, each, 38)
		dot.draw.connect(func() -> void:
			var c := dot.size * 0.5
			dot.draw_circle(c, 17.0 * (1.12 if on else 0.92), Kit.GOLD if on else Color(1, 1, 1, 0.30), true, -1.0, true)
			dot.draw_circle(c, 14.0, tint, true, -1.0, true)
			dot.draw_circle(c + Vector2(-4, -5), 4.0, Color(1, 1, 1, 0.35), true, -1.0, true)
		)
	top += 44.0
	for i in Studio.BRUSHES.size():
		var on: bool = studio.brush == int(Studio.BRUSHES[i]) and studio.tool != "erase"
		var hit := Kit.button(content, "navy", 14.0 + 50.0 * i, top, 44, 44, _pick_brush.bind(int(Studio.BRUSHES[i])), "Brush size")
		if on:
			Kit.plate(hit.face, "lit", 3, 3, 38, 38)
		var tip := Kit.area(hit.face, 0, 0, 44, 44)
		var r := 5.0 + 5.0 * i
		tip.draw.connect(func() -> void: tip.draw_circle(tip.size * 0.5, r, Color.WHITE, true, -1.0, true))
	for i in 3:
		var words: String = ["Rub out", "Fill", "Clear"][i]
		var ident: String = ["erase", "fill", "clear"][i]
		var w: float = [82.0, 56.0, 64.0][i]
		var hit := Kit.button(content, "navy", [166.0, 252.0, 312.0][i], top, w, 44, _pick_tool.bind(ident), words)
		if ident == "erase" and studio.tool == "erase":
			Kit.plate(hit.face, "lit", 3, 3, w - 6.0, 38)
		Kit.text(hit.face, words, 0, 0, w, 44, 14, Kit.WHITE, "extra", HORIZONTAL_ALIGNMENT_CENTER)
	top += 54.0
	for i in STAMPS.size():
		var hit := Kit.button(content, "card", 14.0 + 92.0 * i, top, 86, 62, _stamp.bind(STAMPS[i]), "Stamp a %s" % STAMPS[i])
		Kit.art(hit.face, _stamp_picture(STAMPS[i]), 18, 5, 50, 50)
	top += 70.0
	for i in 2:
		var words: String = ["Use a photo", "Copy to other side"][i]
		var hit := Kit.button(content, "navy", 14.0 + 184.0 * i, top, 178, 46, menu._pick_photo.bind(studio.face) if i == 0 else studio._copy_face, words)
		Kit.text(hit.face, words, 0, 0, 178, 46, 15, Kit.WHITE, "extra", HORIZONTAL_ALIGNMENT_CENTER)


func _on_pad(event: InputEvent, side: String, pad: Control) -> void:
	var studio = menu.studio
	if event is InputEventMouseButton and event.pressed:
		if studio.coverage != "half":
			studio.coverage = "half"
			studio.place = "split"
			studio._prepare_half()
		menu.stand.show_face(side)
	# The studio measures from its own pad, so hand it that size.
	var own: Control = studio.face_view_b if side == "b" else studio.face_view
	own.size = pad.size
	studio._on_pad_side(event, side)


func _pick_ink(tint: Color) -> void:
	menu.studio.ink = tint
	menu.studio.tool = "draw"
	menu._tap()
	menu._redraw_soon()


func _pick_brush(size_px: int) -> void:
	menu.studio.brush = size_px
	menu.studio.tool = "draw"
	menu._tap()
	menu._redraw_soon()


func _pick_tool(ident: String) -> void:
	menu._tap()
	_split_first()
	menu.studio._pick_tool("draw" if ident == "erase" and menu.studio.tool == "erase" else ident)
	menu._redraw_soon()


func _stamp(ident: String) -> void:
	menu._tap()
	_split_first()
	menu.studio._stamp_preset(ident)
	menu.stand.show_face(menu.studio.face)


## Painting is done a face at a time.
func _split_first() -> void:
	var studio = menu.studio
	if studio.coverage != "half":
		studio.coverage = "half"
		studio.place = "split"
		studio._prepare_half()


func _stamp_picture(ident: String) -> Texture2D:
	if not _stamp_art.has(ident):
		var studio = menu.studio
		var image: Image = studio._blank()
		match ident:
			"smile":
				studio._stamp_smile(image, Color("#FFD23C"), Color("#121214"), Color("#E8483C"))
			"star":
				studio._stamp_star(image, Color("#FFD23C"))
			"heart":
				studio._stamp_heart(image, Color("#FF3D6A"))
			_:
				studio._stamp_ring(image, Color("#5AB8FF"))
		var seen := image.get_used_rect()
		var side := maxi(seen.size.x, seen.size.y)
		_stamp_art[ident] = ImageTexture.create_from_image(image.get_region(Rect2i(seen.get_center() - Vector2i(side, side) / 2, Vector2i(side, side))))
	return _stamp_art[ident]
