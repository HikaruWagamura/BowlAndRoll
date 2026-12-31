extends Node

## Bowl & Roll. The club menu is home. Crock & Hole and the long green are the two tables.

const CROKINOLE_SCENE := preload("res://scenes/Crokinole.tscn")
const LAWN_SCENE := preload("res://scenes/Lawn.tscn")
const CRAZY_SCENE := preload("res://scenes/CrazyBowls.tscn")
const RANGE_SCENE := preload("res://scenes/Range.tscn")
const MenuScript := preload("res://scripts/flickdisc_menu.gd")
const ProfileScript := preload("res://scripts/flickdisc_profile.gd")
const Kit := preload("res://scripts/kit.gd")
const ClubRating := preload("res://scripts/club_rating.gd")
const ClubCareer := preload("res://scripts/career.gd")
const CareerAsks := preload("res://scripts/premium/career_asks.gd")
const RankedData := preload("res://scripts/premium/ranked_data.gd")

var profile
var menu
var current: Node = null
var return_screen := "home"
var pending_challenge := ""
var last_setup := {}
## What the last finished match was worth. Shown once, on the way out.
var last_night := {}


func _ready() -> void:
	# Stones step in physics. Interpolate the drawn pose so a 90 Hz
	# phone does not show the 60 Hz staircase as a jittery roll.
	get_tree().physics_interpolation = true
	profile = ProfileScript.new()
	profile.load_profile()
	get_tree().root.set_meta("flickdisc_profile", profile)
	get_tree().root.set_meta("flickdisc_haptics", profile.haptics)
	Feel.push_mix(get_tree(), profile)
	menu = MenuScript.new()
	menu.name = "Menu"
	add_child(menu)
	menu.play_requested.connect(_play)
	if OS.get_cmdline_user_args().has("--photodump"):
		menu.dump_quiet = true
	menu.setup(profile)
	call_deferred("_apply_host")


func _apply_host() -> void:
	if OS.get_cmdline_user_args().has("--hubshot"):
		_hubshot()
		return
	if OS.get_cmdline_user_args().has("--premiumshot"):
		var shots: Node = load("res://scripts/premium/shots.gd").new()
		add_child(shots)
		shots.run(self)
		return
	if OS.get_cmdline_user_args().has("--matchshot"):
		var plays: Node = load("res://scripts/premium/match_shots.gd").new()
		add_child(plays)
		plays.run(self)
		return
	if OS.get_cmdline_user_args().has("--clubshot"):
		_clubshot()
		return
	if OS.get_cmdline_user_args().has("--menutest"):
		_menutest()
		return
	if OS.get_cmdline_user_args().has("--photodump"):
		_photodump()
		return
	if OS.get_cmdline_user_args().has("--shopshot"):
		_shopshot()
		return
	if OS.get_cmdline_user_args().has("--layouttest"):
		_layouttest()
		return
	if OS.get_cmdline_user_args().has("--otadump"):
		_otadump()
		return
	if OS.get_cmdline_user_args().has("--careershot"):
		_careershot()
		return
	if OS.get_cmdline_user_args().has("--crazytest"):
		_play({"rink": "crazy", "back": "home"})
		return
	if OS.get_cmdline_user_args().has("--rangetest"):
		_play({"rink": "range", "back": "home"})
		return
	if OS.get_cmdline_user_args().has("--crokshot") or OS.get_cmdline_user_args().has("--crokrules"):
		_play({"rink": "crokinole", "back": "home", "level": 0})
		return
	if OS.get_cmdline_user_args().has("--graphtest") or OS.get_cmdline_user_args().has("--cuetest") or OS.get_cmdline_user_args().has("--pulltest") or OS.get_cmdline_user_args().has("--campreview") or OS.get_cmdline_user_args().has("--endreveal") or OS.get_cmdline_user_args().has("--callouttest") or OS.get_cmdline_user_args().has("--rollshot") or OS.get_cmdline_user_args().has("--drawtest") or OS.get_cmdline_user_args().has("--reachtest") or OS.get_cmdline_user_args().has("--hudshot") or OS.get_cmdline_user_args().has("--rainstart"):
		_play({"rink": "lawn", "ditch": true, "back": "home", "match_index": 1, "opponent": "local"})
		return
	if OS.get_cmdline_user_args().has("--livespin"):
		_livespin()
		return
	if OS.get_cmdline_user_args().has("--livetest"):
		_play({
			"rink": "lawn",
			"live": true,
			"live_host": true,
			"opponent": "ai",
			"rival": "Vesper",
			"difficulty": 1,
			"ditch": true,
			"back": "home",
			"match_index": 1,
		})
		return
	if OS.has_feature("web"):
		menu.rink = "lawn"
		menu.open_screen("setup")
		print("HOST_SETUP rink=lawn")
		return
	var host := _host_launch()
	if bool(host["play"]):
		_play({
			"rink": host["rink"],
			"match_index": host["match_index"],
			"back": "home",
			"goal": "",
			"target": 100,
			"level": 0,
			"ditch": true,
		})
		print("HOST_PLAY rink=%s" % str(host["rink"]))
		return
	if bool(host["direct"]):
		menu.rink = str(host["rink"])
		menu.open_screen("setup")
		print("HOST_SETUP rink=%s" % str(host["rink"]))


func _host_launch() -> Dictionary:
	var table := ""
	var embed := false
	var play_now := false
	var match_index := 1
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--table="):
			table = arg.trim_prefix("--table=")
		elif arg == "--embed" or arg == "--embed=1":
			embed = true
		elif arg == "--play":
			play_now = true
		elif arg.begins_with("--match="):
			match_index = int(arg.trim_prefix("--match="))
	var rink_name := table if table != "" else "lawn"
	if rink_name != "lawn" and rink_name != "crokinole" and rink_name != "crazy" and rink_name != "range":
		rink_name = "lawn"
	return {
		"direct": embed or table != "",
		"play": play_now,
		"rink": rink_name,
		"match_index": match_index,
	}


