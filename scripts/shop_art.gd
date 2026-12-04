class_name ShopArt
extends RefCounted

## Shop art. Each rink is its own scene. Prices use a gold coin and a diamond.


static func postcard(look: Dictionary, height: float = 168.0) -> Control:
	var node := Postcard.new()
	node.look = look
	node.custom_minimum_size = Vector2(0, height)
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


static func specials(ident: String, height: float = 120.0) -> Control:
	var node := SpecialPack.new()
	node.kind = ident
	var look: Dictionary = SpecialBowls.look(ident)
	node.fill = look.get("body", Color(0.75, 0.12, 0.14))
	node.band = look.get("band", Color(0.96, 0.94, 0.88))
	node.emit = look.get("emit", node.fill)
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


static func coin(px: float) -> Control:
	var node := Token.new()
	node.kind = "coin"
	node.custom_minimum_size = Vector2(px, px)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


static func gem(px: float) -> Control:
	var node := Token.new()
	node.kind = "gem"
	node.custom_minimum_size = Vector2(px, px)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


class Token extends Control:
	var kind := "coin"

	func _draw() -> void:
		if size.x < 4.0:
			return
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.46
		if kind == "gem":
			var gem_col := Color(0.55, 0.86, 1.0)
			draw_colored_polygon(PackedVector2Array([
				Vector2(c.x, c.y - r),
				Vector2(c.x + r * 0.78, c.y - r * 0.18),
				Vector2(c.x + r * 0.48, c.y + r * 0.95),
				Vector2(c.x - r * 0.48, c.y + r * 0.95),
				Vector2(c.x - r * 0.78, c.y - r * 0.18),
			]), Color(0.15, 0.35, 0.62))
			draw_colored_polygon(PackedVector2Array([
				Vector2(c.x, c.y - r * 0.72),
				Vector2(c.x + r * 0.55, c.y - r * 0.12),
				Vector2(c.x, c.y + r * 0.15),
				Vector2(c.x - r * 0.55, c.y - r * 0.12),
			]), gem_col)
			draw_colored_polygon(PackedVector2Array([
				Vector2(c.x - r * 0.55, c.y - r * 0.12),
				Vector2(c.x, c.y + r * 0.15),
				Vector2(c.x - r * 0.28, c.y + r * 0.72),
			]), Color(0.28, 0.62, 0.92))
			draw_colored_polygon(PackedVector2Array([
				Vector2(c.x + r * 0.55, c.y - r * 0.12),
				Vector2(c.x + r * 0.28, c.y + r * 0.72),
				Vector2(c.x, c.y + r * 0.15),
			]), Color(0.82, 0.95, 1.0))
			return
		draw_circle(c, r, Color(0.45, 0.26, 0.04))
		draw_circle(c, r * 0.86, Color(0.98, 0.78, 0.18))
		draw_circle(c + Vector2(-r * 0.18, -r * 0.22), r * 0.62, Color(1.0, 0.92, 0.48))
		draw_circle(c, r * 0.58, Color(0.92, 0.68, 0.12))
		draw_arc(c, r * 0.72, 0.0, TAU, 28, Color(0.62, 0.40, 0.06), maxf(1.4, r * 0.1))
		draw_circle(c, r * 0.18, Color(0.55, 0.32, 0.05))
		draw_circle(c + Vector2(-r * 0.05, -r * 0.06), r * 0.08, Color(1.0, 0.95, 0.7))


