extends "res://scripts/premium/screen.gd"

## The leaderboard. This week's table, everyone, and your friends.

var tab := "week"


func build() -> void:
	var list: Array = menu.ranked.rows(tab)
	var top := T
	var k := W / 390.0
	var stage_y := top - 14.0
	# The stage goes up with the list, so a long table gets the whole page.
	# What shows behind the title is the same picture, cut off at the tabs.
	var under := top + 128.0
	var shade := Kit.area(self, 0, 0, W, under)
	shade.clip_contents = true
	Kit.art(shade, Kit.tex("scenes/podium.webp"), 0, stage_y, W, 520.0 * k, "cover")
	Kit.fade(shade, 0, 0, W, 150, Color(0.02, 0.04, 0.125, 0.86), Color(0.02, 0.04, 0.125, 0))

	var bar_h := 84.0
	var rest: Array = list.slice(3)
	var paid: int = menu.ranked.paid_places() if tab == "week" else 0
	var list_y := stage_y + 494.0 * k - under
	var tall := list_y + 16.0 + maxf(rest.size() * 70.0 + (40.0 if paid >= 3 else 0.0), 130.0 if rest.is_empty() else 0.0)
	var page := scroll_area(under, nav_room() + bar_h, tall, true)
	Kit.art(page, Kit.tex("scenes/podium.webp"), 0, stage_y - under, W, 520.0 * k, "cover")
	Kit.fade(page, 0, stage_y - under + 454.0 * k, W, 70.0 * k, Color(Kit.NIGHT, 0), Kit.NIGHT)
	Kit.fade(page, 0, 0, W, maxf(1.0, 150.0 - under), Color(0.02, 0.04, 0.125, 0.86 * (1.0 - under / 150.0)), Color(0.02, 0.04, 0.125, 0))
	# The stage is scaled on a tablet, so the winners sit in its own space.
	var stage := Kit.area(page, 0, stage_y - under, 390, 520)
	stage.scale = Vector2(k, k)
	_winner(stage, list, 1, 71, 276, 39, 7, 396)
	_winner(stage, list, 2, 319, 294, 39, 268, 412)
	_winner(stage, list, 0, 195, 236, 46, 137, 362)
	Kit.art(stage, Kit.tex("scenes/podium_front.webp"), 0, 0, 390, 520, "fill")
	if list.size() > 0:
		Kit.art(stage, Kit.tex("scenes/crown.webp"), 146, 132, 104, 87)
	var content := Kit.area(page, (W - 390.0) * 0.5, list_y, 390, maxf(200.0, tall - list_y))
	column()

	var titles := {"week": ["Weekly league", _group_line(list)], "all": ["All time", "Every rated bowler"], "friends": ["Friends", "You and your friends this week"]}
	# The all-time table never ends, so it has no clock.
	var left := "" if tab == "all" else Kit.time_left(menu.ranked.seconds_left())
	head(titles[tab][0], titles[tab][1], menu._show.bind("home"), "clock", left)
	tabs(top + 70.0, [["week", "This week"], ["all", "All time"], ["friends", "Friends"]], tab, _pick)

	if rest.is_empty():
		_quiet(content, list)
	var y := 8.0
	for i in rest.size():
		_row(content, rest[i], y)
		y += 70.0
		if paid > 3 and int(rest[i].get("place", 0)) == paid:
			_prize_line(content, y, paid)
			y += 32.0
	scroll_ready()
	_you_bar(H - nav_room() - bar_h + 4.0)


func _group_line(list: Array) -> String:
	if list.is_empty():
		return "Closest ratings play each other"
	return "%d bowlers near your rating" % list.size() if list.size() > 1 else "You are the first one in"


func _pick(ident: String) -> void:
	tab = ident
	_content = null
	menu._tap()
	rebuild()


func _score(row: Dictionary) -> String:
	var value: int = menu.ranked.score_of(row, tab)
	return str(value) if tab == "all" else Kit.signed(value)


func _winner(stage: Control, list: Array, at: int, cx: float, cy: float, r: float, text_x: float, text_y: float) -> void:
	if at >= list.size():
		Kit.text(stage, "Open", text_x, text_y, 116, 22, 15, Color(1, 1, 1, 0.75), "extra", HORIZONTAL_ALIGNMENT_CENTER)
		return
	var row: Dictionary = list[at]
	var side := r * 2.072
	Kit.bowl(stage, str(row.get("bowl", "")), cx - side * 0.5, cy - side * 0.5, side, str(row.get("name", "")))
	Kit.text(stage, str(row.get("name", "")), text_x, text_y, 116, 22, 16 if at == 0 else 15, Kit.WHITE, "extra", HORIZONTAL_ALIGNMENT_CENTER)
	var value: int = menu.ranked.score_of(row, tab)
	Kit.text(stage, _score(row), text_x, text_y + 19.0, 116, 29, 25 if at == 0 else 21, Kit.WHITE if tab == "all" else (Kit.UP if value >= 0 else Kit.DOWN), "black", HORIZONTAL_ALIGNMENT_CENTER)
	var prize := int(row.get("prize", 0)) if tab == "week" else 0
	if prize > 0:
		var w := Kit.width_of(str(prize), 14.0) + 38.0
		var tag := Kit.area(stage, text_x + 58.0 - w * 0.5, 457, w, 26)
		Kit.plate(tag, "pill", 0, 0, w, 26)
		Kit.coin(tag, 7, 5, 16)
		Kit.text(tag, str(prize), 28, 0, w - 30.0, 26, 14, Kit.GOLD)