func _play(setup: Dictionary) -> void:
	_close_game()
	last_setup = setup
	last_night = {}
	return_screen = str(setup.get("back", "home"))
	pending_challenge = str(setup.get("challenge", ""))
	profile.note_round()
	var rink_name := str(setup.get("rink", "lawn"))
	var packed: PackedScene = CROKINOLE_SCENE
	if rink_name == "range":
		packed = RANGE_SCENE
	elif rink_name == "crazy":
		packed = CRAZY_SCENE
	elif rink_name != "crokinole":
		packed = LAWN_SCENE
	current = packed.instantiate()
	if current.get("goal") != null:
		current.goal = str(setup.get("goal", ""))
	if rink_name == "crokinole":
		current.match_target = 4
		current.start_level = int(setup.get("level", 0))
		current.set_meta("flickdisc_kit", profile.kit())
	elif rink_name == "lawn":
		current.match_index = int(setup.get("match_index", 1))
		current.opponent = str(setup.get("opponent", "local"))
		current.difficulty = int(setup.get("difficulty", 1))
		if current.get("ai_touch") != null:
			current.ai_touch = float(setup.get("ai_touch", 0.45))
		current.ditch_mode = bool(setup.get("ditch", true))
		current.cue_kind = int(setup.get("guide", 0))
		current.distance_play = bool(setup.get("distance", false))
		current.solo_play = bool(setup.get("solo", false))
		current.live_play = bool(setup.get("live", false))
		current.live_host = bool(setup.get("live_host", true))
		if current.get("live_rival") != null:
			current.live_rival = str(setup.get("rival", ""))
		if current.get("live_points") != null:
			current.live_points = int(setup.get("live_points", 7))
		if current.get("live_ends") != null:
			current.live_ends = int(setup.get("live_ends", 0))
		if current.get("player_count") != null:
			current.player_count = int(setup.get("players", 2))
		if current.get("coop_play") != null:
			current.coop_play = bool(setup.get("coop", false))
		if current.get("weather_pack") != null:
			current.weather_pack = setup.get("weather", {})
		if current.get("weather_mode") != null:
			current.weather_mode = str(setup.get("weather_mode", "random"))
		if current.get("arena_id") != null:
			current.arena_id = str(setup.get("arena", ""))
		if current.get("career_play") != null:
			current.career_play = bool(setup.get("career", false))
		if current.get("career_week") != null:
			current.career_week = int(setup.get("career_week", -1))
		if menu != null:
			current.live_net = menu.live_net
	get_tree().root.set_meta("flickdisc_profile", profile)
	get_tree().root.set_meta("flickdisc_haptics", profile.haptics)
	get_tree().root.set_meta("flickdisc_kit", profile.kit())
	Feel.push_mix(get_tree(), profile)
	menu.set_open(false)
	add_child(current)
	if current.has_signal("goal_cleared"):
		current.goal_cleared.connect(_on_goal)
	if current.has_signal("match_decided"):
		current.match_decided.connect(_on_match)
	if current.has_signal("tally_drive"):
		current.tally_drive.connect(_on_drive)
	if current.has_signal("tally_solo"):
		current.tally_solo.connect(_on_solo)
	if current.has_signal("tally_crazy"):
		current.tally_crazy.connect(_on_crazy)
	if current.has_signal("tally_range"):
		current.tally_range.connect(_on_range)
	if current.has_signal("tally_range_done"):
		current.tally_range_done.connect(_on_range_done)
	var ui := current.get_node_or_null("UI")
	if ui != null and ui.has_signal("leave_requested"):
		ui.leave_requested.connect(_leave)


func _photodump() -> void:
	printerr("PHOTO DUMP START")
	_quiet_chrome()
	_fill_android_phone()
	await get_tree().process_frame
	await get_tree().process_frame
	_fill_android_phone()
	DirAccess.make_dir_recursive_absolute("/tmp/bowl-photos")
	var demo: Image = Kit._demo_face()
	if demo != null:
		demo.save_png("/tmp/bowl-photos/demo.png")
	if menu != null and menu.has_method("_open_photo_crop"):
		menu._open_photo_crop(demo if demo != null else Kit._demo_face())
		if menu.has_method("_layout_shell"):
			menu._layout_shell()
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		_dump_menu("menu_photo_crop")
	if menu != null and menu.has_method("_close_photo_crop"):
		menu._close_photo_crop()
	if menu != null and menu.has_method("_open_photo_gallery"):
		menu._open_photo_gallery()
		if menu.has_method("_layout_shell"):
			menu._layout_shell()
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		_dump_menu("menu_photo_gallery")
		if menu.has_method("_close_photo_gallery"):
			menu._close_photo_gallery()
	if menu != null and menu.has_method("_open_identity_sheet"):
		menu._open_identity_sheet(true)
		if menu.identity_edit != null:
			menu.identity_edit.release_focus()
			menu.identity_edit.text = "Scott"
			if menu.has_method("_paint_identity_face"):
				menu._paint_identity_face()
		if menu.has_method("_layout_shell"):
			menu._layout_shell()
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		_dump_menu("menu_identity")
	printerr("PHOTO DUMP done")
	get_tree().quit(0)


func _fill_android_phone() -> void:
	# Scott's phone shots are 1080x2340.
	var win := get_window()
	win.mode = Window.MODE_WINDOWED
	win.size = Vector2i(1080, 2340)
	DisplayServer.window_set_size(Vector2i(1080, 2340))
	print("WIN %s VP %s VIS %s" % [DisplayServer.window_get_size(), get_viewport().size, get_viewport().get_visible_rect().size])


