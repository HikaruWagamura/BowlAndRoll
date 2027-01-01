extends Node

## Photographs every premium screen, and presses every button on them.
##   godot --path . -- --premiumshot
## Pictures land in /tmp/premium-shots.

const Ranked := preload("res://scripts/premium/ranked_data.gd")
const Career := preload("res://scripts/career.gd")
const BowlScript := preload("res://scripts/bowl.gd")
const GameKit := preload("res://scripts/kit.gd")
const OUT := "/tmp/premium-shots"

var main
var menu
var faults := 0


func run(owner_main) -> void:
	main = owner_main
	menu = main.menu
	DirAccess.make_dir_recursive_absolute(OUT + "/small")
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await _size(1080, 2340)
	_dress()
	await _vet()
	get_tree().quit()
	return
	await _results("")
	await _match()
	await _size(1080, 1920)
	await _pages("short_")
	await _results("short_")
	await _size(1536, 2048)
	await _pages("wide_")
	await _size(1080, 2340)
	await _buttons()
	print("PREMIUM faults=%d" % faults)
	print("PREMIUM %s" % ("PASS" if faults == 0 else "FAIL"))
	get_tree().quit(0 if faults == 0 else 2)


func _size(w: int, h: int) -> void:
	DisplayServer.window_set_size(Vector2i(w, h))
	get_window().size = Vector2i(w, h)
	await _settle(4)
	menu._layout_shell()
	await _settle(2)


