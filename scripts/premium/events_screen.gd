extends "res://scripts/premium/screen.gd"

## The tables: today's Range and Crazy Bowls, this week's Pins, the cup and the
## dares.

const TodayScreen := preload("res://scripts/premium/today_screen.gd")
const TABS := [["range", "Range"], ["crazy", "Crazy"], ["pins", "Pins"], ["cup", "Cup"], ["dares", "Dares"]]
const ROUNDS := ["Quarter finals", "Semi finals", "Final"]

var tab := "range"


func build() -> void:
	backdrop("scenes/hall.webp", 0.0, 500.0).modulate = Color(0.42, 0.46, 0.66)
	Kit.fade(self, 0, 0, W, 500.0 * W / 390.0, Color(0.02, 0.04, 0.125, 0.55), Kit.NIGHT)
	column()
	var left := "week_left" if tab == "pins" else ("cup" if tab == "cup" else "day_left")
	var clock: String = Kit.time_left(menu.events.seconds_left(left)) if menu.events.online() and tab != "dares" else ""
	head(_title(), _under(), menu._show.bind("today"), "clock", clock)
	tabs(T + 72.0, TABS, tab, _pick)
	match tab:
		"cup":
			_cup()
		"dares":
			_dares()
		_:
			_board()


func _title() -> String:
	return {"cup": "Weekend Cup", "dares": "Beat my shot"}.get(tab, menu.events.NAMES.get(tab, ""))


func _under() -> String:
	return {
		"range": "Same targets, one go", "crazy": "Three holes, one go", "pins": "Your best game counts",
		"cup": "Eight bowlers, one winner", "dares": "One go each to beat it",
	}[tab]


func _pick(ident: String) -> void:
	tab = ident
	_content = null
	menu._tap()
	menu.events.request()
	rebuild()


func _quiet(c: Control, words: String, y: float = 26.0) -> void:
	Kit.wrap(Kit.text(c, words, 40, y, 310, 76, 15, Kit.SOFT, "bold", HORIZONTAL_ALIGNMENT_CENTER))