func _layouttest() -> void:
	_fill_android_phone()
	await get_tree().process_frame
	await get_tree().process_frame
	_fill_android_phone()
	await get_tree().process_frame
	await get_tree().process_frame
	if menu != null and menu.has_method("_layout_shell"):
		menu._layout_shell()
	print("VIEW %s pad %s WIN %s" % [menu._view_size(), menu._safe_pad(), DisplayServer.window_get_size()])
	if menu.has_method("_open_lobby"):
		menu._open_lobby()
		await get_tree().process_frame
		if menu.has_method("_layout_shell"):
			menu._layout_shell()
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		_dump_menu("layout_lobby_tall")
		if menu.lobby_invite_btn != null:
			print("INVITE y=%.0f h=%.0f bottom=%.0f view=%.0f" % [menu.lobby_invite_btn.position.y, menu.lobby_invite_btn.size.y, menu.lobby_invite_btn.position.y + menu.lobby_invite_btn.size.y, menu._view_size().y])
		if menu.lobby_mark != null and menu.lobby_quick != null:
			print("LOGO bottom=%.0f QUICK y=%.0f LOBBY y=%.0f" % [menu.lobby_mark.position.y + menu.lobby_mark.size.y, menu.lobby_quick.position.y, menu.lobby_title.position.y])
	menu.rink = "lawn"
	menu.open_screen("setup")
	await get_tree().process_frame
	if menu.has_method("_layout_shell"):
		menu._layout_shell()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_dump_menu("layout_setup_tall")
	if menu.friend_button != null:
		print("FRIEND y=%.0f h=%.0f bottom=%.0f view=%.0f" % [menu.friend_button.position.y, menu.friend_button.size.y, menu.friend_button.position.y + menu.friend_button.size.y, menu._view_size().y])
		print("PLAYTITLE y=%.0f h=%.0f sub_y=%.0f" % [menu.title_label.position.y, menu.title_label.size.y, menu.sub_label.position.y])
	print("LAYOUTTEST done")
	get_tree().quit(0)


func _careershot() -> void:
	printerr("CAREERSHOT start")
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_quiet_chrome()
	var win := get_window()
	win.mode = Window.MODE_WINDOWED
	win.size = Vector2i(540, 1200)
	await get_tree().process_frame
	printerr("CAREERSHOT frame")
	seed(11)
	var season: Dictionary = ClubCareer.new_season(1)
	var played := 0
	while played < 8:
		var fixture: Dictionary = ClubCareer.next_fixture(season)
		if fixture.is_empty():
			break
		var kind := str(fixture.get("kind", "bye"))
		if ClubCareer.is_playable(season, fixture) and kind == "league":
			var you_pts := 8
			var them_pts := 3
			if played == 3:
				you_pts = 5
				them_pts = 5
			elif played == 6:
				you_pts = 4
				them_pts = 7
			season = ClubCareer.record_player(season, fixture, you_pts, them_pts, you_pts > them_pts)
			played += 1
		elif ClubCareer.is_playable(season, fixture):
			season = ClubCareer.record_player(season, fixture, 8, 4, true)
		else:
			season = ClubCareer.advance_week(season, fixture)
	var look := 0
	while look < 10:
		var nxt: Dictionary = ClubCareer.next_fixture(season)
		if nxt.is_empty() or ClubCareer.is_playable(season, nxt):
			break
		season = ClubCareer.advance_week(season, nxt)
		look += 1
	if profile != null:
		profile.career = season
		profile.save_season(season)
	if menu != null:
		menu.career_peek = 0
		menu.open_screen("career")
		if menu.has_method("_layout_shell"):
			menu._layout_shell()
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_quiet_chrome()
	_dump_menu("career_home")
	if menu != null and menu.career_table != null:
		var page := menu.pages["career"] as Control
		var scroll := page.get_child(0) as ScrollContainer
		var y: float = menu.career_table.get_global_position().y - scroll.get_global_position().y + float(scroll.scroll_vertical) - 160.0
		scroll.scroll_vertical = int(maxf(0.0, y))
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		_quiet_chrome()
		_dump_menu("career_table")
	if menu != null and menu.has_method("_open_career_sheet"):
		menu._open_career_sheet()
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		_quiet_chrome()
		_dump_menu("career_settings")
		if menu.career_sheet != null:
			menu.career_sheet.visible = false
	if menu != null:
		menu.open_screen("career_green")
		if menu.has_method("_layout_shell"):
			menu._layout_shell()
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		_quiet_chrome()
		_dump_menu("career_green")
	print("CAREERSHOT done")
	get_tree().quit(0)


func _otadump() -> void:
	_fill_android_phone()
	await get_tree().create_timer(1.6).timeout
	if menu != null:
		menu.open_screen("settings")
		if menu.has_method("_layout_shell"):
			menu._layout_shell()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_dump_menu("ota_settings_live")
	await get_tree().create_timer(2.2).timeout
	print("OTADUMP done")
	get_tree().quit(0)


func _quiet_chrome() -> void:
	if menu == null:
		return
	menu.dump_quiet = true
	if menu.ota_banner != null:
		menu.ota_banner.visible = false
	if menu.toast != null:
		menu.toast.visible = false


