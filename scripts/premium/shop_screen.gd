extends "res://scripts/premium/screen.gd"

## The club showroom. The front shows a few things from every shelf, a shelf
## shows everything on it, and anything can be seen full size and tried.

const PHOTO := preload("res://shaders/shop_photo.gdshader")
const SHELVES := [
	{"id": "fancy", "name": "Showpiece bowls", "line": "Painted, glowing, one of a kind"},
	{"id": "halls", "name": "Indoor halls", "line": "Quick carpet, no wind, no rain"},
	{"id": "floors", "name": "Painted floors", "line": "Goes down on any rink you own"},
	{"id": "rinks", "name": "Outdoor rinks", "line": "From the pier to the Alps"},
	{"id": "lights", "name": "Skies and floodlights", "line": "Changes every outdoor rink"},
	{"id": "specials", "name": "Special bowls", "line": "One a side, each end"},
	{"id": "carpets", "name": "Carpets", "line": "For your indoor halls"},
	{"id": "lawns", "name": "Lawns", "line": "For your outdoor rinks"},
	{"id": "colours", "name": "Classic bowls", "line": "Plain colours and club patterns"},
	{"id": "you", "name": "Frames, titles and more", "line": "Shown on your page"},
]
## The names the rest of the game uses for parts of the shop.
const DOORS := {"bowls": "specials", "rinks": "rinks", "cosmetics": "fancy", "profiles": "you"}
const GRADES := {
	"legendary": [Color("#FFB52E"), "LEGENDARY"],
	"epic": [Color("#B874FF"), "EPIC"],
	"rare": [Color("#45B0FF"), "RARE"],
	"common": [Color("#6F86B8"), "CLASSIC"],
}
const TRY_ON := ["arena", "surface", "carpet", "grass", "light", "kit_skin", "kit_pal"]

var shelf := ""
## The thing being looked at full size, or nothing.
var seen := {}
var _hero: Control
var _hero_at := 0
var _tick: Timer
var _trying := false
var _cheer := false


func attach(owner_menu) -> void:
	super(owner_menu)
	menu.stand.photographed.connect(func() -> void:
		if visible:
			menu._redraw_soon()
	)
	visibility_changed.connect(_came_or_went)
	_tick = Timer.new()
	_tick.wait_time = 5.0
	_tick.timeout.connect(_next_hero)


## The front door, unless you are back from trying something.
func _came_or_went() -> void:
	if visible:
		_trying = false
	elif not _trying:
		seen = {}
		shelf = ""
		menu.shop_cat = ""


func build() -> void:
	if menu.shop_cat != "":
		shelf = str(DOORS.get(menu.shop_cat, menu.shop_cat))
		menu.shop_cat = ""
		seen = {}
	menu.nav.visible = seen.is_empty()
	if not seen.is_empty():
		_preview()
		return
	Kit.fade(self, 0, 0, W, 420.0, Color("#1C3488"), Kit.NIGHT)
	Kit.art(self, Kit.tex("ui/rays.webp"), W * 0.5 - 300.0, T - 180.0, 600, 600).modulate = Color(0.6, 0.75, 1.0, 0.20)
	column()
	if shelf == "":
		_front()
	else:
		_shelf()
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


# ------------------------------------------------------------ what is for sale

func _shelf_of(product: Dictionary) -> String:
	match str(product["kind"]):
		"kit_skin":
			return "fancy" if menu.Kit.FANCY.has(product["payload"]) else "colours"
		"kit_paint":
			return "fancy"
		"kit_pal":
			return "colours"
		"arena":
			return "halls" if bool(Economy.arena_of(str(product["payload"]))["indoor"]) else "rinks"
		"surface":
			return "floors"
		"carpet":
			return "carpets"
		"grass":
			return "lawns"
		"light":
			return "lights"
		"pack", "pack3":
			return "specials"
		"iap":
			return ""
	return "you"


func _goods(ident: String) -> Array:
	return Economy.products().filter(func(product: Dictionary) -> bool: return _shelf_of(product) == ident)


static func grade_of(product: Dictionary) -> String:
	var gold := int(product.get("gold", 0))
	return "legendary" if gold >= 1200 else ("epic" if gold >= 750 else ("rare" if gold >= 300 else "common"))


func _mine(product: Dictionary) -> bool:
	return menu.profile.owns_item(str(product["id"])) or str(product["id"]) == "arena_club"


