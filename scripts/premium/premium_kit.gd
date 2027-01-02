extends RefCounted

## The premium look: plates, buttons, bowls, crests, and type.
## Everything is laid out in design points on a 390 wide phone. S turns those
## into the game's 540 wide canvas. Load this with preload, not a class name:
## an over-the-air pack cannot register a new global class.

const PlateScript := preload("res://scripts/premium/plate.gd")
const PressScript := preload("res://scripts/premium/press.gd")
const TouchScrollScript := preload("res://scripts/touch_scroll.gd")
const BLACK := preload("res://assets/fonts/Inter-Black.otf")
const EXTRA := preload("res://assets/fonts/Inter-ExtraBold.otf")
const BOLD := preload("res://assets/fonts/Inter-Bold.ttf")
const FOIL := preload("res://shaders/foil_text.gdshader")

const S := 540.0 / 390.0
const ART := "res://assets/premium/"
const WHITE := Color.WHITE
const SOFT := Color("#D3E0FF")
const GOLD := Color("#FFE08A")
const GOLD_SOFT := Color("#FFE3A0")
const GOLD_INK := Color("#2B1700")
const UP := Color("#6BF5AE")
const DOWN := Color("#FF98A5")
const NIGHT := Color("#070E26")

## Plate name to shadow padding and corner radius, in design points.
const PLATES := {
	"gold": Vector2(34, 19),
	"smooth_gold": Vector2(34, 16),
	"smooth_dark": Vector2(4, 16),
	"navy": Vector2(20, 17),
	"key": Vector2(20, 16),
	"key_on": Vector2(20, 16),
	"hero": Vector2(30, 22),
	"hero_steel": Vector2(30, 22),
	"sky": Vector2(34, 19),
	"card": Vector2(24, 21),
	"goldcard": Vector2(32, 21),
	"track": Vector2(4, 18),
	"tab_on": Vector2(12, 14),
	"pill": Vector2(2, 18),
	"well": Vector2(2, 13),
	"tile_red": Vector2(30, 22),
	"tile_purple": Vector2(30, 22),
	"tile_green": Vector2(30, 22),
	"tile_orange": Vector2(30, 22),
	"nav": Vector2(30, 0),
	"navbar": Vector2(30, 27),
	"nav_on": Vector2(24, 18),
	"green": Vector2(2, 15),
	"chip_w": Vector2(6, 11),
	"chip_l": Vector2(6, 11),
	"chip_d": Vector2(6, 11),
	"chip_none": Vector2(6, 11),
	"row": Vector2(20, 18),
	"row_tint": Vector2(2, 18),
	"row_gold": Vector2(22, 18),
	"row_1": Vector2(20, 18),
	"row_2": Vector2(20, 18),
	"row_3": Vector2(20, 18),
	"line": Vector2(1, 13),
	"line_up": Vector2(1, 13),
	"line_down": Vector2(1, 13),
	"line_you": Vector2(1, 13),
	"bar_blue": Vector2(12, 7),
	"bar_gold": Vector2(12, 5),
	"coin": Vector2(1, 12),
	"halo": Vector2(0, 95),
	"shadow": Vector2(0, 60),
	"tier_legend": Vector2(22, 21),
	"tier_champion": Vector2(22, 21),
	"tier_international": Vector2(22, 21),
	"tier_national": Vector2(22, 21),
	"tier_county": Vector2(22, 21),
	"tier_clubskip": Vector2(22, 21),
	"tier_skip": Vector2(22, 21),
	"tier_vice": Vector2(22, 21),
	"tier_second": Vector2(22, 21),
	"tier_lead": Vector2(22, 21),
	"ring_gold": Vector2(34, 21),
}