func _clubshot() -> void:
	_quiet_chrome()
	_fill_android_phone()
	await get_tree().process_frame
	await get_tree().process_frame
	if menu != null and menu.has_method("_layout_shell"):
		menu._layout_shell()
	if profile != null:
		var season: Dictionary = ClubCareer.new_season(1)
		var table: Dictionary = season.get("table", {})
		table["You"] = {"played": 6, "won": 4, "drawn": 1, "lost": 1, "for": 72, "against": 48}
		table["Marlow"] = {"played": 6, "won": 4, "drawn": 0, "lost": 2, "for": 61, "against": 50}
		table["Vesper"] = {"played": 6, "won": 3, "drawn": 2, "lost": 1, "for": 58, "against": 49}
		table["Nash"] = {"played": 6, "won": 3, "drawn": 1, "lost": 2, "for": 55, "against": 52}
		table["Sable"] = {"played": 6, "won": 3, "drawn": 0, "lost": 3, "for": 50, "against": 54}
		table["Quinn"] = {"played": 6, "won": 2, "drawn": 1, "lost": 3, "for": 47, "against": 56}
		table["Rook"] = {"played": 6, "won": 1, "drawn": 2, "lost": 3, "for": 41, "against": 58}
		table["Ivy"] = {"played": 6, "won": 1, "drawn": 1, "lost": 4, "for": 38, "against": 63}
		season["table"] = table
		season["week"] = 0
		for row in season.get("fixtures", []):
			if str(row.get("kind", "")) == "league" and str(row.get("them", "")) != "":
				season["week"] = int(row.get("week", 0))
				if int(row.get("week", 0)) >= 4:
					break
		season["bulletin"] = "THE ROAD TO NATIONALS"
		profile.career = season
	menu.open_screen("career")
	if menu.get("career_pane") != null:
		menu.career_pane = "season"
	if menu.has_method("_sync_career"):
		menu._sync_career()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_quiet_chrome()
	_dump_menu("career_hub")
	if menu.get("career_pane") != null:
		menu.career_pane = "table"
	if menu.has_method("_paint_career_nav"):
		menu._paint_career_nav()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_quiet_chrome()
	_dump_menu("career_table")
	menu.open_screen("clubhouse")
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_quiet_chrome()
	_dump_menu("career_clubhouse")
	print("CLUBSHOT done")
	get_tree().quit(0)


func _hubshot() -> void:
	_quiet_chrome()
	_fill_android_phone()
	await get_tree().process_frame
	await get_tree().process_frame
	_fill_android_phone()
	await get_tree().process_frame
	await get_tree().process_frame
	if menu != null and menu.has_method("_layout_shell"):
		menu._layout_shell()
	_quiet_chrome()
	if menu != null and menu.splash_dial != null:
		menu.splash_dial.progress = 0.68
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_quiet_chrome()
	_dump_menu("menu_splash")
	if menu.splash_mark != null and menu.splash_dial != null:
		print("SPLASH mark_y=%.0f mark_h=%.0f dial_y=%.0f view=%.0f" % [
			menu.splash_mark.position.y, menu.splash_mark.size.y,
			menu.splash_dial.position.y, menu._view_size().y,
		])
	if menu.starting != null:
		menu.starting.visible = true
		if menu.starting_dial != null:
			menu.starting_dial.spinning = true
			menu.starting_dial.progress = 0.42
		if menu.has_method("_layout_shell"):
			menu._layout_shell()
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		_dump_menu("menu_starting")
		var start_mark := menu.starting.get_node_or_null("StartingMark") as Control
		if start_mark != null and menu.starting_dial != null:
			print("STARTING mark_y=%.0f mark_h=%.0f dial_y=%.0f gap=%.0f" % [
				start_mark.position.y, start_mark.size.y, menu.starting_dial.position.y,
				menu.starting_dial.position.y - (start_mark.position.y + start_mark.size.y),
			])
		menu.starting.visible = false
	menu.open_screen("home")
	await get_tree().process_frame
	if menu.has_method("_layout_shell"):
		menu._layout_shell()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_quiet_chrome()
	_dump_menu("menu_home")
	menu.player_count_index = 0
	menu.coop_on = false
	menu._open_setup("classic")
	await get_tree().process_frame
	if menu.has_method("_layout_shell"):
		menu._layout_shell()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_quiet_chrome()
	_dump_menu("menu_setup")
	if menu.rink_pick != null:
		menu.rink_pick.show_popup()
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		_quiet_chrome()
		_dump_menu("menu_setup_rinks")
		menu.rink_pick.get_popup().hide()
	menu.player_count_index = 1
	menu.coop_on = true
	menu._open_setup("classic")
	await get_tree().process_frame
	if menu.has_method("_layout_shell"):
		menu._layout_shell()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_quiet_chrome()
	_dump_menu("menu_setup_pairs")
	menu.player_count_index = 2
	menu.coop_on = false
	menu._sync_setup()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_quiet_chrome()
	_dump_menu("menu_setup_triples")
	menu.player_count_index = 3
	menu._sync_setup()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_quiet_chrome()
	_dump_menu("menu_setup_fours")
	menu.player_count_index = 1
	menu.coop_on = true
	menu._open_lobby()
	await get_tree().process_frame
	if menu.has_method("_layout_shell"):
		menu._layout_shell()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_quiet_chrome()
	_dump_menu("menu_lobby_formats")
	if menu.profile != null:
		menu.profile.wins = maxi(menu.profile.wins, 50)
		menu.profile.losses = maxi(menu.profile.losses, 10)
		menu.profile.club_games = maxi(menu.profile.club_games, 12)
		menu.profile.club_rating = maxi(menu.profile.club_rating, 1180)
		menu.profile.last_rating_delta = 16
		menu.profile.last_rating_vs = 1080
		menu.profile.check_tally_honours()
		menu.profile.grant_honour("toucher")
		menu.profile.grant_honour("stolen")
		menu.profile.grant_honour("drive")
		print("ELO even live win %+d loss %+d" % [ClubRating.delta(1000, 1000, true, true), ClubRating.delta(1000, 1000, false, true)])
		print("ELO 1000v2000 live win %+d loss %+d" % [ClubRating.delta(1000, 2000, true, true), ClubRating.delta(1000, 2000, false, true)])
		print("ELO 1000v880 club win %+d loss %+d" % [ClubRating.delta(1000, 880, true, false), ClubRating.delta(1000, 880, false, false)])
	menu.open_screen("profile")
	await get_tree().process_frame
	if menu.has_method("_layout_shell"):
		menu._layout_shell()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_quiet_chrome()
	_dump_menu("menu_profile_honours")
	menu.open_screen("rankings")
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_quiet_chrome()
	_dump_menu("menu_board_rating")
	if menu.nav != null and menu.home_cards.size() >= 4:
		print("HUB_NAV y=%.0f view=%.0f c0=%.0f h=%.0f c2=%.0f" % [
			menu.nav.position.y, menu._view_size().y,
			menu.home_cards[0].position.y, menu.home_cards[0].size.y,
			menu.home_cards[2].position.y,
		])
	menu._open_live_board("Searching the club for a live player.", true)
	_quiet_chrome()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_quiet_chrome()
	_dump_menu("menu_live_search")
	menu.live_ai_button.visible = true
	menu.live_body.text = "Still looking. Wait, or play a club player now.\n%s" % menu._live_rules_line()
	menu._layout_live(menu._view_size(), menu._safe_pad())
	_quiet_chrome()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_quiet_chrome()
	_dump_menu("menu_live_keep_search")
	var announcer_script: Script = load("res://scripts/announcer.gd")
	var voice: Node = announcer_script.new()
	add_child(voice)
	await get_tree().process_frame
	print("ANNOUNCER files=%d clips=%d" % [int(voice.FILES.size()), int(voice.clip_count())])
	for pool_name in PackedStringArray(["ditch", "miss", "awful", "short", "heavy", "show", "jack", "near", "tension", "aim", "roast", "colour", "come_on", "lead_1", "last_bowl", "banter"]):
		var keys: Array = voice.POOLS.get(pool_name, [])
		print("ANNOUNCER pool %s %d" % [pool_name, keys.size()])
	print("ANNOUNCER said show=%s jack=%s tension=%s" % [
		str(voice.say("show", true)),
		str(voice.say("jack", true)),
		str(voice.say("tension", true)),
	])
	voice.queue_free()
	print("HUBSHOT done")
	get_tree().quit(0)


