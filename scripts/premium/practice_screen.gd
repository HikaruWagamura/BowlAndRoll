extends "res://scripts/premium/screen.gd"

## Somewhere to get better, with three shots worth calling.

const GoButton := preload("res://scripts/premium/go_button.gd")
const SHOTS := [
	["hole", "Hole shot", "Flick one into the 20", 25],
	["fifteen", "Ring fifteen", "Land a disc in the 15 or better", 15],
	["draw", "Draw the jack", "Finish within a metre of the jack", 20],
]


func build() -> void:
	backdrop("scenes/road.webp", -20.0, 380.0).modulate = Color(0.70, 0.74, 0.88)
	Kit.fade(self, 0, 0, W, T + 110.0, Color("#0A1642"), Color(Color("#0A1642"), 0))
	Kit.fade(self, 0, 120, W, 242.0 * W / 390.0, Color(Kit.NIGHT, 0), Kit.NIGHT)
	column()
	head("Practice", "Nothing on the line but the shot", menu._show.bind("career"))
	var c := scroll_area(T + 74.0, B, 794.0)
	var y := 10.0
	_way(c, 14, y, "tile_orange", "Range", "Five bowls.  %s" % GoButton.short(menu.profile, "range"), "tiles/t_range.webp", menu._launch_range)
	_way(c, 200, y, "tile_green", "Solo ends", "One bowl to win it", "tiles/t_solo.webp", menu._launch_solo)
	y += 126.0
	_way(c, 14, y, "tile_red", "Draw shot", "Place the jack, then bowl", "tiles/t_live.webp", menu._practice.bind("jack"))
	_way(c, 200, y, "tile_purple", "Open board", "A clear road to the hole", "tiles/t_board.webp", menu._practice.bind("open"))
	y += 128.0
	var guard := strip(c, y, 64, "Peg guard", "Their discs are sitting on the pegs", menu._practice.bind("guard"))
	guard.visible = true
	y += 74.0
	strip(c, y, 64, "Crazy Bowls", "Three holes of crazy golf.  %s" % GoButton.short(menu.profile, "crazy"), menu._launch_crazy)
	y += 84.0
	Kit.text(c, "Called shots", 18, y, 240, 30, 21)
	Kit.text(c, "Play one, make it, keep the points", 18, y + 27.0, 340, 20, 13, Kit.SOFT, "bold")
	y += 58.0
	for shot in SHOTS:
		var done: bool = menu.profile.is_cleared(str(shot[0]))
		var hit := Kit.button(c, "goldcard" if done else "card", 14, y, 362, 72, menu._challenge.bind(str(shot[0])), str(shot[1]))
		if shot[0] == "draw":
			jack(hit.face, 20, 16, 40)
		else:
			Kit.art(hit.face, Kit.tex("tiles/t_board.webp"), 12, 8, 56, 56)
		Kit.text(hit.face, str(shot[1]), 82, 12, 190, 24, 17)
		Kit.text(hit.face, str(shot[2]), 82, 36, 214, 20, 13, Kit.SOFT, "bold")
		var tag := "Made it" if done else "+%d XP" % int(shot[3])
		Kit.text(hit.face, tag, 262, 0, 84, 70, 16, Kit.GOLD if done else Kit.UP, "black", HORIZONTAL_ALIGNMENT_RIGHT)
		y += 82.0
	c.custom_minimum_size.y = (y + 10.0) * Kit.S
	scroll_ready()


func _way(c: Control, x: float, y: float, plate_name: String, title: String, sub: String, image: String, go: Callable) -> void:
	var hit := Kit.button(c, plate_name, x, y, 176, 116, func() -> void:
		menu._tap()
		go.call()
	, title)
	var clip := Kit.area(hit.face, 2, 2, 172, 109)
	clip.clip_contents = true
	Kit.art(clip, Kit.tex(image), 80, 34, 92, 79)
	Kit.text(hit.face, title, 13, 9, 156, 26, 18)
	Kit.wrap(Kit.text(hit.face, sub, 13, 36, 78, 60, 13, Kit.WHITE, "bold")).vertical_alignment = VERTICAL_ALIGNMENT_TOP