class Postcard extends Control:
	var look: Dictionary = {}

	func _draw() -> void:
		if size.x < 8.0 or size.y < 8.0:
			return
		var theme := str(look.get("theme", "club"))
		match theme:
			"coast":
				_coast()
			"harbour":
				_harbour()
			"garden":
				_garden()
			"stadium":
				_stadium()
			"night":
				_night()
			"pine_night":
				_pine_night()
			"alpine":
				_alpine()
			"desert":
				_desert()
			"village":
				_village()
			"county":
				_county()
			"orchard":
				_orchard()
			"meadow":
				_meadow()
			"common":
				_common()
			"showground":
				_showground()
			"indoor", "royal_in", "gym", "expo", "night_in":
				_hall(theme)
			_:
				_club()
		_badge(_badge_text())

	func _badge_text() -> String:
		if bool(look.get("indoor", false)):
			return "HALL"
		return "%d m" % int(look.get("metres", 12))

	func _club() -> void:
		_sky(Color(0.32, 0.58, 0.95), Color(0.72, 0.86, 0.98), 0.55)
		_hills(Color(0.42, 0.58, 0.55), 0.34)
		_bank(Color(0.30, 0.48, 0.22))
		_lawn(0.22, 0.78, Color(0.18, 0.62, 0.22), Color(0.34, 0.78, 0.28))
		_round(0.08, 0.62, 16, Color(0.12, 0.48, 0.2))
		_round(0.92, 0.66, 18, Color(0.16, 0.55, 0.24))
		_round(0.16, 0.78, 11, Color(0.2, 0.6, 0.26))
		_round(0.84, 0.8, 12, Color(0.14, 0.5, 0.22))
		_pitched(0.5, 0.34, Color(0.95, 0.93, 0.88), Color(0.28, 0.36, 0.48), 36)

	func _coast() -> void:
		_sky(Color(0.25, 0.62, 0.98), Color(0.62, 0.86, 1.0), 0.42)
		draw_circle(Vector2(size.x * 0.78, size.y * 0.16), 18, Color(1, 0.95, 0.62))
		draw_circle(Vector2(size.x * 0.78, size.y * 0.16), 28, Color(1, 0.9, 0.4, 0.25))
		draw_rect(Rect2(0, size.y * 0.38, size.x, size.y * 0.34), Color(0.08, 0.42, 0.78))
		draw_rect(Rect2(0, size.y * 0.46, size.x, 4), Color(0.75, 0.92, 1.0))
		draw_rect(Rect2(0, size.y * 0.58, size.x, 3), Color(0.85, 0.95, 1.0, 0.7))
		draw_rect(Rect2(0, size.y * 0.68, size.x, size.y * 0.1), Color(0.9, 0.8, 0.48))
		_strip(0.06, 0.76, 0.88, 0.24, Color(0.16, 0.58, 0.26), Color(0.34, 0.76, 0.32))
		_palm(0.08, 0.62)
		_palm(0.22, 0.7)
		_palm(0.86, 0.6)
		_palm(0.72, 0.74)
		draw_rect(Rect2(size.x * 0.42, size.y * 0.78, 36, 10), Color(0.72, 0.5, 0.28))

	func _harbour() -> void:
		_sky(Color(0.45, 0.52, 0.62), Color(0.7, 0.74, 0.78), 0.32)
		draw_rect(Rect2(0, size.y * 0.3, size.x * 0.28, size.y * 0.7), Color(0.16, 0.36, 0.52))
		draw_rect(Rect2(size.x * 0.72, size.y * 0.3, size.x * 0.28, size.y * 0.7), Color(0.14, 0.32, 0.48))
		_lawn(0.3, 0.4, Color(0.2, 0.5, 0.28), Color(0.32, 0.62, 0.34))
		_boat(0.12, 0.62)
		_boat(0.86, 0.7)
		_pitched(0.5, 0.28, Color(0.55, 0.6, 0.66), Color(0.2, 0.24, 0.3), 34)

	func _garden() -> void:
		_sky(Color(0.62, 0.84, 0.98), Color(0.86, 0.94, 0.72), 0.34)
		draw_rect(Rect2(0, size.y * 0.32, size.x, size.y * 0.68), Color(0.28, 0.55, 0.22))
		draw_rect(Rect2(0, size.y * 0.34, size.x, size.y * 0.1), Color(0.16, 0.4, 0.16))
		draw_rect(Rect2(0, size.y * 0.86, size.x, size.y * 0.14), Color(0.14, 0.38, 0.14))
		draw_rect(Rect2(0, size.y * 0.34, size.x * 0.16, size.y * 0.66), Color(0.12, 0.36, 0.14))
		draw_rect(Rect2(size.x * 0.84, size.y * 0.34, size.x * 0.16, size.y * 0.66), Color(0.12, 0.36, 0.14))
		_lawn(0.2, 0.6, Color(0.34, 0.74, 0.28), Color(0.55, 0.86, 0.36))
		for i in 18:
			var fx := size.x * (0.18 + float(i % 6) * 0.11)
			var fy := size.y * (0.48 + float(int(i / 6)) * 0.16)
			var petal: Color = Color(0.95, 0.35, 0.55) if i % 3 == 0 else (Color(0.98, 0.82, 0.25) if i % 3 == 1 else Color(0.72, 0.45, 0.9))
			draw_circle(Vector2(fx, fy), 5, petal)
			draw_circle(Vector2(fx, fy), 1.6, Color(0.98, 0.9, 0.4))
		draw_rect(Rect2(size.x * 0.62, size.y * 0.5, 34, 22), Color(0.72, 0.88, 0.92, 0.85))
		draw_rect(Rect2(size.x * 0.6, size.y * 0.46, 38, 5), Color(0.55, 0.32, 0.22))

	func _stadium() -> void:
		_sky(Color(0.08, 0.1, 0.18), Color(0.22, 0.26, 0.36), 0.18)
		_stands(0.0, 0.3)
		_stands(0.7, 0.3)
		_lawn(0.3, 0.4, Color(0.08, 0.32, 0.14), Color(0.16, 0.46, 0.18))
		_beams(0.32, 0.06)
		_beams(0.68, 0.05)
		for i in 7:
			var bx := size.x * (0.31 + float(i) * 0.055)
			draw_rect(Rect2(bx, size.y * 0.2, 12, 18), Color(0.82, 0.14, 0.16) if i % 2 == 0 else Color(0.95, 0.82, 0.18))
		draw_rect(Rect2(size.x * 0.34, size.y * 0.08, size.x * 0.32, 10), Color(0.9, 0.9, 0.92))

	func _night() -> void:
		_sky(Color(0.01, 0.02, 0.06), Color(0.08, 0.1, 0.2), 1.0)
		_stars(22)
		draw_circle(Vector2(size.x * 0.8, size.y * 0.18), 12, Color(0.94, 0.95, 0.86))
		draw_circle(Vector2(size.x * 0.8, size.y * 0.18), 20, Color(0.9, 0.92, 0.8, 0.2))
		_lawn(0.12, 0.76, Color(0.04, 0.14, 0.08), Color(0.08, 0.22, 0.1))
		_round(0.06, 0.7, 22, Color(0.02, 0.08, 0.04))
		_round(0.94, 0.66, 24, Color(0.02, 0.07, 0.04))
		_pylon(0.16, 0.28)
		_pylon(0.84, 0.26)
		_beams(0.16, 0.26)
		_beams(0.84, 0.24)

	func _pine_night() -> void:
		_sky(Color(0.01, 0.02, 0.06), Color(0.12, 0.08, 0.06), 1.0)
		_stars(10)
		for i in 7:
			var side := -1.0 if i < 4 else 1.0
			var px := 0.08 + float(i % 4) * 0.08
			if side > 0.0:
				px = 0.7 + float(i % 3) * 0.1
			_pine(px, 0.42 + float(i % 3) * 0.16, 28 + float(i % 3) * 10, Color(0.03, 0.12, 0.08))
		_lawn(0.28, 0.44, Color(0.04, 0.16, 0.08), Color(0.08, 0.22, 0.1))
		_beams(0.32, 0.12)
		_beams(0.68, 0.1)
		_pylon(0.06, 0.5)
		_pylon(0.94, 0.55)

	func _alpine() -> void:
		_sky(Color(0.55, 0.74, 0.95), Color(0.86, 0.92, 0.98), 0.18)
		draw_colored_polygon(PackedVector2Array([
			Vector2(0, size.y * 0.92),
			Vector2(size.x * 0.28, size.y * 0.08),
			Vector2(size.x * 0.58, size.y * 0.9),
		]), Color(0.72, 0.78, 0.84))
		draw_colored_polygon(PackedVector2Array([
			Vector2(size.x * 0.22, size.y),
			Vector2(size.x * 0.7, size.y * 0.02),
			Vector2(size.x, size.y * 0.95),
		]), Color(0.92, 0.94, 0.97))
		draw_colored_polygon(PackedVector2Array([
			Vector2(size.x * 0.58, size.y * 0.16),
			Vector2(size.x * 0.7, size.y * 0.02),
			Vector2(size.x * 0.8, size.y * 0.2),
		]), Color.WHITE)
		_lawn(0.22, 0.56, Color(0.55, 0.72, 0.58), Color(0.78, 0.88, 0.8))
		_pine(0.08, 0.72, 48, Color(0.06, 0.24, 0.14))
		_pine(0.16, 0.82, 36, Color(0.05, 0.2, 0.12))
		_pine(0.9, 0.74, 44, Color(0.06, 0.22, 0.14))
		_pine(0.78, 0.86, 30, Color(0.04, 0.18, 0.1))

	func _desert() -> void:
		_sky(Color(0.98, 0.48, 0.18), Color(0.98, 0.78, 0.36), 0.55)
		draw_circle(Vector2(size.x * 0.72, size.y * 0.2), 22, Color(1, 0.86, 0.28))
		draw_circle(Vector2(size.x * 0.22, size.y * 0.7), size.y * 0.34, Color(0.86, 0.62, 0.28))
		draw_circle(Vector2(size.x * 0.78, size.y * 0.62), size.y * 0.4, Color(0.74, 0.5, 0.2))
		draw_circle(Vector2(size.x * 0.48, size.y * 0.86), size.y * 0.28, Color(0.92, 0.7, 0.32))
		_lawn(0.28, 0.44, Color(0.42, 0.58, 0.18), Color(0.58, 0.7, 0.22))
		draw_rect(Rect2(size.x * 0.08, size.y * 0.48, 42, 14), Color(0.78, 0.5, 0.28))
		draw_rect(Rect2(size.x * 0.06, size.y * 0.46, 46, 4), Color(0.48, 0.26, 0.14))
		draw_colored_polygon(PackedVector2Array([
			Vector2(size.x * 0.86, size.y * 0.42),
			Vector2(size.x * 0.82, size.y * 0.7),
			Vector2(size.x * 0.9, size.y * 0.7),
		]), Color(0.2, 0.48, 0.18))
		draw_colored_polygon(PackedVector2Array([
			Vector2(size.x * 0.8, size.y * 0.52),
			Vector2(size.x * 0.76, size.y * 0.72),
			Vector2(size.x * 0.84, size.y * 0.72),
		]), Color(0.16, 0.4, 0.14))

	func _village() -> void:
		_sky(Color(0.55, 0.72, 0.92), Color(0.9, 0.78, 0.55), 0.42)
		_bank(Color(0.4, 0.55, 0.28))
		_lawn(0.38, 0.5, Color(0.28, 0.66, 0.24), Color(0.46, 0.78, 0.3))
		_pitched(0.22, 0.4, Color(0.72, 0.4, 0.26), Color(0.62, 0.14, 0.12), 48)
		draw_rect(Rect2(size.x * 0.16, size.y * 0.52, 10, 14), Color(0.35, 0.2, 0.12))
		_round(0.78, 0.58, 16, Color(0.2, 0.55, 0.2))
		_round(0.9, 0.7, 12, Color(0.16, 0.48, 0.18))
		draw_rect(Rect2(size.x * 0.62, size.y * 0.62, size.x * 0.3, 6), Color(0.35, 0.48, 0.2))

	func _county() -> void:
		_sky(Color(0.4, 0.62, 0.9), Color(0.75, 0.84, 0.94), 0.36)
		_bank(Color(0.34, 0.46, 0.28))
		_lawn(0.16, 0.68, Color(0.16, 0.55, 0.2), Color(0.28, 0.68, 0.24))
		draw_rect(Rect2(4, size.y * 0.5, 16, size.y * 0.4), Color(0.15, 0.4, 0.18))
		draw_rect(Rect2(size.x - 20, size.y * 0.5, 16, size.y * 0.4), Color(0.15, 0.4, 0.18))
		_pitched(0.5, 0.28, Color(0.9, 0.86, 0.76), Color(0.32, 0.28, 0.24), 52)
		draw_rect(Rect2(size.x * 0.5 - 1, size.y * 0.18, 2, 16), Color(0.3, 0.3, 0.32))
		draw_colored_polygon(PackedVector2Array([
			Vector2(size.x * 0.5, size.y * 0.2),
			Vector2(size.x * 0.5 + 12, size.y * 0.24),
			Vector2(size.x * 0.5, size.y * 0.28),
		]), Color(0.15, 0.32, 0.62))

	func _orchard() -> void:
		_sky(Color(0.98, 0.75, 0.82), Color(0.96, 0.86, 0.9), 0.35)
		_bank(Color(0.72, 0.5, 0.55))
		_lawn(0.16, 0.68, Color(0.4, 0.72, 0.32), Color(0.62, 0.84, 0.4))
		for i in 6:
			var bx := 0.06 + float(i % 3) * 0.08
			if i >= 3:
				bx = 0.72 + float(i % 3) * 0.1
			_blossom(bx, 0.42 + float(i % 2) * 0.18, 14 + float(i % 3) * 3)
		_pitched(0.5, 0.3, Color(0.98, 0.92, 0.9), Color(0.62, 0.28, 0.38), 30)

	func _meadow() -> void:
		_sky(Color(0.5, 0.78, 0.98), Color(0.78, 0.92, 0.55), 0.18)
		_lawn(0.0, 1.0, Color(0.28, 0.7, 0.24), Color(0.52, 0.84, 0.3))
		for i in 24:
			var dx := size.x * (0.04 + float(i % 8) * 0.12)
			var dy := size.y * (0.28 + float(int(i / 8)) * 0.22)
			draw_circle(Vector2(dx, dy), 3.2, Color(0.98, 0.86, 0.28) if i % 2 == 0 else Color(0.95, 0.45, 0.62))
		_pitched(0.82, 0.22, Color(0.82, 0.58, 0.32), Color(0.42, 0.22, 0.12), 34)
		_round(0.1, 0.3, 16, Color(0.16, 0.5, 0.18))

	func _common() -> void:
		_sky(Color(0.55, 0.78, 0.98), Color(0.9, 0.93, 0.88), 0.2)
		_lawn(0.0, 1.0, Color(0.2, 0.62, 0.22), Color(0.38, 0.76, 0.28))
		var y := size.y * 0.16
		draw_rect(Rect2(0, y, size.x, 36), Color(0.97, 0.96, 0.92))
		draw_rect(Rect2(0, y - 8, size.x, 8), Color(0.18, 0.24, 0.32))
		var posts := 9
		for i in posts:
			var x := 10.0 + float(i) * ((size.x - 24.0) / float(posts - 1))
			draw_rect(Rect2(x, y, 5, 36), Color(0.86, 0.86, 0.84))
		draw_rect(Rect2(size.x * 0.22, y + 10, size.x * 0.56, 12), Color(0.45, 0.68, 0.86))
		var font := ThemeDB.fallback_font
		if font != null:
			draw_string(font, Vector2(size.x * 0.28, y + 20), "THE COMMON", HORIZONTAL_ALIGNMENT_LEFT, size.x * 0.44, 11, Color(0.12, 0.16, 0.24))

	func _showground() -> void:
		_sky(Color(0.95, 0.55, 0.22), Color(0.98, 0.78, 0.4), 0.24)
		_stands(0.0, 0.22)
		_stands(0.82, 0.22)
		_lawn(0.08, 0.84, Color(0.2, 0.58, 0.2), Color(0.36, 0.72, 0.26))
		var y := size.y * 0.16
		for i in 10:
			var stripe: Color = Color(0.75, 0.14, 0.16) if i % 2 == 0 else Color(0.96, 0.93, 0.84)
			draw_rect(Rect2(size.x * 0.12 + float(i) * (size.x * 0.076), y, size.x * 0.08, 26), stripe)
		for i in 6:
			var bx := size.x * (0.2 + float(i) * 0.1)
			draw_colored_polygon(PackedVector2Array([
				Vector2(bx, size.y * 0.34),
				Vector2(bx + 8, size.y * 0.34),
				Vector2(bx + 4, size.y * 0.4),
			]), Color(0.9, 0.2, 0.25) if i % 2 == 0 else Color(0.95, 0.8, 0.2))

	func _hall(theme: String) -> void:
		var wall := Color(0.9, 0.91, 0.94)
		var floor_a := Color(0.45, 0.66, 0.9)
		var floor_b := Color(0.28, 0.48, 0.78)
		var lamp := Color(1.0, 0.95, 0.8)
		if theme == "royal_in":
			wall = Color(0.1, 0.1, 0.22)
			floor_a = Color(0.18, 0.16, 0.4)
			floor_b = Color(0.78, 0.64, 0.22)
			lamp = Color(1.0, 0.84, 0.4)
		elif theme == "gym":
			wall = Color(0.94, 0.94, 0.9)
			floor_a = Color(0.2, 0.55, 0.32)
			floor_b = Color(0.85, 0.88, 0.82)
			lamp = Color(0.95, 0.98, 1.0)
		elif theme == "expo":
			wall = Color(0.08, 0.08, 0.1)
			floor_a = Color(0.16, 0.16, 0.2)
			floor_b = Color(0.7, 0.7, 0.74)
			lamp = Color.WHITE
		elif theme == "night_in":
			wall = Color(0.06, 0.08, 0.16)
			floor_a = Color(0.12, 0.16, 0.32)
			floor_b = Color(0.28, 0.2, 0.5)
			lamp = Color(0.55, 0.7, 1.0)
		draw_rect(Rect2(Vector2.ZERO, size), wall.darkened(0.35))
		draw_rect(Rect2(0, size.y * 0.12, size.x, size.y * 0.28), wall)
		draw_rect(Rect2(size.x * 0.06, size.y * 0.42, size.x * 0.88, size.y * 0.58), floor_a)
		if theme == "gym":
			draw_rect(Rect2(size.x * 0.2, size.y * 0.48, size.x * 0.6, 3), Color.WHITE)
			draw_circle(Vector2(size.x * 0.5, size.y * 0.7), 18, Color(1, 1, 1, 0.35))
		else:
			var bands := 5 if theme == "royal_in" else 7
			var bw := size.x * 0.88 / float(bands)
			for i in bands:
				if i % 2 == 1:
					draw_rect(Rect2(size.x * 0.06 + bw * i, size.y * 0.42, bw, size.y * 0.58), floor_b)
		var lamps := 3 if theme == "night_in" else 4
		for i in lamps:
			var x := size.x * (0.2 + float(i) * (0.6 / float(lamps - 1)))
			draw_circle(Vector2(x, size.y * 0.1), 4, lamp)
			draw_colored_polygon(PackedVector2Array([
				Vector2(x - 7, size.y * 0.12),
				Vector2(x + 7, size.y * 0.12),
				Vector2(x + 16, size.y * 0.4),
				Vector2(x - 16, size.y * 0.4),
			]), Color(lamp.r, lamp.g, lamp.b, 0.28))

	func _sky(top: Color, bottom: Color, until: float) -> void:
		var steps := 6
		var h := size.y * until / float(steps)
		for i in steps:
			draw_rect(Rect2(0, h * i, size.x, h + 1.0), top.lerp(bottom, float(i) / float(steps - 1)))

	func _hills(col: Color, y: float) -> void:
		draw_colored_polygon(PackedVector2Array([
			Vector2(0, size.y * (y + 0.12)),
			Vector2(size.x * 0.3, size.y * y),
			Vector2(size.x * 0.55, size.y * (y + 0.1)),
			Vector2(0, size.y * (y + 0.2)),
		]), col)
		draw_colored_polygon(PackedVector2Array([
			Vector2(size.x, size.y * (y + 0.1)),
			Vector2(size.x * 0.62, size.y * (y - 0.04)),
			Vector2(size.x * 0.4, size.y * (y + 0.12)),
			Vector2(size.x, size.y * (y + 0.2)),
		]), col.lightened(0.08))

	func _bank(col: Color) -> void:
		draw_rect(Rect2(0, size.y * 0.48, size.x, size.y * 0.52), col)

	func _strip(left_ratio: float, top_ratio: float, width_ratio: float, height_ratio: float, a: Color, b: Color) -> void:
		var rect := Rect2(size.x * left_ratio, size.y * top_ratio, size.x * width_ratio, size.y * height_ratio)
		_stripes(rect, a, b)

	func _lawn(left_ratio: float, width_ratio: float, a: Color, b: Color) -> void:
		var rect := Rect2(size.x * left_ratio, size.y * 0.46, size.x * width_ratio, size.y * 0.54)
		_stripes(rect, a, b)

	func _stripes(rect: Rect2, a: Color, b: Color) -> void:
		draw_rect(rect, a)
		var stripe := maxf(4.0, size.y * 0.045)
		var y := rect.position.y
		var flip := false
		while y < rect.end.y:
			if flip:
				draw_rect(Rect2(rect.position.x, y, rect.size.x, stripe), b)
			flip = not flip
			y += stripe
		draw_rect(Rect2(rect.position.x, rect.position.y, 2, rect.size.y), Color(0.96, 0.96, 0.94))
		draw_rect(Rect2(rect.end.x - 2, rect.position.y, 2, rect.size.y), Color(0.96, 0.96, 0.94))

	func _round(x_ratio: float, y_ratio: float, radius: float, leaf: Color) -> void:
		var p := Vector2(size.x * x_ratio, size.y * y_ratio)
		draw_rect(Rect2(p.x - 2, p.y, 4, radius), Color(0.35, 0.24, 0.12))
		draw_circle(p + Vector2(0, -radius * 0.4), radius, leaf)

	func _pine(x_ratio: float, y_ratio: float, height: float, leaf: Color) -> void:
		var x := size.x * x_ratio
		var y := size.y * y_ratio
		draw_colored_polygon(PackedVector2Array([
			Vector2(x, y - height),
			Vector2(x - height * 0.38, y),
			Vector2(x + height * 0.38, y),
		]), leaf)
		draw_rect(Rect2(x - 2, y, 4, 8), Color(0.28, 0.18, 0.1))

	func _palm(x_ratio: float, y_ratio: float) -> void:
		var x := size.x * x_ratio
		var y := size.y * y_ratio
		draw_rect(Rect2(x - 2, y, 4, 28), Color(0.55, 0.36, 0.16))
		draw_circle(Vector2(x, y - 4), 8, Color(0.15, 0.55, 0.28))
		draw_circle(Vector2(x - 8, y), 6, Color(0.2, 0.62, 0.3))
		draw_circle(Vector2(x + 8, y), 6, Color(0.12, 0.48, 0.24))

	func _blossom(x_ratio: float, y_ratio: float, radius: float) -> void:
		var p := Vector2(size.x * x_ratio, size.y * y_ratio)
		draw_rect(Rect2(p.x - 1.5, p.y, 3, radius), Color(0.4, 0.26, 0.18))
		draw_circle(p + Vector2(0, -radius * 0.35), radius, Color(0.98, 0.72, 0.8))
		draw_circle(p + Vector2(-radius * 0.5, -radius * 0.1), radius * 0.6, Color(0.95, 0.55, 0.7))

	func _pitched(x_ratio: float, y_ratio: float, wall: Color, roof: Color, half_w: float) -> void:
		var x := size.x * x_ratio
		var y := size.y * y_ratio
		draw_rect(Rect2(x - half_w, y + 8, half_w * 2.0, 18), wall)
		draw_colored_polygon(PackedVector2Array([
			Vector2(x - half_w - 6, y + 10),
			Vector2(x, y - 8),
			Vector2(x + half_w + 6, y + 10),
		]), roof)
		draw_rect(Rect2(x - 5, y + 14, 10, 12), roof.darkened(0.2))

	func _stands(x_ratio: float, width_ratio: float) -> void:
		var body := Color(0.12, 0.14, 0.18)
		var seat := Color(0.78, 0.16, 0.18)
		var rect := Rect2(size.x * x_ratio, size.y * 0.28, size.x * width_ratio, size.y * 0.72)
		draw_rect(rect, body)
		for i in 4:
			draw_rect(Rect2(rect.position.x, rect.position.y + 16 + float(i) * 18, rect.size.x, 4), seat)

	func _beams(x_ratio: float, y_ratio: float) -> void:
		var x := size.x * x_ratio
		var y := size.y * y_ratio
		draw_circle(Vector2(x, y), 4, Color(1, 0.95, 0.7))
		draw_colored_polygon(PackedVector2Array([
			Vector2(x - 4, y + 4),
			Vector2(x + 4, y + 4),
			Vector2(x + 22, size.y * 0.85),
			Vector2(x - 10, size.y * 0.85),
		]), Color(1, 0.92, 0.6, 0.35))

	func _pylon(x_ratio: float, y_ratio: float) -> void:
		var x := size.x * x_ratio
		var y := size.y * y_ratio
		draw_rect(Rect2(x - 2, y, 4, 36), Color(0.2, 0.2, 0.22))
		_beams(x_ratio, y_ratio - 0.02)

	func _boat(x_ratio: float, y_ratio: float) -> void:
		var x := size.x * x_ratio
		var y := size.y * y_ratio
		draw_colored_polygon(PackedVector2Array([
			Vector2(x - 16, y),
			Vector2(x + 16, y),
			Vector2(x + 10, y + 8),
			Vector2(x - 10, y + 8),
		]), Color(0.85, 0.88, 0.9))
		draw_rect(Rect2(x - 1, y - 16, 2, 16), Color(0.35, 0.28, 0.2))
		draw_colored_polygon(PackedVector2Array([
			Vector2(x, y - 14),
			Vector2(x + 10, y - 4),
			Vector2(x, y - 4),
		]), Color(0.9, 0.3, 0.25))

	func _stars(count: int) -> void:
		for i in count:
			var sx := size.x * (0.05 + float((i * 37) % 90) / 100.0)
			var sy := size.y * (0.04 + float((i * 19) % 28) / 100.0)
			draw_circle(Vector2(sx, sy), 1.2, Color(1, 1, 1, 0.85))

	func _badge(text: String) -> void:
		var font := ThemeDB.fallback_font
		draw_rect(Rect2(6, 6, 52, 16), Color(0.04, 0.06, 0.12, 0.78))
		if font != null:
			draw_string(font, Vector2(8, 18), text, HORIZONTAL_ALIGNMENT_LEFT, 48, 11, Color(0.98, 0.86, 0.4))