func _menutest() -> void:
	_quiet_chrome()
	_fill_android_phone()
	await get_tree().process_frame
	await get_tree().process_frame
	if menu != null and menu.has_method("_layout_shell"):
		menu._layout_shell()
	if menu != null and menu.splash_dial != null:
		menu.splash_dial.progress = 0.68
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_dump_menu("menu_splash")
	menu.open_screen("home")
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_dump_menu("menu_home")
	_fill_android_phone()
	await get_tree().process_frame
	await get_tree().process_frame
	if menu.has_method("_layout_shell"):
		menu._layout_shell()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_dump_menu("menu_home_tall")
	if menu.has_method("_open_lobby"):
		menu._open_lobby()
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		_dump_menu("menu_lobby")
	if menu.has_method("_launch_live"):
		menu._launch_live()
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		_dump_menu("menu_live_search")
		await get_tree().create_timer(0.45).timeout
		await RenderingServer.frame_post_draw
		_dump_menu("menu_live_reel")
		if menu.has_method("_lock_live_rival"):
			menu._lock_live_rival(false, "Vesper", {"name": "Vesper", "mark": "VE", "skill": 1, "color": 2}, false)
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			_dump_menu("menu_live_matched")
		if menu.has_method("_cancel_live_search"):
			menu._cancel_live_search()
		elif menu.live_layer != null:
			menu.live_layer.visible = false
			if menu.live_net != null:
				menu.live_net.stop_search()
	_fill_android_phone()
	await get_tree().process_frame
	if menu.has_method("_layout_shell"):
		menu._layout_shell()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	menu.open_screen("profile")
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_dump_menu("menu_profile")
	if menu.profile != null and menu.profile.has_method("add_friend"):
		menu.profile.add_friend("Tom")
	if menu.has_method("_open_friends"):
		menu._open_friends("profile")
		await get_tree().process_frame
		await get_tree().process_frame
		if menu.has_method("_layout_shell"):
			menu._layout_shell()
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		_dump_menu("menu_friends")
		if menu.profile != null and menu.profile.has_method("claim_name"):
			menu.profile.claim_name("Scott")
			if menu.has_method("_sync_identity"):
				menu._sync_identity()
		if menu.has_method("_on_invite_received"):
			menu._on_invite_received("Tom", "TEST7", {"points": 7, "ends": 0, "guide": 0, "ditch": true, "race": 2})
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			_dump_menu("menu_invite")
			if menu.has_method("_decline_invite"):
				menu._decline_invite()
		if menu.has_method("_on_invite_sent"):
			var spins := 0
			while menu.rink_poster != null and not menu.rink_poster.idle() and spins < 180:
				await get_tree().process_frame
				spins += 1
			menu._on_invite_sent("Tom", "IWAIT", {"points": 7, "ends": 0, "guide": 0, "ditch": true, "race": 2})
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			_dump_menu("menu_friend_wait")
			if menu.has_method("_on_live_found"):
				menu._on_live_found(true, "Tom")
				await get_tree().create_timer(0.2).timeout
				await RenderingServer.frame_post_draw
				_dump_menu("menu_friend_in")
			if menu.has_method("_cancel_live_search"):
				menu._cancel_live_search()
		if menu.has_method("_host_friend_table"):
			menu._host_friend_table()
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			_dump_menu("menu_friend_host")
			if menu.has_method("_cancel_live_search"):
				menu._cancel_live_search()
	menu.open_screen("profile")
	await get_tree().process_frame
	if menu.pages.has("profile"):
		var profile_page := menu.pages["profile"] as Control
		for child in profile_page.get_children():
			if child is ScrollContainer:
				(child as ScrollContainer).scroll_vertical = 260
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_dump_menu("menu_profile_friends")
	menu.open_screen("home")
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	if menu.has_method("_open_identity_sheet"):
		menu._open_identity_sheet(true)
		if menu.identity_edit != null:
			menu.identity_edit.text = "Scott"
			if menu.has_method("_paint_identity_face"):
				menu._paint_identity_face()
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		_dump_menu("menu_identity")
		if menu.has_method("_open_photo_gallery"):
			menu._open_photo_gallery()
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			_dump_menu("menu_photo_gallery")
		if menu.has_method("_open_photo_crop"):
			menu._open_photo_crop(Kit._demo_face())
			await get_tree().process_frame
			if menu.has_method("_layout_shell"):
				menu._layout_shell()
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			_dump_menu("menu_photo_crop")
			if menu.has_method("_close_photo_crop"):
				menu._close_photo_crop()
			if menu.has_method("_close_photo_gallery"):
				menu._close_photo_gallery()
		if menu.identity_layer != null:
			menu.identity_layer.visible = false
	if menu.has_method("_open_face_sheet"):
		menu._open_face_sheet()
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		_dump_menu("menu_face")
		if menu.face_layer != null:
			menu.face_layer.visible = false
	menu.open_screen("shop")
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_dump_menu("menu_shop")
	menu.open_screen("settings")
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_dump_menu("menu_settings")
	menu.open_screen("customise")
	if menu.studio != null and menu.studio.has_method("set_coverage"):
		menu.studio.set_coverage("whole")
		menu._pick_skin("both")
		menu._pick_swatch(1)
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_dump_menu("menu_kit")
	menu._pick_skin("camo")
	menu._pick_swatch(6)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_dump_menu("menu_kit_camo")
	if menu.studio != null and menu.studio.has_method("set_coverage"):
		menu.studio.set_coverage("half")
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		_dump_menu("menu_kit_half")
		menu._pick_skin("metal")
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		_dump_menu("menu_kit_half_metal")
		menu.studio.set_coverage("whole")
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		_dump_menu("menu_kit_whole")
		menu._pick_skin("marble")
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		_dump_menu("menu_kit_marble")
	menu._pick_skin("arctic")
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_dump_menu("menu_kit_arctic")
	Kit.seed_demo_photos()
	menu._pick_skin("photo_split")
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_dump_menu("menu_kit_photo")
	if menu.studio != null:
		menu.studio.demo_paint()
		await get_tree().process_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		_dump_menu("menu_studio")
		menu.studio.pick_place("right")
		menu.studio.apply_photo(Kit._demo_face())
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		_dump_menu("menu_studio_photo")
		menu.studio.pick_place("split")
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		_dump_menu("menu_studio_split")
		var kit_page := menu.pages["customise"] as Control
		if kit_page != null and kit_page.get_child_count() > 0:
			var scroll := kit_page.get_child(0) as ScrollContainer
			if scroll != null:
				scroll.scroll_vertical = 560
				await get_tree().process_frame
				await RenderingServer.frame_post_draw
				_dump_menu("menu_studio_tools")
	menu._pick_skin("club")
	menu._pick_swatch(1)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_dump_menu("menu_kit_club")
	menu.rink = "lawn"
	menu.open_screen("setup")
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_dump_menu("menu_setup")
	if menu.setup_scroll != null:
		menu.setup_scroll.scroll_vertical = 560
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		_dump_menu("menu_setup_scrolled")
	menu.rink = "crokinole"
	menu.open_screen("setup")
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_dump_menu("menu_setup_board")
	menu.rink = "lawn"
	menu.open_screen("setup")
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_dump_menu("menu_setup_after_board")
	print("MENUTEST done")
	get_tree().quit(0)