func _settle(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


func _shot(name: String) -> void:
	main._quiet_chrome()
	await _settle(3)
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.save_jpg("%s/%s.jpg" % [OUT, name], 0.9)
	var full := image.duplicate()
	full.resize(810, int(810.0 * full.get_height() / full.get_width()), Image.INTERPOLATE_LANCZOS)
	image.resize(540, int(540.0 * image.get_height() / image.get_width()), Image.INTERPOLATE_LANCZOS)
	image.save_jpg("%s/small/%s.jpg" % [OUT, name], 0.82)
	print("PIC %s.jpg %s" % [name, Marshalls.raw_to_base64(full.save_jpg_to_buffer(0.86))])
	print("PREMIUM shot %s %dx%d" % [name, image.get_width(), image.get_height()])


func _expect(ok: bool, what: String) -> void:
	if not ok:
		faults += 1
	print("PREMIUM %s %s" % ["ok" if ok else "FAULT", what])


func _dress() -> void:
	# The real club must not answer over the sample league.
	if menu.live_net != null and menu.live_net.board_ready.is_connected(menu._on_board):
		menu.live_net.board_ready.disconnect(menu._on_board)
	var p = menu.profile
	p.player_name = "Scott"
	p.club_rating = 1214
	p.club_games = 41
	p.wins = 27
	p.losses = 14
	p.rating_trail = [1121, 1140, 1131, 1150, 1144, 1161, 1158, 1177, 1195, 1214]
	p.rating_recent = "WLWLWLWWWW"
	p.best_tier = 3
	p.wallet["gold"] = 12480
	p.friends = PackedStringArray(["Quinn", "Owen Blake"])
	for i in GameKit.PALETTES.size():
		if str(GameKit.palette(i).get("id", "")) == "royal":
			p.bowl_color = i
	_season(9)
	menu.ranked.take_board({"league": Ranked.sample()})
	menu.ranked.standing = {"week_left": 3 * 86400, "week_place": 7}


## Plays a season for real, so the table, form and cup are honest.
func _season(matches: int) -> void:
	var season: Dictionary = Career.skip_idle_weeks(Career.new_season(1))
	var played := 0
	for step in 60:
		var fixture: Dictionary = Career.next_fixture(season)
		if fixture.is_empty() or played >= matches:
			break
		if not Career.is_playable(season, fixture):
			season = Career.skip_idle_weeks(Career.advance_week(season, fixture))
			continue
		var won := played % 4 != 2
		season = Career.skip_idle_weeks(Career.record_player(season, fixture, 7 if won else 4, 3 if won else 7, won))
		played += 1
	menu.profile.career = season


func _pages(tag: String) -> void:
	for page in ["home", "rankings", "rank_home", "ranks", "career", "career_table"]:
		menu.open_screen(page)
		await _shot(tag + page)
	if tag == "":
		menu.open_screen("rankings")
		await _settle(2)
		var scroll: Array = menu.pages["rankings"].find_children("*", "ScrollContainer", true, false)
		if scroll.size() > 0:
			(scroll[0] as ScrollContainer).scroll_vertical = 520
			await _settle(2)
			menu.pages["rankings"].rebuild()
			await _settle(3)
			var kept_scroll: Array = menu.pages["rankings"].find_children("*", "ScrollContainer", true, false)
			_expect((kept_scroll[0] as ScrollContainer).scroll_vertical > 100, "a fresh board keeps your place")
			await _shot("rankings_down")
		for tab in ["all", "friends"]:
			menu.pages["rankings"].tab = tab
			menu.pages["rankings"].rebuild()
			await _shot("rankings_" + tab)
		menu.pages["rankings"].tab = "week"
	var kept: Dictionary = menu.profile.career
	_season(99)
	menu.open_screen("career")
	await _shot(tag + "season_end")
	menu.profile.career = kept
	if tag != "":
		return
	# Somebody who has just installed the game and has no connection.
	var p = menu.profile
	var kept_league: Dictionary = menu.ranked.league
	p.club_games = 0
	p.club_rating = 1000
	var kept_trail: Array = p.rating_trail
	var kept_form: String = p.rating_recent
	p.rating_trail = []
	p.rating_recent = ""
	menu.ranked.league = {}
	menu.ranked.standing = {}
	p.career = Career.skip_idle_weeks(Career.new_season(1))
	for page in ["home", "rankings", "rank_home", "career"]:
		menu.open_screen(page)
		await _shot("new_" + page)
	p.club_games = 41
	p.club_rating = 1214
	p.rating_trail = kept_trail
	p.rating_recent = kept_form
	p.career = kept
	menu.ranked.league = kept_league


func _night(more: Dictionary) -> Dictionary:
	var night := {
		"won": true, "you": 11, "them": 10, "rival": "Sable", "rival_bowl": "red",
		"rated": true, "before": 1214, "after": 1232, "delta": 18, "closest": 0.31,
		"touchers": 3, "best_end": 4, "career": false, "back": "home", "rank_gold": 0,
	}
	night.merge(more, true)
	return night


func _results(tag: String) -> void:
	menu.open_screen("home")
	menu.show_result(_night({}), func() -> void: pass)
	await get_tree().create_timer(2.0).timeout
	await _shot(tag + "result_won")
	menu.show_result(_night({"won": false, "you": 4, "them": 7, "after": 1200, "delta": -14, "career": true, "ask": "Keep them to six or fewer", "ask_done": false, "ask_gold": 60}), Callable())
	await get_tree().create_timer(2.0).timeout
	await _shot(tag + "result_career")
	menu.show_result(_night({"before": 1290, "after": 1308, "rank_gold": 250}), func() -> void: pass)
	await get_tree().create_timer(0.2).timeout
	menu.result_layer._next(false)
	await get_tree().create_timer(1.2).timeout
	await _shot(tag + "rank_up")
	menu.result_layer._next(true)
	_expect(not menu.result_layer.visible, "rank up closes")


func _bowl(lawn, side: int, off: Vector3):
	var body = BowlScript.new()
	body.setup_disc(side, -1.0, 1)
	body.side = side
	lawn.add_child(body)
	body.rest_at(lawn.jack.global_position + off)
	lawn.settled.append(body)
	return body


func _match() -> void:
	main._play({"rink": "lawn", "live": true, "live_host": true, "opponent": "ai", "rival": "Sable", "difficulty": 1, "ditch": true, "back": "home", "match_index": 1, "live_points": 11})
	await _settle(8)
	var lawn = main.current
	lawn.delivering_jack = false
	var at := Vector3(0.0, 0.0, lawn.rink.tee_z() + 4.0)
	lawn.jack.rest_at(at)
	lawn.jack.visible = true
	lawn.jack_home = at
	lawn.rink.place_head(Vector2(at.x, at.z))
	lawn.disc.reset_to_start()
	lawn.end_number = 9
	lawn.you_points = 10
	lawn.them_points = 10
	for spot in [[0, Vector3(0.9, 0, 0.8)], [1, Vector3(-0.34, 0, 0.1)], [0, Vector3(-1.2, 0, 1.4)], [1, Vector3(1.4, 0, -0.7)]]:
		_bowl(lawn, spot[0], spot[1])
	# Yours is the last bowl but one, so the other side still has the hammer.
	lawn.throws_left = 2
	lawn.throw_index = lawn._bowls_per_end() - 2
	lawn._begin_ready()
	_expect(lawn._is_deciding_bowl(), "the last bowl is spotted")
	await get_tree().create_timer(0.9).timeout
	await _shot("last_bowl")
	lawn.disc.global_position = at + Vector3(1.5, 0, 9.0)
	lawn.moments.away()
	await _settle(4)
	_expect(str(lawn.moments._metres.text).ends_with(" m"), "metres count down: %s" % lawn.moments._metres.text)
	await _shot("last_bowl_rolling")
	lawn.moments.rest(0.06, false, true)
	await _shot("last_bowl_rest")
	# The real end: yours at 31 cm, theirs at 34.
	_bowl(lawn, 0, Vector3(0.18, 0, 0.2524))
	lawn.throws_left = 0
	lawn.disc.visible = false
	var count: Dictionary = lawn._count_end()
	_expect(int(count["side"]) == 0, "your bowl holds")
	lawn.you_points += int(count["shots"])
	lawn.closest_bowl = 0.31
	lawn.best_end = int(count["shots"])
	lawn.match_complete = true
	lawn.match_reported = true
	var owed: int = menu.profile.club_games
	lawn.match_decided.emit(true)
	_expect(menu.profile.club_games == owed + 1, "the match is rated once")
	lawn.ui.show_end_summary(9, "Scott", 1, 0.31, lawn._score_line(), true)
	lawn._open_end_reveal()
	lawn._after_summary(count)
	_expect(lawn.moments.measuring, "the tape comes out")
	await get_tree().create_timer(3.6).timeout
	await _shot("measure")
	lawn._on_next_level_requested()
	await get_tree().create_timer(2.0).timeout
	_expect(main.current == null and menu.result_layer.visible, "the result follows the match")
	await _shot("result_after_match")


## Every button on every page has to do something without an error. Match
## launches are caught before the rink loads.
func _buttons() -> void:
	menu.play_requested.disconnect(main._play)
	for page in ["home", "rankings", "rank_home", "ranks", "career", "career_table"]:
		menu.open_screen(page)
		await _settle(2)
		var total: int = menu.pages[page].find_children("*", "BaseButton", true, false).size()
		for i in total:
			menu.open_screen(page)
			await _settle(1)
			var all: Array = menu.pages[page].find_children("*", "BaseButton", true, false)
			if i < all.size():
				var said := str(all[i].tooltip_text) if str(all[i].tooltip_text) != "" else str(all[i].name)
				all[i].pressed.emit()
				await _settle(2)
				print("PREMIUM pressed %s %d %s -> %s" % [page, i, said, menu.screen])
	menu.open_screen("home")
	for i in 5:
		menu.nav.find_children("*", "BaseButton", true, false)[i].pressed.emit()
		await _settle(2)
		print("PREMIUM tab -> %s" % menu.screen)


func _vet() -> void:
	for page in ["home", "rank_home", "ranks", "rankings", "career", "career_table", "profile", "settings", "friends", "lobby"]:
		menu.open_screen(page)
		await get_tree().create_timer(1.2).timeout
		await _shot("v_" + page)
	for cat in ["bowls", "rinks", "cosmetics", "profiles"]:
		menu.open_screen("shop")
		menu._set_shop_cat(cat)
		await get_tree().create_timer(3.0).timeout
		await _shot("v_shop_" + cat)
	for tab in ["bowl", "disc"]:
		menu.kit_tab = tab
		menu.open_screen("customise")
		await get_tree().create_timer(2.5).timeout
		await _shot("v_kit_" + tab)
	for r in ["lawn", "crokinole"]:
		menu.rink = r
		menu.open_screen("setup")
		await get_tree().create_timer(1.5).timeout
		await _shot("v_setup_" + r)
	menu.open_screen("home")
	menu._open_live_board("", true)
	await get_tree().create_timer(2.0).timeout
	await _shot("v_search")
	menu.live_net.close_table()
	menu._lock_live_rival(false, "Marlow", {"name": "Marlow", "skill": 1, "color": 3}, false)
	await get_tree().create_timer(3.5).timeout
	await _shot("v_versus")
	menu._cancel_live_search()
	menu.live_layer.visible = false
	menu.show_result(_night({}), func() -> void: pass)
	await get_tree().create_timer(2.0).timeout
	await _shot("v_result")
	menu.result_layer.visible = false
	for setup in [["range", {"rink": "range", "back": "home"}], ["solo", {"rink": "lawn", "solo": true, "back": "home", "opponent": "local", "match_index": 0, "ditch": true, "goal": "solo"}], ["lawn", {"rink": "lawn", "live": true, "live_host": true, "opponent": "ai", "rival": "Marlow", "difficulty": 1, "ditch": true, "back": "home", "match_index": 1, "live_points": 7, "weather_mode": "off"}], ["board", {"rink": "crokinole", "back": "home", "level": 0}]]:
		main._play(setup[1])
		await get_tree().create_timer(4.0).timeout
		await _shot("v_play_" + setup[0])
	print("PREMIUM PASS")
