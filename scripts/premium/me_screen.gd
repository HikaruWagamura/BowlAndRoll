extends "res://scripts/premium/screen.gd"

## Your page: your picture in the lights, your rank, your record, your cups.


func build() -> void:
	var profile = menu.profile
	var honours: Array = menu.Honours.LIST
	var rows := ceilf(honours.size() / 3.0)
	var tall := 640.0 + rows * 142.0 + 20.0
	var content := scroll_area(0, nav_room(), tall, true)
	var k := W / 390.0
	Kit.art(content, Kit.tex("scenes/hall.webp"), 0, T - 40.0, W, 500.0 * k, "cover")
	Kit.fade(content, 0, T + 150.0, W, 312.0 * k, Color(Kit.NIGHT, 0), Kit.NIGHT)
	col = Kit.area(content, (W - 390.0) * 0.5, 0, 390, tall)
	var y := T + 101.0
	menu.face_badge(col, 130, y, 130, Kit.GOLD)
	var level := str(profile.level())
	var lw := maxf(40.0, Kit.width_of(level, 19.0) + 24.0)
	Kit.plate(col, "goldcard", 246.0 - lw * 0.5, y + 94.0, lw, 38)
	Kit.foil(Kit.text(col, level, 246.0 - lw * 0.5, y + 93.0, lw, 38, 19, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER))
	y += 148.0
	Kit.foil(Kit.text(col, str(profile.player_name), 20, y, 350, 44, 36, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER), "steel")
	var title := str(menu.ClubEconomy.title_of(str(profile.purse().get("title", "clubmate"))).get("name", "Club mate"))
	Kit.text(col, title, 20, y + 42.0, 350, 22, 15, Kit.GOLD, "extra", HORIZONTAL_ALIGNMENT_CENTER)
	y += 72.0
	Kit.bar(col, 85, y, 220, 14, profile.xp_ratio(), "bar_gold")
	y += 28.0
	for i in 2:
		var words: String = ["Change picture", "Change name"][i]
		var hit := Kit.button(col, "navy", 14.0 + 184.0 * i, y, 178, 46, menu._open_face_sheet if i == 0 else menu._open_identity_sheet.bind(false), words)
		Kit.text(hit.face, words, 0, 0, 178, 46, 15, Kit.WHITE, "extra", HORIZONTAL_ALIGNMENT_CENTER)
	y += 60.0
	var rating: int = menu.ranked.rating()
	var rank := Kit.button(col, "card", 14, y, 362, 70, menu._show.bind("rank_home"), "Your rank")
	Kit.crest(rank.face, Ranked.tier(rating), 6, -8, 78)
	Kit.text(rank.face, "%s, %d" % [Ranked.ClubRating.division_name(rating), rating], 94, 12, 230, 24, 18)
	var next := Ranked.next_of(rating)
	Kit.text(rank.face, "Top rank" if next.is_empty() else "%d to %s" % [int(next["min"]) - rating, next["name"]], 94, 37, 230, 20, 13, Kit.SOFT, "bold")
	Kit.icon(rank.face, "right", 330, 24, 22, Color("#FFD866"))
	y += 82.0
	var played: int = profile.wins + profile.losses
	var facts := [["Won", str(profile.wins)], ["Lost", str(profile.losses)], ["Win rate", "%d%%" % int(round(100.0 * profile.wins / maxf(1.0, played)))]]
	for i in 3:
		var x := 14.0 + 122.0 * i
		Kit.plate(col, "card", x, y, 118, 70)
		Kit.foil(Kit.text(col, facts[i][1], x, y + 8.0, 118, 32, 25, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER))
		Kit.text(col, facts[i][0], x, y + 41.0, 118, 20, 13, Kit.SOFT, "bold", HORIZONTAL_ALIGNMENT_CENTER)
	y += 82.0
	var bowls := Kit.button(col, "tile_purple", 14, y, 176, 92, menu._show.bind("customise"), "Your bowls")
	Kit.art(bowls.face, Kit.bowl_tex(your_bowl()), 96, 12, 72, 72)
	Kit.text(bowls.face, "Your bowls", 13, 9, 150, 26, 18)
	Kit.text(bowls.face, "Colour, finish", 13, 36, 90, 20, 13, Kit.WHITE, "bold")
	var mates := Kit.button(col, "tile_green", 200, y, 176, 92, menu._open_friends.bind("profile"), "Friends")
	Kit.art(mates.face, Kit.tex("tiles/t_live.webp"), 88, 20, 84, 68)
	Kit.text(mates.face, "Friends", 13, 9, 150, 26, 18)
	var many: int = profile.friends.size()
	Kit.text(mates.face, "%d friend%s" % [many, "" if many == 1 else "s"] if many > 0 else "Find someone", 13, 36, 120, 20, 13, Kit.WHITE, "bold")
	y += 106.0
	var won := 0
	for row in honours:
		if profile.has_honour(str(row["id"])):
			won += 1
	Kit.text(col, "Trophy cabinet", 18, y, 240, 30, 21)
	Kit.text(col, "%d of %d" % [won, honours.size()], 250, y, 122, 30, 15, Kit.GOLD, "extra", HORIZONTAL_ALIGNMENT_RIGHT)
	y += 38.0
	for i in honours.size():
		_cup(honours[i], 14.0 + 122.0 * float(i % 3), y + 142.0 * floorf(i / 3.0))
	content.custom_minimum_size.y = (y + 142.0 * rows + 14.0) * Kit.S
	scroll_ready()
	# The title stays put while the page goes under it.
	Kit.fade(self, 0, 0, W, T + 92.0, Color(0.02, 0.04, 0.125, 0.95), Color(0.02, 0.04, 0.125, 0))
	column()
	head("Me", "Your club card", menu._show.bind("home"))
	Kit.icon_button(col, "gear", "Settings", 330, T + 14.0, 46, menu._show.bind("settings"))


func _cup(row: Dictionary, x: float, y: float) -> void:
	var ident := str(row["id"])
	var on: bool = menu.profile.has_honour(ident)
	Kit.plate(col, "goldcard" if on else "card", x, y, 118, 134)
	Kit.picture(col, menu.Honours.texture_of(ident), x + 5.0, y + 5.0, 108, 80, 17, Color.BLACK).modulate = Color.WHITE if on else Color(0.42, 0.46, 0.66)
	Kit.text(col, str(row["title"]).left(1) + str(row["title"]).substr(1).to_lower(), x + 3.0, y + 86.0, 112, 20, 13, Kit.WHITE if on else Color("#A9BCEB"), "extra", HORIZONTAL_ALIGNMENT_CENTER)
	var far: Vector2i = menu.Honours.progress_of(ident, menu.profile.wins, menu.profile.losses)
	if on:
		Kit.text(col, "Won", x, y + 105.0, 118, 18, 12, Kit.GOLD, "extra", HORIZONTAL_ALIGNMENT_CENTER)
	elif far.y > 0:
		Kit.bar(col, x + 18.0, y + 111.0, 82, 9, clampf(float(far.x) / float(far.y), 0.0, 1.0), "bar_gold")
	else:
		Kit.icon(col, "lock", x + 51.0, y + 106.0, 16, Color("#8DA3DA"))