func _day() -> int:
	return int(Time.get_unix_time_from_system() / 86400.0)


## A few from a shelf, different ones each day, and not what you have.
func _some(goods: Array, many: int) -> Array:
	var left := goods.filter(func(product: Dictionary) -> bool: return int(product["gold"]) > 0 and not _mine(product))
	if left.size() < many:
		left = goods
	var out: Array = []
	for i in mini(many, left.size()):
		out.append(left[(_day() * many + i) % left.size()])
	return out


# ------------------------------------------------------------------- pictures

func _photo_of(product: Dictionary) -> Texture2D:
	var what := str(product["payload"])
	var path := ""
	match str(product["kind"]):
		"arena":
			path = "rinks/%s.webp" % what
		"light":
			path = "rinks/light_%s.webp" % what
		"surface", "carpet", "grass":
			path = "ground/%s_%s.webp" % [product["kind"], what]
		"pack", "pack3":
			path = "ui/spec_%s.webp" % what
	return Kit.tex(path) if path != "" else null


func _bowl_kit(product: Dictionary) -> Dictionary:
	var what := str(product["payload"])
	match str(product["kind"]):
		"kit_skin":
			return {"bowl_skin": what, "bowl_color": menu.profile.bowl_color}
		"kit_pal":
			return {"bowl_skin": "both", "bowl_color": int(what)}
		"kit_paint":
			return {"bowl_skin": "photo_split", "bowl_color": 10}
		"pack", "pack3":
			return {"special": what}
	return {}


## The picture itself, in one draw: round corners, dark foot, coloured edge.
func _plate(parent: Node, image: Texture2D, tint: Color, x: float, y: float, w: float, h: float, round_by: float = 20.0, foot: float = 0.92, edge: float = 2.0) -> ColorRect:
	var made := ColorRect.new()
	made.mouse_filter = MOUSE_FILTER_IGNORE
	var paint := ShaderMaterial.new()
	paint.shader = PHOTO
	if image != null:
		paint.set_shader_parameter("photo", image)
		paint.set_shader_parameter("has_photo", true)
		paint.set_shader_parameter("photo_size", image.get_size())
	paint.set_shader_parameter("box", Vector2(w, h) * Kit.S)
	paint.set_shader_parameter("radius", round_by * Kit.S)
	paint.set_shader_parameter("edge_wide", edge * Kit.S)
	paint.set_shader_parameter("edge", tint)
	paint.set_shader_parameter("inner", tint.lerp(Color("#22387E"), 0.45))
	paint.set_shader_parameter("outer", Color("#070D28"))
	paint.set_shader_parameter("foot", foot)
	made.material = paint
	Kit.put(parent, made, x, y, w, h)
	return made


func _tag(parent: Node, grade: String, x: float, y: float) -> void:
	var tint: Color = GRADES[grade][0]
	var line: String = GRADES[grade][1]
	var w := Kit.width_of(line, 10.5, "extra") + 16.0
	var skin := StyleBoxFlat.new()
	skin.bg_color = tint
	skin.set_corner_radius_all(int(9 * Kit.S))
	var chip := Panel.new()
	chip.mouse_filter = MOUSE_FILTER_IGNORE
	chip.add_theme_stylebox_override("panel", skin)
	Kit.put(parent, chip, x, y, w, 18)
	var label := Kit.text(chip, line, 0, 0, w, 18, 10.5, Color("#0A1030"), "extra", HORIZONTAL_ALIGNMENT_CENTER)
	label.remove_theme_color_override("font_shadow_color")


## What it costs, or that you have it.
func _cost(parent: Node, product: Dictionary, right: float, y: float, size: float = 15.0) -> void:
	var tall := size + 13.0
	if _mine(product):
		var used: bool = menu._product_equipped(product)
		var word := "In use" if used else "Yours"
		var wide := Kit.width_of(word, size - 1.0, "extra") + 22.0
		Kit.plate(parent, "green" if used else "well", right - wide, y, wide, tall)
		Kit.text(parent, word, right - wide, y, wide, tall - 1.0, size - 1.0, Kit.WHITE, "extra", HORIZONTAL_ALIGNMENT_CENTER)
		return
	var words := Kit.thousands(int(product["gold"]))
	var w := Kit.width_of(words, size) + size + 24.0
	Kit.plate(parent, "well", right - w, y, w, tall)
	Kit.coin(parent, right - w + 7.0, y + 6.0, size + 1.0)
	Kit.text(parent, words, right - w + size + 13.0, y, w, tall - 1.0, size, Kit.GOLD)


