extends "res://scripts/premium/screen.gd"

## Everything there is to play, on one page. Add a game by adding a card.

const FOOT := 56.0


func build() -> void:
	backdrop("scenes/home.webp", -46.0, 500.0).modulate = Color(0.42, 0.45, 0.62)
	Kit.fade(self, 0, 0, W, 500.0 * W / 390.0, Color(0.02, 0.04, 0.125, 0.55), Kit.NIGHT)
	column()
	head("Play", "Pick your game", menu._show.bind("home"))
	var gold := Kit.thousands(menu.profile.gold())
	var long := Kit.width_of(gold, 16.0) + 50.0
	var purse := Kit.button(col, "navy", 376.0 - long, T + 15.0, long, 44, menu._show.bind("shop"), "%s gold. Open the shop" % gold)
	Kit.coin(purse.face, 9, 11, 22)
	Kit.text(purse.face, gold, 38, 0, long - 42.0, 44, 16, Kit.GOLD)
	var top := T + 76.0
	var room := H - B - 14.0 - top - 20.0
	# The green is the main event. The rest share what is left.
	var big := clampf(room * 0.36, 180.0, 300.0)
	var small := clampf((room - big) * 0.5, 160.0, 262.0)
	var y := top
	var lawn := _card(14, y, 362, big, "Lawn Bowls", "Against the club, or with a friend", _lawn)
	Kit.art(lawn, Kit.tex("scenes/home.webp"), 0, (big - FOOT - 6.0) * 0.5 - 300.0, 354, 354.0 * 1000.0 / 780.0, "fill")
	y += big + 10.0
	var crok := _card(14, y, 176, small, "Crock & Hole", "Flick for the hole", menu._open_board)
	Kit.art(crok, Kit.tex("tiles/g_crok.webp"), 0, 0, 168, crok.size.y / Kit.S, "cover")
	var pins := _card(200, y, 176, small, "Pins", "Seven ends, one bowl each", menu._launch_pins, _best(menu.profile.best_pins))
	Kit.art(pins, Kit.tex("tiles/g_pins.webp"), 0, 0, 168, pins.size.y / Kit.S, "cover")
	y += small + 10.0
	var ways := _card(14, y, 176, small, "Range", "Five bowls, gold zones", menu._launch_range.bind("games"), _best(menu.profile.best_range))
	_range_art(ways)
	var golf := _card(200, y, 176, small, "Crazy Bowls", "Mini golf with bowls", _crazy, "Coming next")
	_golf_art(golf)


func _lawn() -> void:
	menu._tap()
	menu.rink = "lawn"
	menu._open_setup("classic")


func _crazy() -> void:
	menu._tap()
	menu._toast("Crazy Bowls is being built. It is next.")


func _best(score: int) -> String:
	return "Best %d" % score if score > 0 else ""


## A picture with its name underneath. Gives back the picture to fill.
func _card(x: float, y: float, w: float, h: float, title: String, sub: String, go: Callable, tag: String = "") -> Control:
	var hit := Kit.button(col, "card", x, y, w, h, go, title)
	var frame := Kit.picture(hit.face, null, 4, 4, w - 8.0, h - FOOT - 6.0, 17)
	var wide := w > 200.0
	Kit.text(hit.face, title, 14, h - FOOT + 1.0, w - 24.0, 26, 21 if wide else 18)
	Kit.text(hit.face, sub, 14, h - FOOT + 26.0, w - 20.0, 18, 13 if wide else 11.5, Kit.SOFT, "bold")
	if wide:
		Kit.icon(hit.face, "right", w - 36.0, h - FOOT + 14.0, 24, Color("#FFD866"))
	if tag != "":
		var long := Kit.width_of(tag, 12.5, "extra") + 22.0
		var chip := Kit.area(hit.face, 11, 11, long, 28)
		Kit.plate(chip, "pill", 0, 0, long, 28)
		Kit.text(chip, tag, 0, 0, long, 27, 12.5, Kit.GOLD, "extra", HORIZONTAL_ALIGNMENT_CENTER)
	return frame


## The hall, its grass plinth, and the target standing on it.
func _range_art(frame: Control) -> void:
	var w := frame.size.x / Kit.S
	var h := frame.size.y / Kit.S
	var tall := w * 1.28
	Kit.art(frame, Kit.tex("scenes/hall.webp"), 0, h - tall * 0.97, w, tall, "fill")
	var side := minf(w * 0.72, h * 1.02)
	Kit.art(frame, Kit.tex("tiles/t_range.webp"), (w - side) * 0.5, h - side * 0.86 - 7.0, side, side * 0.857)


func _golf_art(frame: Control) -> void:
	var w := frame.size.x / Kit.S
	var h := frame.size.y / Kit.S
	Kit.fade(frame, 0, 0, w, h, Color("#3B2A86"), Color("#E0715A"))
	var side := minf(w * 1.04, h * 1.22)
	Kit.art(frame, Kit.tex("ui/halo.png"), w * 0.5 - side * 0.62, h * 0.5 - side * 0.55, side * 1.24, side * 1.24).modulate = Color(1.0, 0.82, 0.55, 0.55)
	Kit.art(frame, preload("res://assets/home_crazy.png"), (w - side) * 0.5, h * 0.55 - side * 0.5, side, side)
