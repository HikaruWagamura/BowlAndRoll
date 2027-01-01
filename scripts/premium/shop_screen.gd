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
	if menu.live_net == null and menu.profile != null and not menu.profile.needs_username():
		menu._ensure_live_net.call_deferred()
	var selling: bool = menu.gold_store != null and menu.gold_store.ready_to_sell()
	if menu.shop_cat == "gold" and not selling:
		menu.shop_cat = "bowls"
	head("Shop", "Win gold, spend it here", menu._show.bind("home"))
	_purse()
	var y := T + 76.0
	var names: Array = []
	var at := 0
	var tabs := TABS.duplicate()
	if selling:
		tabs.append(["gold", "Gold"])
	for i in tabs.size():
		names.append(tabs[i][1])
		if tabs[i][0] == menu.shop_cat:
			at = i
	choice(col, names, at, 14, y, 362, 46, func(i: int) -> void:
		menu._tap()
		menu._set_shop_cat(str(tabs[i][0]))
	)
	y += 54.0
	var goods: Array = []
	for product in menu.ClubEconomy.products():
		if str(product.get("cat", "")) == menu.shop_cat and str(product.get("kind", "")) != "iap":
			goods.append(product)
	match menu.shop_cat:
		"gold":
			_gold(y)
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
	if menu.gold_store != null and menu.gold_store.ready_to_sell():
		Kit.button(col, "", 376.0 - w, T + 12.0, w, 50, menu._set_shop_cat.bind("gold"), "Get gold")


## Gold for real money. The price is always the one the store gave us, in the
## player's own currency.
func _gold(y: float) -> void:
	var store = menu.gold_store
	var packs: Array = store.packs()
	var tall := 92.0
	var content := scroll_area(y, nav_room(), packs.size() * (tall + 10.0) + 96.0)
	for i in packs.size():
		var pack: Dictionary = packs[i]
		var top := 10.0 + i * (tall + 10.0)
		var card := Kit.area(content, 14, top, 362, tall)
		Kit.plate(card, "goldcard" if bool(pack["best"]) else "card", 0, 0, 362, tall)
		# A taller pile for a bigger pack.
		var base := 30.0 + 10.0 * floorf((i + 1) / 3.0)
		for n in i + 2:
			Kit.coin(card, 22.0 + 15.0 * (n % 3) + 7.0 * floorf(n / 3.0), base - 20.0 * floorf(n / 3.0), 32)
		Kit.text(card, Kit.thousands(int(pack["gold"])), 104, 15 if bool(pack["best"]) else 20, 130, 38, 29)
		Kit.text(card, "Best value" if bool(pack["best"]) else "gold", 104, 53 if bool(pack["best"]) else 55, 140, 20, 14, Kit.GOLD if bool(pack["best"]) else Kit.SOFT, "extra")
		var waiting: bool = store.busy == str(pack["id"])
		var hit := Kit.button(card, "gold", 246, 23, 102, 46, menu._buy_gold.bind(str(pack["id"])), "%s gold for %s" % [pack["gold"], pack["price"]])
		var label := "Wait" if waiting else str(pack["price"])
		var size := 18.0
		while size > 11.0 and Kit.width_of(label, size) > 90.0:
			size -= 1.0
		Kit.text(hit.face, label, 0, -1, 102, 46, size, Kit.GOLD_INK, "black", HORIZONTAL_ALIGNMENT_CENTER).remove_theme_color_override("font_shadow_color")
		if store.busy != "":
			hit.face.modulate = Color(0.70, 0.70, 0.76)
	var note := Kit.wrap(Kit.text(content, "Real money, paid through %s. Everything gold buys can also be won by playing." % ("the App Store" if store.platform == "apple" else "Google Play"), 30, packs.size() * (tall + 10.0) + 16.0, 330, 44, 13, Kit.SOFT, "bold"))
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _specials(goods: Array, y: float) -> void:
	# The small pack and the big pack of each share one card.
	var half := goods.size() / 2
	var tall := 150.0
	var content := scroll_area(y, nav_room(), half * (tall + 12.0) + 26.0)
	for i in half:
		var product: Dictionary = goods[i]
		var ident := str(product["payload"])
		var info: Dictionary = menu.ClubEconomy.special_of(ident)
		var card := Kit.area(content, 14, 10.0 + i * (tall + 12.0), 362, tall)
		Kit.art(card, Kit.tex("ui/spec_%s.webp" % ident), -24, -24, 410, 198, "fill")
		var image: Texture2D = menu.bowl_picture({"special": ident})
		Kit.art(card, Kit.tex("ui/shadow.png"), 18, 116, 108, 28, "fill").modulate = Color(1, 1, 1, 0.75)
		if image != null:
			Kit.art(card, image, -4, 1, 148, 148)
		var name_row := Kit.text(card, menu.Ui.plain(str(info["name"])), 142, 8, 140, 30, 22)
		name_row.clip_text = false
		var have := int(menu.profile.special_count(ident))
		var tag := Kit.area(card, 270, 11, 82, 24)
		Kit.plate(tag, "well", 0, 0, 82, 24)
		Kit.text(tag, "You have %s" % (str(have) if have < 100 else "99+"), 0, 0, 82, 24, 12, Kit.WHITE, "extra", HORIZONTAL_ALIGNMENT_CENTER)
		Kit.wrap(Kit.text(card, str(info["blurb"]), 142, 37, 210, 36, 13, Kit.WHITE, "bold")).vertical_alignment = VERTICAL_ALIGNMENT_TOP
		_pack(card, goods[i], 4, 142, "smooth_gold", Kit.GOLD_INK)
		_pack(card, goods[i + half], 12, 250, "smooth_dark", Kit.WHITE)


## "4 for 36", with the diamond price under it.
func _pack(card: Control, product: Dictionary, many: int, x: float, plate_name: String, ink: Color) -> void:
	var w := 102.0
	var gold := int(product.get("gold", 0))
	var gems := int(product.get("diamonds", 0))
	var ident := str(product["id"])
	var hit := Kit.button(card, plate_name, x, 76, w, 42, menu._buy_product.bind(ident, "gold"), "%s for %d gold" % [product["name"], gold])
	if menu.profile.gold() < gold:
		hit.face.modulate = Color(0.72, 0.72, 0.78)
	var lead := "%d for" % many
	var price := Kit.thousands(gold)
	var a := Kit.width_of(lead, 12.0, "extra")
	var b := Kit.width_of(price, 16.0)
	var at := (w - a - b - 25.0) * 0.5
	for label in [
		Kit.text(hit.face, lead, at, 0, a + 4.0, 41, 12, ink, "extra"),
		Kit.text(hit.face, price, at + a + 25.0, 0, b + 4.0, 41, 16, ink),
	]:
		if ink == Kit.GOLD_INK:
			label.remove_theme_color_override("font_shadow_color")
	Kit.coin(hit.face, at + a + 5.0, 12, 17)
	if gems > 0:
		var other := Kit.button(card, "", x, 119, w, 28, menu._buy_product.bind(ident, "diamonds"), "%s for %d diamonds" % [product["name"], gems])
		var line := "or %d" % gems
		var lw := Kit.width_of(line, 13.0, "extra") + 20.0
		Kit.text(other.face, line, (w - lw) * 0.5, 0, 60, 26, 13, Kit.WHITE, "extra")
		Kit.gem(other.face, (w + lw) * 0.5 - 16.0, 5, 16)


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