## Every bowl colour in the kit has its own picture. The second value tints
## that player's row.
const BOWLS := {
	"club": Color("#D9283A"), "red": Color("#C81A2A"), "crimson": Color("#9A1C34"),
	"tangerine": Color("#E2621C"), "gold": Color("#C08D12"), "lime": Color("#5FA82C"),
	"forest": Color("#23894F"), "mint": Color("#1F9C74"), "ice": Color("#2FA6BE"),
	"teal": Color("#16858F"), "royal": Color("#2A62F0"), "navy": Color("#2B4691"),
	"violet": Color("#7A45EE"), "magenta": Color("#C0257E"), "rose": Color("#D05878"),
	"coral": Color("#E8593C"), "copper": Color("#A8592C"), "chalk": Color("#7E8AA6"),
	"cream": Color("#A3906A"), "slate": Color("#64718A"), "charcoal": Color("#565B6B"),
	"black": Color("#6A5320"),
}

## Handed out to people with no colour of their own. All easy to tell apart.
const LENT: PackedStringArray = ["royal", "forest", "tangerine", "violet", "teal", "chalk", "magenta", "gold", "red", "black", "mint", "navy", "coral"]

## Your bowl when a plain colour is not the whole story. "me" draws it.
static var mine: Texture2D

static var _tex := {}
static var _box := {}
static var _tight := {}


static func tex(path: String) -> Texture2D:
	if not _tex.has(path):
		var full := ART + path
		_tex[path] = load(full) if ResourceLoader.exists(full) else null
	return _tex[path] as Texture2D


static func box(plate: String) -> StyleBoxTexture:
	if not _box.has(plate):
		var made := StyleBoxTexture.new()
		made.texture = tex("ui/%s.png" % plate)
		var fit: Vector2 = PLATES.get(plate, Vector2(0, 12))
		var edge := (fit.x + fit.y) * S * 2.0 + 1.0
		if made.texture != null:
			# A round plate has no straight edge left to stretch.
			var side := minf(made.texture.get_width(), made.texture.get_height())
			edge = minf(edge, side * 0.5 - 1.0)
		made.set_texture_margin_all(edge)
		_box[plate] = made
	return _box[plate] as StyleBoxTexture


static func bowl_id(ident: String, who: String = "") -> String:
	if BOWLS.has(ident):
		return ident
	# Someone on an older build has no colour to share. Keep theirs the same
	# every time instead of picking a new one.
	var h := 7
	for i in who.length():
		h = (h * 31 + who.unicode_at(i)) % 9973
	return LENT[h % LENT.size()]


static func bowl_tex(ident: String, who: String = "") -> Texture2D:
	if ident == "me" and mine != null:
		return mine
	return tex("bowls/bowl_%s.webp" % bowl_id(ident, who))


static func bowl_tint(ident: String, who: String = "") -> Color:
	return BOWLS[bowl_id(ident, who)]


static func put(parent: Node, node: Control, x: float, y: float, w: float, h: float) -> Control:
	node.position = Vector2(x, y) * S
	node.size = Vector2(w, h) * S
	parent.add_child(node)
	return node


static func area(parent: Node, x: float, y: float, w: float, h: float) -> Control:
	var node := Control.new()
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return put(parent, node, x, y, w, h)


static func plate(parent: Node, name: String, x: float, y: float, w: float, h: float, tint := Color.WHITE) -> Control:
	var node: Control = PlateScript.new()
	if name == "lit":
		# The one you picked: lit blue with a bright lip.
		var glow := StyleBoxFlat.new()
		glow.bg_color = Color("#2F6BFF")
		glow.border_color = Color("#9CC2FF")
		glow.border_width_top = 3
		glow.set_corner_radius_all(int(minf(h * 0.5, 15.0) * S * 2.0))
		glow.shadow_color = Color(0.18, 0.42, 1.0, 0.55)
		glow.shadow_size = 12
		node.dress(glow, 0.0)
		return put(parent, node, x, y, w, h)
	if name == "track" and h < 40.0:
		# The drawn trough has corners taller than this. Cut a plain one.
		var trough := StyleBoxFlat.new()
		trough.bg_color = Color(0.01, 0.025, 0.09, 0.92)
		trough.border_color = Color(0.36, 0.5, 0.92, 0.4)
		trough.set_border_width_all(2)
		trough.set_corner_radius_all(int(h * S))
		node.dress(trough, 0.0)
		return put(parent, node, x, y, w, h)
	node.dress(box(name), (PLATES.get(name, Vector2.ZERO) as Vector2).x * S)
	node.self_modulate = tint
	return put(parent, node, x, y, w, h)


