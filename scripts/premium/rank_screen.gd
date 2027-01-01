extends "res://scripts/premium/screen.gd"

## Your rank: the crest, how far to the next one, and how you got here.


func build() -> void:
	var rating: int = menu.ranked.rating()
	var tier := Ranked.tier(rating)
	# Crest, name, bar, graph card, button. Small phones shrink the crest.
	var spare := H - nav_room() - T - 60.0
	var crest_side := clampf(spare - 384.0, 120.0, 300.0)
	var hall_y := T - 22.0 - (274.0 - crest_side) * 0.35
	backdrop("scenes/hall.webp", hall_y, 500.0)
	Kit.fade(self, 0, 0, W, 150, Color(0.02, 0.04, 0.125, 0.86), Color(0.02, 0.04, 0.125, 0))
	Kit.fade(self, 0, hall_y + 352.0 * W / 390.0, W, 150.0 * W / 390.0, Color(Kit.NIGHT, 0), Kit.NIGHT)
	column()
	head("Ranked", _season_line(), menu._show.bind("home"), "table", "Ranks", menu._show.bind("ranks"))
	var y := T + 58.0
	Kit.crest(col, tier, (390.0 - crest_side) * 0.5, y, crest_side)
	y += crest_side + 2.0
	Kit.foil(Kit.text(col, str(Ranked.ClubRating.division_name(rating)), 20, y, 350, 46, 40, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER), "steel")
	Kit.foil(Kit.text(col, str(rating), 20, y + 44.0, 350, 32, 26, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER))
	y += 88.0
	var part := Ranked.progress(rating)
	Kit.bar(col, 18, y, 354, 20, part)
	Kit.bowl(col, your_bowl(), 18.0 + 354.0 * clampf(part, 0.03, 0.97) - 19.0, y - 9.0, 38)
	var next := Ranked.next_of(rating)
	var goal := "Top rank" if next.is_empty() else "%d to %s" % [int(next["min"]) - rating, str(next["name"])]
	Kit.text(col, str(Ranked.floor_of(rating)), 18, y + 27.0, 80, 22, 14, Kit.SOFT, "bold")
	Kit.text(col, goal, 90, y + 27.0, 210, 22, 16, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
	if not next.is_empty():
		Kit.text(col, str(int(next["min"])), 292, y + 27.0, 80, 22, 14, Kit.SOFT, "bold", HORIZONTAL_ALIGNMENT_RIGHT)
	y += 60.0
	_games(y)
	Kit.big_button(col, "Play ranked", 14, H - nav_room() - 76.0, 362, 58, menu._play_ranked)


func _season_line() -> String:
	var month: String = str(Ranked.ClubRating.month_title()).capitalize()
	return "%s, %dW %dL" % [month, int(menu.profile.month_wins), int(menu.profile.month_losses)]


func _games(y: float) -> void:
	var trail: Array = menu.profile.rating_trail
	var recent := str(menu.profile.rating_recent)
	Kit.plate(col, "card", 14, y, 362, 146)
	if trail.size() < 2:
		Kit.text(col, "Your graph starts here", 28, y + 34.0, 334, 26, 18, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
		Kit.wrap(Kit.text(col, "Every ranked match draws the next step. Beat someone stronger and it jumps.", 46, y + 64.0, 298, 44, 14, Kit.SOFT, "bold", HORIZONTAL_ALIGNMENT_CENTER))
		return
	Kit.text(col, "Last ten games" if trail.size() > 9 else "Recent games", 28, y + 11.0, 150, 22, 16)
	var change := int(trail[trail.size() - 1]) - int(trail[0])
	Kit.text(col, "%s over these games" % Kit.signed(change), 28, y + 33.0, 160, 20, 13, Kit.UP if change >= 0 else Kit.DOWN, "extra")
	var marks: Array = []
	for i in range(maxi(0, recent.length() - 5), recent.length()):
		marks.append(recent[i])
	form_chips(col, marks, 364, y + 14.0, 30)
	Kit.graph(col, trail, 22, y + 58.0, 346, 82, Kit.UP if change >= 0 else Kit.DOWN, 4.0)
