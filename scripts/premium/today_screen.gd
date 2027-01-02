extends "res://scripts/premium/screen.gd"

## A reason to come back: the run of days, today's goals, the weekly chest, and
## the way in to everything you can play against other people.

const Rewards := preload("res://scripts/rewards.gd")


func build() -> void:
	var purse: Dictionary = menu.profile.purse()
	backdrop("scenes/hall.webp", 0.0, 500.0).modulate = Color(0.50, 0.54, 0.74)
	Kit.fade(self, 0, 0, W, 500.0 * W / 390.0, Color(0.02, 0.04, 0.125, 0.50), Kit.NIGHT)
	column()
	var gold := Kit.thousands(menu.profile.gold())
	head("Today", "Something new every day", menu._show.bind("home"))
	var long := Kit.width_of(gold, 16.0) + 50.0
	var bag := Kit.button(col, "navy", 376.0 - long, T + 15.0, long, 44, menu._show.bind("shop"), "%s gold. Open the shop" % gold)
	Kit.coin(bag.face, 9, 11, 22)
	Kit.text(bag.face, gold, 38, 0, long - 42.0, 44, 16, Kit.GOLD)
	var c := scroll_area(T + 74.0, B, 880.0)
	var y := 8.0
	_run(c, y, purse)
	y += 148.0
	Kit.text(c, "Goals", 18, y, 200, 28, 20)
	Kit.text(c, "New ones at midnight", 176, y + 4.0, 198, 22, 13, Kit.SOFT, "bold", HORIZONTAL_ALIGNMENT_RIGHT)
	y += 34.0
	for i in Rewards.GOALS:
		_goal(c, y, i, purse)
		y += 72.0
	_chest(c, y + 4.0, purse)
	y += 108.0
	Kit.text(c, "Against everybody", 18, y, 300, 28, 20)
	y += 34.0
	for row in _ways():
		var hit := strip(c, y, 62, row[1], row[2], _open.bind(row[0]), "goldcard" if row[3] else "card")
		if row[3]:
			badge(hit.face, 284, 19, "Play")
		y += 70.0
	c.custom_minimum_size.y = (y + 10.0) * Kit.S
	scroll_ready()


