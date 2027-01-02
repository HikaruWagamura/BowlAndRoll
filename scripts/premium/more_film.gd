extends "res://scripts/premium/crazy_film.gd"

## Photographs everything on the Today page and what it leads to, and checks
## that a go is a go.
##   godot --path . -- --more

const Rewards := preload("res://scripts/rewards.gd")


func run(owner_main) -> void:
	main = owner_main
	menu = main.menu
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DirAccess.make_dir_recursive_absolute(OUT_TO)
	await _size(720, 1560)
	_dress()
	var p = menu.profile
	p.name_claimed = true
	p.wallet = menu.ClubEconomy.default_wallet()
	p.wallet["gold"] = 1240
	p.wallet["hole_best"] = {"1": 2, "4": 3}
	p.best_range = 2350
	# The real club must not answer over the samples.
	if menu.live_net != null:
		menu.live_net.event_message.disconnect(menu.events.take)
	menu.open_screen("home")
	await _wait(30)
	await _snap("home_new")
	for i in 5:
		await _wait(9)
		await _snap("home_shine_%d" % i)
	_told("home says there are new games", not p.purse()["seen"].has("pins"))
	menu._open_play()
	await _wait(25)
	await _snap("games")
	_told("and then it stops", p.purse()["seen"].has("pins"))
	menu.open_screen("holes")
	await _wait(25)
	await _snap("holes")
	menu.open_screen("today")
	await _wait(25)
	await _snap("today_offline")
	menu.open_screen("events")
	await _wait(25)
	await _snap("events_offline")
	_sample()
	var today: int = Rewards.day_number()
	p.wallet["run"] = {"day": today, "count": 4, "best": 9, "paid": 0}
	p.wallet["chest"] = {"week": Rewards.week_number(today), "stars": 7, "open": false}
	var goal: Dictionary = Rewards.goals()[1]
	p.wallet["daily"] = {"day": menu.ClubEconomy.today_key(), goal["tally"]: int(goal["need"])}
	menu.open_screen("home")
	await _wait(25)
	await _snap("home_calls")
	menu.open_screen("today")
	await _wait(25)
	await _snap("today")
	var scroll: Array = menu.pages["today"].find_children("*", "ScrollContainer", true, false)
	(scroll[0] as ScrollContainer).scroll_vertical = 900
	await _wait(5)
	await _snap("today_down")
	var had: int = p.gold()
	menu.pages["today"]._claim_run()
	_told("day four pays seven", p.gold() == had + 7)
	p.wallet["chest"]["stars"] = 10
	await _wait(25)
	await _snap("today_collected")
	for tab in ["range", "crazy", "pins", "cup", "dares"]:
		menu.pages["events"].tab = tab
		menu.open_screen("events")
		await _wait(20)
		await _snap("events_" + tab)
	menu.events.view["cup"] = _cup_view()
	menu.pages["events"].tab = "cup"
	menu.open_screen("events")
	await _wait(20)
	await _snap("events_cup_on")
	menu.pages["events"]._who()
	await _wait(15)
	await _snap("who")
	menu._pick_choice(0)
	await _wait(15)
	await _snap("what")
	menu.choice_layer.visible = false
	await _size(720, 1280)
	for page in ["home", "games", "holes", "today", "events"]:
		menu.open_screen(page)
		await _wait(20)
		await _snap("short_" + page)
	await _size(720, 1560)
	await _daily()
	await _dare()
	await _pins()
	await _hole()
	await _talk()
	print("CRAZY done more faults=%d" % faults)
	get_tree().quit(0 if faults == 0 else 2)


func _told(what: String, ok: bool) -> void:
	if not ok:
		faults += 1
	print("CRAZY %s %s" % ["ok" if ok else "FAULT", what])


func _rows(scores: Array, mine: int) -> Dictionary:
	var names := ["Sable", "Quinn", "Owen Blake", "Vesper", "Scott", "Marlow", "Juno"]
	var rows: Array = []
	for i in scores.size():
		rows.append({"place": i + 1, "name": "Scott" if i == mine else names[i], "bowl": "", "score": scores[i], "you": i == mine})
	return {"rows": rows, "you": rows[mine] if mine >= 0 else null, "count": rows.size(), "prizes": [10, 6, 3]}