class BowlFour extends Control:
	var fill := Color(0.88, 0.16, 0.2)
	var ink := Color(0.98, 0.94, 0.88)

	func _draw() -> void:
		if size.x < 8.0 or size.y < 8.0:
			return
		var radius := minf(size.y * 0.38, size.x / 9.0)
		var gap := radius * 2.35
		var origin := size.x * 0.5 - gap * 1.5
		for i in 4:
			var center := Vector2(origin + gap * float(i), size.y * 0.54)
			draw_circle(center + Vector2(0, radius * 0.12), radius, Color(0, 0, 0, 0.28))
			draw_circle(center, radius, fill.darkened(0.28))
			draw_circle(center + Vector2(-radius * 0.12, -radius * 0.16), radius * 0.86, fill)
			draw_circle(center + Vector2(-radius * 0.32, -radius * 0.34), radius * 0.28, fill.lightened(0.42))
			draw_circle(center + Vector2(radius * 0.22, radius * 0.08), radius * 0.16, ink)
			draw_arc(center, radius * 0.92, 0.2, 2.4, 16, Color(1, 1, 1, 0.35), maxf(1.2, radius * 0.08))


class SpecialPack extends Control:
	var kind := "explode"
	var fill := Color(0.75, 0.12, 0.14)
	var band := Color(0.96, 0.94, 0.88)
	var emit := Color(0.95, 0.45, 0.1)

	func _draw() -> void:
		if size.x < 8.0 or size.y < 8.0:
			return
		var radius := minf(size.y * 0.34, size.x / 11.0)
		var gap := radius * 2.55
		var origin := size.x * 0.5 - gap * 1.5
		for i in 4:
			var center := Vector2(origin + gap * float(i), size.y * 0.56)
			_bowl(center, radius, i)

	func _bowl(center: Vector2, radius: float, index: int) -> void:
		match kind:
			"precision":
				_body(center, radius, fill)
				draw_arc(center, radius * 0.72, 0.0, TAU, 28, band, maxf(1.4, radius * 0.08))
				draw_arc(center, radius * 0.42, 0.0, TAU, 24, emit, maxf(1.2, radius * 0.06))
				draw_circle(center + Vector2(radius * 0.08, -radius * 0.04), radius * 0.1, Color(1, 1, 1))
			"speed":
				for streak in 3:
					var y := center.y - radius * 0.35 + float(streak) * radius * 0.32
					draw_line(Vector2(center.x - radius * 1.7, y), Vector2(center.x - radius * 0.7, y), emit, maxf(2.0, radius * 0.1))
				_body(center, radius, fill)
				draw_colored_polygon(PackedVector2Array([
					center + Vector2(radius * 0.15, -radius * 0.35),
					center + Vector2(radius * 0.72, 0.0),
					center + Vector2(radius * 0.15, radius * 0.35),
				]), band)
			"phantom":
				draw_arc(center + Vector2(-radius * 0.2, radius * 0.05), radius * 1.15, 2.4, 5.2, 18, emit, maxf(2.0, radius * 0.1))
				_body(center, radius, fill)
				draw_arc(center, radius * 0.55, 0.8, 4.6, 16, band, maxf(1.6, radius * 0.1))
			"magnet":
				_body(center, radius, fill)
				draw_circle(center + Vector2(-radius * 0.28, 0.0), radius * 0.16, Color(0.85, 0.12, 0.14))
				draw_circle(center + Vector2(radius * 0.28, 0.0), radius * 0.16, Color(0.15, 0.35, 0.85))
				draw_line(center + Vector2(-radius * 0.1, -radius * 0.42), center + Vector2(-radius * 0.1, radius * 0.42), band, maxf(1.5, radius * 0.08))
			"freeze":
				_body(center, radius, fill.lightened(0.08))
				draw_colored_polygon(PackedVector2Array([
					center + Vector2(0.0, -radius * 0.72),
					center + Vector2(radius * 0.16, -radius * 0.1),
					center + Vector2(0.0, radius * 0.15),
					center + Vector2(-radius * 0.16, -radius * 0.1),
				]), Color(0.95, 0.98, 1.0, 0.9))
				draw_circle(center + Vector2(radius * 0.22, radius * 0.2), radius * 0.1, band)
			_:
				_body(center, radius, fill)
				draw_circle(center, radius * 0.28, emit)
				for ray in 6:
					var ang := float(ray) / 6.0 * TAU + float(index) * 0.2
					var dir := Vector2(cos(ang), sin(ang))
					draw_line(center + dir * radius * 0.34, center + dir * radius * 0.95, Color(1.0, 0.72, 0.28), maxf(1.6, radius * 0.08))

	func _body(center: Vector2, radius: float, color: Color) -> void:
		draw_circle(center + Vector2(0, radius * 0.12), radius, Color(0, 0, 0, 0.28))
		draw_circle(center, radius, color.darkened(0.28))
		draw_circle(center + Vector2(-radius * 0.12, -radius * 0.16), radius * 0.86, color)
		draw_circle(center + Vector2(-radius * 0.32, -radius * 0.34), radius * 0.26, color.lightened(0.4))
		draw_arc(center, radius * 0.92, 0.3, 2.2, 14, Color(1, 1, 1, 0.35), maxf(1.2, radius * 0.07))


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