func _livespin() -> void:
	Engine.max_fps = 60
	OS.delta_smoothing = false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_quiet_chrome()
	if OS.get_environment("BOWL_REEL_MOVIE") == "1":
		var win := get_window()
		win.mode = Window.MODE_WINDOWED
		win.borderless = true
		win.size = Vector2i(540, 1170)
		DisplayServer.window_set_size(Vector2i(540, 1170))
		DisplayServer.window_set_position(Vector2i(40, 10))
		print("WIN %s VP %s VIS %s" % [DisplayServer.window_get_size(), get_viewport().size, get_viewport().get_visible_rect().size])
	else:
		_fill_android_phone()
	await get_tree().process_frame
	await get_tree().process_frame
	if menu.has_method("open_screen"):
		menu.open_screen("home")
	if menu.has_method("_layout_shell"):
		menu._layout_shell()
	if not menu.has_method("_launch_live"):
		push_error("livespin: menu cannot search")
		get_tree().quit(1)
		return
	if menu.profile != null:
		menu.profile.player_name = "Scott"
		menu.profile.name_claimed = true
		menu.profile.club_games = 0
		menu.profile.club_rating = ClubRating.START
		menu.profile.wins = 0
		menu.profile.losses = 0
		menu.profile.roll_month()
	menu._launch_live()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_dump_menu("live_play_gate")
	if menu.has_method("_choose_live_search"):
		menu._choose_live_search()
	await RenderingServer.frame_post_draw
	_dump_menu("live_spin_start")
	await get_tree().process_frame
	var movie := OS.get_environment("BOWL_REEL_MOVIE") == "1"
	if menu.has_method("_show_club_offer") and not movie:
		menu._show_club_offer(true)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		_dump_menu("live_club_offer")
		menu._show_club_offer(false)
	await get_tree().create_timer(2.15 if movie else 1.45).timeout
	await RenderingServer.frame_post_draw
	_dump_menu("live_spin_fast")
	if menu.has_method("_begin_live_land"):
		menu.live_found_name = "Vesper"
		menu.live_lock_tag = "CLUB AI  ·  MEDIUM"
		menu.live_lock_body = "No live player in the club.\nVesper will play you now."
		if menu.live_rival_tag != null:
			menu.live_rival_tag.text = "LOCKING ON"
		if menu.live_body != null:
			menu.live_body.text = "No live player yet.\nLocking a club opponent."
		menu._begin_live_land(false, "Vesper", Color("#1C6CFF"), "VE", "CLUB AI  ·  MEDIUM", 1, false)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		_dump_menu("live_spin_above")
		await get_tree().create_timer(0.62).timeout
		await RenderingServer.frame_post_draw
		_dump_menu("live_spin_slowing")
		while str(menu.live_spin_phase) == "land":
			await get_tree().process_frame
		await get_tree().create_timer(0.72).timeout
		await RenderingServer.frame_post_draw
		_dump_menu("live_spin_landed")
	if movie:
		await get_tree().create_timer(0.85).timeout
		print("LIVESPIN done")
		get_tree().quit(0)
		return
	menu._cancel_live_search()
	menu.open_screen("rankings")
	if menu.has_method("_paint_rating_board") and menu.has_method("_preview_board"):
		menu._paint_rating_board(menu._preview_board())
	await get_tree().process_frame
	if menu.has_method("_layout_shell"):
		menu._layout_shell()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_dump_menu("menu_board_season")
	print("LIVESPIN done")
	get_tree().quit(0)


