extends "res://scripts/premium/screen.gd"

## Pick a game, a rink and somebody to beat. Everything fiddly is a tap away
## instead of in your face.

const FOES := [["Easy", "lead"], ["Medium", "skip"], ["Hard", "champion"]]
var more := false


func attach(owner_menu) -> void:
	super(owner_menu)
	menu.rink_poster.frame_ready.connect(func(ident: String) -> void:
		if visible and ident == menu.view_arena:
			menu._redraw_soon()
	)


func build() -> void:
	var lawn: bool = menu.rink == "lawn"
	backdrop("scenes/home.webp", -46.0, 500.0).modulate = Color(0.55, 0.58, 0.75)
	Kit.fade(self, 0, 0, W, 500.0 * W / 390.0, Color(0.02, 0.04, 0.125, 0.55), Kit.NIGHT)
	column()
	head("Play", "Against the club" if menu.kind == "classic" else "Two teams, one phone", menu._show.bind("home"))
	var kit := Kit.button(col, "navy", 262, T + 14.0, 114, 46, _to_kit, "Your bowl")
	Kit.bowl(kit.face, your_bowl(), 6, 5, 36)
	if not lawn:
		kit.face.get_child(kit.face.get_child_count() - 1).texture = menu.disc_picture(menu.profile.disc_skin, menu.profile.disc_index)
	Kit.text(kit.face, "My bowl" if lawn else "My disc", 46, 0, 66, 46, 14, Kit.WHITE, "extra")
	var y := T + 74.0
	_game(14, y, "tile_green", "Bowls", "On the green", lawn, 0)
	_game(200, y, "tile_orange", "Crock & Hole", "On the board", not lawn, 1)
	y += 98.0
	var foot := H - B - 14.0
	var fixed := 62.0 + 12.0 + (62.0 if lawn else 0.0) + (54.0 if lawn else 0.0) + 102.0
	var rink_h := clampf(foot - y - fixed - 12.0, 122.0, 400.0 if lawn else 480.0)
	if lawn:
		_rink(y, rink_h)
	else:
		_board(y, rink_h)
	y += rink_h + 12.0
	if menu.kind == "classic":
		for i in FOES.size():
			_foe(14.0 + 122.0 * i, y, i)
	y += 102.0
	if lawn:
		choice(col, ["1 end", "4 ends", "To 10", "To 21"], menu.race, 14, y, 362, 44, func(i: int) -> void:
			menu.race = i
			_changed()
		)
		y += 54.0
		strip(col, y, 52, "Players and weather", _summary(), func() -> void:
			menu._tap()
			more = true
			rebuild()
		)
	var open: bool = not lawn or menu._arena_open(menu.view_arena)
	Kit.big_button(col, "Play" if open else "Unlock this rink", 14, foot - 60.0, 290 if menu.kind == "classic" else 362, 60, menu._press_play, "gold", 24)
	if menu.kind == "classic":
		var pal := Kit.button(col, "navy", 314, foot - 60.0, 62, 60, menu._open_lobby, "Play a friend")
		Kit.icon(pal.face, "people", 17, 14, 28)
	if more and lawn:
		_more()


func _to_kit() -> void:
	menu._tap()
	menu.kit_tab = "bowl" if menu.rink == "lawn" else "disc"
	menu._show("customise")


func _changed() -> void:
	menu._tap()
	menu._sync_setup()


func _game(x: float, y: float, plate_name: String, title: String, sub: String, on: bool, which: int) -> void:
	var hit := Kit.button(col, "", x, y, 176, 84, func() -> void:
		menu.rink = "crokinole" if which == 1 else "lawn"
		_changed()
	, title)
	if on:
		Kit.plate(hit.face, "ring_gold", 0, 0, 176, 84)
	Kit.plate(hit.face, plate_name, 0, 0, 176, 84, Color.WHITE if on else Color(0.50, 0.53, 0.66))
	var clip := Kit.area(hit.face, 2, 4, 172, 74)
	clip.clip_contents = true
	if which == 0:
		Kit.art(clip, Kit.tex("tiles/t_solo.webp"), 86, 4, 84, 72)
	else:
		_board_art(clip, 88, 16, 80)
	if not on:
		clip.modulate = Color(0.62, 0.65, 0.78)
	Kit.text(hit.face, title, 13, 9, 150, 26, 17)
	Kit.wrap(Kit.text(hit.face, sub, 13, 36, 76, 34, 12.5, Kit.WHITE, "bold")).vertical_alignment = VERTICAL_ALIGNMENT_TOP


func _board_art(parent: Control, x: float, y: float, side: float) -> void:
	Kit.art(parent, Kit.tex("tiles/t_board.webp"), x, y, side, side)