func _sample() -> void:
	var e = menu.events
	e.heard_at = Time.get_ticks_msec()
	e.view = {
		"type": "events", "day": e.day(), "day_left": 31000, "week_left": 200000, "gifts": [],
		"range": _rows([4350, 3200, 2850, 1900, 1200, 450], -1), "crazy": _rows([6, 7, 7, 8], 2), "pins": _rows([412, 300, 251], 1),
		"cup": {"stage": -1, "ends": 90000, "entered": false, "count": 5, "last": ["Sable"], "prizes": {"champion": 60, "final": 30, "semi": 10}, "pairs": [], "alive": false, "played": false, "seed": 0},
		"dares": [
			{"code": "DAAAA", "game": "range", "seed": 4242, "score": 600, "name": "Quinn", "yours": false, "mine": null, "answers": []},
			{"code": "DBBBB", "game": "pins", "seed": 1, "score": 212, "name": "Scott", "yours": true, "mine": null, "answers": [{"name": "Sable", "score": 240, "won": true}]},
			{"code": "DCCCC", "game": "range", "seed": 9, "score": 300, "name": "Sable", "yours": false, "mine": 700, "answers": []}],
	}


func _cup_view() -> Dictionary:
	var side := func(who: String, score: Variant, won: bool, house: bool = false) -> Dictionary:
		return {"name": who, "you": who == "Scott", "house": house, "score": score, "done": score != null, "won": won}
	var open := func(who: String, done: bool) -> Dictionary:
		return {"name": who, "you": who == "Scott", "house": false, "score": null, "done": done, "won": false}
	return {"stage": 1, "ends": 9000, "entered": true, "count": 6, "last": [], "prizes": {"champion": 60, "final": 30, "semi": 10}, "alive": true, "played": false, "seed": 777, "pairs": [
		{"round": 0, "a": side.call("Scott", 2100, true), "b": side.call("House 2", 950, false, true)},
		{"round": 0, "a": side.call("Quinn", 1800, true), "b": side.call("Owen Blake", 1750, false)},
		{"round": 0, "a": side.call("Sable", 3100, true), "b": side.call("Juno", null, false)},
		{"round": 0, "a": side.call("Vesper", 900, false), "b": side.call("House 1", 1250, true, true)},
		{"round": 1, "a": open.call("Scott", false), "b": open.call("Quinn", true)},
		{"round": 1, "a": open.call("Sable", false), "b": open.call("House 1", true)}]}


func _started() -> bool:
	var tries := 0
	while main.current == null and tries < 200:
		tries += 1
		await _wait(1)
	await _wait(30)
	return main.current != null


func _daily() -> void:
	var p = menu.profile
	var e = menu.events
	p.wallet["daily"] = {}
	e.play_daily("range")
	_told("the daily Range opens", await _started())
	var game = main.current
	_told("it is today's layout", game.round_seed == e.range_seed(e.day()))
	_told("it takes no free go", p.free_goes("range") == 3)
	_told("looking is not playing", not e.tried("range:%d" % e.day()))
	await _snap("daily_range")
	game._on_shot_started()
	_told("one bowl away and the go is used", e.tried("range:%d" % e.day()))
	game._on_reset()
	_told("no starting again", game.bowls_used == 1)
	game.points = 1850
	game._finish_round()
	await _wait(60)
	await _snap("daily_range_end")
	_told("the score is kept to send", p.purse()["owed_events"].size() == 1)
	_told("the score is remembered", int(e.try_score("range:%d" % e.day())) == 1850)
	main._leave()
	await _wait(20)
	_told("and back to the table", menu.screen == "events")
	e.play_daily("range")
	await _wait(20)
	_told("no second go", main.current == null)
	e.view["range"] = _rows([4350, 1850], 1)
	e.take(e.view)
	_told("once it is on the table it is settled", p.purse()["owed_events"].is_empty())
	e.play_daily("crazy")
	_told("the daily Crazy Bowls opens", await _started())
	_told("with three holes", main.current.course.size() == 3)
	main.current.launch(main.current.spot, Vector3(0, 0, -1), 0.2)
	await _wait(3)
	_told("and that go is used", e.tried("crazy:%d" % e.day()))
	main._leave()
	await _wait(20)