## how: "fit" keeps the shape inside the box, "cover" fills it and crops.
static func art(parent: Node, image: Texture2D, x: float, y: float, w: float, h: float, how: String = "fit") -> TextureRect:
	var node := TextureRect.new()
	node.texture = image
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if how == "cover" else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if how == "fill":
		node.stretch_mode = TextureRect.STRETCH_SCALE
	node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	put(parent, node, x, y, w, h)
	return node


static func icon(parent: Node, name: String, x: float, y: float, side: float, tint := Color.WHITE) -> TextureRect:
	var node := art(parent, tex("ui/i_%s.png" % name), x, y, side, side)
	node.modulate = tint
	return node


## A bowl sitting on something, with a soft shadow under it.
static func bowl(parent: Node, ident: String, x: float, y: float, side: float, who: String = "") -> TextureRect:
	art(parent, tex("ui/shadow.png"), x + side * 0.08, y + side * 0.80, side * 0.92, side * 0.26, "fill")
	return art(parent, bowl_tex(ident, who), x, y, side, side)


static func crest(parent: Node, tier: String, x: float, y: float, side: float) -> TextureRect:
	return art(parent, tex("crests/crest_%s.webp" % tier), x, y, side, side)


static func fade(parent: Node, x: float, y: float, w: float, h: float, top: Color, bottom: Color) -> TextureRect:
	var ramp := Gradient.new()
	ramp.set_color(0, top)
	ramp.set_color(1, bottom)
	var made := GradientTexture2D.new()
	made.gradient = ramp
	made.width = 4
	made.height = 128
	made.fill_from = Vector2(0, 0)
	made.fill_to = Vector2(0, 1)
	return art(parent, made, x, y, w, h, "fill")


static func _font(weight: String, size: float) -> Font:
	var base: Font = BLACK if weight == "black" else (EXTRA if weight == "extra" else BOLD)
	if size < 18.0:
		return base
	# Big type is set a touch tighter, the way the designs are.
	var key := "%s%d" % [weight, int(size / 10.0)]
	if not _tight.has(key):
		var cut := FontVariation.new()
		cut.base_font = base
		cut.spacing_glyph = -int(round(clampf(size * S * 0.03, 1.0, 4.0)))
		_tight[key] = cut
	return _tight[key]