func _rink(y: float, h: float) -> void:
	var row: Dictionary = menu.ClubEconomy.arena_of(menu.view_arena)
	var open: bool = menu._arena_open(menu.view_arena)
	var shot: Texture2D = menu.rink_poster.texture_of(menu.view_arena)
	if shot == null:
		menu.rink_poster.request(menu.view_arena)
	Kit.plate(col, "card", 14, y, 362, h)
	var frame := Kit.picture(col, shot, 18, y + 4.0, 354, h - 8.0, 18)
	Kit.fade(frame, 0, h - 100.0, 354, 94, Color(0.02, 0.04, 0.12, 0), Color(0.02, 0.04, 0.12, 0.92))
	Kit.text(frame, str(row["name"]), 56, h - 66.0, 242, 30, 23, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
	Kit.text(frame, str(row["blurb"]), 24, h - 36.0, 306, 20, 13, Kit.SOFT, "bold", HORIZONTAL_ALIGNMENT_CENTER)
	if not open:
		var tag := Kit.area(frame, 238, 10, 106, 34)
		Kit.plate(tag, "pill", 0, 0, 106, 34)
		Kit.icon(tag, "lock", 10, 9, 16, Kit.GOLD)
		Kit.coin(tag, 32, 8, 18)
		Kit.text(tag, str(int(row["gold"])), 55, 0, 48, 34, 15, Kit.GOLD, "extra")
	for i in 2:
		var hit := Kit.button(col, "navy", 24.0 if i == 0 else 320.0, y + h * 0.5 - 40.0, 46, 46, menu._step_rink.bind(-1 if i == 0 else 1), "Last rink" if i == 0 else "Next rink")
		Kit.icon(hit.face, "back" if i == 0 else "right", 11, 10, 24)


func _board(y: float, h: float) -> void:
	Kit.plate(col, "card", 14, y, 362, h)
	var frame := Kit.picture(col, Kit.tex("match/table.webp"), 18, y + 4.0, 354, h - 8.0, 18, Color("#3A1A0A"))
	var side := clampf(h - 76.0, 120.0, 330.0) * 1.08
	_board_art(frame, 177.0 - side * 0.5, (h - 70.0 - side) * 0.5, side)
	Kit.fade(frame, 0, h - 118.0, 354, 112, Color(0.03, 0.03, 0.08, 0), Color(0.02, 0.03, 0.10, 0.96))
	Kit.text(frame, "Flick for the hole", 20, h - 66.0, 314, 30, 21, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
	Kit.text(frame, "Eight discs each. Four rounds make a game.", 20, h - 36.0, 314, 20, 13, Kit.SOFT, "bold", HORIZONTAL_ALIGNMENT_CENTER)


func _foe(x: float, y: float, i: int) -> void:
	var on: bool = menu.difficulty == i
	var hit := Kit.button(col, "", x, y, 118, 90, func() -> void:
		menu.difficulty = i
		_changed()
	, "%s opponent" % FOES[i][0])
	if on:
		Kit.plate(hit.face, "ring_gold", 0, 0, 118, 90)
	Kit.plate(hit.face, "tier_%s" % FOES[i][1] if on else "card", 0, 0, 118, 90)
	Kit.crest(hit.face, FOES[i][1], 28, -5, 62).modulate = Color.WHITE if on else Color(0.68, 0.72, 0.86)
	Kit.text(hit.face, str(FOES[i][0]), 0, 58, 118, 24, 16, Kit.WHITE if on else Color("#A9BCEB"), "black", HORIZONTAL_ALIGNMENT_CENTER)


func _summary() -> String:
	var bits: PackedStringArray = ["%d players" % menu._selected_players()]
	if menu._selected_players() >= 4 and menu.coop_on:
		bits.append("co-op")
	if not bool(menu.ClubEconomy.arena_of(menu.view_arena).get("indoor", false)):
		bits.append(["any wind", "no wind", "breezy", "windy"][clampi(menu.play_wind, 0, 3)])
		bits.append(["any rain", "dry", "drizzle", "heavy rain"][clampi(menu.play_rain, 0, 3)])
	return ", ".join(bits)


func _more() -> void:
	var rows: Array = [
		["Players", ["2", "4", "6", "8"], menu.player_count_index, func(i: int) -> void:
			menu.player_count_index = i
			if menu._selected_players() < 4:
				menu.coop_on = false
			_changed()
			],
	]
	if menu._selected_players() >= 4 and menu.kind == "classic":
		rows.append(["Your side", ["Just you", "Co-op"], 1 if menu.coop_on else 0, func(i: int) -> void:
			menu.coop_on = i == 1
			_changed()
			])
	rows.append(["Aim guide", ["Arrow", "Blocks", "Off"], mini(menu.guide, 2), func(i: int) -> void:
		menu.guide = [0, 1, 3][i]
		_changed()
		])
	rows.append(["Ditch", ["On", "Off"], 0 if menu.ditch_on else 1, func(i: int) -> void:
		menu.ditch_on = i == 0
		_changed()
		])
	if not bool(menu.ClubEconomy.arena_of(menu.view_arena).get("indoor", false)):
		rows.append(["Wind", ["Any", "None", "Some", "High"], menu.play_wind, func(i: int) -> void:
			menu.play_wind = i
			_changed()
			])
		rows.append(["Rain", ["Any", "None", "Fine", "Heavy"], menu.play_rain, func(i: int) -> void:
			menu.play_rain = i
			_changed()
			])
	option_sheet("Players and weather", rows, func() -> void:
		more = false
		rebuild()
	)
