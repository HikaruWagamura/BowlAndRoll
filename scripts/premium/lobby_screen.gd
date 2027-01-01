extends "res://scripts/premium/screen.gd"

## Live game: you, somebody you have not met yet, and one big button.

var more := false


func build() -> void:
	var foot := H - B - 14.0
	var low := foot - 262.0
	var card_h := clampf(low - T - 96.0, 190.0, 262.0)
	var card_y := T + 78.0 + maxf(0.0, (low - T - 90.0 - card_h) * 0.55)
	hall(card_y + card_h + 40.0)
	column()
	head("Live game", "Real people, right now", menu._show.bind("home"), "people", "Friends", menu._open_friends.bind("lobby"))
	versus_card(col, 14, card_y, card_h, "tier_international", your_bowl(), str(menu.profile.player_name), menu.ranked.rating(), "")
	mystery_card(col, 204, card_y, card_h, "Who's next?")
	Kit.foil(Kit.text(col, "VS", 135, card_y + versus_y(card_h, 60.0), 120, 60, 46, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER))
	var y := low
	var quick := Kit.button(col, "gold", 14, y, 362, 76, menu._quick_live, "Quick game")
	Kit.text(quick.face, "Quick game", 22, 9, 250, 34, 27, Kit.GOLD_INK)
	Kit.text(quick.face, "First to 7, against a real player", 22, 42, 270, 22, 14, Color("#5A3A06"), "extra")
	Kit.icon(quick.face, "play", 312, 20, 34, Kit.GOLD_INK)
	y += 90.0
	strip(col, y, 62, "Set your own match", _summary(), func() -> void:
		menu._tap()
		more = true
		rebuild()
	)
	y += 74.0
	_way(14, y, "tile_purple", "Play a friend", "Send an invite", "tiles/t_live.webp", menu._open_friends.bind("lobby"))
	_way(200, y, "tile_green", "Club player", "Starts at once", "tiles/t_solo.webp", menu._lobby_play_now)
	if more:
		_more()


func _way(x: float, y: float, plate_name: String, title: String, sub: String, image: String, go: Callable) -> void:
	var hit := Kit.button(col, plate_name, x, y, 176, 92, func() -> void:
		menu._tap()
		go.call()
	, title)
	Kit.art(hit.face, Kit.tex(image), 92, 24, 80, 64)
	Kit.text(hit.face, title, 13, 9, 156, 26, 18)
	Kit.wrap(Kit.text(hit.face, sub, 13, 36, 84, 40, 13, Kit.WHITE, "bold")).vertical_alignment = VERTICAL_ALIGNMENT_TOP


func _summary() -> String:
	var race: String = ["1 end", "4 ends", "First to 7", "First to 10", "First to 21"][clampi(menu.lobby_race, 0, 4)]
	return "%s, ditch %s" % [race, "on" if menu.lobby_ditch else "off"]


func _changed() -> void:
	menu._tap()
	menu._sync_lobby()


func _more() -> void:
	option_sheet("Your own match", [
		["Match", ["1 end", "4", "To 7", "10", "21"], menu.lobby_race, func(i: int) -> void:
			menu.lobby_race = i
			_changed()
			],
		["Aim guide", ["Arrow", "Blocks", "Off"], mini(menu.lobby_guide, 2), func(i: int) -> void:
			menu.lobby_guide = [0, 1, 3][i]
			_changed()
			],
		["Ditch", ["On", "Off"], 0 if menu.lobby_ditch else 1, func(i: int) -> void:
			menu.lobby_ditch = i == 0
			_changed()
			],
	], func() -> void:
		more = false
		rebuild()
	, "Find a player", func() -> void:
		more = false
		menu._lobby_search()
	)
