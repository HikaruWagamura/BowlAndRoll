extends "res://scripts/premium/screen.gd"

## The club shop. Bowls and rinks are shown as themselves, never as a swatch.

const TABS := [["bowls", "Specials"], ["rinks", "Rinks"], ["cosmetics", "Looks"], ["profiles", "You"]]


func attach(owner_menu) -> void:
	super(owner_menu)
	menu.stand.photographed.connect(func() -> void:
		if visible:
			menu._redraw_soon()
	)
	menu.rink_poster.frame_ready.connect(func(_ident: String) -> void:
		if visible and menu.shop_cat == "rinks":
			menu._redraw_soon()
	)


func build() -> void:
	backdrop("scenes/hall.webp", -60.0, 500.0).modulate = Color(0.62, 0.62, 0.72)
	Kit.fade(self, 0, 60, W, 380.0 * W / 390.0, Color(Kit.NIGHT, 0.1), Kit.NIGHT)
	var under := ColorRect.new()
	under.color = Kit.NIGHT
	under.mouse_filter = MOUSE_FILTER_IGNORE
	Kit.put(self, under, 0, 60.0 + 379.0 * W / 390.0, W, H)
	column()
	head("Shop", "Win gold, spend it here", menu._show.bind("home"))
	_purse()
	var y := T + 76.0
	var names: Array = []
	var at := 0
	for i in TABS.size():
		names.append(TABS[i][1])
		if TABS[i][0] == menu.shop_cat:
			at = i
	choice(col, names, at, 14, y, 362, 46, func(i: int) -> void:
		menu._tap()
		menu._set_shop_cat(str(TABS[i][0]))
	)
	y += 54.0
	var goods: Array = []
	for product in menu.ClubEconomy.products():
		if str(product.get("cat", "")) == menu.shop_cat and str(product.get("kind", "")) != "iap":
			goods.append(product)
	match menu.shop_cat:
		"bowls":
			_specials(goods, y)
		"rinks":
			_rinks(goods, y)
		_:
			_looks(goods, y)
	scroll_ready()


func _purse() -> void:
	var gold := Kit.thousands(menu.profile.gold())
	var gems := Kit.thousands(menu.profile.diamonds())
	var a := Kit.width_of(gold, 15.0, "extra")
	var b := Kit.width_of(gems, 15.0, "extra")
	var w := a + b + 76.0
	var pill := Kit.area(col, 376.0 - w, T + 18.0, w, 38)
	Kit.plate(pill, "pill", 0, 0, w, 38)
	Kit.coin(pill, 9, 9, 20)
	Kit.text(pill, gold, 33, 0, a + 4.0, 38, 15, Kit.GOLD, "extra")
	Kit.gem(pill, 42.0 + a, 9, 20)
	Kit.text(pill, gems, 66.0 + a, 0, b + 4.0, 38, 15, Color("#BDE9FF"), "extra")


func _specials(goods: Array, y: float) -> void:
	# The single pack and the three-pack of each share one card.
	var half := goods.size() / 2
	var tall := 164.0
	var content := scroll_area(y, nav_room(), half * (tall + 12.0) + 24.0)
	for i in half:
		var product: Dictionary = goods[i]
		var ident := str(product["payload"])
		var info: Dictionary = menu.ClubEconomy.special_of(ident)
		var tint: Color = info["fill"]
		var card := Kit.area(content, 14, 14.0 + i * (tall + 12.0), 362, tall)
		_tinted(card, 362, tall, tint)
		Kit.art(card, Kit.tex("ui/halo.png"), -30, -26, 200, 200).modulate = Color(tint.lightened(0.45), 0.9)
		var image: Texture2D = menu.bowl_picture({"special": ident})
		if image != null:
			Kit.art(card, image, 0, 0, 138, 138)
		var have := int(menu.profile.special_count(ident))
		var tag := Kit.area(card, 28, tall - 32.0, 84, 24)
		Kit.plate(tag, "well", 0, 0, 84, 24)
		Kit.text(tag, "You have %d" % have, 0, 0, 84, 24, 12, Kit.WHITE, "extra", HORIZONTAL_ALIGNMENT_CENTER)
		Kit.text(card, menu.Ui.plain(str(info["name"])), 142, 8, 200, 32, 24)
		Kit.wrap(Kit.text(card, str(info["blurb"]), 142, 40, 206, 44, 13.5, Kit.WHITE, "bold")).vertical_alignment = VERTICAL_ALIGNMENT_TOP
		for n in 2:
			var pack: Dictionary = goods[i + half * n]
			var x := 142.0 + 106.0 * n
			Kit.text(card, "4 bowls" if n == 0 else "12 bowls", x, 84, 100, 18, 12, Kit.WHITE, "extra", HORIZONTAL_ALIGNMENT_CENTER)
			_price(card, pack, x, 103, 100)


