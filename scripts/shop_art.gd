class_name ShopArt
extends RefCounted

## Painted shop and profile art. One postcard per rink, four bowls per set.


static func postcard(look: Dictionary, height: float = 132.0) -> Control:
	var node := Postcard.new()
	node.look = look
	node.custom_minimum_size = Vector2(0, height)
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


static func bowls(fill: Color, ink: Color, height: float = 72.0) -> Control:
	var node := BowlFour.new()
	node.fill = fill
	node.ink = ink
	node.custom_minimum_size = Vector2(0, height)
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


static func swatch(a: Color, b: Color, height: float = 56.0) -> Control:
	var node := LawnSwatch.new()
	node.a = a
	node.b = b
	node.custom_minimum_size = Vector2(0, height)
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


class Postcard extends Control:
	var look: Dictionary = {}

	func _draw() -> void:
		if size.x < 8.0 or size.y < 8.0:
			return
		if bool(look.get("indoor", false)):
			_draw_hall()
		else:
			_draw_green()

	func _draw_green() -> void:
		var sky: Color = look.get("sky", Color(0.34, 0.60, 0.95))
		var horizon: Color = look.get("horizon", Color(0.70, 0.84, 0.96))
		var hill: Color = look.get("hill", Color(0.45, 0.58, 0.62))
		var grass: Color = look.get("grass", Color(0.20, 0.72, 0.28))
		var grass_b: Color = look.get("grass_b", grass.darkened(0.15))
		var half := float(look.get("half", 6.0))
		var span := clampf((half - 6.0) / 12.0, 0.0, 1.0)
		var green_w := size.x * lerpf(0.46, 0.94, span)
		var left := (size.x - green_w) * 0.5
		_gradient(sky, horizon, 0.0, size.y * 0.62)
		draw_colored_polygon(PackedVector2Array([
			Vector2(0, size.y * 0.34),
			Vector2(size.x * 0.28, size.y * 0.18),
			Vector2(size.x * 0.55, size.y * 0.36),
			Vector2(0, size.y * 0.42),
		]), hill)
		draw_colored_polygon(PackedVector2Array([
			Vector2(size.x, size.y * 0.32),
			Vector2(size.x * 0.70, size.y * 0.16),
			Vector2(size.x * 0.46, size.y * 0.34),
			Vector2(size.x, size.y * 0.44),
		]), hill.lightened(0.08))
		var extra := str(look.get("extra", ""))
		if extra == "sea":
			draw_rect(Rect2(0, size.y * 0.40, size.x, size.y * 0.10), Color(0.18, 0.46, 0.72))
		elif extra == "dunes":
			draw_circle(Vector2(size.x * 0.22, size.y * 0.46), size.y * 0.16, Color(0.82, 0.66, 0.40))
			draw_circle(Vector2(size.x * 0.78, size.y * 0.48), size.y * 0.14, Color(0.74, 0.56, 0.32))
		if extra == "stands" or extra == "pylons":
			_stands()
		var bank := Color(0.34, 0.48, 0.24)
		draw_rect(Rect2(0, size.y * 0.50, size.x, size.y * 0.50), bank)
		var green := Rect2(left, size.y * 0.48, green_w, size.y * 0.52)
		draw_rect(green, grass)
		var stripe_h := maxf(4.0, size.y * 0.045)
		var y := green.position.y
		var flip := false
		while y < green.end.y:
			if flip:
				draw_rect(Rect2(green.position.x, y, green.size.x, stripe_h), grass_b)
			flip = not flip
			y += stripe_h
		draw_rect(Rect2(green.position.x, green.position.y, 2.0, green.size.y), Color(0.96, 0.96, 0.94))
		draw_rect(Rect2(green.end.x - 2.0, green.position.y, 2.0, green.size.y), Color(0.96, 0.96, 0.94))
		_trees(left, green.end.x)
		_house(left + green_w * 0.5)
		if bool(look.get("flood", false)):
			_beams()
		_badge("%d m" % int(look.get("metres", 12)))

	func _draw_hall() -> void:
		var wall: Color = look.get("house", Color(0.88, 0.90, 0.94))
		var ceiling: Color = look.get("roof", Color(0.12, 0.16, 0.22))
		var floor_a: Color = look.get("grass", Color(0.55, 0.74, 0.92))
		var floor_b: Color = look.get("grass_b", floor_a.darkened(0.12))
		var trim: Color = look.get("trim", Color(0.78, 0.62, 0.22))
		draw_rect(Rect2(Vector2.ZERO, size), ceiling)
		draw_rect(Rect2(0, size.y * 0.16, size.x, size.y * 0.34), wall)
		draw_rect(Rect2(0, size.y * 0.16, size.x, 3.0), trim)
		draw_rect(Rect2(size.x * 0.08, size.y * 0.46, size.x * 0.84, size.y * 0.54), floor_a)
		var band := size.x * 0.84 / 6.0
		for i in 6:
			if i % 2 == 1:
				draw_rect(Rect2(size.x * 0.08 + band * i, size.y * 0.46, band, size.y * 0.54), floor_b)
		for i in 4:
			var x := size.x * (0.2 + float(i) * 0.2)
			draw_circle(Vector2(x, size.y * 0.14), 4.0, Color(1.0, 0.94, 0.72))
			draw_colored_polygon(PackedVector2Array([
				Vector2(x - 8, size.y * 0.16),
				Vector2(x + 8, size.y * 0.16),
				Vector2(x + 18, size.y * 0.42),
				Vector2(x - 18, size.y * 0.42),
			]), Color(1.0, 0.92, 0.6, 0.28))
		_badge("INDOOR")

	func _gradient(top: Color, bottom: Color, y0: float, y1: float) -> void:
		var steps := 8
		var h := (y1 - y0) / float(steps)
		for i in steps:
			var t := float(i) / float(steps - 1)
			draw_rect(Rect2(0, y0 + h * i, size.x, h + 1.0), top.lerp(bottom, t))

	func _trees(green_left: float, green_right: float) -> void:
		var kind := str(look.get("trees", "round"))
		var leaf: Color = look.get("grass", Color(0.2, 0.6, 0.3))
		if kind == "bloom":
			leaf = Color(0.96, 0.72, 0.80)
		elif kind == "pine":
			leaf = Color(0.08, 0.28, 0.18)
		var spots: Array[float] = [0.08, 0.22, 0.78, 0.92]
		for i in spots.size():
			var x := size.x * spots[i]
			if x > green_left + 6.0 and x < green_right - 6.0:
				continue
			var y := size.y * (0.62 + float(i % 2) * 0.12)
			if kind == "pine":
				draw_colored_polygon(PackedVector2Array([
					Vector2(x, y - 18),
					Vector2(x - 10, y + 8),
					Vector2(x + 10, y + 8),
				]), leaf)
			else:
				draw_circle(Vector2(x, y), 11.0, leaf)

	func _house(cx: float) -> void:
		var kind := str(look.get("house_kind", "club"))
		var wall: Color = look.get("house", Color(0.95, 0.93, 0.88))
		var roof: Color = look.get("roof", Color(0.28, 0.36, 0.48))
		var y := size.y * 0.30
		if kind == "pavilion":
			draw_rect(Rect2(cx - 46, y, 92, 22), wall)
			draw_rect(Rect2(cx - 50, y - 4, 100, 5), roof)
			for i in 5:
				draw_rect(Rect2(cx - 42 + i * 20, y + 2, 3, 20), Color(0.93, 0.93, 0.9))
		elif kind == "marquee":
			for i in 6:
				var stripe: Color = roof if i % 2 == 0 else wall
				draw_rect(Rect2(cx - 42 + i * 14, y - 2, 14, 26), stripe)
		else:
			draw_rect(Rect2(cx - 28, y + 6, 56, 18), wall)
			draw_colored_polygon(PackedVector2Array([
				Vector2(cx - 34, y + 8),
				Vector2(cx, y - 8),
				Vector2(cx + 34, y + 8),
			]), roof)
		var sign := str(look.get("sign", ""))
		if sign != "":
			var font := ThemeDB.fallback_font
			if font != null:
				draw_string(font, Vector2(cx - 46, y + 20), sign, HORIZONTAL_ALIGNMENT_CENTER, 92, 9, Color(1, 1, 1, 0.92))

	func _stands() -> void:
		var body := Color(0.16, 0.18, 0.22)
		var seat := Color(0.72, 0.18, 0.18)
		for side in [0.0, size.x - 14.0]:
			draw_rect(Rect2(side, size.y * 0.50, 14, size.y * 0.40), body)
			draw_rect(Rect2(side, size.y * 0.58, 14, 3), seat)
			draw_rect(Rect2(side, size.y * 0.70, 14, 3), seat)

	func _beams() -> void:
		var glow := Color(1.0, 0.92, 0.62, 0.35)
		draw_colored_polygon(PackedVector2Array([
			Vector2(size.x * 0.18, size.y * 0.22),
			Vector2(size.x * 0.34, size.y * 0.78),
			Vector2(size.x * 0.48, size.y * 0.78),
		]), glow)
		draw_colored_polygon(PackedVector2Array([
			Vector2(size.x * 0.82, size.y * 0.22),
			Vector2(size.x * 0.52, size.y * 0.78),
			Vector2(size.x * 0.66, size.y * 0.78),
		]), glow)

	func _badge(text: String) -> void:
		var font := ThemeDB.fallback_font
		draw_rect(Rect2(6, 6, 54, 16), Color(0.05, 0.08, 0.16, 0.72))
		if font != null:
			draw_string(font, Vector2(8, 18), text, HORIZONTAL_ALIGNMENT_LEFT, 50, 11, Color(0.96, 0.86, 0.45))


class BowlFour extends Control:
	var fill := Color(0.88, 0.16, 0.2)
	var ink := Color(0.98, 0.94, 0.88)

	func _draw() -> void:
		if size.x < 8.0 or size.y < 8.0:
			return
		var radius := minf(size.y * 0.36, size.x / 10.0)
		var gap := radius * 2.45
		var origin := size.x * 0.5 - gap * 1.5
		for i in 4:
			var center := Vector2(origin + gap * float(i), size.y * 0.52)
			draw_circle(center, radius, fill.darkened(0.25))
			draw_circle(center + Vector2(-radius * 0.18, -radius * 0.18), radius * 0.82, fill)
			draw_arc(center, radius * 0.62, 0.4, 5.4, 20, ink, maxf(1.5, radius * 0.12))


class LawnSwatch extends Control:
	var a := Color(0.3, 0.7, 0.2)
	var b := Color(0.14, 0.42, 0.14)

	func _draw() -> void:
		if size.x < 4.0:
			return
		draw_rect(Rect2(Vector2.ZERO, size), a)
		var stripes := 8
		var w := size.x / float(stripes)
		for i in stripes:
			if i % 2 == 1:
				draw_rect(Rect2(w * i, 0, w, size.y), b)