## One thing for sale, as itself. Touch it to see it full size.
func _tile(parent: Node, product: Dictionary, x: float, y: float, w: float, h: float) -> void:
	var grade := grade_of(product)
	var tint: Color = GRADES[grade][0]
	var name := str(product["name"]).trim_suffix(" set")
	var hit := Kit.button(parent, "", x, y, w, h, _look_at.bind(product), name)
	var wide := w > 260.0
	var kit := _bowl_kit(product)
	_plate(hit.face, _photo_of(product), tint if not menu._product_equipped(product) else Color("#3BE08A"), 0, 0, w, h)
	if not kit.is_empty():
		var side := minf(h * 0.84, w * 0.74)
		var left := (w - side) * 0.5
		var top := h * 0.40 - side * 0.5
		Kit.art(hit.face, Kit.tex("ui/shadow.png"), left + side * 0.05, top + side * 0.80, side * 0.9, side * 0.24, "fill").modulate.a = 0.8
		var image: Texture2D = menu.bowl_picture(kit)
		if image != null:
			Kit.art(hit.face, image, left, top, side, side)
	if grade == "legendary" or grade == "epic":
		_tag(hit.face, grade, 10, 10)
	var size := 20.0 if wide else 14.5
	var label := Kit.text(hit.face, name, 12, h - (38.0 if wide else 50.0), w - (130.0 if wide else 20.0), 26, size)
	label.clip_text = true
	_cost(hit.face, product, w - 10.0, h - (40.0 if wide else 34.0), 16.0 if wide else 13.0)


func _look_at(product: Dictionary) -> void:
	menu._tap()
	if str(product["kind"]) in ["pack", "pack3"]:
		shelf = "specials"
	else:
		if shelf == "":
			shelf = _shelf_of(product)
		seen = product
	rebuild()


# ------------------------------------------------------------------ the front

func _front() -> void:
	Kit.text(col, "The Club Shop", 16, T + 12.0, 230, 28, 24)
	Kit.text(col, "Try anything before you buy", 16, T + 38.0, 230, 20, 13, Kit.SOFT, "bold")
	_purse()
	var block := 50.0 + 172.0 + 10.0 + 128.0 + 22.0
	var content := scroll_area(T + 68.0, nav_room(), 8.0 + 282.0 + 18.0 + SHELVES.size() * block + 20.0)
	_hero = Kit.area(content, 14, 8, 362, 270)
	_hero_fill()
	if _tick.get_parent() == null:
		menu.add_child(_tick)
	_tick.start()
	var y := 300.0
	for row in SHELVES:
		var ident := str(row["id"])
		var goods := _goods(ident)
		Kit.text(content, str(row["name"]), 16, y, 260, 26, 20)
		Kit.text(content, str(row["line"]), 16, y + 23.0, 260, 18, 12.5, Kit.SOFT, "bold")
		var all := "All %d" % goods.size()
		var w := Kit.width_of(all, 14.0, "extra") + 44.0
		var hit := Kit.button(content, "navy", 376.0 - w, y + 3.0, w, 34, _open.bind(ident), "See all %s" % row["name"])
		Kit.text(hit.face, all, 14, -1, w, 34, 14, Kit.WHITE, "extra")
		Kit.icon(hit.face, "right", w - 26.0, 9, 15)
		y += 50.0
		var some := _some(goods, 3)
		if some.size() > 2:
			_tile(content, some[0], 14, y, 362, 172)
			_tile(content, some[1], 14, y + 182.0, 176, 128)
			_tile(content, some[2], 200, y + 182.0, 176, 128)
		y += 172.0 + 10.0 + 128.0 + 22.0


func _open(ident: String) -> void:
	menu._tap()
	shelf = ident
	_scroll_at = 0
	_content = null
	rebuild()


## The best of each kind, a new set every day.
func _stars() -> Array:
	var out: Array = []
	for ident in ["halls", "fancy", "floors", "rinks"]:
		var best := _goods(ident).filter(func(product: Dictionary) -> bool: return int(product["gold"]) >= (500 if ident == "rinks" else 750))
		var some := _some(best, 1)
		if not some.is_empty():
			out.append(some[0])
	return out


func _next_hero() -> void:
	if not visible or shelf != "" or not seen.is_empty() or _hero == null or not is_instance_valid(_hero):
		_tick.stop()
		return
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		return
	_hero_at += 1
	_hero_fill(true)