func _run(c: Control, y: float, purse: Dictionary) -> void:
	var days := Rewards.run_length(purse)
	var ready := Rewards.run_ready(purse)
	Kit.plate(c, "goldcard", 14, y, 362, 136)
	Kit.foil(Kit.text(c, "%d day run" % days if days > 0 else "Start a run", 30, y + 10.0, 220, 34, 25))
	var said := "Play any game today to keep it going"
	if ready:
		said = "Today's gold is ready"
	elif Rewards.played_today(purse):
		said = "Done for today. Come back tomorrow"
	elif days == 0:
		said = "Play any game to begin"
	Kit.text(c, said, 30, y + 42.0, 250, 20, 13, Kit.GOLD_SOFT, "bold")
	# The seven days this one belongs to.
	var here := maxi(days, 1) if Rewards.played_today(purse) else days + 1
	for i in 7:
		var x := 27.0 + 48.6 * i
		var day := i + 1
		var behind := day < here or (day == mini(here, 7) and Rewards.played_today(purse) and not ready)
		var now := day == mini(here, 7)
		Kit.plate(c, "chip_w" if behind else "well", x, y + 74.0, 44, 48)
		if now:
			var ring := Panel.new()
			var skin := StyleBoxFlat.new()
			skin.draw_center = false
			skin.border_color = Kit.GOLD
			skin.set_border_width_all(3)
			skin.set_corner_radius_all(15)
			ring.add_theme_stylebox_override("panel", skin)
			ring.mouse_filter = MOUSE_FILTER_IGNORE
			Kit.put(c, ring, x, y + 74.0, 44, 48)
		Kit.coin(c, x + 13.0, y + 79.0, 18)
		Kit.text(c, str(Rewards.RUN[i]), x, y + 97.0, 44, 20, 14, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
	if ready:
		Kit.big_button(c, "Collect", 270, y + 14.0, 92, 46, _claim_run, "gold", 16)


func _goal(c: Control, y: float, i: int, purse: Dictionary) -> void:
	var goal: Dictionary = Rewards.goals()[i]
	var done := Rewards.goal_done(purse, i)
	var paid := Rewards.goal_paid(purse, i)
	var ready := Rewards.goal_ready(purse, i)
	Kit.plate(c, "goldcard" if ready else "card", 14, y, 362, 64)
	Kit.text(c, str(goal["words"]), 30, y + 9.0, 236, 24, 15, Kit.SOFT if paid else Kit.WHITE, "extra")
	Kit.bar(c, 30, y + 38.0, 180, 11, float(done) / float(goal["need"]), "bar_gold" if done >= int(goal["need"]) else "bar_blue")
	if not paid:
		Kit.text(c, "%s of %s" % [Kit.thousands(done), Kit.thousands(int(goal["need"]))], 218, y + 33.0, 60, 20, 11.5, Kit.SOFT, "bold")
	if ready:
		Kit.big_button(c, "Collect", 276, y + 8.0, 88, 46, _claim_goal.bind(i), "gold", 16)
	elif paid:
		Kit.text(c, "Done", 276, y, 84, 62, 16, Kit.UP, "black", HORIZONTAL_ALIGNMENT_CENTER)
	else:
		Kit.coin(c, 296, y + 21.0, 20)
		Kit.text(c, str(Rewards.GOAL_GOLD), 321, y, 40, 62, 18, Kit.GOLD)


func _chest(c: Control, y: float, purse: Dictionary) -> void:
	var chest := Rewards.chest_of(purse)
	var ready := Rewards.chest_ready(purse)
	var bowl := Rewards.chest_bowl()
	Kit.plate(c, "goldcard" if ready else "card", 14, y, 362, 92)
	Kit.bowl(c, your_bowl(), 24, y + 14.0, 60)
	Kit.art(c, Kit.tex("ui/spec_%s.webp" % bowl["id"]), 24, y + 14.0, 60, 60)
	Kit.text(c, "Weekly chest", 98, y + 9.0, 200, 24, 17)
	Kit.text(c, "%d gold, %d diamonds, a %s bowl" % [Rewards.CHEST_GOLD, Rewards.CHEST_DIAMONDS, str(bowl["name"]).capitalize()], 98, y + 33.0, 262, 20, 13, Kit.GOLD_SOFT, "bold")
	if bool(chest["open"]):
		Kit.text(c, "Opened. A new one on Monday", 98, y + 57.0, 260, 20, 13, Kit.UP, "extra")
	elif ready:
		Kit.big_button(c, "Open it", 262, y + 24.0, 102, 46, _claim_chest, "gold", 17)
		Kit.text(c, "Full", 98, y + 57.0, 100, 20, 13, Kit.UP, "extra")
	else:
		Kit.bar(c, 98, y + 62.0, 190, 11, float(chest["stars"]) / Rewards.CHEST_STARS, "bar_gold")
		Kit.text(c, "%d of %d goals" % [int(chest["stars"]), Rewards.CHEST_STARS], 294, y + 57.0, 76, 20, 11.5, Kit.SOFT, "bold")


## ident, title, what it says, and whether it is waiting for you.
func _ways() -> Array:
	var events = menu.events
	var out: Array = []
	for game in ["range", "crazy"]:
		var key := "%s:%d" % [game, events.day()]
		var place: Variant = events.board(game).get("you", null)
		var said := "One go. Same for everybody"
		if place != null:
			said = "You are %s today" % Kit.ordinal(int(place["place"]))
		elif events.tried(key):
			said = "You have had today's go"
		out.append([game, events.NAMES[game], said, not events.tried(key)])
	var pins: Variant = events.board("pins").get("you", null)
	out.append(["pins", "Weekly Pins", "You are %s with %d" % [Kit.ordinal(int(pins["place"])), int(pins["score"])] if pins != null else "Your best game counts all week", false])
	var open: int = events.open_dares()
	out.append(["dares", "Beat my shot", "%d waiting for you" % open if open > 0 else "Send a friend one to beat", open > 0])
	out.append(["cup", "Weekend Cup", cup_line(events.cup()), bool(events.cup().get("alive", false)) and not bool(events.cup().get("played", true))])
	return out


static func cup_line(cup: Dictionary) -> String:
	if cup.is_empty():
		return "Eight bowlers, three rounds"
	var stage := int(cup["stage"])
	if stage < 0:
		return "You are in. It starts on Saturday" if bool(cup["entered"]) else "Free to enter until Friday night"
	if bool(cup["alive"]):
		return "%s: %s" % [["Quarter final", "Semi final", "Final"][stage], "score in" if bool(cup["played"]) else "your go"]
	return "Entry opens again on Monday"


func _open(tab: String) -> void:
	menu._tap()
	menu.pages["events"].tab = tab
	menu._show("events")


func _claim_run() -> void:
	_won(Rewards.claim_run(menu.profile.purse()))


func _claim_goal(i: int) -> void:
	_won(Rewards.claim_goal(menu.profile.purse(), i))


func _claim_chest() -> void:
	var bowl := Rewards.claim_chest(menu.profile.purse())
	if bowl.is_empty():
		return
	_won(Rewards.CHEST_GOLD, " and a %s bowl" % str(bowl["name"]).capitalize())


func _won(gold: int, more: String = "") -> void:
	if gold <= 0:
		return
	menu.profile.save_profile()
	if menu.feel != null:
		menu.feel.ding()
	menu._toast("%d gold%s" % [gold, more])
	menu._redraw_soon()