func _row(parent: Control, row: Dictionary, y: float) -> void:
	var who := str(row.get("name", ""))
	var bowl := str(row.get("bowl", ""))
	var you: bool = menu.ranked.is_you(row)
	var line := Kit.area(parent, 10, y, 370, 62)
	Kit.plate(line, "row_gold" if you else "row", 0, 0, 370, 62)
	if not you:
		Kit.plate(line, "row_tint", 0, 0, 370, 62, Kit.bowl_tint(bowl, who))
	Kit.text(line, str(int(row.get("place", 0))), 2, 0, 40, 62, 22 if int(row.get("place", 0)) < 100 else 16, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
	Kit.bowl(line, bowl, 42, 1, 54, who)
	Kit.text(line, "You" if you else who, 105, 9, 122, 24, 16, Kit.WHITE, "extra")
	Kit.crest(line, Ranked.tier(int(row.get("rating", 1000))), 104, 32, 21)
	Kit.text(line, str(int(row.get("rating", 1000))), 128, 33, 40, 20, 13, Color("#DCE6FF"), "bold")
	var moved := int(row.get("moved", 0))
	if moved != 0 and tab == "week":
		var tint := Kit.UP if moved > 0 else Kit.DOWN
		Kit.icon(line, "up" if moved > 0 else "down", 168, 36, 14, tint)
		Kit.text(line, str(absi(moved)), 183, 33, 26, 20, 13, tint, "extra")
	var value: int = menu.ranked.score_of(row, tab)
	var trail: Array = row.get("trail", []) if typeof(row.get("trail", [])) == TYPE_ARRAY else []
	if tab != "all" and not trail.is_empty():
		trail = [0] + trail
	Kit.graph(line, trail, 226, 17, 64, 28, Color("#4FF1A0") if value >= 0 else Color("#FF7C8E"))
	var prize := int(row.get("prize", 0)) if tab == "week" else 0
	Kit.text(line, _score(row), 286, 8 if prize > 0 else 0, 72, 26 if prize > 0 else 62, 19, Kit.WHITE if tab == "all" else (Kit.UP if value >= 0 else Kit.DOWN), "black", HORIZONTAL_ALIGNMENT_RIGHT)
	if prize > 0:
		var w := Kit.width_of(str(prize), 13.0, "extra")
		Kit.text(line, str(prize), 358.0 - w - 1.0, 33, w + 3.0, 20, 13, Kit.GOLD, "extra")
		Kit.coin(line, 358.0 - w - 19.0, 36, 14)


func _prize_line(parent: Control, y: float, paid: int) -> void:
	var words := "Top five win gold" if paid == 5 else "Top %d win gold" % paid
	var w := Kit.width_of(words, 13.0, "extra")
	Kit.text(parent, words, 0, y, 390, 22, 13, Color("#FFD866"), "extra", HORIZONTAL_ALIGNMENT_CENTER)
	for side in [-1.0, 1.0]:
		var rule := ColorRect.new()
		rule.color = Color("#FFD252", 0.8)
		rule.mouse_filter = MOUSE_FILTER_IGNORE
		var long := 175.0 - w * 0.5
		Kit.put(parent, rule, 10.0 if side < 0.0 else 380.0 - long, y + 10.0, long, 1.6)


func _quiet(parent: Control, list: Array) -> void:
	var words := "Win ranked matches this week and your name goes up here."
	if tab == "all":
		words = "The first rated bowlers will show here."
	elif tab == "friends":
		words = "Add friends by name and race them every week."
	if list.size() >= 3:
		return
	Kit.wrap(Kit.text(parent, words, 40, 14, 310, 48, 15, Kit.SOFT, "bold", HORIZONTAL_ALIGNMENT_CENTER))
	if tab == "friends":
		Kit.big_button(parent, "Add friends", 115, 74, 160, 46, menu._open_friends.bind("rankings"), "navy", 16)


func _you_bar(y: float) -> void:
	var mine: Dictionary = menu.ranked.your_row(tab)
	var place := int(mine.get("place", 0))
	if tab == "all":
		var you: Variant = menu.ranked.league.get("you", {})
		place = int((you as Dictionary).get("all_place", place)) if typeof(you) == TYPE_DICTIONARY else place
	var hold := Kit.area(col, 10, y, 370, 70)
	Kit.plate(hold, "goldcard", 0, 0, 370, 70)
	var x := 10.0
	if place > 0:
		var where := Kit.ordinal(place)
		var size := 26.0 if where.length() < 4 else 22.0
		var w := Kit.width_of(where, size) + 4.0
		Kit.foil(Kit.text(hold, where, x, 0, w, 70, size))
		x += w + 4.0
	Kit.bowl(hold, your_bowl(), x, 1, 60)
	x += 68.0
	var room := 270.0 - x
	var title := "You"
	if tab == "all":
		title = "You, %d" % menu.ranked.rating()
	elif not mine.is_empty():
		title = "You, %s" % _score(mine)
	Kit.text(hold, title, x, 13, room, 24, 17)
	var note := Kit.text(hold, menu.ranked.chase(tab), x, 36, room, 20, 13, Kit.GOLD_SOFT, "bold")
	if mine.is_empty():
		note.position.y = 32.0 * Kit.S
		note.size.y = 34.0 * Kit.S
		Kit.wrap(note)
	Kit.big_button(hold, "Play", 270, 10, 89, 46, menu._play_ranked, "gold", 18)