func _shopshot() -> void:
	_quiet_chrome()
	_fill_android_phone()
	await get_tree().process_frame
	await get_tree().process_frame
	if menu != null and menu.has_method("_layout_shell"):
		menu._layout_shell()
	_quiet_chrome()
	menu.open_screen("profile")
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_dump_menu("shop_profile")
	if menu.pages.has("profile"):
		var profile_page := menu.pages["profile"] as Control
		for child in profile_page.get_children():
			if child is ScrollContainer:
				(child as ScrollContainer).scroll_vertical = 420
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_dump_menu("shop_profile_rinks")
	if menu.rink_poster != null:
		menu.rink_poster.request_all()
	if menu.bowl_poster != null:
		menu.bowl_poster.request_all()
	var spins := 0
	while spins < 900:
		var rink_idle: bool = menu.rink_poster == null or menu.rink_poster.idle()
		var bowl_idle: bool = menu.bowl_poster == null or menu.bowl_poster.idle()
		if rink_idle and bowl_idle:
			break
		await get_tree().process_frame
		spins += 1
	var posters_idle: bool = menu.rink_poster == null or menu.rink_poster.idle()
	print("POSTERS %d idle=%s" % [spins, posters_idle])
	menu._set_shop_cat("bowls")
	menu.open_screen("shop")
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_dump_menu("shop_featured")
	_dump_menu("shop_bowls")
	_drag_shop(720)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_dump_menu("shop_bowls_dragged")
	_scroll_shop(720)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_dump_menu("shop_bowls_scrolled")
	menu._set_shop_cat("rinks")
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_dump_menu("shop_rinks")
	_scroll_shop(1400)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_dump_menu("shop_rinks_garden")
	_scroll_shop(2600)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_dump_menu("shop_rinks_land")
	_scroll_shop(4000)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_dump_menu("shop_rinks_wide")
	menu._set_shop_cat("cosmetics")
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_dump_menu("shop_cosmetics")
	menu._set_shop_cat("profiles")
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_dump_menu("shop_profiles")
	print("SHOPSHOT done")
	get_tree().quit(0)


func _scroll_shop(y: int) -> void:
	if menu == null or not menu.pages.has("shop"):
		return
	var shop_page := menu.pages["shop"] as Control
	for child in shop_page.get_children():
		if child is ScrollContainer:
			(child as ScrollContainer).scroll_vertical = y


func _drag_shop(pixels: int) -> void:
	if menu == null or not menu.pages.has("shop"):
		return
	var shop_page := menu.pages["shop"] as Control
	for child in shop_page.get_children():
		if child is ScrollContainer:
			var motion := InputEventMouseMotion.new()
			motion.button_mask = MOUSE_BUTTON_MASK_LEFT
			motion.relative = Vector2(0.0, -float(pixels))
			child._gui_input(motion)


func _dump_menu(name: String) -> void:
	var tex: Texture2D = get_viewport().get_texture()
	if tex == null:
		return
	var img := tex.get_image()
	if img == null:
		return
	DirAccess.make_dir_recursive_absolute("/opt/cursor/artifacts")
	img.save_png("/opt/cursor/artifacts/%s.png" % name)
	print("MENU_SHOT %s" % name)


func _leave() -> void:
	if menu != null and menu.live_net != null:
		menu.live_net.close_table()
	if current == null or not bool(current.get("result_next")):
		last_night = {}
	_close_game()
	menu.open_screen(return_screen)
	_show_night()


func _show_night() -> void:
	if last_night.is_empty():
		return
	var night := last_night
	last_night = {}
	if bool(night["rated"]):
		# The club may have settled it while the last end was being read.
		night["after"] = profile.club_rating
		night["delta"] = profile.club_rating - int(night["before"])
		night["rank_gold"] = profile.claim_rank()
	var again := Callable()
	if str(last_setup.get("channel", "")) == "career":
		pass
	elif bool(last_setup.get("live", false)):
		again = menu._play_ranked
	else:
		again = _play.bind(last_setup)
	menu.show_result(night, again)