func _tinted(card: Control, w: float, h: float, tint: Color) -> void:
	Kit.plate(card, "card", 0, 0, w, h)
	var frame := Kit.picture(card, null, 2, 2, w - 4.0, h - 6.0, 20, Color(tint.darkened(0.45), 0.9))
	var ramp := Kit.fade(frame, 0, 0, w, h, Color(tint, 0.75), Color(tint.darkened(0.7), 0.6))
	(ramp.texture as GradientTexture2D).fill_to = Vector2(1, 1)
	(ramp.texture as GradientTexture2D).width = 64


## Gold to buy it. Diamonds sit under it for anyone who has some.
func _price(card: Control, product: Dictionary, x: float, y: float, w: float) -> void:
	var gold := int(product.get("gold", 0))
	var gems := int(product.get("diamonds", 0))
	var ident := str(product["id"])
	var enough: bool = menu.profile.gold() >= gold
	var hit := Kit.button(card, "gold", x, y, w, 34, menu._buy_product.bind(ident, "gold"), "%s for %d gold" % [product["name"], gold])
	if not enough:
		hit.face.modulate = Color(0.70, 0.70, 0.76)
	var words := Kit.thousands(gold)
	var wide := Kit.width_of(words, 16.0) + 24.0
	Kit.coin(hit.face, (w - wide) * 0.5, 7, 19)
	Kit.text(hit.face, words, (w - wide) * 0.5 + 23.0, -1, 70, 34, 16, Kit.GOLD_INK)
	if gems > 0:
		var other := Kit.button(card, "", x, y + 36.0, w, 22, menu._buy_product.bind(ident, "diamonds"), "%s for %d diamonds" % [product["name"], gems])
		var line := "or %d" % gems
		var lw := Kit.width_of(line, 13.0, "extra") + 20.0
		Kit.text(other.face, line, (w - lw) * 0.5, 0, 70, 22, 13, Color("#D6EEFF"), "extra")
		Kit.gem(other.face, (w + lw) * 0.5 - 16.0, 3, 16)


## Yours already: use it, or say it is in use.
func _use(card: Control, product: Dictionary, x: float, y: float, w: float) -> void:
	if menu._product_equipped(product):
		Kit.plate(card, "green", x, y, w, 34)
		Kit.text(card, "In use", x, y, w, 34, 15, Kit.WHITE, "extra", HORIZONTAL_ALIGNMENT_CENTER)
		return
	var hit := Kit.button(card, "sky", x, y, w, 34, menu._buy_product.bind(str(product["id"]), "gold"), "Use %s" % product["name"])
	Kit.text(hit.face, "Use", 0, -1, w, 34, 16, Kit.WHITE, "extra", HORIZONTAL_ALIGNMENT_CENTER)


func _rinks(goods: Array, y: float) -> void:
	var tall := 204.0
	var content := scroll_area(y, nav_room(), goods.size() * (tall + 14.0) + 24.0)
	for i in goods.size():
		var product: Dictionary = goods[i]
		var ident := str(product["payload"])
		var top := 8.0 + i * (tall + 14.0)
		var card := Kit.area(content, 14, top, 362, tall)
		var used: bool = menu._product_equipped(product)
		if used:
			Kit.plate(card, "ring_gold", 0, 0, 362, tall)
		Kit.plate(card, "card", 0, 0, 362, tall)
		menu.rink_poster.request(ident)
		var frame := Kit.picture(card, menu.rink_poster.texture_of(ident), 4, 4, 354, tall - 10.0, 18)
		Kit.fade(frame, 0, 76, 354, tall - 86.0, Color(0.02, 0.04, 0.12, 0), Color(0.02, 0.04, 0.12, 0.95))
		Kit.text(card, str(product["name"]), 18, tall - 78.0, 216, 30, 22)
		var row: Dictionary = menu.ClubEconomy.arena_of(ident)
		var note := Kit.wrap(Kit.text(card, str(row["blurb"]), 18, tall - 49.0, 210, 38, 12.5, Kit.SOFT, "bold"))
		note.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		if menu.profile.owns_item(str(product["id"])) or ident == "club":
			_use(card, product, 242, tall - 54.0, 104)
		else:
			_price(card, product, 242, tall - 76.0, 104)