func _board() -> void:
	var events = menu.events
	var board: Dictionary = events.board(tab)
	var rows: Array = board.get("rows", [])
	var c := scroll_area(T + 134.0, B + 88.0, maxf(160.0, rows.size() * 62.0 + 60.0))
	var prizes: Array = board.get("prizes", [])
	# The club pays the top half, three at most.
	var paid := mini(prizes.size(), int(board.get("count", 0)) / 2)
	var y := 6.0
	for row in rows:
		var place := int(row["place"])
		var you: bool = row["you"]
		Kit.plate(c, "row_gold" if you else "row", 14, y, 362, 55)
		Kit.text(c, str(place), 14, y, 44, 55, 20, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
		Kit.bowl(c, str(row["bowl"]), 58, y + 4.0, 46, str(row["name"]))
		Kit.text(c, "You" if you else str(row["name"]), 114, y, 130, 54, 16, Kit.WHITE, "extra")
		if place <= paid:
			Kit.coin(c, 246, y + 19.0, 17)
			Kit.text(c, str(int(prizes[place - 1])), 267, y, 30, 54, 14, Kit.GOLD, "extra")
		Kit.text(c, Kit.thousands(int(row["score"])), 286, y, 76, 54, 19, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_RIGHT)
		y += 62.0
	if rows.is_empty():
		_quiet(c, "Nobody has gone yet. Set the one to beat." if events.online() else "The club isn't answering just now. You can still play, and your score goes up when it does.")
	elif paid == 0:
		_quiet(c, "Gold for the top places once more people have played.", y + 4.0)
	scroll_ready()
	var low := H - B - 76.0
	if tab == "pins":
		Kit.big_button(col, "Play Pins", 14, low, 362, 60, menu._launch_pins, "gold", 22)
		return
	var key := "%s:%d" % [tab, events.day()]
	if not events.tried(key):
		Kit.big_button(col, "Play. You get one go", 14, low, 362, 60, events.play_daily.bind(tab), "gold", 21)
		return
	var score: Variant = events.try_score(key)
	Kit.plate(col, "goldcard", 14, low, 362, 60)
	var said := "You left before the end, so no score today"
	if score != null:
		said = "You scored %s. New one tomorrow" % Kit.thousands(int(score)) if tab == "range" else "You took %d. New holes tomorrow" % int(score)
	Kit.text(col, said, 24, low, 342, 59, 15, Kit.WHITE, "extra", HORIZONTAL_ALIGNMENT_CENTER)


# ---- The cup -----------------------------------------------------------------

func _cup() -> void:
	var events = menu.events
	var cup: Dictionary = events.cup()
	var c := scroll_area(T + 134.0, B + 88.0, 700.0)
	var low := H - B - 76.0
	var y := 8.0
	if cup.is_empty():
		_quiet(c, "The club isn't answering just now. Try again in a moment.")
		scroll_ready()
		return
	var stage := int(cup["stage"])
	var pairs: Array = cup["pairs"]
	if pairs.is_empty():
		Kit.plate(c, "goldcard", 14, y, 362, 118)
		Kit.art(c, Kit.tex("scenes/trophy.webp"), 24, y + 9.0, 96, 98)
		var prizes: Dictionary = cup["prizes"]
		for i in 3:
			var row: Array = [["Winner", "champion"], ["Runner-up", "final"], ["Semi finals", "semi"]][i]
			Kit.text(c, row[0], 134, y + 16.0 + 28.0 * i, 130, 26, 15, Kit.WHITE, "extra")
			Kit.coin(c, 286, y + 20.0 + 28.0 * i, 18)
			Kit.text(c, str(int(prizes[row[1]])), 310, y + 16.0 + 28.0 * i, 50, 26, 17, Kit.GOLD)
		y += 134.0
		for line in ["Quarter finals: all day Saturday", "Semi finals: Sunday until 3pm", "Final: Sunday until midnight"]:
			Kit.text(c, line, 30, y, 330, 24, 15, Kit.WHITE, "bold")
			y += 28.0
		Kit.wrap(Kit.text(c, "Play your round whenever suits you. Both of you bowl the same Range and the better score goes through. Times are UK winter time. Spare places go to house bowlers.", 30, y + 4.0, 330, 84, 14, Kit.SOFT, "bold")).vertical_alignment = VERTICAL_ALIGNMENT_TOP
		y += 96.0
		if not (cup["last"] as Array).is_empty():
			Kit.text(c, "Last winner: %s" % ", ".join(PackedStringArray(cup["last"])), 30, y, 330, 24, 15, Kit.GOLD, "extra")
			y += 30.0
	else:
		var shown := -1
		# The round being played first, and the ones before it under that.
		var order := pairs.duplicate()
		order.reverse()
		var by_round := {}
		for pair in pairs:
			by_round.get_or_add(int(pair["round"]), []).append(pair)
		for round_at in range(stage, -1, -1):
			if not by_round.has(round_at):
				continue
			shown = round_at
			Kit.text(c, ROUNDS[round_at], 18, y, 250, 28, 18)
			y += 32.0
			for pair in by_round[round_at]:
				_pair(c, y, pair, shown < stage)
				y += 82.0
			y += 8.0
	c.custom_minimum_size.y = (y + 10.0) * Kit.S
	scroll_ready()
	var tried: bool = events.tried("cup:%d" % int(cup.get("seed", 0)))
	if stage < 0 and not bool(cup["entered"]):
		Kit.big_button(col, "Enter the cup. It's free", 14, low, 362, 60, events.enter_cup, "gold", 20)
		return
	if stage >= 0 and bool(cup["alive"]) and not bool(cup["played"]) and not tried:
		Kit.big_button(col, "Play your round. One go", 14, low, 362, 60, events.play_cup, "gold", 20)
		return
	var said := "You are in, with %d entered. See you Saturday" % int(cup["count"])
	if stage >= 0:
		said = "Your score is in. Results when the round ends" if bool(cup["alive"]) else ("Good run. Enter again from Monday" if not pairs.is_empty() else "Entry opens on Monday")
	Kit.plate(col, "goldcard", 14, low, 362, 60)
	Kit.text(col, said, 24, low, 342, 59, 14.5, Kit.WHITE, "extra", HORIZONTAL_ALIGNMENT_CENTER)


func _pair(c: Control, y: float, pair: Dictionary, over: bool) -> void:
	var mine: bool = pair["a"]["you"] or pair["b"]["you"]
	Kit.plate(c, "goldcard" if mine else "card", 14, y, 362, 74)
	for i in 2:
		var side: Dictionary = pair["a"] if i == 0 else pair["b"]
		var at := y + 7.0 + 30.0 * i
		var faded: bool = over and not side["won"]
		Kit.text(c, "You" if side["you"] else str(side["name"]), 32, at, 200, 29, 16, Color(1, 1, 1, 0.55) if faded else Kit.WHITE, "extra")
		var said := "To play"
		if side["score"] != null:
			said = Kit.thousands(int(side["score"]))
		elif over:
			said = "Missed it"
		elif side["done"]:
			said = "Score in"
		Kit.text(c, said, 230, at, 130, 29, 16, Kit.UP if side["won"] else (Color(1, 1, 1, 0.55) if faded else Kit.SOFT), "black", HORIZONTAL_ALIGNMENT_RIGHT)


# ---- Dares -------------------------------------------------------------------

func _dares() -> void:
	var events = menu.events
	var list: Array = events.dares()
	var c := scroll_area(T + 134.0, B + 88.0, maxf(190.0, list.size() * 80.0 + 20.0))
	var y := 8.0
	for dare in list:
		_dare(c, y, dare)
		y += 80.0
	if list.is_empty():
		_quiet(c, "Bowl one at the Range, or play a game of Pins. When you like it, send it to a friend. They get one go to beat it.")
	c.custom_minimum_size.y = (y + 10.0) * Kit.S if not list.is_empty() else 190.0 * Kit.S
	scroll_ready()
	Kit.big_button(col, "Send a shot", 14, H - B - 76.0, 362, 60, _who, "gold", 22)


func _dare(c: Control, y: float, dare: Dictionary) -> void:
	var yours: bool = dare["yours"]
	var fresh: bool = not yours and dare["mine"] == null and not menu.events.tried("dare:%s" % dare["code"])
	Kit.plate(c, "goldcard" if fresh else "card", 14, y, 362, 72)
	Kit.bowl(c, your_bowl() if yours else "", 22, y + 8.0, 54, "" if yours else str(dare["name"]))
	var what := "Range" if dare["game"] == "range" else "Pins"
	Kit.text(c, ("Your %s shot" % what) if yours else str(dare["name"]), 88, y + 11.0, 190, 24, 16, Kit.WHITE, "extra")
	var said := "%s to beat at %s" % [Kit.thousands(int(dare["score"])), what if dare["game"] == "pins" else "the Range"]
	if yours:
		var answers: Array = dare["answers"]
		said = "%s. Nobody has answered yet" % Kit.thousands(int(dare["score"]))
		if not answers.is_empty():
			said = "%s. %s got %s" % [Kit.thousands(int(dare["score"])), answers[0]["name"], Kit.thousands(int(answers[0]["score"]))]
	elif dare["mine"] != null:
		said = "%s against your %s" % [Kit.thousands(int(dare["score"])), Kit.thousands(int(dare["mine"]))]
	Kit.text(c, said, 88, y + 36.0, 196 if fresh else 276, 20, 13, Kit.SOFT, "bold")
	if fresh:
		Kit.big_button(c, "Play", 288, y + 12.0, 76, 46, menu.events.answer.bind(dare), "gold", 17)
	elif not yours and dare["mine"] != null:
		var won: bool = int(dare["mine"]) > int(dare["score"])
		Kit.text(c, "Won" if won else "Lost", 296, y + 8.0, 64, 26, 16, Kit.UP if won else Kit.DOWN, "black", HORIZONTAL_ALIGNMENT_RIGHT)


func _who() -> void:
	var mates: PackedStringArray = menu.profile.friends.slice(0, 6)
	if mates.is_empty():
		menu._open_choices(PackedStringArray(["Add a friend", "Not now"]), 0, func(i: int) -> void:
			if i == 0:
				menu._open_friends("events")
		, "Who is it for?", {"note": "You need a friend on your list first. Add them by their nickname."})
		return
	mates.append("Add a friend")
	menu._open_choices(mates, 0, func(i: int) -> void:
		if i == mates.size() - 1:
			menu._open_friends("events")
		else:
			_what(mates[i])
	, "Who is it for?")


func _what(who: String) -> void:
	menu._open_choices(PackedStringArray(["One bowl at the Range", "A game of Pins"]), 0, func(i: int) -> void:
		menu.events.set_dare("range" if i == 0 else "pins", who)
	, "What should %s beat?" % who)