## Read before the result is booked, while the old rating is still there.
func _start_night(you_won: bool) -> void:
	last_night = {}
	if current == null or current.get("result_next") == null or str(current.get("opponent")) == "local":
		return
	current.result_next = true
	var rival := str(current.get("live_rival"))
	if rival == "":
		rival = "Club AI" if str(current.get("opponent")) == "ai" else "Rival"
	var mine: int = current._your_points()
	var theirs: int = current._their_points()
	var colours: Array = [current._bowl_ident(current._you_side()), current._bowl_ident(1 - current._you_side())]
	if colours[0] == colours[1]:
		colours[1] = "red" if colours[0] == "royal" else "royal"
	last_night = {
		"won": you_won, "you": mine, "them": theirs,
		"rival": rival, "rival_bowl": colours[1],
		"rated": true, "before": profile.club_rating, "after": profile.club_rating, "delta": 0,
		"closest": current.closest_bowl, "touchers": current._touchers_this_match, "best_end": current.best_end,
		"career": bool(current.get("career_play")), "back": return_screen,
	}


## The rating belongs to the club. Tell it, now or when there is a signal.
func _tell_club(you_won: bool) -> void:
	if current == null or menu == null:
		return
	var who := str(current.get("opponent"))
	if who == "live":
		if menu.live_net != null:
			menu.live_net.send_match_result(current._your_points(), current._their_points())
	elif who == "ai":
		profile.owe_club(_obj_int(current, "difficulty", 1), you_won)
		menu.send_owed_club()
	if not menu.ranked.standing.has("week_left") and menu.has_method("post_rating"):
		# A club server from before the league only knows the card.
		menu.post_rating()


func _on_goal() -> void:
	profile.clear_challenge(pending_challenge)


func _on_match(you_won: bool) -> void:
	_start_night(you_won)
	if current != null and bool(current.get("live_play")):
		var rival := str(current.get("live_rival"))
		if rival == "":
			rival = "Club AI" if str(current.get("opponent")) == "ai" else "a live player"
		var live := str(current.get("opponent")) == "live"
		var skill := _obj_int(current, "difficulty", 1)
		var them := ClubRating.ai_rating(skill)
		if live:
			them = ClubRating.START
			if menu != null and menu.live_net != null and int(menu.live_net.peer_rating) > 0:
				them = int(menu.live_net.peer_rating)
		profile.record_live(you_won, rival, them, live)
		var players := _obj_int(current, "player_count", 2)
		if you_won:
			if players == 4:
				profile.grant_honour("pairs")
			elif players == 6:
				profile.grant_honour("triples")
			elif players == 8:
				profile.grant_honour("fours")
		if str(current.get("opponent")) == "live" and menu != null and menu.live_net != null and menu.live_net.has_method("send_match_over"):
			var host_points := int(current.get("you_points"))
			var guest_points := int(current.get("them_points"))
			var host_name := str(menu.live_net.player_name) if bool(current.get("live_host")) else rival
			var guest_name := rival if bool(current.get("live_host")) else str(menu.live_net.player_name)
			var summary := "Match drawn"
			if host_points != guest_points:
				var winner := host_name if host_points > guest_points else guest_name
				summary = "%s won %d-%d" % [winner, maxi(host_points, guest_points), mini(host_points, guest_points)]
			menu.live_net.send_match_over(summary)
	else:
		var players := 2
		var skill := 1
		if current != null:
			players = _obj_int(current, "player_count", 2)
			skill = _obj_int(current, "difficulty", 1)
			if bool(current.get("career_play")):
				_note_career_result(you_won)
		profile.record_match(you_won, players, ClubRating.ai_rating(skill) if current != null and str(current.get("opponent")) == "ai" else -1)
	_tell_club(you_won)


func _note_career_result(you_won: bool) -> void:
	if current == null or profile == null or not profile.has_method("note_career"):
		return
	var week := _obj_int(current, "career_week", -1)
	var season: Dictionary = profile.season()
	var fixture := {}
	for row in season.get("fixtures", []):
		if int(row.get("week", -1)) == week and not bool(row.get("done", false)):
			fixture = row
			break
	if fixture.is_empty():
		return
	if not last_night.is_empty():
		var ask: Dictionary = CareerAsks.of(season, fixture)
		last_night["ask"] = str(ask["title"])
		last_night["ask_done"] = CareerAsks.met(str(ask["id"]), last_night)
		last_night["ask_gold"] = CareerAsks.GOLD
		if bool(last_night["ask_done"]):
			profile.pay_ask(CareerAsks.GOLD)
	profile.note_career(fixture, _obj_int(current, "you_points", 0), _obj_int(current, "them_points", 0), you_won)


func _on_drive(metres: float, miss: float) -> void:
	profile.note_drive(metres, miss)


func _on_solo(end_number: int) -> void:
	profile.note_solo(end_number)


func _on_crazy(strokes: int, par: int) -> void:
	profile.note_crazy(strokes, par)


func _on_range(gold: int, label: String, kind: String) -> void:
	profile.note_range(gold, label, kind)


func _on_range_done(total: int) -> void:
	profile.note_range_round(total)


func _obj_int(obj: Object, key: String, fallback: int) -> int:
	var value = obj.get(key)
	if value == null:
		return fallback
	return int(value)


func _close_game() -> void:
	get_tree().paused = false
	if current == null:
		return
	var old_camera := current.find_child("Camera3D", true, false) as Camera3D
	if old_camera != null:
		old_camera.current = false
	current.queue_free()
	current = null