func _hero_fill(soft: bool = false) -> void:
	var stars := _stars()
	if stars.is_empty():
		return
	var old := _hero.get_children()
	var product: Dictionary = stars[_hero_at % stars.size()]
	var tint: Color = GRADES[grade_of(product)][0]
	var hit := Kit.button(_hero, "", 0, 0, 362, 258, _look_at.bind(product), "Today: %s" % product["name"])
	_plate(hit.face, _photo_of(product), tint, 0, 0, 362, 258, 24.0, 0.96, 2.5)
	var kit := _bowl_kit(product)
	if not kit.is_empty():
		Kit.art(hit.face, Kit.tex("ui/rays.webp"), 31, -46, 300, 300).modulate = Color(tint, 0.34)
		Kit.art(hit.face, Kit.tex("ui/shadow.png"), 96, 166, 170, 40, "fill")
		var image: Texture2D = menu.bowl_picture(kit)
		if image != null:
			Kit.art(hit.face, image, 80, -2, 202, 202)
	_tag(hit.face, grade_of(product), 14, 14)
	Kit.text(hit.face, "TODAY'S PICK", 16, 176, 200, 16, 11.5, Kit.GOLD_SOFT, "extra")
	Kit.text(hit.face, str(product["name"]).trim_suffix(" set"), 16, 190, 250, 32, 25)
	Kit.text(hit.face, str(product["blurb"]).trim_prefix("A set of four. "), 16, 220, 236, 20, 12.5, Kit.SOFT, "bold").clip_text = true
	_cost(hit.face, product, 348, 206, 18)
	for i in stars.size():
		var dot := Panel.new()
		dot.mouse_filter = MOUSE_FILTER_IGNORE
		var skin := StyleBoxFlat.new()
		skin.bg_color = Color.WHITE if i == _hero_at % stars.size() else Color(1, 1, 1, 0.28)
		skin.set_corner_radius_all(int(4 * Kit.S))
		dot.add_theme_stylebox_override("panel", skin)
		Kit.put(hit.face, dot, 181.0 - stars.size() * 8.0 + i * 16.0, 245, 12, 5)
	if soft:
		hit.modulate.a = 0.0
		var fade := create_tween()
		fade.tween_property(hit, "modulate:a", 1.0, 0.45)
		fade.tween_callback(func() -> void:
			for node in old:
				if is_instance_valid(node):
					node.queue_free()
		)
	else:
		for node in old:
			node.queue_free()


# ------------------------------------------------------------------- a shelf

func _shelf() -> void:
	var row: Dictionary = SHELVES[0]
	for each in SHELVES:
		if each["id"] == shelf:
			row = each
	var y := T + 14.0
	Kit.icon_button(col, "back", "Back to the shop", 14, y, 46, _step_back)
	var title := Kit.text(col, str(row["name"]), 71, y - 1.0, 176, 28, 20)
	title.clip_text = true
	Kit.text(col, str(row["line"]), 71, y + 25.0, 176, 20, 12, Kit.SOFT, "bold").clip_text = true
	_purse()
	var goods := _goods(shelf)
	var top := T + 74.0
	if shelf == "specials":
		_specials(goods, top)
	elif shelf == "you":
		_looks(goods, top)
	elif shelf in ["halls", "rinks", "lights"]:
		var content := scroll_area(top, nav_room(), goods.size() * 212.0 + 24.0)
		for i in goods.size():
			_tile(content, goods[i], 14, 6.0 + i * 212.0, 362, 200)
	else:
		var content := scroll_area(top, nav_room(), ceilf(goods.size() / 2.0) * 184.0 + 24.0)
		for i in goods.size():
			_tile(content, goods[i], 14.0 + 186.0 * (i % 2), 6.0 + 184.0 * floorf(i / 2.0), 176, 174)


func _step_back() -> void:
	menu._tap()
	if not seen.is_empty():
		seen = {}
	else:
		shelf = ""
	rebuild()


# ----------------------------------------------------------------- full size