static func text(parent: Node, value: String, x: float, y: float, w: float, h: float, size: float, tint := Color.WHITE, weight: String = "black", align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var node := Label.new()
	node.text = value
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.horizontal_alignment = align
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	node.clip_text = true
	node.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	node.add_theme_font_override("font", _font(weight, size))
	node.add_theme_font_size_override("font_size", int(round(size * S)))
	node.add_theme_color_override("font_color", tint)
	if tint.get_luminance() > 0.35:
		node.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
		node.add_theme_constant_override("shadow_offset_x", 0)
		node.add_theme_constant_override("shadow_offset_y", 2 if size < 30.0 else 5)
	put(parent, node, x, y, w, h)
	return node


static func wrap(node: Label) -> Label:
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	node.clip_text = false
	return node


## Gold or steel lettering. The colour runs down the height of the words.
static func foil(node: Label, metal: String = "gold") -> Label:
	var paint := ShaderMaterial.new()
	paint.shader = FOIL
	var size := float(node.get_theme_font_size("font_size"))
	var mid := node.size.y * 0.5
	paint.set_shader_parameter("top_y", mid - size * 0.40)
	paint.set_shader_parameter("tall", size * 0.80)
	if metal == "steel":
		paint.set_shader_parameter("top_tint", Color("#FFFFFF"))
		paint.set_shader_parameter("mid_tint", Color("#E3EBFA"))
		paint.set_shader_parameter("low_tint", Color("#AFC2E8"))
	node.material = paint
	return node


static func button(parent: Node, plate_name: String, x: float, y: float, w: float, h: float, on_press: Callable, spoken: String = "") -> Button:
	var node: Button = PressScript.new()
	node.dress(box(plate_name) if plate_name != "" else null, (PLATES.get(plate_name, Vector2.ZERO) as Vector2).x * S)
	if spoken != "":
		node.set("accessibility_name", spoken)
	put(parent, node, x, y, w, h)
	node.fit()
	node.pressed.connect(on_press)
	return node


static func big_button(parent: Node, caption: String, x: float, y: float, w: float, h: float, on_press: Callable, plate_name: String = "gold", size: float = 20.0) -> Button:
	var node := button(parent, plate_name, x, y, w, h, on_press, caption)
	var ink := GOLD_INK if plate_name == "gold" else WHITE
	text(node.face, caption, 0, -1, w, h, size, ink, "black", HORIZONTAL_ALIGNMENT_CENTER)
	return node


static func icon_button(parent: Node, name: String, spoken: String, x: float, y: float, side: float, on_press: Callable) -> Button:
	var node := button(parent, "navy", x, y, side, side, on_press, spoken)
	if name == "":
		return node
	icon(node.face, name, side * 0.24, side * 0.22, side * 0.52)
	return node


static func coin(parent: Node, x: float, y: float, side: float) -> TextureRect:
	return art(parent, tex("ui/coin.png"), x, y, side, side)


static func width_of(value: String, size: float, weight: String = "black") -> float:
	return _font(weight, size).get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, int(round(size * S))).x / S


static func pill(parent: Node, name: String, value: String, right: float, y: float) -> Control:
	var w := width_of(value, 14.0, "extra") + 46.0
	var node := area(parent, right - w, y, w, 36)
	plate(node, "pill", 0, 0, w, 36)
	icon(node, name, 11, 10, 16, GOLD)
	text(node, value, 33, 0, w - 38.0, 36, 14, GOLD, "extra")
	return node


## A rising line of numbers with its fill. Give it at least two.
static func graph(parent: Node, values: Array, x: float, y: float, w: float, h: float, tint: Color, thick: float = 2.6) -> Control:
	var node := area(parent, x, y, w, h)
	if values.size() < 2:
		return node
	var lo := INF
	var hi := -INF
	for v in values:
		lo = minf(lo, float(v))
		hi = maxf(hi, float(v))
	var room := maxf(hi - lo, 1.0)
	var inset := thick * 1.8
	var points := PackedVector2Array()
	for i in values.size():
		var px := inset + (w - inset * 2.0) * float(i) / float(values.size() - 1)
		var py := h - inset - (float(values[i]) - lo) / room * (h - inset * 2.0)
		points.append(Vector2(px, py) * S)
	node.draw.connect(func() -> void:
		var fill := points.duplicate()
		fill.append(Vector2(points[points.size() - 1].x, h * S))
		fill.append(Vector2(points[0].x, h * S))
		var shades := PackedColorArray()
		for p in fill:
			shades.append(Color(tint, lerpf(0.42, 0.0, clampf(p.y / (h * S), 0.0, 1.0))))
		if absf(hi - lo) > 0.01 or lo == hi:
			node.draw_polygon(fill, shades)
		if thick > 3.0:
			node.draw_polyline(points, Color(tint, 0.28), thick * S * 2.6, true)
		node.draw_polyline(points, tint, thick * S, true)
		node.draw_circle(points[points.size() - 1], thick * S * 1.25, Color.WHITE, true, -1.0, true)
	)
	return node


## A picture with rounded corners.
static func picture(parent: Node, image: Texture2D, x: float, y: float, w: float, h: float, round_by: float = 18.0, fill := Color("#0B1738")) -> Panel:
	var frame := Panel.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var skin := StyleBoxFlat.new()
	skin.bg_color = fill
	skin.set_corner_radius_all(int(round_by * S))
	frame.add_theme_stylebox_override("panel", skin)
	put(parent, frame, x, y, w, h)
	if image != null:
		art(frame, image, 0, 0, w, h, "cover")
	return frame


