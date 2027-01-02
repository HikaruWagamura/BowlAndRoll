extends "res://scripts/premium/screen.gd"

## Walking out. The phone is busy building the green while this is up, so it
## has to look right without moving.

const Splash := preload("res://scripts/premium/splash_screen.gd")
var match_of := {}
var _tip := 0


func open(setup: Dictionary) -> void:
	match_of = setup
	_tip = randi() % Splash.TIPS.size()
	rebuild()


func build() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	var rink := str(match_of.get("rink", "lawn"))
	var solo := bool(match_of.get("solo", false))
	var low := H - B - 236.0
	var title := "Good luck"
	var sub := ""
	if rink == "crokinole":
		title = "Crock & Hole"
		sub = "Flick for the hole"
		Kit.art(self, Kit.tex("match/table.webp"), 0, 0, W, low + 40.0, "cover")
		var side := minf(low - T - 70.0, 350.0)
		Kit.art(self, Kit.tex("tiles/t_board.webp"), (W - side) * 0.5, T + 34.0 + (low - T - 60.0 - side) * 0.4, side, side)
	elif rink == "crazy":
		title = "Crazy Bowls"
		sub = "Get it in the cup in as few as you can"
		Kit.art(self, Kit.tex("tiles/g_crazy.webp"), 0, 0, W, low + 40.0, "cover")
	elif rink == "pins":
		title = "Pins"
		sub = "Seven ends, one bowl at each"
		Kit.art(self, Kit.tex("tiles/g_pins.webp"), 0, 0, W, low + 40.0, "cover")
	elif rink == "range" or solo:
		title = "Range" if rink == "range" else "Solo ends"
		sub = "Five bowls. The last one is gold" if rink == "range" else "One bowl to win the end"
		hall(low - 26.0)
		var wide := minf(300.0, (low - T) * 0.72)
		Kit.art(self, Kit.tex("tiles/t_range.webp" if rink == "range" else "tiles/t_solo.webp"), (W - wide) * 0.5, low - 40.0 - wide * 0.80, wide, wide * 0.86)
	else:
		var ident := str(match_of.get("arena", ""))
		if ident == "" or ident == "<null>":
			ident = menu._hold_rink_ident()
		title = str(menu.ClubEconomy.arena_of(ident).get("name", "Club green"))
		sub = _race()
		var shot: Texture2D = menu.rink_poster.texture_of(ident)
		Kit.art(self, shot if shot != null else Kit.tex("scenes/home.webp"), 0, 0, W, low + 40.0, "cover")
	Kit.fade(self, 0, 0, W, 120, Color(0.02, 0.04, 0.125, 0.7), Color(0.02, 0.04, 0.125, 0))
	Kit.fade(self, 0, low - 120.0, W, 162, Color(Kit.NIGHT, 0), Kit.NIGHT)
	column()
	var size := 40.0
	while size > 24.0 and Kit.width_of(title, size) > 350.0:
		size -= 1.0
	Kit.foil(Kit.text(col, title, 10, low - 24.0, 370, 52, size, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER))
	var who := str(match_of.get("rival", ""))
	if who != "" and who != "<null>":
		sub = "%s, against %s" % [sub, who] if sub != "" else "Against %s" % who
	Kit.text(col, sub, 14, low + 30.0, 362, 24, 17, Kit.WHITE, "extra", HORIZONTAL_ALIGNMENT_CENTER)
	Kit.plate(col, "card", 14, low + 76.0, 362, 86)
	Kit.bowl(col, your_bowl(), 28, low + 89.0, 60)
	Kit.text(col, "Walking out", 102, low + 86.0, 260, 22, 14, Kit.GOLD, "extra")
	Kit.wrap(Kit.text(col, Splash.TIPS[_tip], 102, low + 107.0, 262, 44, 15, Kit.WHITE, "bold")).vertical_alignment = VERTICAL_ALIGNMENT_TOP


func _race() -> String:
	if bool(match_of.get("live", false)):
		var ends := int(match_of.get("live_ends", 0))
		if ends > 0:
			return "One end" if ends == 1 else "%d ends" % ends
		return "First to %d" % int(match_of.get("live_points", 7))
	return ["One end", "Four ends", "First to 10", "First to 21"][clampi(int(match_of.get("match_index", 1)), 0, 3)] if str(match_of.get("channel", "")) in ["ai", "local"] else ""
