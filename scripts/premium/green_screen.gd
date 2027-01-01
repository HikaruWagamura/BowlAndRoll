extends "res://scripts/premium/screen.gd"

## Your home green: how it is holding up, and where else you could play.


func attach(owner_menu) -> void:
	super(owner_menu)
	menu.rink_poster.frame_ready.connect(func(_ident: String) -> void:
		if visible:
			menu._redraw_soon()
	)


func build() -> void:
	menu.rink_poster.request_all()
	var bag: Dictionary = menu.profile.purse()
	var home := str(bag.get("arena", "club"))
	var row: Dictionary = menu.ClubEconomy.arena_of(home)
	var tall := 252.0 + T
	Kit.art(self, menu.rink_poster.texture_of(home), 0, 0, W, tall, "cover")
	Kit.fade(self, 0, 0, W, T + 100.0, Color(0.02, 0.04, 0.125, 0.9), Color(0.02, 0.04, 0.125, 0))
	Kit.fade(self, 0, tall - 130.0, W, 132, Color(Kit.NIGHT, 0), Kit.NIGHT)
	column()
	head("My green", "Where you play at home", menu._show.bind("career"))
	var gold := Kit.thousands(menu.profile.gold())
	var w := Kit.width_of(gold, 15.0, "extra") + 46.0
	var pill := Kit.area(col, 376.0 - w, T + 18.0, w, 38)
	Kit.plate(pill, "pill", 0, 0, w, 38)
	Kit.coin(pill, 9, 9, 20)
	Kit.text(pill, gold, 34, 0, w - 36.0, 38, 15, Kit.GOLD, "extra")
	var y := tall - 72.0
	Kit.text(col, str(row["name"]), 18, y, 354, 36, 28)
	Kit.text(col, str(row["blurb"]), 18, y + 35.0, 354, 20, 13, Kit.SOFT, "bold")
	y += 66.0
	var season: Dictionary = menu.profile.season()
	var wear := clampi(int(Career.wear_of(season)), 0, 100)
	Kit.plate(col, "card", 14, y, 362, 74)
	Kit.text(col, "Grass, %s" % str(Career.wear_line(season)).to_lower(), 30, y + 12.0, 200, 22, 16)
	Kit.bar(col, 30, y + 42.0, 186, 14, 1.0 - wear / 100.0, "bar_blue" if wear < 55 else "bar_gold")
	var tidy := wear < 8
	var mend := Kit.button(col, "navy" if tidy else "gold", 232, y + 13.0, 128, 46, menu._mend_career_green, "Mend the grass")
	if tidy:
		Kit.text(mend.face, "All tidy", 0, 0, 128, 46, 15, Kit.WHITE, "extra", HORIZONTAL_ALIGNMENT_CENTER)
	else:
		Kit.text(mend.face, "Mend", 16, -1, 60, 46, 16, Kit.GOLD_INK)
		Kit.coin(mend.face, 74, 13, 19)
		Kit.text(mend.face, str(Career.MEND_GOLD), 96, -1, 40, 46, 16, Kit.GOLD_INK)
	y += 86.0
	var greens: Array = menu.ClubEconomy.ARENAS
	var each := 158.0
	var rows := ceilf(greens.size() / 2.0)
	var c := scroll_area(y, B, rows * (each + 12.0) + 20.0)
	for i in greens.size():
		_green(c, greens[i], 14.0 + 186.0 * float(i % 2), 6.0 + (each + 12.0) * floorf(i / 2.0), each, home)
	scroll_ready()


func _green(c: Control, row: Dictionary, x: float, y: float, h: float, home: String) -> void:
	var ident := str(row["id"])
	var on := ident == home
	var hit := Kit.button(c, "", x, y, 176, h, menu._pick_career_arena.bind(ident), str(row["name"]))
	if on:
		Kit.plate(hit.face, "ring_gold", 0, 0, 176, h)
	Kit.plate(hit.face, "card", 0, 0, 176, h)
	var frame := Kit.picture(hit.face, menu.rink_poster.texture_of(ident), 4, 4, 168, h - 10.0, 18)
	Kit.fade(frame, 0, 50, 168, h - 60.0, Color(0.02, 0.04, 0.12, 0), Color(0.02, 0.04, 0.12, 0.96))
	var title := str(row["name"])
	var size := 16.0
	while size > 12.0 and Kit.width_of(title, size) > 156.0:
		size -= 0.5
	Kit.text(hit.face, title, 6, h - 70.0, 164, 24, size, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
	if on or menu.ClubEconomy.owns_arena(menu.profile.purse(), ident):
		Kit.plate(hit.face, "green" if on else "sky", 34, h - 45.0, 108, 32)
		Kit.text(hit.face, "Home" if on else "Play here", 34, h - 45.0, 108, 32, 14, Kit.WHITE, "extra", HORIZONTAL_ALIGNMENT_CENTER)
	else:
		var words := str(int(row["gold"]))
		var wide := Kit.width_of(words, 16.0) + 24.0
		Kit.plate(hit.face, "gold", 34, h - 45.0, 108, 32)
		Kit.coin(hit.face, 88.0 - wide * 0.5, h - 39.0, 19)
		Kit.text(hit.face, words, 111.0 - wide * 0.5, h - 46.0, 60, 32, 16, Kit.GOLD_INK)