func _looks(goods: Array, y: float) -> void:
	var tall := 190.0
	var rows := ceilf(goods.size() / 2.0)
	var content := scroll_area(y, nav_room(), rows * (tall + 12.0) + 24.0)
	for i in goods.size():
		var product: Dictionary = goods[i]
		var kind := str(product["kind"])
		var card := Kit.area(content, 14.0 + 186.0 * float(i % 2), 8.0 + (tall + 12.0) * floorf(i / 2.0), 176, tall)
		if menu._product_equipped(product):
			Kit.plate(card, "ring_gold", 0, 0, 176, tall)
		Kit.plate(card, "card", 0, 0, 176, tall)
		_picture_of(card, product, kind)
		Kit.text(card, str(product["name"]).trim_suffix(" set"), 8, 100, 160, 24, 16, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
		if menu.profile.owns_item(str(product["id"])) and kind != "exchange":
			_use(card, product, 28, 134, 120)
		elif int(product.get("gold", 0)) > 0:
			_price(card, product, 28, 128, 120)
		else:
			Kit.text(card, "Earned in play" if kind == "title" else "Yours", 8, 134, 160, 24, 13, Kit.GOLD_SOFT, "extra", HORIZONTAL_ALIGNMENT_CENTER)


func _picture_of(card: Control, product: Dictionary, kind: String) -> void:
	var payload := str(product.get("payload", ""))
	match kind:
		"kit_skin", "kit_pal":
			Kit.art(card, Kit.tex("ui/halo.png"), 22, -14, 132, 132).modulate = Color(0.55, 0.72, 1.0, 0.8)
			var kit := {"bowl_skin": payload, "bowl_color": menu.profile.bowl_color} if kind == "kit_skin" else {"bowl_skin": "both", "bowl_color": int(payload)}
			var image: Texture2D = menu.bowl_picture(kit)
			if image != null:
				Kit.art(card, image, 40, 2, 96, 96)
		"grass", "carpet":
			var look: Dictionary = menu.ClubEconomy.grass_of(payload) if kind == "grass" else menu.ClubEconomy.carpet_of(payload)
			_turf(card, look.get("a", Color.GREEN), look.get("b", Color.DARK_GREEN), kind == "grass")
		"light":
			_sky(card, float(menu.ClubEconomy.light_of(payload).get("sky", 0.0)))
		"exchange":
			for n in 3:
				Kit.gem(card, 40.0 + 28.0 * n, 34.0 - 14.0 * float(n == 1), 42)
		"frame":
			var ring: Color = menu.ClubEconomy.frame_of(payload).get("color", Kit.GOLD)
			menu.face_badge(card, 54, 18, 68, ring)
		_:
			if kind == "title":
				Kit.crest(card, Ranked.TIERS[absi(payload.hash()) % Ranked.TIERS.size()], 46, 6, 84)
			else:
				Kit.art(card, Kit.tex("scenes/crown.webp"), 46, 14, 84, 72)


## A strip of the real thing, mown in stripes and running away from you.
func _turf(card: Control, a: Color, b: Color, grass: bool) -> void:
	var frame := Kit.picture(card, null, 6, 6, 164, 88, 17, b)
	var node := Kit.area(frame, 0, 0, 164, 88)
	node.draw.connect(func() -> void:
		var s := node.size
		for i in 7:
			var near_a := -0.55 + 0.30 * i
			var far_a := 0.23 + 0.077 * i
			node.draw_colored_polygon(PackedVector2Array([Vector2(far_a, 0) * s, Vector2(far_a + 0.077, 0) * s, Vector2(near_a + 0.30, 1) * s, Vector2(near_a, 1) * s]), a if i % 2 == 0 else b)
	)
	var nap := Kit.art(frame, Kit.tex("match/turf.webp"), 0, 0, 164, 88, "cover")
	nap.modulate = Color(1, 1, 1, 0.20 if grass else 0.09)
	Kit.bowl(frame, "chalk", 92, 24, 44)
	Kit.art(frame, Kit.bowl_tex(your_bowl()), 40, 30, 50, 50)


func _sky(card: Control, night: float) -> void:
	var frame := Kit.picture(card, null, 6, 6, 164, 88, 17)
	Kit.fade(frame, 0, 0, 164, 88, Color("#3E8BE8").lerp(Color("#0A1238"), night), Color("#CDE6FF").lerp(Color("#4A3A78"), night))
	Kit.art(frame, Kit.tex("match/clubhouse.webp"), 0, 14, 164, 82)
	Kit.icon(frame, "sun" if night < 0.5 else "star", 122, 8, 26, Color("#FFE27A"))