func _facts(product: Dictionary) -> Array:
	var what := str(product["payload"])
	match str(product["kind"]):
		"arena":
			var row: Dictionary = Economy.arena_of(what)
			var out := ["%d m wide" % int(round(Economy.half_of(row) * 2.0)), _pace_word(float(row["pace"]))]
			out.append("No wind or rain" if bool(row["indoor"]) else "Packed stands")
			return out
		"surface":
			return ["Any rink, in or out", "Yours for good"]
		"carpet":
			var row: Dictionary = Economy.carpet_of(what)
			var pile := float(row.get("pile", 0.7))
			return ["Every indoor hall", "%s pile" % ("Deep" if pile >= 1.15 else ("Thick" if pile >= 0.85 else ("Thin" if pile <= 0.5 else "Medium"))), _pace_word(float(row["pace"]))]
		"grass":
			return ["Every outdoor rink", "Yours for good"]
		"light":
			return ["Every outdoor rink", "Works in live matches"]
		"kit_skin", "kit_pal":
			return ["Set of four", "Turn it with a finger"]
		"kit_paint":
			return ["Draw, or use a photo", "Yours for good"]
	return []


func _pace_word(pace: float) -> String:
	var part := int(round((pace - 1.0) * 100.0))
	return "%d%% quicker" % part if part > 0 else ("%d%% slower" % -part if part < 0 else "Plays true")


func _preview() -> void:
	var grade := grade_of(seen)
	var tint: Color = GRADES[grade][0]
	var kit := _bowl_kit(seen)
	var name := str(seen["name"]).trim_suffix(" set")
	var gold := int(seen["gold"])
	var gems := int(seen["diamonds"])
	var mine := _mine(seen)
	var deep := 208.0 + B
	var tall := H - deep - 118.0
	var photo := _plate(self, _photo_of(seen), tint, 0, 0, W, tall + 60.0, 0.0, 1.0, 0.0)
	photo.material.set_shader_parameter("foot_from", 0.62)
	photo.material.set_shader_parameter("focus", 0.45)
	Kit.fade(self, 0, tall + 20.0, W, 41.0, Color(Kit.NIGHT, 0), Kit.NIGHT)
	Kit.fade(self, 0, 0, W, T + 110.0, Color(0.02, 0.04, 0.12, 0.75), Color(0.02, 0.04, 0.12, 0))
	if not kit.is_empty():
		var side := minf(290.0, tall * 0.66)
		var rays := Kit.art(self, Kit.tex("ui/rays.webp"), W * 0.5 - 260.0, tall * 0.52 - 260.0, 520, 520)
		rays.modulate = Color(tint, 0.34)
		rays.pivot_offset = rays.size * 0.5
		rays.create_tween().set_loops().tween_property(rays, "rotation", TAU, 60.0).from(0.0)
		stand_bowl(tall * 0.52 + side * 0.5, side, kit)
	column()
	Kit.icon_button(col, "back", "Back", 14, T + 14.0, 46, _step_back)
	_purse()
	var goods := _goods(_shelf_of(seen))
	var at := 0
	for i in goods.size():
		if goods[i]["id"] == seen["id"]:
			at = i
	for way in [-1, 1]:
		var hit := Kit.button(col, "navy", 10.0 if way < 0 else 340.0, tall * 0.52 - 20.0, 40, 40, func() -> void:
			menu._tap()
			seen = goods[posmod(at + way, goods.size())]
			rebuild()
		, "The one before" if way < 0 else "The next one")
		Kit.icon(hit.face, "back" if way < 0 else "right", 12, 11, 17)
	var y := tall - 6.0
	_tag(col, grade, 18, y)
	Kit.text(col, "%d of %d" % [at + 1, goods.size()], 272, y, 100, 18, 12, Kit.SOFT, "bold", HORIZONTAL_ALIGNMENT_RIGHT)
	Kit.text(col, name, 17, y + 20.0, 356, 38, 30)
	Kit.text(col, str(seen["blurb"]).trim_prefix("A set of four. "), 18, y + 58.0, 354, 20, 14, Kit.SOFT, "bold").clip_text = true
	var x := 18.0
	for fact in _facts(seen):
		var w := Kit.width_of(fact, 12.0, "extra") + 20.0
		Kit.plate(col, "well", x, y + 84.0, w, 26)
		Kit.text(col, fact, x, y + 84.0, w, 25, 12, Color("#D6E4FF"), "extra", HORIZONTAL_ALIGNMENT_CENTER)
		x += w + 7.0
	y = H - deep + 6.0
	var can_try := str(seen["kind"]) in TRY_ON
	if mine:
		if menu._product_equipped(seen):
			Kit.plate(col, "green", 14, y, 362, 54)
			Kit.text(col, "You are using this", 14, y, 362, 53, 19, Kit.WHITE, "extra", HORIZONTAL_ALIGNMENT_CENTER)
		else:
			Kit.big_button(col, "Use it", 14, y, 362, 54, menu._buy_product.bind(str(seen["id"]), "gold"), "sky")
	elif gold > 0:
		var short: int = gold - menu.profile.gold()
		var hit := Kit.button(col, "gold", 14, y, 362, 54, _buy.bind("gold"), "Buy for %d gold" % gold)
		if short > 0:
			hit.face.modulate = Color(0.72, 0.72, 0.78)
		var words := Kit.thousands(gold)
		var wide := Kit.width_of("Buy  " + words, 21.0) + 30.0
		var left := (362.0 - wide) * 0.5
		var buy := Kit.text(hit.face, "Buy", left, -1, 60, 53, 21, Kit.GOLD_INK)
		buy.remove_theme_color_override("font_shadow_color")
		var b := left + Kit.width_of("Buy  ", 21.0)
		Kit.coin(hit.face, b, 15, 24)
		Kit.text(hit.face, words, b + 30.0, -1, 120, 53, 21, Kit.GOLD_INK).remove_theme_color_override("font_shadow_color")
	y += 64.0
	if can_try and not mine:
		var half := 177.0 if gems > 0 else 362.0
		Kit.big_button(col, "Try it free", 14, y, half, 48, _try, "sky", 17)
	if gems > 0 and not mine:
		var hit := Kit.button(col, "navy", 199.0 if can_try else 14.0, y, 177.0 if can_try else 362.0, 48, _buy.bind("diamonds"), "Buy for %d diamonds" % gems)
		var words := "%d" % gems
		var room := 177.0 if can_try else 362.0
		var left := (room - Kit.width_of(words, 17.0) - 28.0) * 0.5
		Kit.gem(hit.face, left, 14, 20)
		Kit.text(hit.face, words, left + 27.0, -1, 80, 48, 17, Color("#D6EEFF"))
	y += 60.0
	if not mine and gold > 0:
		var have: int = menu.profile.gold()
		Kit.bar(col, 14, y + 20.0, 362, 14, float(have) / float(gold), "bar_gold")
		var line := "You have enough" if have >= gold else "%s more gold to go. Live wins pay the most." % Kit.thousands(gold - have)
		Kit.text(col, line, 14, y - 2.0, 362, 18, 12.5, Kit.SOFT, "bold", HORIZONTAL_ALIGNMENT_CENTER)
	if _cheer:
		_cheer = false
		_sparkle(tall * 0.5)