func _dare() -> void:
	var e = menu.events
	var p = menu.profile
	e.answer(e.dares()[0])
	_told("a dare opens", await _started())
	var game = main.current
	_told("one bowl, their layout", game.bowls_max == 1 and game.round_seed == 4242)
	await _snap("dare")
	var best: int = p.best_range
	game._on_shot_started()
	game.points = 900
	game._finish_round()
	await _wait(60)
	await _snap("dare_end")
	_told("a dare leaves your best alone", p.best_range == best)
	main._leave()
	await _wait(20)
	_told("the dare is answered", e.open_dares() == 0)
	p.wallet["owed_events"] = []
	e.set_dare("range", "Quinn")
	_told("setting one opens", await _started())
	game = main.current
	var layout: int = game.round_seed
	game._on_shot_started()
	game.points = 700
	game._finish_round()
	await _wait(60)
	await _snap("set_end")
	_told("nothing sent until you say", p.purse()["owed_events"].is_empty())
	game.hud.choices[1][2].call()
	await _wait(10)
	_told("another go is the same layout", game.round_seed == layout and not game.round_done)
	game.points = 800
	game._finish_round()
	game.hud.choices[0][2].call()
	await _wait(20)
	var owed: Array = p.purse()["owed_events"]
	_told("then it goes", owed.size() == 1 and int(owed[0]["score"]) == 800 and owed[0]["to"] == "Quinn")
	p.wallet["owed_events"] = []


func _pins() -> void:
	var p = menu.profile
	p.wallet["daily"] = {}
	menu._launch_pins()
	_told("Pins opens", await _started())
	var game = main.current
	_told("it takes a free go", p.free_goes("pins") == 2)
	await _wait(70)
	await _snap("pins")
	for end in 5:
		game.gesture.direct_hold = Vector3(0.0, 0.2, 0.0)
		game.gesture.direct_aim = Vector3([0.0, 0.03, -0.03, 0.06, -0.06][end], 0.0, -1.0).normalized()
		game._on_fired(0.9, 0.0)
		var guard := 0
		while game.card.size() == end and guard < 600:
			guard += 1
			await _wait(1)
		print("CRAZY pins end %d: %s, bowl at %.2f %.2f" % [end + 1, game.card.back(), game.ball.position.x, game.ball.position.z])
		await _wait(8)
		await _snap("pins_shot_%d" % end)
		await _wait(70)
	_told("pins fall (%s)" % [game.card], game.score > 0)
	game.score = 250
	game._end()
	await _wait(40)
	await _snap("pins_end")
	_told("Pins pays two at most", game.gold_won == 2)
	_told("and goes on the weekly table", p.purse()["owed_events"].size() == (0 if 250 <= 300 else 1))
	main._leave()
	await _wait(20)


func _hole() -> void:
	var p = menu.profile
	menu._play_hole(4)
	_told("one hole opens", await _started())
	var game = main.current
	_told("only that hole", game.course.size() == 1 and game.course[0]["name"] == "Castaway")
	_told("and it is free", p.free_goes("crazy") == 3)
	game.green.skip_fly()
	await _wait(20)
	game.strokes = 2
	game._holed(2, false)
	await _wait(90)
	await _snap("one_hole_end")
	_told("your best on it is kept", int(p.purse()["hole_best"]["5"]) == 2)
	main._leave()
	await _wait(20)


## The words in a live game, on a green with nobody at the other end.
func _talk() -> void:
	main._play({"rink": "lawn", "ditch": true, "back": "home", "match_index": 1, "opponent": "local"})
	await _wait(60)
	var ui = main.current.ui
	var tray = load("res://scripts/premium/react_tray.gd").new()
	ui.reactions = tray
	tray.wear(ui, null, menu.profile)
	await _wait(10)
	await _snap("talk_key")
	tray._toggle()
	await _wait(10)
	await _snap("talk_tray")
	tray._send("brilliant")
	tray.say(1, "well_played")
	await _wait(20)
	await _snap("talk")
	_told("the button does not bowl", ui.blocks_shot_at(tray._key.get_global_rect().get_center()))
	main._leave()