static func gem(parent: Node, x: float, y: float, side: float) -> Control:
	var node := area(parent, x, y, side, side)
	node.draw.connect(func() -> void:
		var u := side * S
		var at := func(px: float, py: float) -> Vector2: return Vector2(px, py) * u
		var faces := [
			[[0.24, 0.16], [0.40, 0.42], [0.04, 0.42], "#8FDCFF"], [[0.24, 0.16], [0.76, 0.16], [0.40, 0.42], "#D8F6FF"],
			[[0.76, 0.16], [0.60, 0.42], [0.40, 0.42], "#A9E8FF"], [[0.76, 0.16], [0.96, 0.42], [0.60, 0.42], "#5FBCFF"],
			[[0.04, 0.42], [0.40, 0.42], [0.50, 0.92], "#3C9BFF"], [[0.40, 0.42], [0.60, 0.42], [0.50, 0.92], "#7FD0FF"],
			[[0.60, 0.42], [0.96, 0.42], [0.50, 0.92], "#1F6FE0"],
		]
		for f in faces:
			node.draw_colored_polygon(PackedVector2Array([at.call(f[0][0], f[0][1]), at.call(f[1][0], f[1][1]), at.call(f[2][0], f[2][1])]), Color(str(f[3])))
		var edge := PackedVector2Array([at.call(0.24, 0.16), at.call(0.76, 0.16), at.call(0.96, 0.42), at.call(0.5, 0.92), at.call(0.04, 0.42), at.call(0.24, 0.16)])
		node.draw_polyline(edge, Color("#E9FBFF"), maxf(1.0, u * 0.05), true)
	)
	return node


static func bar(parent: Node, x: float, y: float, w: float, h: float, part: float, plate_name: String = "bar_blue") -> Control:
	plate(parent, "track", x, y, w, h)
	var inside := w - 6.0
	return plate(parent, plate_name, x + 3.0, y + 3.0, maxf(h - 6.0, inside * clampf(part, 0.0, 1.0)), h - 6.0)


## A page that drags with a finger. Fill content, then call done.
static func scroller(parent: Node, x: float, y: float, w: float, h: float, tall: float) -> Control:
	var hold: ScrollContainer = TouchScrollScript.new()
	hold.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	put(parent, hold, x, y, w, h)
	var content := Control.new()
	content.custom_minimum_size = Vector2(w, maxf(tall, h)) * S
	hold.add_child(content)
	return content


static func scroll_done(content: Control, at: int = 0) -> void:
	var hold := content.get_parent() as ScrollContainer
	hold.call("_watch", hold)
	if at > 0:
		# The page has no height until it has been laid out once.
		hold.get_tree().process_frame.connect(hold.set.bind("scroll_vertical", at), CONNECT_ONE_SHOT)


static func thousands(value: int) -> String:
	var raw := str(absi(value))
	var out := ""
	while raw.length() > 3:
		out = "," + raw.right(3) + out
		raw = raw.left(raw.length() - 3)
	return ("-" if value < 0 else "") + raw + out


static func signed(value: int) -> String:
	return "+%d" % value if value >= 0 else "\u2212%d" % absi(value)


static func ordinal(n: int) -> String:
	if n % 100 >= 11 and n % 100 <= 13:
		return "%dth" % n
	match n % 10:
		1:
			return "%dst" % n
		2:
			return "%dnd" % n
		3:
			return "%drd" % n
	return "%dth" % n


static func time_left(seconds: int) -> String:
	var s := maxi(0, seconds)
	if s >= 86400:
		return "%dd %dh" % [s / 86400, (s % 86400) / 3600]
	if s >= 3600:
		return "%dh %dm" % [s / 3600, (s % 3600) / 60]
	return "%dm" % maxi(1, s / 60)
