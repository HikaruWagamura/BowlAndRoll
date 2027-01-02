extends "res://scripts/premium/screen.gd"

## Crazy Bowls. Today's round, and every hole there is, one tap away.

const Holes := preload("res://scripts/crazy_holes.gd")
const GoButton := preload("res://scripts/premium/go_button.gd")
const TINTS := {"park": "tile_green", "lagoon": "tile_orange", "snow": "tile_purple"}


func build() -> void:
	Kit.art(self, Kit.tex("tiles/g_crazy.webp"), 0, -30.0, W, W * 1.1, "cover").modulate = Color(0.55, 0.58, 0.75)
	Kit.fade(self, 0, 0, W, W * 1.08, Color(0.02, 0.04, 0.125, 0.45), Kit.NIGHT)
	column()
	head("Crazy Bowls", "Nine holes of crazy golf", menu._show.bind("games"))
	var every: Array = Holes.all_holes(Holes.today())
	var c := scroll_area(T + 74.0, B, 760.0)
	var y := 8.0
	var names := PackedStringArray()
	for hole in Holes.deal(Holes.today()):
		names.append(str(hole["name"]))
	var go := Kit.button(c, "", 14, y, 362, 68, menu._launch_crazy, "Play today's three")
	shine(Kit.art(go.face, Kit.tex("ui/play_gold.webp"), -34, -34, 430, 136, "fill"))
	Kit.text(go.face, "Play today's three", 0, 7, 362, 32, 23, Kit.GOLD_INK, "black", HORIZONTAL_ALIGNMENT_CENTER).remove_theme_color_override("font_shadow_color")
	Kit.text(go.face, GoButton.short(menu.profile, "crazy"), 0, 37, 362, 20, 13, Kit.GOLD_INK, "extra", HORIZONTAL_ALIGNMENT_CENTER).remove_theme_color_override("font_shadow_color")
	y += 76.0
	Kit.text(c, ", ".join(names), 14, y, 362, 22, 13, Kit.GOLD_SOFT, "bold", HORIZONTAL_ALIGNMENT_CENTER)
	y += 34.0
	Kit.text(c, "Or pick a hole", 18, y, 200, 28, 20)
	Kit.text(c, "Always free", 236, y + 4.0, 138, 22, 13, Kit.SOFT, "bold", HORIZONTAL_ALIGNMENT_RIGHT)
	y += 36.0
	var best: Dictionary = menu.profile.purse()["hole_best"]
	for i in every.size():
		var hole: Dictionary = every[i]
		var x := 14.0 + 124.0 * (i % 3)
		var hit := Kit.button(c, TINTS[hole["theme"]], x, y, 114, 116, menu._play_hole.bind(i), str(hole["name"]))
		Kit.text(hit.face, str(i + 1), 12, 6, 50, 40, 30)
		var had: Variant = best.get(str(int(hole["number"])), null)
		Kit.text(hit.face, "Best %d" % int(had) if had != null else "Par %d" % int(hole["par"]), 40, 10, 64, 22, 13, Kit.GOLD if had != null else Kit.WHITE, "extra", HORIZONTAL_ALIGNMENT_RIGHT)
		Kit.wrap(Kit.text(hit.face, str(hole["name"]), 12, 48, 94, 50, 16, Kit.WHITE, "black")).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		if i % 3 == 2:
			y += 126.0
	c.custom_minimum_size.y = (y + 12.0) * Kit.S
	scroll_ready()