func _buy(pay: String) -> void:
	var before := _mine(seen)
	menu._buy_product(str(seen["id"]), pay)
	if not before and _mine(seen):
		_cheer = true
		rebuild()


## Gold sparks off whatever you have just bought.
func _sparkle(y: float) -> void:
	for i in 26:
		var spark := Kit.art(self, Kit.tex("match/spark.webp"), W * 0.5 - 22.0, y - 22.0, 44, 44)
		var turn := TAU * float(i) / 26.0
		var far := randf_range(110.0, 240.0)
		spark.modulate = Color("#FFD76A").lerp(Color.WHITE, randf() * 0.6)
		var add := CanvasItemMaterial.new()
		add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		spark.material = add
		var move := spark.create_tween().set_parallel(true)
		move.tween_property(spark, "position", spark.position + Vector2(cos(turn), sin(turn)) * far * Kit.S, 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUART)
		move.tween_property(spark, "modulate:a", 0.0, 0.9).set_ease(Tween.EASE_IN)
		move.chain().tween_callback(spark.queue_free)


## A game with it on, for nothing. No gold is won and nothing is written down.
func _try() -> void:
	menu._tap()
	_trying = true
	var kind := str(seen["kind"])
	var what := str(seen["payload"])
	var home := str(menu.profile.purse().get("arena", "club"))
	var inside := bool(Economy.arena_of(home)["indoor"])
	if kind == "arena":
		home = what
	elif kind == "carpet" and not inside:
		home = "indoor"
	elif kind in ["grass", "light"] and inside:
		home = "harbour"
	menu.play_requested.emit({
		"rink": "lawn", "opponent": "ai", "rival": "Marlow", "difficulty": 0, "ditch": true,
		"match_index": 1, "weather_mode": "off", "arena": home, "back": "shop", "try": {kind: what},
	})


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
