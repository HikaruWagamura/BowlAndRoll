extends CanvasLayer

## Bowl & Roll club. Splash, home, and the 1v1 table select in front of the two rinks.

signal play_requested(setup: Dictionary)

const Ui := preload("res://scripts/menu_ui.gd")
const Backdrop := preload("res://scripts/flickdisc_backdrop.gd")
const MenuStage := preload("res://scripts/menu_stage.gd")

const GOLD := Ui.GOLD
const GOLD_DEEP := Ui.GOLD_LOW
const BLUE := Ui.BLUE
const RED := Ui.RED
const INK := Ui.INK
const CARD := Ui.GLASS
const PLUM := Ui.GLASS_LIFT
const MUTED := Ui.MUTED
const CREAM := Ui.CREAM

var profile
var feel
var root: Control
var backdrop: Backdrop
var stage: MenuStage
var display_font: Font
var view_arena := "club"
var _clock := 0.0
var _entering: Array = []
var _enter_tween: Tween
var pages := {}
var screen := ""
var kind := "classic"
var rink := "lawn"
var difficulty := 1
var race := 1
var room_code := ""
var splash_token := 0
var toast_token := 0
var online_channel := "casual"
var choice_pick := Callable()

var title_font: Font
var body_font: Font
var bold_font: Font
var logo_tex: Texture2D

var home_name: Label
var home_level: Label
var home_letter: Label
var home_record: Label
var home_tally: Label
var home_record_box: Button
var home_play: Button
var home_mark: TextureRect
var home_pill: Button
var home_cards: Array = []
var splash_mark: TextureRect
var splash_line: Label
var splash_dial: SplashDial
var splash_load: Label
var starting: Control
var starting_dial: SplashDial
var home_xp: ProgressBar
var home_purse: Button
var purse_pills: Array = []
var back_buttons: Array = []
var title_label: Label
var sub_label: Label
var big_play: Button
var friend_button: Button
var code_label: Label
var join_edit: LineEdit
var name_edit: LineEdit
var sound_button: Button
var music_button: Button
var game_volume_slider: HSlider
var music_volume_slider: HSlider
var haptic_button: Button
var notify_button: Button
var update_button: Button
var update_label: Label
var ota_banner: PanelContainer
var ota_banner_label: Label
var ota_banner_button: Button
var dump_quiet := false
var profile_letter: Label
var profile_name: Label
var profile_level: Label
var profile_record: Label
var profile_rounds: Label
var profile_disc: Label
var profile_xp: ProgressBar
var rank_name: Label
var rank_record: Label
var board_solo: Label
var board_drive: Label
var board_mark: Label
var board_recent: Label
var friend_code: Label
var nav: Control
var player_count_index := 0
var coop_on := false
var emoji_font: Font
var choice_layer: Control
var choice_box: VBoxContainer
var online_layer: Control
var online_title: Label
var online_body: Label
var live_net
var live_layer: Control
var live_title: Label
var live_body: Label
var live_you_letter: Label
var live_you_photo: TextureRect
var live_you_name: Label
var live_rival_name: Label
var live_rival_tag: Label
var live_searching := false
var live_spin_phase := "idle"
var live_panel: Control
var live_you_chip: Panel
var live_them_chip: Panel
var live_them_letter: Label
var live_them_photo: TextureRect
var live_them_name: Label
var live_hold_vs: Label
var live_hold_pulse := 0.0
var live_token := 0
var live_found_live := false
var live_found_name := ""
var live_hosting := true
var live_mode := "open"
var live_table_code := ""
var live_friend_button: Button
var live_copy_button: Button
var live_cancel_button: Button
var live_ai_button: Button
var live_peer_rating := 1000
var live_peer_games := 0
var live_wash: Backdrop
var live_pulse: Ui.Pulse
var live_flash: ColorRect
var live_sheet: Panel
var live_card: Panel
var live_log: Array = []
var live_bar: ProgressBar
var live_play: Control
var live_cue: Ui.PullCue
var live_keep_button: Button
var live_ask: HTTPRequest
var live_clock := 0.0
var live_auto := true
var live_warm_best := -1.0
var live_club_note := ""
var live_drag_from := Vector2.ZERO
var live_you_rating: Label
var live_them_rating: Label
var friends_back := "home"
var friend_add_edit: LineEdit
var friend_join_edit: LineEdit
var friend_list_box: VBoxContainer
var friend_code_label: Label
var profile_friend_edit: LineEdit
var profile_friend_box: VBoxContainer
const LiveNetScript := preload("res://scripts/live_net.gd")
var home_face: TextureRect
var profile_face: TextureRect
var profile_avatar: Panel
var home_avatar: Panel
var face_layer: Control
var profile_live: Label
var profile_honours: GridContainer
var board_elo_note: Label
var board_season: Label
var board_rating_box: VBoxContainer
var board_month_box: VBoxContainer
var last_board: Dictionary = {}
var club_standings := {}
var career_week_label: Label
var career_fixture_title: Label
var career_fixture_body: Label
var career_forecast: Label
var career_table: VBoxContainer
var career_zone_label: Label
var career_record_label: Label
var career_play_btn: Button
var career_mode_row: VBoxContainer
var career_kind_label: Label
var career_bulletin: Label
var career_path_row: HBoxContainer
var career_form: HBoxContainer
var career_peek_row: HBoxContainer
var career_peek := 0
var career_you_face: Label
var career_them_face: Label
var career_you_photo: TextureRect
var career_sheet: Control
var career_green_label: Label
var career_green_body: Label
var career_green_box: VBoxContainer
var career_gold_label: Label
var career_table_scroll: ScrollContainer
var career_race_row: HBoxContainer
var settings_hero_name: Label
var settings_hero_face: TextureRect
var settings_hero_letter: Label
const LiveFaces := preload("res://scripts/live_faces.gd")
const Honours := preload("res://scripts/honours.gd")
const ClubRating := preload("res://scripts/club_rating.gd")
const ClubCareer := preload("res://scripts/career.gd")
const WeatherScript := preload("res://scripts/weather.gd")
const ClubEconomy := preload("res://scripts/economy.gd")
const TouchScrollScript := preload("res://scripts/touch_scroll.gd")
const EventsData := preload("res://scripts/premium/events_data.gd")
const RankedData := preload("res://scripts/premium/ranked_data.gd")
const NavBar := preload("res://scripts/premium/nav_bar.gd")
const ResultLayer := preload("res://scripts/premium/result_layer.gd")
const MatchLayer := preload("res://scripts/premium/match_layer.gd")
const StartingLayer := preload("res://scripts/premium/starting_layer.gd")
const WelcomeLayer := preload("res://scripts/premium/welcome_layer.gd")
const PopupLayer := preload("res://scripts/premium/popup_layer.gd")
const BowlStand := preload("res://scripts/premium/bowl_stand.gd")
const PremiumKit := preload("res://scripts/premium/premium_kit.gd")
const PREMIUM_PAGES := {
	"home": preload("res://scripts/premium/home_screen.gd"),
	"rankings": preload("res://scripts/premium/board_screen.gd"),
	"rank_home": preload("res://scripts/premium/rank_screen.gd"),
	"ranks": preload("res://scripts/premium/ranks_screen.gd"),
	"career": preload("res://scripts/premium/career_screen.gd"),
	"career_table": preload("res://scripts/premium/career_table_screen.gd"),
	"games": preload("res://scripts/premium/games_screen.gd"),
	"holes": preload("res://scripts/premium/holes_screen.gd"),
	"today": preload("res://scripts/premium/today_screen.gd"),
	"events": preload("res://scripts/premium/events_screen.gd"),
	"setup": preload("res://scripts/premium/setup_screen.gd"),
	"lobby": preload("res://scripts/premium/lobby_screen.gd"),
	"customise": preload("res://scripts/premium/kit_screen.gd"),
	"shop": preload("res://scripts/premium/shop_screen.gd"),
	"profile": preload("res://scripts/premium/me_screen.gd"),
	"settings": preload("res://scripts/premium/settings_screen.gd"),
	"friends": preload("res://scripts/premium/friends_screen.gd"),
	"splash": preload("res://scripts/premium/splash_screen.gd"),
	"practice": preload("res://scripts/premium/practice_screen.gd"),
	"career_green": preload("res://scripts/premium/green_screen.gd"),
}
## Pages that keep the tab bar.
const HUB_PAGES: PackedStringArray = ["home", "rankings", "rank_home", "career", "career_table", "profile", "customise", "shop", "settings"]
var ranked
## Challenges, dares and the weekend cup.
var events
var result_layer
var premium := {}
## Your bowl on its turntable. Whichever page is showing borrows it.
var stand
var match_layer
## Painted pages that stand over the others: loading, your name, small asks.
var covers := {}
var _redraw_queued := false
## What the search knows, for the one line that says it.
var live_reached := false
var live_left := 0.0
var live_part := 0.0
## How long to look before a club player steps in, and how long to give a
## club that is not answering at all.
const LIVE_SEARCH_WAIT := 14.0
const LIVE_OFFLINE_WAIT := 7.0
var lobby_race := 2
var lobby_guide := 0
var lobby_ditch := true
var lobby_title: Label
var lobby_sub: Label
var lobby_search_btn: Button
var lobby_play_btn: Button
var lobby_invite_btn: Button
var lobby_kit_btn: Button
var lobby_quick: Button
var lobby_quick_score: Label
var lobby_quick_body: Label
var lobby_back: Button
var setup_back: Button
var setup_sheet: Panel
var setup_rows: Array = []
var rink_title: Label
var rink_prev: Button
var rink_next: Button
var table_seg: Ui.Segment
var player_seg: Ui.Segment
var coop_seg: Ui.Segment
var match_seg: Ui.Segment
var skill_seg: Ui.Segment
var guide_seg: Ui.Segment
var ditch_seg: Ui.Segment
var wind_seg: Ui.Segment
var rain_seg: Ui.Segment
var lobby_sheet: Panel
var lobby_rows: Array = []
var lobby_you: Control
var lobby_them: Control
var lobby_quick_go: Control
var lobby_match_seg: Ui.Segment
var lobby_player_seg: Ui.Segment
var lobby_coop_seg: Ui.Segment
var lobby_guide_seg: Ui.Segment
var lobby_ditch_seg: Ui.Segment
var friend_search_box: VBoxContainer
var profile_search_box: VBoxContainer
var invite_layer: Control
var identity_layer: Control
var identity_edit: LineEdit
var identity_note: Label
var identity_heading: Label
var identity_photo: TextureRect
var identity_letter: Label
var identity_first := false
var identity_pending := ""
var invite_title: Label
var invite_body: Label
var invite_from := ""
var invite_code := ""
var live_options := {"guide": 0, "ditch": true, "race": 2, "points": 7, "ends": 0}
var toast: Control
var toast_label: Label
var challenge_trails := {}
var swatch_buttons: Array = []
var kit_tab := "bowl"
var kit_skin_row: GridContainer
var kit_caption: Label
var customize_button: Button
var guide := 0
var ditch_on := true
var play_wind := 0
var play_rain := 0
var play_arena := "club"
var rink_kicker: Label
var rink_pick: OptionButton
var photo_picker: FileDialog
var photo_slot := "a"
var photo_gallery: Control
var photo_gallery_grid: GridContainer
var photo_gallery_empty: Label
var photo_crop: Control
var photo_crop_view: Control
var photo_crop_image: TextureRect
var photo_crop_source: Image
var photo_crop_zoom := 1.0
var photo_crop_pan := Vector2.ZERO
var photo_crop_dragging := false
var photo_crop_last := Vector2.ZERO
var studio
var kit_spin: Control
var kit_title: Label
var kit_sheet: Panel
var kit_scroll: ScrollContainer
var kit_colours: CenterContainer
var kit_use: Button
var kit_pane := 0
var kit_kind_seg: Ui.Segment
var kit_slot_seg: Ui.Segment
var kit_pane_seg: Ui.Segment
var kit_cover_seg: Ui.Segment
var profile_window: Control
var studio_box: Control
var look_panel: VBoxContainer
var disc_block: VBoxContainer
var disc_look_host: VBoxContainer
var hub_page_margins: Array = []
var hub_scrolls: Array = []
var hub_scroll_inners: Array = []
var profile_title: Label
var profile_purse: Label
var profile_specials: Label
const RinkPoster := preload("res://scripts/rink_poster.gd")
const BowlPoster := preload("res://scripts/bowl_poster.gd")
var shop_cat := "bowls"
var rink_poster
var bowl_poster
var shop_list: GridContainer
var shop_seg: Ui.Segment
var effects_button: Button


func setup(player_profile) -> void:
	profile = player_profile
	feel = preload("res://scripts/feel.gd").new()
	feel.name = "MenuFeel"
	add_child(feel)
	rink_poster = RinkPoster.new()
	rink_poster.name = "RinkPoster"
	add_child(rink_poster)
	bowl_poster = BowlPoster.new()
	bowl_poster.name = "BowlPoster"
	add_child(bowl_poster)
	room_code = _make_code()
	_prepare_fonts()
	logo_tex = _logo_texture()
	get_tree().root.set_meta("flickdisc_kit", profile.kit())
	stage = MenuStage.new()
	stage.name = "MenuStage"
	add_child(stage)
	stage.set_still(_effects_off())
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	var theme := Theme.new()
	theme.default_font = body_font
	theme.default_font_size = 16
	theme.set_color("font_color", "Label", CREAM)
	theme.set_color("font_color", "Button", CREAM)
	root.theme = theme
	add_child(root)
	backdrop = Backdrop.new()
	backdrop.texture = stage.texture()
	root.add_child(backdrop)
	_build_splash()
	_build_home()
	_build_setup()
	_build_lobby()
	_build_simple_pages()
	_build_premium()
	_build_nav()
	_build_choice_layer()
	_build_online_layer()
	_build_live_layer()
	_build_invite_layer()
	_build_face_layer()
	_build_result_layer()
	_build_identity_layer()
	_build_toast()
	_build_starting()
	_build_ota_banner()
	_connect_ota()
	_build_covers()
	get_viewport().size_changed.connect(_layout_shell)
	call_deferred("_layout_shell")
	_ensure_live_net()
	_connect_push()
	stage.set_open(true)
	_show("splash")


func set_open(is_open: bool) -> void:
	root.visible = is_open
	if stage != null:
		stage.set_open(is_open)
	if starting != null:
		starting.visible = false


func open_screen(screen_name: String) -> void:
	root.visible = true
	if stage != null:
		stage.set_open(true)
	if starting != null:
		starting.visible = false
	_show(screen_name)
	refresh()


func refresh() -> void:
	_sync_identity()
	_paint_swatches()
	_paint_challenges()
	_sync_settings()
	if code_label != null:
		code_label.text = room_code
	if friend_code != null:
		friend_code.text = room_code


const FONT_INTER_EXTRA := preload("res://assets/fonts/Inter-ExtraBold.otf")
const FONT_INTER := preload("res://assets/fonts/Inter-Regular.ttf")
const FONT_INTER_BOLD := preload("res://assets/fonts/Inter-Bold.ttf")


func _prepare_fonts() -> void:
	# Preload packs the font files into the web export. A runtime file load
	# does not, which is why the hosted menu was missing these four faces.
	title_font = Ui.display()
	display_font = Ui.display()
	body_font = FONT_INTER
	bold_font = FONT_INTER_EXTRA
	emoji_font = SystemFont.new()
	emoji_font.font_names = PackedStringArray(["Noto Color Emoji", "Apple Color Emoji", "Segoe UI Emoji"])
	var marks := SystemFont.new()
	marks.font_names = PackedStringArray(["Noto Sans Symbols2", "DejaVu Sans"])
	var stack: Array[Font] = [emoji_font, marks]
	var faces: Array[FontFile] = [Ui.BLACK, FONT_INTER, FONT_INTER_BOLD, FONT_INTER_EXTRA]
	for face in faces:
		face.fallbacks = stack


const LOGO := preload("res://assets/bowl_and_roll_logo.png")
const Kit := preload("res://scripts/kit.gd")
const ShopArt := preload("res://scripts/shop_art.gd")
const StudioScript := preload("res://scripts/bowl_studio.gd")


func _logo_texture() -> Texture2D:
	# preload packs the mark into the phone export. Image.load does not.
	return LOGO


func _tex(path: String) -> Texture2D:
	var packed := load(path)
	if packed is Texture2D:
		return packed
	var img := Image.new()
	if img.load(path) == OK:
		return ImageTexture.create_from_image(img)
	return null


func _show(next: String) -> void:
	var fresh := next != screen
	screen = next
	for key in pages.keys():
		var page := pages[key] as Control
		page.visible = str(key) == next
	nav.visible = next in HUB_PAGES
	if result_layer != null:
		result_layer.visible = false
	if career_sheet != null:
		career_sheet.visible = false
	var keep_live := next == "friends" or next == "lobby"
	var wheel_up := live_layer != null and live_layer.visible and (
		live_searching or live_spin_phase == "spin" or live_spin_phase == "land" or live_spin_phase == "locked"
	)
	if live_searching and not keep_live and not wheel_up:
		_cancel_live_search()
	elif live_layer != null and not live_searching and not wheel_up:
		live_layer.visible = false
	backdrop.visible = true
	choice_layer.visible = false
	online_layer.visible = false
	if next == "setup":
		view_arena = play_arena
	var covered := _rest_stage()
	if not wheel_up and not covered:
		_stage_for(next)
	_paint_nav(next)
	if next == "splash":
		_arm_splash()
	if next == "setup":
		_sync_setup()
	if next == "lobby":
		_sync_lobby()
	if next == "customise":
		if studio != null:
			studio.refresh()
		_paint_kit()
	if next == "shop":
		_paint_shop()
	if next == "friends":
		_paint_friends()
	if next == "rankings":
		_paint_rating_board(_local_board_payload())
	if next in ["home", "today", "events"] and events != null:
		events.request()
	if next == "rankings" or next == "rank_home" or next == "home":
		_request_rating_board()
	if covered:
		_sync_identity.call_deferred()
	else:
		_sync_identity()
	if next == "career":
		_sync_career()
	if next == "career_green":
		_paint_career_green()
	if next == "settings":
		_sync_settings()
	_paint_ota()
	if covered and premium.has(next) and _laid_out == _view_size():
		premium[next].freshen()
	else:
		_layout_shell()
	if fresh:
		_enter(next)


func _view_size() -> Vector2:
	var size := Vector2(540, 960)
	if is_inside_tree():
		size = get_viewport().get_visible_rect().size
	if size.x < 2.0:
		size.x = 540.0
	if size.y < 2.0:
		size.y = 960.0
	return size


func _safe_pad() -> Vector2:
	# Notch and home-indicator only. A desktop or dump display can report a
	# huge "safe" hole; never let that lift the tab bar over the home tiles.
	var min_top := 8.0
	var min_bottom := 8.0
	var max_top := 56.0
	var max_bottom := 40.0
	var safe := DisplayServer.get_display_safe_area()
	var win := DisplayServer.window_get_size()
	if win.x < 1 or win.y < 1:
		return Vector2(min_top, min_bottom)
	var scale := float(win.x) / 540.0
	if scale <= 0.001:
		return Vector2(min_top, min_bottom)
	var top := maxf(min_top, float(safe.position.y) / scale)
	var bottom_px := float(win.y) - float(safe.position.y + safe.size.y)
	var bottom := maxf(min_bottom, bottom_px / scale)
	return Vector2(clampf(top, min_top, max_top), clampf(bottom, min_bottom, max_bottom))


var _laid_out := Vector2.ZERO


func _layout_shell() -> void:
	if root == null:
		return
	var view := _view_size()
	_laid_out = view
	var pad := _safe_pad()
	var wide := view.x
	var tall := view.y
	if splash_mark != null:
		_place_splash_pair(splash_mark, splash_dial, splash_load, splash_line, view, pad)
	if starting != null:
		_layout_starting(view, pad)
	if nav != null:
		# The bar reaches the bottom edge and stands its tabs above the
		# home indicator.
		var nav_tall := NavBar.TALL * 540.0 / 390.0 + pad.y
		nav.position = Vector2(0.0, tall - nav_tall)
		nav.size = Vector2(wide, nav_tall)
	if toast != null:
		toast.position = Vector2(28.0, maxf(80.0, nav.position.y - 62.0))
		toast.size = Vector2(wide - 56.0, 50.0)
	_layout_ota_banner()
	if stage != null:
		stage.set_view(view, stage_soft())
	var top_m := int(round(pad.x + 10.0))
	var tab_clear := 16
	if nav != null:
		tab_clear = int(round(tall - nav.position.y + 24.0))
	for margin in hub_page_margins:
		if margin is MarginContainer:
			(margin as MarginContainer).add_theme_constant_override("margin_top", top_m)
			(margin as MarginContainer).add_theme_constant_override("margin_bottom", tab_clear)
	for item in hub_scrolls:
		if item is ScrollContainer:
			var scroller := item as ScrollContainer
			scroller.set_anchors_preset(Control.PRESET_FULL_RECT)
			scroller.offset_left = 0.0
			scroller.offset_right = 0.0
			scroller.offset_top = 0.0
			scroller.offset_bottom = 0.0
	for item in hub_scroll_inners:
		if item is Control:
			(item as Control).size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			(item as Control).custom_minimum_size = Vector2(wide, tall)
	for button in back_buttons:
		button.position = Vector2(16.0, pad.x + 4.0)
	for page in premium.values():
		page.relayout(view, pad)
	if result_layer != null:
		result_layer.relayout(view, pad)
	if match_layer != null:
		match_layer.relayout(view, pad)
	for page in covers.values():
		page.relayout(view, pad)
	_layout_live(view, pad)
	_layout_lobby(view, pad)
	_layout_setup(view, pad)
	_layout_kit(view, pad)
	_layout_invite(view, pad)
	_layout_identity(view, pad)
	_layout_photo_gallery(view, pad)
	_layout_photo_crop(view, pad)
	if profile_window != null:
		profile_window.custom_minimum_size = Vector2(0, tall * 0.30)
		if screen == "profile":
			stage.frame_at(0.20)
	if _welcome_cover_on() and nav != null:
		nav.visible = false


func _place_splash_pair(mark: Control, dial: Control, load: Control, line: Control, view: Vector2, pad: Vector2) -> void:
	var wide := view.x
	var tall := view.y
	var mark_h := clampf(tall * 0.24, 200.0, 300.0)
	var dial_d := 64.0
	var gap := 56.0
	var mark_y := pad.x + clampf(tall * 0.10, 40.0, 130.0)
	var dial_y := mark_y + mark_h + gap
	# The wait sits low, on the grass. The mark has the sky to itself.
	dial_y = maxf(dial_y, tall * 0.80)
	if mark != null:
		mark.custom_minimum_size = Vector2(wide - 48.0, mark_h)
		mark.position = Vector2(24.0, mark_y)
		mark.size = Vector2(wide - 48.0, mark_h)
	if dial != null:
		dial.custom_minimum_size = Vector2(dial_d, dial_d)
		dial.position = Vector2((wide - dial_d) * 0.5, dial_y)
		dial.size = Vector2(dial_d, dial_d)
	var below := dial_y + dial_d + 10.0
	if load != null:
		load.position = Vector2(20.0, below)
		load.size = Vector2(wide - 40.0, 22.0)
	if line != null:
		line.position = Vector2(20.0, below + 22.0)
		line.size = Vector2(wide - 40.0, 34.0)


func _layout_starting(view: Vector2, pad: Vector2) -> void:
	if starting == null:
		return
	var mark := starting.get_node_or_null("StartingMark") as TextureRect
	var brand := starting.get_node_or_null("StartingBrand") as Label
	var load := starting.get_node_or_null("StartingLoad") as Label
	_place_splash_pair(mark, starting_dial, load, brand, view, pad)


func _layout_home(view: Vector2, pad: Vector2) -> void:
	if home_pill == null or home_mark == null or home_play == null:
		return
	var wide := view.x
	var x := 16.0
	var w := wide - 32.0
	home_pill.position = Vector2(x, pad.x + 4.0)
	if home_purse != null:
		home_purse.size = Vector2(0, 0)
		home_purse.position = Vector2(wide - x - home_purse.get_combined_minimum_size().x, pad.x + 11.0)
	var foot := (nav.position.y if nav != null else view.y) - 10.0
	var tile_h := clampf(view.y * 0.108, 102.0, 138.0)
	var live_h := clampf(view.y * 0.086, 84.0, 108.0)
	var play_h := clampf(view.y * 0.066, 64.0, 80.0)
	var gap := 10.0
	var tiles_y := foot - tile_h
	var live_y := tiles_y - gap - live_h
	var play_y := live_y - gap - play_h
	var plate_h := 44.0
	var plate_y := play_y - 12.0 - plate_h
	var top := pad.x + 70.0
	var logo_h := clampf((plate_y - top) * 0.36, 108.0, 236.0)
	home_mark.position = Vector2(30.0, top)
	home_mark.size = Vector2(wide - 60.0, logo_h)
	home_mark.pivot_offset = home_mark.size * 0.5
	_set_box(home_play, Vector2(x, play_y), Vector2(w, play_h))
	if home_cards.size() >= 4:
		_place_home_card(home_cards[0] as Button, Vector2(x, live_y), Vector2(w, live_h))
		var tile_w := (w - gap * 2.0) / 3.0
		for i in 3:
			_place_home_card(home_cards[i + 1] as Button, Vector2(x + float(i) * (tile_w + gap), tiles_y), Vector2(tile_w, tile_h))
	if home_record_box != null:
		var plate_w := minf(w, 352.0)
		_set_box(home_record_box, Vector2((wide - plate_w) * 0.5, plate_y), Vector2(plate_w, plate_h))
	if screen == "home" and stage != null:
		var logo_low := top + logo_h
		stage.frame_at((logo_low + (plate_y - logo_low) * 0.56) / view.y)


func _layout_live(view: Vector2, pad: Vector2) -> void:
	if live_layer == null or live_panel == null:
		return
	var wide := view.x
	var tall := view.y
	var x := 16.0
	var w := wide - 32.0
	var top := pad.x + 4.0
	if ota_banner != null and ota_banner.visible:
		top = maxf(top, ota_banner.position.y + ota_banner.size.y + 8.0)
	var floor_y := tall - pad.y - 10.0
	if toast != null and toast.visible:
		floor_y = minf(floor_y, toast.position.y - 10.0)
	var friend := live_mode == "host" or live_mode == "join"
	var seeking := _live_searching_now()
	live_keep_button.visible = seeking and live_searching
	live_ai_button.visible = seeking and live_searching
	live_friend_button.visible = seeking and live_searching
	live_cancel_button.text = "Leave the rink" if friend else "Cancel"
	var half := (w - 10.0) * 0.5
	if live_friend_button.visible:
		_set_box(live_friend_button, Vector2(x, floor_y - 52.0), Vector2(half, 52.0))
		_set_box(live_cancel_button, Vector2(x + half + 10.0, floor_y - 52.0), Vector2(half, 52.0))
		_set_box(live_keep_button, Vector2(x, floor_y - 114.0), Vector2(half, 52.0))
		_set_box(live_ai_button, Vector2(x + half + 10.0, floor_y - 114.0), Vector2(half, 52.0))
		floor_y -= 126.0
	else:
		_set_box(live_cancel_button, Vector2(x, floor_y - 52.0), Vector2(w, 52.0))
		floor_y -= 64.0
		if live_copy_button.visible:
			_set_box(live_copy_button, Vector2(x, floor_y - 52.0), Vector2(w, 52.0))
			floor_y -= 64.0
	_set_box(live_title, Vector2(x, top), Vector2(w, 44.0))
	_set_box(live_body, Vector2(28.0, top + 44.0), Vector2(wide - 56.0, 44.0))
	live_sheet.visible = seeking
	live_play.visible = seeking
	live_cue.visible = seeking
	var sheet_h := 4.0 * 36.0 + 40.0
	var sheet_y := floor_y - sheet_h
	_set_box(live_sheet, Vector2(x, sheet_y), Vector2(w, sheet_h))
	for i in live_log.size():
		_set_box(live_log[i], Vector2(16.0, 10.0 + 36.0 * float(i)), Vector2(w - 34.0, 34.0))
	_set_box(live_bar, Vector2(18.0, sheet_h - 20.0), Vector2(w - 36.0, 6.0))
	live_rival_name.visible = friend
	live_rival_tag.visible = true
	live_pulse.on = friend and not live_found_live
	if friend and not live_found_live:
		live_hold_vs.visible = false
	live_wash.grade({"shade_low": 0.94, "low_from": 0.60 if seeking else 0.46}, 0.35)
	var faces_y := clampf(tall * 0.60, top + 340.0, floor_y - 226.0)
	live_card.visible = not friend and not seeking and live_spin_phase == "locked"
	_set_box(live_card, Vector2(x, faces_y + 74.0), Vector2(w, 128.0))
	for part in [live_you_chip, live_them_chip, live_you_name, live_them_name, live_you_rating, live_them_rating]:
		part.visible = not seeking
	if friend:
		_layout_friend_hold(wide, faces_y + 70.0, floor_y)
		_set_box(live_rival_tag, Vector2(24.0, floor_y - 20.0), Vector2(wide - 48.0, 18.0))
	elif seeking:
		_set_box(live_play, Vector2(0.0, top + 96.0), Vector2(wide, sheet_y - top - 96.0))
		_set_box(live_rival_tag, Vector2(24.0, sheet_y - 32.0), Vector2(wide - 48.0, 20.0))
	else:
		_set_box(live_rival_tag, Vector2(24.0, faces_y + 210.0), Vector2(wide - 48.0, 20.0))
	# Both players, either side, under their own bowl.
	var face := 50.0
	_set_box(live_you_chip, Vector2(x, faces_y), Vector2(face, face))
	_set_box(live_them_chip, Vector2(wide - x - face, faces_y), Vector2(face, face))
	var name_w := wide * 0.5 - face - 34.0
	_set_box(live_you_name, Vector2(26.0 + face, faces_y - 4.0), Vector2(name_w, 36.0))
	_set_box(live_them_name, Vector2(wide - 26.0 - face - name_w, faces_y - 4.0), Vector2(name_w, 36.0))
	_set_box(live_you_rating, Vector2(26.0 + face, faces_y + 32.0), Vector2(name_w, 18.0))
	_set_box(live_them_rating, Vector2(wide - 26.0 - face - name_w, faces_y + 32.0), Vector2(name_w, 18.0))
	var sky := top + 96.0
	var bowls_y := sky + (faces_y - sky) * 0.60
	_set_box(live_hold_vs, Vector2(wide * 0.5 - 80.0, bowls_y - 56.0), Vector2(160.0, 90.0))
	live_hold_vs.pivot_offset = Vector2(80.0, 45.0)
	_set_box(live_pulse, Vector2(wide * 0.70 - 130.0, bowls_y - 62.0), Vector2(260.0, 200.0))
	_dress_live_stage(friend)
	if live_layer.visible and stage != null:
		stage.frame_at((sheet_y - 112.0) / tall if seeking else bowls_y / tall)


func _layout_friend_hold(wide: float, top: float, floor_y: float) -> void:
	_set_box(live_rival_name, Vector2(16.0, top), Vector2(wide - 32.0, 34.0))
	_set_box(live_body, Vector2(28.0, top + 38.0), Vector2(wide - 56.0, maxf(56.0, floor_y - top - 66.0)))
	_paint_friend_hold()


func _friend_hold_copy(who: String, pushed: bool = false) -> String:
	var them := who.strip_edges()
	if them == "":
		them = "your friend"
	if live_mode == "join":
		return "Stepping onto %s's rink.\nThe match starts when you both land.\n%s" % [them, _live_rules_line()]
	if pushed:
		return "The rink is held for %s.\nTheir phone will buzz if the app is closed. Stay here.\n%s" % [them, _live_rules_line()]
	return "The rink is held for %s.\nStay on this screen. The match starts the moment they step up.\n%s" % [them, _live_rules_line()]


func _paint_friend_hold() -> void:
	var who: String = live_found_name if live_found_name != "" else "Friend"
	var in_now := live_found_live
	live_you_name.text = str(profile.player_name) if profile != null else "You"
	live_you_rating.text = "Ready"
	live_them_name.text = who
	live_them_rating.text = "They're in" if in_now else "Waiting"
	live_them_letter.text = _initial_of(who) if in_now else "?"
	live_them_letter.visible = true
	live_them_photo.visible = false
	if match_layer != null:
		match_layer.rival = {"name": who, "bowl": PremiumKit.bowl_id("", who), "rating": live_peer_rating if in_now else 1000, "live": true}
		match_layer.open("friend")
	_paint_them_mat(in_now)
	live_rival_name.text = "They're in" if in_now else "Holding the rink"
	live_rival_tag.text = "Opening the green" if in_now else "Waiting for them to join"


func _paint_them_mat(in_now: bool) -> void:
	var chip := int(maxf(live_them_chip.size.x, 40.0) * 0.5)
	live_them_chip.add_theme_stylebox_override("panel", Ui.box(BLUE if in_now else Color(0.10, 0.14, 0.24, 0.9), Color(1, 1, 1, 0.8 if in_now else 0.25), 2, chip, 0))
	live_them_letter.add_theme_color_override("font_color", CREAM)
	if stage != null and (live_mode == "host" or live_mode == "join"):
		stage.set_rival_color(BLUE if in_now else Color("#3A4660"))


func _tick_friend_hold(delta: float) -> void:
	live_hold_pulse += delta
	live_them_chip.modulate.a = 1.0 if live_found_live else 0.55 + 0.45 * (0.5 + 0.5 * sin(live_hold_pulse * 3.1))


func _open_friend_hold(who: String, table: String = "", joining: bool = false) -> void:
	live_mode = "join" if joining else "host"
	live_table_code = table
	live_token += 1
	live_found_live = false
	live_found_name = who
	live_hosting = not joining
	live_searching = true
	live_hold_pulse = 0.0
	_paint_player_face()
	if live_layer != null:
		live_layer.visible = true
	if live_title != null:
		live_title.text = "Play a friend"
	if live_body != null:
		live_body.text = _friend_hold_copy(who)
	if live_rival_name != null:
		live_rival_name.text = "Holding the rink"
	if live_rival_tag != null:
		live_rival_tag.text = "Waiting for them to join"
	_paint_friend_hold()
	_paint_live_stage()


func _you_rating_line() -> String:
	if profile == null:
		return ClubRating.line(ClubRating.START, 0)
	return Ui.plain(profile.live_text())


func _hold_rink_ident() -> String:
	if profile == null:
		return "club"
	return str(profile.purse().get("arena", "club"))


func _dress_live_stage(friend: bool) -> void:
	if friend:
		return
	if profile != null:
		live_you_name.text = str(profile.player_name)
	live_you_rating.text = _you_rating_line()


func _place_home_card(card: Button, pos: Vector2, box: Vector2) -> void:
	_set_box(card, pos, box)
	var art := card.get_node("Art") as Control
	var heading := card.get_node("Heading") as Label
	var detail := card.get_node("Detail") as Label
	if str(card.get_meta("target")) == "live":
		heading.position = Vector2(20.0, box.y * 0.5 - 33.0)
		heading.size = Vector2(box.x * 0.58, 40.0)
		detail.position = Vector2(21.0, box.y * 0.5 + 9.0)
		detail.size = Vector2(box.x * 0.58, 20.0)
		art.position = Vector2(box.x * 0.62, 8.0)
		art.size = Vector2(box.x * 0.34, box.y - 16.0)
		return
	art.position = Vector2(0.0, 8.0)
	art.size = Vector2(box.x, box.y - 62.0)
	heading.position = Vector2(4.0, box.y - 50.0)
	heading.size = Vector2(box.x - 8.0, 26.0)
	detail.position = Vector2(4.0, box.y - 24.0)
	detail.size = Vector2(box.x - 8.0, 16.0)


func _process(delta: float) -> void:
	_clock += delta
	if screen == "home" and home_mark != null and home_mark.is_visible_in_tree() and (_enter_tween == null or not _enter_tween.is_running()):
		home_mark.scale = Vector2.ONE * (1.0 + 0.012 * sin(_clock * 1.3))
		home_mark.rotation = 0.008 * sin(_clock * 0.9)
	if live_layer != null and live_layer.visible:
		if live_mode == "host" or live_mode == "join":
			_tick_friend_hold(delta)
		else:
			_tick_search(delta)


func _arm_splash() -> void:
	# The opening runs itself, and calls _enter_hub when it is done.
	if premium.has("splash"):
		premium["splash"].start()


## The opening is over, so there is time now for the jobs that can wait.
func _settle_in() -> void:
	if _settled:
		return
	_settled = true
	await get_tree().create_timer(1.2).timeout
	if stand != null:
		stand.warm(int(profile.bowl_color))


var _settled := false


func _build_splash() -> void:
	var page := Control.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	pages["splash"] = page
	root.add_child(page)
	var black := ColorRect.new()
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.color = Color(0, 0, 0, 0)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(black)
	var hit := Button.new()
	hit.set_anchors_preset(Control.PRESET_FULL_RECT)
	hit.text = ""
	_paint_button(hit, Color(0, 0, 0, 0), Color(0, 0, 0, 0), CREAM, 0, 0)
	hit.pressed.connect(func() -> void:
		if screen == "splash":
			_enter_hub()
	)
	page.add_child(hit)
	splash_mark = _mark_rect()
	splash_mark.position = Vector2(40, 150)
	splash_mark.size = Vector2(460, 360)
	page.add_child(splash_mark)
	splash_dial = SplashDial.new()
	splash_dial.position = Vector2(214, 530)
	splash_dial.size = Vector2(112, 112)
	page.add_child(splash_dial)
	splash_load = _label("Loading", 13, GOLD, bold_font)
	splash_load.position = Vector2(30, 632)
	splash_load.size = Vector2(480, 22)
	splash_load.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(splash_load)
	splash_line = _label("Pick the table. Then bowl.", 22, CREAM, body_font)
	splash_line.position = Vector2(30, 662)
	splash_line.size = Vector2(480, 36)
	splash_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(splash_line)


func _build_home() -> void:
	var page := Control.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pages["home"] = page
	root.add_child(page)

	home_mark = _mark_rect()
	var glint := ShaderMaterial.new()
	glint.shader = preload("res://shaders/logo_shine.gdshader")
	home_mark.material = glint
	page.add_child(home_mark)

	home_pill = _button("", 14)
	_place(page, home_pill, Vector2(16, 12), Vector2(206, 54))
	_paint_button(home_pill, Ui.GLASS, Ui.HAIR, CREAM, 27, 0)
	home_pill.pressed.connect(func() -> void:
		_tap()
		_show("profile")
	)
	home_avatar = Panel.new()
	home_avatar.position = Vector2(6, 6)
	home_avatar.size = Vector2(42, 42)
	home_avatar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	home_avatar.clip_children = Control.CLIP_CHILDREN_AND_DRAW
	home_pill.add_child(home_avatar)
	home_letter = _label("B", 19, INK, title_font)
	home_letter.set_anchors_preset(Control.PRESET_FULL_RECT)
	home_letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	home_letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	home_avatar.add_child(home_letter)
	home_face = TextureRect.new()
	home_face.set_anchors_preset(Control.PRESET_FULL_RECT)
	home_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	home_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	home_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	home_face.visible = false
	home_avatar.add_child(home_face)
	home_name = _label("Flicker", 16, CREAM, bold_font)
	home_name.position = Vector2(58, 7)
	home_name.size = Vector2(136, 20)
	home_name.clip_text = true
	home_pill.add_child(home_name)
	home_level = _label("Level 1", 12, MUTED, bold_font)
	home_level.position = Vector2(58, 25)
	home_level.size = Vector2(136, 15)
	home_pill.add_child(home_level)
	home_xp = ProgressBar.new()
	home_xp.show_percentage = false
	home_xp.max_value = 1.0
	home_xp.step = 0.001
	home_xp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paint_bar(home_xp)
	home_pill.add_child(home_xp)
	home_xp.position = Vector2(58, 43)
	home_xp.custom_minimum_size = Vector2(126, 4)
	home_xp.size = Vector2(126, 4)

	home_purse = _purse_pill()
	page.add_child(home_purse)

	home_record_box = _button("", 14)
	page.add_child(home_record_box)
	_paint_button(home_record_box, Ui.GLASS, Ui.HAIR, CREAM, 22, 0)
	home_record_box.pressed.connect(func() -> void:
		_tap()
		_show("rankings")
	)
	var rec := HBoxContainer.new()
	rec.set_anchors_preset(Control.PRESET_FULL_RECT)
	rec.alignment = BoxContainer.ALIGNMENT_CENTER
	rec.add_theme_constant_override("separation", 14)
	rec.mouse_filter = Control.MOUSE_FILTER_IGNORE
	home_record_box.add_child(rec)
	home_record = _label("0W  ·  0L", 17, CREAM, bold_font)
	rec.add_child(home_record)
	home_tally = _label("Ends 0", 13, MUTED, bold_font)
	rec.add_child(home_tally)
	var go := Ui.Icon.new("next", MUTED)
	go.custom_minimum_size = Vector2(14, 14)
	go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rec.add_child(go)

	home_play = _primary("Play a match", func() -> void: _open_setup("classic"))
	home_play.add_theme_font_override("font", display_font)
	home_play.add_theme_font_size_override("font_size", 30)
	page.add_child(home_play)

	home_cards = [
		_home_card(page, "Live game", "First to 5 against a real player", "live", Color("#D2263A"), Color("#2A55E8")),
		_home_card(page, "Solo ends", "One bowl · the jack", "solo", Color("#2C62E0"), Color("#1A2F8A")),
		_home_card(page, "Range", "Five bowls · gold zones", "range", Color("#12905F"), Color("#0A4F4A")),
		_home_card(page, "Career", "League · cup · weather", "career", Color("#7A45CE"), Color("#3A2183")),
	]


func _home_card(page: Control, title: String, body: String, target: String, from: Color, to: Color) -> Button:
	var button := _button("", 14)
	button.set_meta("target", target)
	button.pressed.connect(_home_pick.bind(target))
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var live := target == "live"
	var plate := Ui.Plate.new()
	plate.name = "Plate"
	plate.set_anchors_preset(Control.PRESET_FULL_RECT)
	button.add_child(plate)
	plate.dress(from, to, 22.0, Color(1, 1, 1, 0.42), 0.10 if live else 0.0, 1.0 if live else 0.0)
	var art := Ui.ModeArt.new(target)
	art.name = "Art"
	art.clip_contents = not live
	button.add_child(art)
	var heading := _label(title, 32 if live else 20, CREAM, display_font)
	heading.name = "Heading"
	heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	button.add_child(heading)
	var detail := _label(body, 14 if live else 11, Color(1, 1, 1, 0.86), bold_font)
	detail.name = "Detail"
	detail.clip_text = true
	button.add_child(detail)
	if not live:
		heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(button)
	return button


func _build_setup() -> void:
	# The green itself is the picture. Step through the rinks and it changes
	# behind the sheet. Online lives in the lobby, not here.
	var page := Control.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pages["setup"] = page
	root.add_child(page)
	setup_back = _back_on(page, "home")
	title_label = _title("Play")
	page.add_child(title_label)
	customize_button = _button("Your bowl", 13)
	_paint_button(customize_button, Ui.GLASS, Ui.HAIR, CREAM, 22, 12)
	customize_button.pressed.connect(func() -> void:
		_tap()
		rink = "lawn"
		_open_kit(kind if kind != "" else "classic")
	)
	page.add_child(customize_button)

	rink_kicker = _kicker("Rink")
	rink_kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rink_kicker.add_theme_color_override("font_color", GOLD)
	page.add_child(rink_kicker)
	rink_title = _label("Club green", 36, CREAM, display_font)
	rink_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rink_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rink_title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	rink_title.add_theme_constant_override("shadow_offset_y", 3)
	page.add_child(rink_title)
	sub_label = _label("", 14, CREAM, body_font)
	sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(sub_label)
	rink_prev = _round_button("back", _step_rink.bind(-1))
	page.add_child(rink_prev)
	rink_next = _round_button("next", _step_rink.bind(1))
	page.add_child(rink_next)
	# The list behind the arrows.
	rink_pick = OptionButton.new()
	rink_pick.visible = false
	page.add_child(rink_pick)
	_fill_rink_pick()

	table_seg = _segment(["Bowls", "Crock & Hole"], func(i: int) -> void:
		rink = "crokinole" if i == 1 else "lawn"
		_stage_for("setup")
		_sync_setup()
	)
	page.add_child(table_seg)
	setup_sheet = Panel.new()
	setup_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	setup_sheet.add_theme_stylebox_override("panel", Ui.glass(24))
	page.add_child(setup_sheet)
	player_seg = _segment(["2", "4", "6", "8"], func(i: int) -> void:
		player_count_index = i
		if _selected_players() < 4:
			coop_on = false
		_sync_setup()
	)
	coop_seg = _segment(["You", "Co-op"], func(i: int) -> void:
		coop_on = i == 1
		_sync_setup()
	)
	match_seg = _segment(["1 end", "4 ends", "To 10", "To 21"], func(i: int) -> void:
		race = i
		_sync_setup()
	)
	skill_seg = _segment(["Easy", "Medium", "Hard"], func(i: int) -> void:
		difficulty = i
		_sync_setup()
	)
	guide_seg = _segment(["5 + 3", "5", "3", "None"], func(i: int) -> void:
		guide = i
		_sync_setup()
	)
	ditch_seg = _segment(["On", "Off"], func(i: int) -> void:
		ditch_on = i == 0
		_sync_setup()
	)
	wind_seg = _segment(["Random", "None", "Med", "High"], func(i: int) -> void:
		play_wind = i
		_sync_setup()
	)
	rain_seg = _segment(["Random", "None", "Fine", "Heavy"], func(i: int) -> void:
		play_rain = i
		_sync_setup()
	)
	setup_rows = [
		_sheet_row(page, "Players", player_seg),
		_sheet_row(page, "Your rink", coop_seg),
		_sheet_row(page, "Match", match_seg),
		_sheet_row(page, "Opponent", skill_seg),
		_sheet_row(page, "Aim guide", guide_seg),
		_sheet_row(page, "Ditch", ditch_seg),
		_sheet_row(page, "Wind", wind_seg),
		_sheet_row(page, "Rain", rain_seg),
	]
	big_play = _primary("Play versus AI", _press_play)
	page.add_child(big_play)
	friend_button = _row_button("Play a friend", _open_lobby)
	page.add_child(friend_button)


func _build_lobby() -> void:
	var page := Control.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pages["lobby"] = page
	root.add_child(page)
	lobby_back = _back_on(page, "home")
	lobby_title = _title("Live game")
	page.add_child(lobby_title)
	lobby_kit_btn = _button("Your bowl", 13)
	_paint_button(lobby_kit_btn, Ui.GLASS, Ui.HAIR, CREAM, 22, 12)
	lobby_kit_btn.pressed.connect(func() -> void:
		_tap()
		_open_kit("classic")
	)
	page.add_child(lobby_kit_btn)
	lobby_you = _plate_name(HORIZONTAL_ALIGNMENT_LEFT)
	page.add_child(lobby_you)
	lobby_them = _plate_name(HORIZONTAL_ALIGNMENT_RIGHT)
	page.add_child(lobby_them)
	lobby_them.get_node("Name").text = "Who's next?"
	lobby_them.get_node("Line").text = "A live player"
	lobby_quick = _primary("", _quick_live)
	page.add_child(lobby_quick)
	lobby_quick_score = _label("Quick game", 32, INK, display_font)
	lobby_quick_score.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lobby_quick.add_child(lobby_quick_score)
	lobby_quick_body = _label("First to 5  ·  30s a shot  ·  real player", 14, Color("#5A3A06"), bold_font)
	lobby_quick.add_child(lobby_quick_body)
	lobby_quick_go = Ui.Icon.new("play", INK)
	lobby_quick.add_child(lobby_quick_go)
	lobby_sheet = Panel.new()
	lobby_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lobby_sheet.add_theme_stylebox_override("panel", Ui.glass(24))
	page.add_child(lobby_sheet)
	lobby_sub = _label("Set your own match", 20, CREAM, display_font)
	lobby_sub.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	page.add_child(lobby_sub)
	lobby_match_seg = _segment(["1 end", "4 ends", "To 7", "To 10", "To 21"], func(i: int) -> void:
		lobby_race = i
		_sync_lobby()
	)
	lobby_player_seg = _segment(["2", "4", "6", "8"], func(i: int) -> void:
		player_count_index = i
		if _selected_players() < 4:
			coop_on = false
		_sync_lobby()
	)
	lobby_coop_seg = _segment(["You", "Co-op"], func(i: int) -> void:
		coop_on = i == 1
		_sync_lobby()
	)
	lobby_guide_seg = _segment(["5 + 3", "5", "3", "None"], func(i: int) -> void:
		lobby_guide = i
		_sync_lobby()
	)
	lobby_ditch_seg = _segment(["On", "Off"], func(i: int) -> void:
		lobby_ditch = i == 0
		_sync_lobby()
	)
	lobby_rows = [
		_sheet_row(page, "Match", lobby_match_seg),
		_sheet_row(page, "Players", lobby_player_seg),
		_sheet_row(page, "Your rink", lobby_coop_seg),
		_sheet_row(page, "Aim guide", lobby_guide_seg),
		_sheet_row(page, "Ditch", lobby_ditch_seg),
	]
	lobby_search_btn = _row_button("Search and play", _lobby_search)
	_paint_button(lobby_search_btn, Ui.LIT, Ui.LIT_RIM, CREAM, 18, 18)
	page.add_child(lobby_search_btn)
	lobby_play_btn = _button("Club player", 15)
	_paint_button(lobby_play_btn, Ui.GLASS_LIFT, Ui.HAIR, CREAM, 18, 12)
	lobby_play_btn.pressed.connect(_tap)
	lobby_play_btn.pressed.connect(_lobby_play_now)
	page.add_child(lobby_play_btn)
	lobby_invite_btn = _button("Invite a friend", 15)
	_paint_button(lobby_invite_btn, Ui.GLASS_LIFT, Ui.HAIR, CREAM, 18, 12)
	lobby_invite_btn.pressed.connect(_open_friends.bind("lobby"))
	page.add_child(lobby_invite_btn)


func _build_simple_pages() -> void:
	_build_chaos()
	_build_career()
	_build_career_green()
	_build_practice()
	_build_challenges()
	_build_friends()
	_build_rankings()
	_build_profile()
	_build_customise()
	_build_shop()
	_build_settings()


func _build_chaos() -> void:
	var built: Dictionary = _column_page(12, 28)
	var page := built["page"] as Control
	var box := built["box"] as VBoxContainer
	pages["chaos"] = page
	root.add_child(page)
	_back_on(page, "home")
	box.add_child(_title("Chaos mode"))
	var blurb := _label("Power-ups. No mercy.\nThe chaos table is the round board, first to 50. The discs, the pegs, and the count-up are live. Power-ups come in a later build.", 15, MUTED, body_font)
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(blurb)
	box.add_child(_wide_card("Extra disc", "A ninth button is the first power-up on the list.", "Next"))
	box.add_child(_wide_card("Heavy hook", "A shot that bends harder than a normal bias.", "Next"))
	box.add_child(_wide_card("Open hole", "The 20 is the shot everyone is hunting.", "Next"))
	box.add_child(_gap(8))
	box.add_child(_primary("Play the round board", func() -> void:
		_emit_play({
			"rink": "crokinole",
			"target": 50,
			"level": 2,
			"match_index": 1,
			"ditch": false,
			"goal": "",
			"challenge": "",
			"back": "chaos",
			"channel": "chaos",
		})
	))


func _build_career() -> void:
	var built: Dictionary = _column_page(12, 36, false, true)
	var page := built["page"] as Control
	var box := built["box"] as VBoxContainer
	pages["career"] = page
	root.add_child(page)
	_back_on(page, "home", false)
	var set_btn := _button("Set", 14)
	set_btn.anchor_left = 1.0
	set_btn.anchor_right = 1.0
	set_btn.offset_left = -88.0
	set_btn.offset_right = -16.0
	set_btn.offset_top = 12.0
	set_btn.offset_bottom = 60.0
	_paint_button(set_btn, Ui.GLASS, Color(1, 1, 1, 0.20), CREAM, 24, 10)
	set_btn.pressed.connect(_open_career_sheet)
	page.add_child(set_btn)
	box.add_child(_title("Career"))
	career_week_label = _label("Year 1  ·  Local division 3  ·  Week 1 / 52", 14, GOLD, bold_font)
	career_week_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(career_week_label)
	career_kind_label = _label("League", 12, CREAM, bold_font)
	career_kind_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(career_kind_label)
	box.add_child(_wrapped("Three points for a win. Top three go up. Club cup is a knockout."))
	career_path_row = HBoxContainer.new()
	career_path_row.add_theme_constant_override("separation", 6)
	for title in ["Div 3", "Div 2", "Div 1", "Cup", "Scout"]:
		var chip := _button(title, 10)
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.custom_minimum_size = Vector2(0, 36)
		chip.set_meta("career_path", title)
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		career_path_row.add_child(chip)
	box.add_child(career_path_row)
	career_form = HBoxContainer.new()
	career_form.add_theme_constant_override("separation", 6)
	career_form.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in 5:
		var mark_dot := _label("·", 14, CREAM, bold_font)
		mark_dot.custom_minimum_size = Vector2(36, 36)
		mark_dot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mark_dot.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		career_form.add_child(mark_dot)
	box.add_child(career_form)
	var fixture := PanelContainer.new()
	fixture.add_theme_stylebox_override("panel", _chrome(Color(0.10, 0.08, 0.16, 0.96), GOLD, 2, 18, 14, 1.4, Color(0.96, 0.72, 0.12, 0.28)))
	var fix_col := VBoxContainer.new()
	fix_col.add_theme_constant_override("separation", 6)
	fix_col.add_child(_kicker("This week"))
	var crests := HBoxContainer.new()
	crests.alignment = BoxContainer.ALIGNMENT_CENTER
	crests.add_theme_constant_override("separation", 18)
	var you_crest := _career_emoji_chip("🙂", true)
	crests.add_child(you_crest)
	var vs := _label("v", 22, GOLD, title_font)
	vs.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	crests.add_child(vs)
	var them_crest := _career_emoji_chip(ClubCareer.emoji_of("Sally Quinn"), false)
	crests.add_child(them_crest)
	fix_col.add_child(crests)
	career_fixture_title = _label("Sally Quinn", 26, CREAM, title_font)
	career_fixture_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fix_col.add_child(career_fixture_title)
	career_fixture_body = _wrapped("Home · First to 11 · Club green.")
	career_fixture_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fix_col.add_child(career_fixture_body)
	career_forecast = _label("Clear  ·  3 mph", 14, GOLD, bold_font)
	career_forecast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fix_col.add_child(career_forecast)
	fixture.add_child(fix_col)
	box.add_child(fixture)
	career_bulletin = _wrapped("The local leagues are drawn. You start in Division 3.")
	box.add_child(career_bulletin)
	career_play_btn = _primary("Play this week", _play_career_week)
	box.add_child(career_play_btn)
	var green_card := _wide_card("Your green", "Play at home and away. Mend and upgrade with gold.", "Open")
	green_card.pressed.connect(func() -> void:
		_tap()
		_show("career_green")
	)
	box.add_child(green_card)
	box.add_child(_kicker("The table"))
	career_peek_row = HBoxContainer.new()
	career_peek_row.add_theme_constant_override("separation", 6)
	for div in [3, 2, 1]:
		var peek := _button("Div %d" % div, 11)
		peek.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		peek.custom_minimum_size = Vector2(0, 36)
		peek.set_meta("career_div", div)
		peek.pressed.connect(_peek_division.bind(div))
		career_peek_row.add_child(peek)
	box.add_child(career_peek_row)
	career_zone_label = _label("Top 3 are promoted. This is the floor.", 13, MUTED, bold_font)
	career_zone_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(career_zone_label)
	career_table_scroll = ScrollContainer.new()
	career_table_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	career_table_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	career_table_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	career_table_scroll.custom_minimum_size = Vector2(0, 420)
	career_table_scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	box.add_child(career_table_scroll)
	career_table = VBoxContainer.new()
	career_table.add_theme_constant_override("separation", 2)
	career_table.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	career_table_scroll.add_child(career_table)
	career_record_label = _label("Career  0P  0W  0D  0L", 13, GOLD, bold_font)
	career_record_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(career_record_label)
	box.add_child(_gap(8))
	var practice_card := _wide_card("Practice", "Open green, pegs, draw to the jack. Nothing on the table.", "Open")
	practice_card.pressed.connect(func() -> void:
		_tap()
		_show("practice")
	)
	box.add_child(practice_card)
	_build_career_sheet(page)


func _career_emoji_chip(glyph: String, you: bool) -> Panel:
	var chip := Panel.new()
	chip.custom_minimum_size = Vector2(88, 88)
	chip.clip_children = Control.CLIP_CHILDREN_AND_DRAW
	chip.add_theme_stylebox_override("panel", _chrome(
		Color(0.10, 0.14, 0.24, 0.96) if not you else GOLD,
		Color("#FFE9A0"), 3, 44, 0, 1.4, Color(0.96, 0.72, 0.12, 0.28)
	))
	var photo := TextureRect.new()
	photo.name = "Photo"
	photo.set_anchors_preset(Control.PRESET_FULL_RECT)
	photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	photo.visible = false
	chip.add_child(photo)
	var face := _glyph(glyph, 48)
	face.name = "Face"
	face.set_anchors_preset(Control.PRESET_FULL_RECT)
	face.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	face.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	chip.add_child(face)
	if you:
		career_you_face = face
		career_you_photo = photo
	else:
		career_them_face = face
	return chip


func _build_career_sheet(page: Control) -> void:
	career_sheet = Control.new()
	career_sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	career_sheet.visible = false
	career_sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	page.add_child(career_sheet)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.72)
	dim.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			career_sheet.visible = false
	)
	career_sheet.add_child(dim)
	var panel := Panel.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 20.0
	panel.offset_top = 72.0
	panel.offset_right = -20.0
	panel.offset_bottom = -48.0
	panel.add_theme_stylebox_override("panel", _chrome(Color(0.05, 0.08, 0.16, 0.98), GOLD, 2, 18, 16, 1.2, Color(0.96, 0.72, 0.12, 0.22)))
	career_sheet.add_child(panel)
	var scroll : ScrollContainer = TouchScrollScript.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 16.0
	scroll.offset_top = 16.0
	scroll.offset_right = -16.0
	scroll.offset_bottom = -16.0
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 10)
	scroll.add_child(col)
	col.add_child(_title("Career settings"))
	col.add_child(_wrapped("Match length and weather for games from here. Random is the year."))
	col.add_child(_kicker("Match"))
	career_race_row = HBoxContainer.new()
	career_race_row.add_theme_constant_override("separation", 6)
	for i in ClubCareer.RACES.size():
		var ident := str(ClubCareer.RACES[i])
		var chip := _button(Ui.plain(str(ClubCareer.RACE_NAMES[i])), 14)
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.custom_minimum_size = Vector2(0, 48)
		chip.set_meta("career_race", ident)
		chip.pressed.connect(_set_career_race.bind(ident))
		career_race_row.add_child(chip)
	col.add_child(career_race_row)
	col.add_child(_kicker("Conditions"))
	var mode_wrap := VBoxContainer.new()
	career_mode_row = mode_wrap
	mode_wrap.add_theme_constant_override("separation", 6)
	var row_a := HBoxContainer.new()
	row_a.add_theme_constant_override("separation", 6)
	var row_b := HBoxContainer.new()
	row_b.add_theme_constant_override("separation", 6)
	for i in ClubCareer.MODES.size():
		var ident := str(ClubCareer.MODES[i])
		var chip := _button(Ui.plain(str(ClubCareer.MODE_NAMES[i])), 14)
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.custom_minimum_size = Vector2(0, 48)
		chip.pressed.connect(_set_career_mode.bind(ident))
		chip.set_meta("career_mode", ident)
		if i < 3:
			row_a.add_child(chip)
		else:
			row_b.add_child(chip)
	mode_wrap.add_child(row_a)
	mode_wrap.add_child(row_b)
	col.add_child(mode_wrap)
	var green := _row_button("Your green", func() -> void:
		career_sheet.visible = false
		_show("career_green")
	)
	col.add_child(green)
	var restart := _row_button("Restart career", _confirm_restart_career)
	col.add_child(restart)
	var close := _primary("Done", func() -> void:
		career_sheet.visible = false
	)
	col.add_child(close)


func _open_career_sheet() -> void:
	_tap()
	premium["career"].more = true
	_sync_career()
	_redraw_soon()


func _set_career_race(race: String) -> void:
	if profile == null:
		return
	var season: Dictionary = profile.season()
	season["race"] = race
	profile.save_season(season)
	_sync_career()


func _confirm_restart_career() -> void:
	_open_choices(PackedStringArray(["Keep going", "Restart from Division 3"]), 0, func(index: int) -> void:
		if index != 1 or profile == null:
			return
		var keep_mode := str(profile.season().get("mode", "random"))
		var keep_race := ClubCareer.race_of(profile.season())
		var fresh: Dictionary = ClubCareer.new_season(1)
		fresh["mode"] = keep_mode
		fresh["race"] = keep_race
		profile.save_season(fresh)
		if career_sheet != null:
			career_sheet.visible = false
		premium["career"].more = false
		_toast("New career. Division 3.")
		_sync_career()
	)


func _build_career_green() -> void:
	var built: Dictionary = _column_page(12, 36, false, true)
	var page := built["page"] as Control
	var box := built["box"] as VBoxContainer
	pages["career_green"] = page
	root.add_child(page)
	_back_on(page, "career", false)
	box.add_child(_title("Your green"))
	career_gold_label = _label("Gold  0", 16, GOLD, bold_font)
	career_gold_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(career_gold_label)
	career_green_label = _label("Club green", 22, CREAM, title_font)
	career_green_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(career_green_label)
	career_green_body = _wrapped("Home nights are on this rink. Away nights use theirs. Mend the grass with gold, or buy a new green.")
	box.add_child(career_green_body)
	var mend := _primary("Mend green  ·  %d gold" % ClubCareer.MEND_GOLD, _mend_career_green)
	box.add_child(mend)
	box.add_child(_kicker("Upgrade"))
	career_green_box = VBoxContainer.new()
	career_green_box.add_theme_constant_override("separation", 8)
	box.add_child(career_green_box)


func _mend_career_green() -> void:
	if profile == null:
		return
	var season: Dictionary = profile.season()
	if ClubCareer.wear_of(season) < 8:
		_toast("The green is already tidy.")
		return
	if profile.gold() < ClubCareer.MEND_GOLD:
		_toast("Need %d gold." % ClubCareer.MEND_GOLD)
		return
	profile.wallet = ClubEconomy.spend_gold(profile.purse(), ClubCareer.MEND_GOLD, "mend green")
	profile.save_season(ClubCareer.mend_green(season))
	_toast("Cut and rolled.")
	_paint_career_green()


func _paint_career_green() -> void:
	if profile == null:
		return
	var season: Dictionary = profile.season()
	var yours := str(profile.purse().get("arena", "club"))
	var arena: Dictionary = ClubEconomy.arena_of(yours)
	if career_gold_label != null:
		career_gold_label.text = "Gold  %d" % profile.gold()
	if career_green_label != null:
		career_green_label.text = str(arena.get("name", "Club green"))
	if career_green_body != null:
		career_green_body.text = "%s  Condition: %s. Away nights are on their green." % [
			str(arena.get("blurb", "Your home rink.")),
			ClubCareer.wear_line(season),
		]
	if premium.has("career_green"):
		_redraw_soon()
		return
	if career_green_box == null:
		return
	for child in career_green_box.get_children():
		career_green_box.remove_child(child)
		child.free()
	for row in ClubEconomy.ARENAS:
		var ident := str(row["id"])
		var owned := ClubEconomy.owns_arena(profile.purse(), ident)
		var on := ident == yours
		var title := str(row["name"])
		var body := str(row.get("blurb", ""))
		if on:
			body = "Home green. " + body
		elif owned:
			body = "Owned. Tap to play home here. " + body
		else:
			body = "%d gold. " % int(row.get("gold", 0)) + body
		var card := _wide_card(title, body, "Home" if on else ("Use" if owned else "Buy"))
		card.pressed.connect(_pick_career_arena.bind(ident))
		career_green_box.add_child(card)


func _pick_career_arena(ident: String) -> void:
	if profile == null:
		return
	if ClubEconomy.owns_arena(profile.purse(), ident):
		profile.equip_look("arena", ident)
		_toast("Home green is %s." % ClubEconomy.arena_of(ident).get("name", ident))
		_paint_career_green()
		return
	_buy_product("arena_%s" % ident, "gold")
	if ClubEconomy.owns_arena(profile.purse(), ident):
		profile.equip_look("arena", ident)
	_paint_career_green()


func _set_career_mode(mode: String) -> void:
	if profile == null:
		return
	var season: Dictionary = profile.season()
	season["mode"] = mode
	profile.save_season(season)
	_sync_career()


func _play_career_week() -> void:
	if profile == null:
		return
	var season: Dictionary = ClubCareer.skip_idle_weeks(profile.season())
	profile.save_season(season)
	var fixture: Dictionary = ClubCareer.next_fixture(season)
	if fixture.is_empty():
		profile.save_season(ClubCareer.roll_year(season))
		_sync_career()
		return
	if not ClubCareer.is_playable(season, fixture):
		profile.save_season(ClubCareer.skip_idle_weeks(ClubCareer.advance_week(season, fixture)))
		_toast(str(profile.season().get("bulletin", "The table moved.")))
		_sync_career()
		return
	var them := str(fixture.get("them", "Marlow"))
	var weather = ClubCareer.fixture_weather(season, fixture)
	var yours := str(profile.purse().get("arena", "club"))
	season["arena"] = yours
	_emit_play({
		"channel": "career",
		"back": "career",
		"rink": "lawn",
		"opponent": "ai",
		"rival": them,
		"difficulty": ClubCareer.ai_difficulty(season, them),
		"ai_touch": ClubCareer.ai_touch(season, them),
		"match_index": ClubCareer.match_index_of(season),
		"ditch": true,
		"guide": 0,
		"players": 2,
		"career": true,
		"career_week": int(fixture.get("week", 0)),
		"weather": weather.to_dict(),
		"weather_mode": str(season.get("mode", "random")),
		"arena": ClubCareer.venue_arena(season, fixture, yours),
	})


func _sync_career() -> void:
	_sync_career_labels()
	if screen == "career" or screen == "career_table":
		_redraw_soon()


func _paint_career_faces(season: Dictionary, fixture: Dictionary) -> void:
	var them := str(fixture.get("them", ""))
	if career_them_face != null:
		career_them_face.text = ClubCareer.emoji_of(them) if them != "" else "🧑"
	if career_you_face != null:
		career_you_face.text = "🙂"
	if career_you_photo != null:
		var shot := LiveFaces.load_photo()
		if shot != null:
			career_you_photo.texture = shot
			career_you_photo.visible = true
			if career_you_face != null:
				career_you_face.visible = false
		else:
			career_you_photo.visible = false
			if career_you_face != null:
				career_you_face.visible = true


func _paint_career_path(season: Dictionary) -> void:
	if career_path_row == null:
		return
	var states := ClubCareer.path_state(season)
	for i in career_path_row.get_child_count():
		var chip := career_path_row.get_child(i) as Button
		var state := str(states[i]) if i < states.size() else "Lock"
		var fill := PLUM
		var ink := CREAM
		if state == "Won" or state == "Live" or state == "Open":
			fill = GOLD
			ink = INK
		elif state == "Wait":
			fill = Color(0.12, 0.18, 0.32, 0.96)
		else:
			fill = Ui.GLASS
			ink = MUTED
		_paint_button(chip, fill, GOLD, ink, 10, 8, 1)


func _peek_division(div: int) -> void:
	career_peek = div
	if profile == null:
		return
	_paint_career_table(profile.season())


func _paint_career_form(season: Dictionary) -> void:
	if career_form == null:
		return
	var marks := ClubCareer.form_marks(season)
	for i in career_form.get_child_count():
		var mark := career_form.get_child(i) as Label
		var text := str(marks[i]) if i < marks.size() else "·"
		mark.text = text
		var ink := MUTED
		if text == "W":
			ink = GOLD
		elif text == "L":
			ink = RED
		elif text == "D":
			ink = CREAM
		mark.add_theme_color_override("font_color", ink)


func _paint_career_table(season: Dictionary) -> void:
	if career_table == null:
		return
	var yours := ClubCareer.division_of(season)
	var div := career_peek if career_peek != 0 else yours
	if career_zone_label != null:
		career_zone_label.text = ClubCareer.zone_caption(div)
	if career_peek_row != null:
		for chip in career_peek_row.get_children():
			var ident := int(chip.get_meta("career_div", 0))
			var on := ident == div
			var caption := "Div %d" % ident
			if ident == yours:
				caption = "Div %d · You" % ident
			(chip as Button).text = caption
			_paint_button(chip as Button, Ui.LIT if on else PLUM, GOLD, INK if on else CREAM, 10, 8, 1)
	var stale: Array = career_table.get_children()
	for child in stale:
		career_table.remove_child(child)
		child.free()
	var header := _career_table_row(["#", "", "Player", "P", "W", "D", "L", "SF", "SA", "GD", "PTS"], INK, MUTED, true)
	career_table.add_child(header)
	for row in ClubCareer.table_rows(season, div):
		var you := bool(row.get("you", false))
		var zone := str(row.get("zone", "stay"))
		var fill := Color(0.07, 0.10, 0.16, 0.96)
		var ink := CREAM
		if you:
			fill = GOLD
			ink = INK
		elif zone == "up":
			fill = Color(0.09, 0.26, 0.18, 0.98)
		elif zone == "down":
			fill = Color(0.34, 0.10, 0.13, 0.98)
		elif int(row.get("pos", 0)) % 2 == 0:
			fill = Color(0.10, 0.14, 0.22, 0.96)
		var gd := int(row.get("gd", 0))
		var gd_text := "+%d" % gd if gd > 0 else str(gd)
		var who := str(row.get("name", ""))
		var cells := [
			str(int(row.get("pos", 0))),
			ClubCareer.emoji_of(who),
			who,
			str(int(row.get("played", 0))),
			str(int(row.get("won", 0))),
			str(int(row.get("drawn", 0))),
			str(int(row.get("lost", 0))),
			str(int(row.get("sf", 0))),
			str(int(row.get("sa", 0))),
			gd_text,
			str(int(row.get("pts", 0))),
		]
		career_table.add_child(_career_table_row(cells, fill, ink, you))


func _career_table_row(cells: Array, fill: Color, ink: Color, strong: bool) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	panel.add_theme_stylebox_override("panel", _flat(fill, fill, 0, 6, 2))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	panel.add_child(row)
	var widths := [22, 30, 200, 22, 22, 22, 22, 26, 26, 30, 34]
	for i in cells.size():
		var label := _label(str(cells[i]), 14 if strong else 13, ink, bold_font)
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.clip_text = true
		label.custom_minimum_size = Vector2(widths[i], 30)
		if i == 1:
			if emoji_font != null:
				label.add_theme_font_override("font", emoji_font)
			label.add_theme_font_size_override("font_size", 18)
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		elif i == 2:
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		else:
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(label)
	return panel


func _build_practice() -> void:
	var built: Dictionary = _column_page(12, 28)
	var page := built["page"] as Control
	var box := built["box"] as VBoxContainer
	pages["practice"] = page
	root.add_child(page)
	_back_on(page, "career")
	box.add_child(_title("Practice"))
	box.add_child(_wrapped("Nothing is on the line except the shot. Solo ends keep a tally. The Range is five bowls at a floodlit green full of targets. Live Game opens a lobby: set the match, then search, invite a friend, or just play."))
	box.add_child(_wide_card("Bowl range", "Five bowls. Lit targets, neon gates, gold jacks and water.", "Play"))
	box.get_child(box.get_child_count() - 1).pressed.connect(_launch_range)
	box.add_child(_wide_card("Solo ends", "Three bowls are already down. One bowl to be the shot.", "Play"))
	box.get_child(box.get_child_count() - 1).pressed.connect(_launch_solo)
	box.add_child(_wide_card("Live game", "Lobby. Search the club, invite a friend, or play.", "Play"))
	box.get_child(box.get_child_count() - 1).pressed.connect(_open_lobby)
	box.add_child(_wide_card("Play a friend", "Search a username, add them, then invite.", "Play"))
	box.get_child(box.get_child_count() - 1).pressed.connect(_open_friends.bind("practice"))
	box.add_child(_wide_card("Open board", "Crokinole with a clear road to the hole.", "Play"))
	box.get_child(box.get_child_count() - 1).pressed.connect(_practice.bind("open"))
	box.add_child(_wide_card("Peg guard", "The far side is sitting on the pegs.", "Play"))
	box.get_child(box.get_child_count() - 1).pressed.connect(_practice.bind("guard"))
	box.add_child(_wide_card("Draw to the jack", "Long rink. Place the jack, then bowl.", "Play"))
	box.get_child(box.get_child_count() - 1).pressed.connect(_practice.bind("jack"))


func _build_challenges() -> void:
	var built: Dictionary = _column_page(12, 28)
	var page := built["page"] as Control
	var box := built["box"] as VBoxContainer
	pages["challenges"] = page
	root.add_child(page)
	_back_on(page, "home")
	box.add_child(_title("Challenges"))
	box.add_child(_wrapped("Daily shots. Big rewards. Clear one and it stays on your profile."))
	_challenge_card(box, "hole", "Hole shot", "Sink the 20 on the round board.", "+25 XP")
	_challenge_card(box, "fifteen", "Ring fifteen", "Land a disc in the 15 or better.", "+15 XP")
	_challenge_card(box, "draw", "Draw the jack", "Finish a bowl within a metre of the jack.", "+20 XP")


func _challenge_card(box: VBoxContainer, ident: String, title: String, body: String, reward: String) -> void:
	var card := _wide_card(title, body, reward)
	challenge_trails[ident] = card.get_node("Trail")
	card.pressed.connect(_challenge.bind(ident))
	box.add_child(card)


func _build_friends() -> void:
	var built: Dictionary = _column_page(12, 28)
	var page := built["page"] as Control
	var box := built["box"] as VBoxContainer
	pages["friends"] = page
	root.add_child(page)
	_back_on(page, "home")
	box.add_child(_title("Friends"))
	box.add_child(_wrapped("Search a unique username. Add them, then challenge them. You wait until they connect. Or join with a code."))
	box.add_child(_kicker("Find a player"))
	box.add_child(_name_add_row("friend"))
	friend_search_box = VBoxContainer.new()
	friend_search_box.add_theme_constant_override("separation", 8)
	box.add_child(friend_search_box)
	box.add_child(_kicker("Your friends"))
	friend_list_box = VBoxContainer.new()
	friend_list_box.add_theme_constant_override("separation", 8)
	box.add_child(friend_list_box)
	box.add_child(_gap(8))
	box.add_child(_kicker("Join with a code"))
	friend_join_edit = LineEdit.new()
	friend_join_edit.placeholder_text = "Type their code"
	friend_join_edit.max_length = 8
	friend_join_edit.custom_minimum_size = Vector2(0, 52)
	_style_edit(friend_join_edit)
	box.add_child(friend_join_edit)
	box.add_child(_primary("Join table", _join_friend_code))
	box.add_child(_row_button("Host a spare code", _host_friend_table))
	friend_code = _label(room_code, 22, MUTED, title_font)
	friend_code.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	friend_code_label = friend_code
	box.add_child(friend_code)


func _build_rankings() -> void:
	var built: Dictionary = _column_page(12, 28)
	var page := built["page"] as Control
	var box := built["box"] as VBoxContainer
	pages["rankings"] = page
	root.add_child(page)
	_back_on(page, "home")
	box.add_child(_title("The board"))
	box.add_child(_wrapped("The tally on this device. Matches won, solo ends cleared, the longest bowl, and the nearest you have been to the mark."))
	var row := _wide_card("Player", "Most matches won", "0 wins")
	rank_name = row.get_node("Heading") as Label
	rank_record = row.get_node("Trail") as Label
	row.disabled = true
	box.add_child(row)
	var solo_row := _wide_card("Solo ends", "Ends you have won", "0 / 8")
	board_solo = solo_row.get_node("Trail") as Label
	solo_row.disabled = true
	box.add_child(solo_row)
	var drive_row := _wide_card("Club rating", "Beat stronger, take more", "1000")
	board_drive = drive_row.get_node("Trail") as Label
	drive_row.disabled = true
	box.add_child(drive_row)
	board_elo_note = _wrapped(ClubRating.note())
	box.add_child(board_elo_note)
	var mark_row := _wide_card("Nearest mark", "How close on a match rink", "Mark not found")
	board_mark = mark_row.get_node("Trail") as Label
	mark_row.disabled = true
	box.add_child(mark_row)
	var recent_row := _wide_card("Latest", "The last thing this device recorded", "No rounds yet")
	board_recent = recent_row.get_node("Trail") as Label
	recent_row.disabled = true
	box.add_child(recent_row)


func _build_profile() -> void:
	var built: Dictionary = _column_page(24, 140, true)
	var page := built["page"] as Control
	var box := built["box"] as VBoxContainer
	pages["profile"] = page
	root.add_child(page)
	# The turning bowl sits behind the page. Dim it once the page is read.
	var shade := ColorRect.new()
	shade.color = Color("#070E26")
	shade.modulate.a = 0.0
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.add_child(shade)
	page.move_child(shade, 0)
	var reader := page.find_children("*", "ScrollContainer", true, false)[0] as ScrollContainer
	reader.get_v_scroll_bar().value_changed.connect(func(at: float) -> void:
		shade.modulate.a = clampf((at - 60.0) / 260.0, 0.0, 0.86)
	)
	profile_window = _gap(300)
	box.add_child(profile_window)
	var avatar_row := CenterContainer.new()
	var stack := HBoxContainer.new()
	stack.add_theme_constant_override("separation", 18)
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	var avatar := Panel.new()
	avatar.custom_minimum_size = Vector2(96, 96)
	avatar.clip_children = Control.CLIP_CHILDREN_AND_DRAW
	profile_avatar = avatar
	var disc := _flat(GOLD, Color("#FFE9A0"), 2, 48, 0)
	avatar.add_theme_stylebox_override("panel", disc)
	profile_letter = _label("B", 36, INK, bold_font)
	profile_letter.set_anchors_preset(Control.PRESET_FULL_RECT)
	profile_letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	profile_letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	avatar.add_child(profile_letter)
	profile_face = TextureRect.new()
	profile_face.set_anchors_preset(Control.PRESET_FULL_RECT)
	profile_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	profile_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	profile_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	profile_face.visible = false
	avatar.add_child(profile_face)
	stack.add_child(avatar)
	avatar_row.add_child(stack)
	box.add_child(avatar_row)
	profile_name = _label("Flicker", 32, CREAM, title_font)
	profile_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(profile_name)
	profile_level = _label("Level 1", 16, GOLD, bold_font)
	profile_level.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(profile_level)
	profile_title = _label("Club mate", 14, CREAM, bold_font)
	profile_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(profile_title)
	profile_purse = _label("Gold 25  ·  Diamonds 0", 13, GOLD, bold_font)
	profile_purse.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(profile_purse)
	profile_specials = _label("Specials  2 each", 12, MUTED, body_font)
	profile_specials.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(profile_specials)
	box.add_child(_gap(8))
	var bar_row := CenterContainer.new()
	profile_xp = ProgressBar.new()
	profile_xp.show_percentage = false
	profile_xp.max_value = 1.0
	profile_xp.step = 0.001
	profile_xp.custom_minimum_size = Vector2(240, 6)
	_paint_bar(profile_xp)
	bar_row.add_child(profile_xp)
	box.add_child(bar_row)
	var stats := GridContainer.new()
	stats.columns = 2
	stats.add_theme_constant_override("h_separation", 10)
	stats.add_theme_constant_override("v_separation", 10)
	stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	profile_record = _stat_cell(stats, "Matches")
	profile_live = _stat_cell(stats, "Club")
	profile_rounds = _stat_cell(stats, "Rounds")
	profile_disc = _stat_cell(stats, "Bowl")
	box.add_child(stats)
	box.add_child(_gap(8))
	var look := HBoxContainer.new()
	look.add_theme_constant_override("separation", 10)
	look.add_child(_look_tile("Picture", "profile", _open_face_sheet))
	look.add_child(_look_tile("Your bowls", "customise", _show.bind("customise")))
	box.add_child(look)
	box.add_child(_gap(8))
	box.add_child(_kicker("Your name"))
	box.add_child(_wrapped("A unique nickname is how friends find you. You can change it here or in Settings."))
	box.add_child(_primary("Change name", func() -> void: _open_identity_sheet(false)))
	box.add_child(_kicker("Friends"))
	box.add_child(_wrapped("Search a unique username. Add them, then challenge them from this list. You both wait until the other connects."))
	box.add_child(_row_button("Open friends list", _open_friends.bind("profile")))
	box.add_child(_name_add_row("profile"))
	profile_search_box = VBoxContainer.new()
	profile_search_box.add_theme_constant_override("separation", 8)
	box.add_child(profile_search_box)
	profile_friend_box = VBoxContainer.new()
	profile_friend_box.add_theme_constant_override("separation", 8)
	box.add_child(profile_friend_box)
	box.add_child(_gap(12))
	box.add_child(_kicker("Honours"))
	box.add_child(_wrapped("This is the board. Cups for the wins. Medals for the green."))
	profile_honours = GridContainer.new()
	profile_honours.columns = 2
	profile_honours.add_theme_constant_override("h_separation", 10)
	profile_honours.add_theme_constant_override("v_separation", 10)
	profile_honours.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(profile_honours)
	box.add_child(_gap(20))


func _build_customise() -> void:
	# Top half is your bowl, live, under your thumb. Bottom half is the paint box.
	var page := Control.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pages["customise"] = page
	root.add_child(page)
	kit_spin = Control.new()
	kit_spin.mouse_filter = Control.MOUSE_FILTER_STOP
	kit_spin.gui_input.connect(_on_kit_spin)
	page.add_child(kit_spin)
	kit_title = _title("Your bowls")
	kit_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	page.add_child(kit_title)
	kit_kind_seg = _segment(["Bowl", "Disc"], func(i: int) -> void:
		kit_tab = "disc" if i == 1 else "bowl"
		kit_pane = mini(kit_pane, 1 if i == 1 else 2)
		_stage_for("customise")
		_paint_kit()
		_layout_shell()
	)
	page.add_child(kit_kind_seg)
	kit_caption = _label("", 14, CREAM, bold_font)
	kit_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kit_caption.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	kit_caption.add_theme_constant_override("shadow_offset_y", 1)
	page.add_child(kit_caption)
	kit_slot_seg = _segment(["Slot 1", "Slot 2", "Slot 3", "Slot 4"], func(i: int) -> void:
		studio.pick_slot(i)
	)
	page.add_child(kit_slot_seg)
	kit_sheet = Panel.new()
	kit_sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	kit_sheet.add_theme_stylebox_override("panel", Ui.glass(24))
	page.add_child(kit_sheet)
	kit_pane_seg = _segment(["Colour", "Themes", "Paint"], func(i: int) -> void:
		kit_pane = i
		_paint_kit()
	)
	page.add_child(kit_pane_seg)
	kit_cover_seg = _segment(["Whole bowl", "Half and half"], func(i: int) -> void:
		studio.set_coverage("half" if i == 1 else "whole")
	)
	page.add_child(kit_cover_seg)
	kit_scroll = ScrollContainer.new()
	kit_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	kit_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	page.add_child(kit_scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kit_scroll.add_child(box)
	studio = StudioScript.new()
	studio.setup(profile)
	studio.kit_changed.connect(_on_studio_changed)
	studio.face_turned.connect(func(side: String) -> void:
		if stage != null and screen == "customise":
			stage.show_face(side)
	)
	box.add_child(studio)
	studio_box = studio
	disc_block = VBoxContainer.new()
	disc_block.visible = false
	box.add_child(disc_block)
	disc_look_host = VBoxContainer.new()
	disc_block.add_child(disc_look_host)
	look_panel = VBoxContainer.new()
	look_panel.add_theme_constant_override("separation", 8)
	kit_skin_row = GridContainer.new()
	kit_skin_row.columns = 4
	kit_skin_row.add_theme_constant_override("h_separation", 8)
	kit_skin_row.add_theme_constant_override("v_separation", 8)
	kit_skin_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	look_panel.add_child(kit_skin_row)
	for item in Kit.SKINS:
		if Kit.is_photo_skin(str(item["id"])):
			continue
		if str(item["id"]) == "club" or str(item["id"]) == "split" or Kit.FANCY.has(item["id"]):
			continue
		kit_skin_row.add_child(_theme_orb(str(item["id"]), str(item["name"])))
	kit_colours = CenterContainer.new()
	look_panel.add_child(kit_colours)
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 14)
	kit_colours.add_child(grid)
	for i in Kit.PALETTES.size():
		var swatch := _button("", 12)
		swatch.custom_minimum_size = Vector2(52, 52)
		swatch.pressed.connect(_pick_swatch.bind(i))
		swatch_buttons.append(swatch)
		grid.add_child(swatch)
	studio.look_box.add_child(look_panel)
	kit_use = _primary("Play with this bowl", func() -> void:
		_open_setup(kind if kind != "" else "classic")
	)
	page.add_child(kit_use)
	_paint_kit()


func _build_shop() -> void:
	var built: Dictionary = _column_page(24, 140, true)
	var page := built["page"] as Control
	var box := built["box"] as VBoxContainer
	pages["shop"] = page
	root.add_child(page)
	var head := HBoxContainer.new()
	var title := _title("Shop")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)

	var purse := _purse_pill()
	purse.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(purse)
	box.add_child(head)
	box.add_child(_wrapped("Specials, rinks, and looks. Gold or diamonds."))
	# Gold from a match, or diamonds. Both buy the same rink, grass, carpet, or set of four bowls. Equip it on the card. A live rated game stays on the 12 m club green. Elo never reads this shop.
	shop_seg = _segment(Array(ClubEconomy.CAT_NAMES).map(func(each) -> String: return Ui.plain(str(each))), func(i: int) -> void:
		_set_shop_cat(str(ClubEconomy.CATS[i]))
	)
	shop_seg.custom_minimum_size = Vector2(0, 48)
	box.add_child(shop_seg)
	shop_list = GridContainer.new()
	shop_list.add_theme_constant_override("h_separation", 12)
	shop_list.add_theme_constant_override("v_separation", 14)
	box.add_child(shop_list)


func _build_settings() -> void:
	var built: Dictionary = _column_page(24, 140, true)
	var page := built["page"] as Control
	var box := built["box"] as VBoxContainer
	pages["settings"] = page
	root.add_child(page)
	var hero := Panel.new()
	hero.custom_minimum_size = Vector2(0, 100)
	hero.clip_contents = true
	hero.add_theme_stylebox_override("panel", _chrome(Color(0.06, 0.10, 0.20, 0.96), GOLD, 2, 18, 0, 1.6, Color(0.96, 0.72, 0.12, 0.28)))
	var face_chip := Panel.new()
	face_chip.position = Vector2(18, 18)
	face_chip.size = Vector2(64, 64)
	face_chip.clip_children = Control.CLIP_CHILDREN_AND_DRAW
	face_chip.add_theme_stylebox_override("panel", _flat(GOLD, GOLD, 2, 32, 0))
	hero.add_child(face_chip)
	settings_hero_letter = _label("B", 24, INK, bold_font)
	settings_hero_letter.set_anchors_preset(Control.PRESET_FULL_RECT)
	settings_hero_letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	settings_hero_letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	face_chip.add_child(settings_hero_letter)
	settings_hero_face = TextureRect.new()
	settings_hero_face.set_anchors_preset(Control.PRESET_FULL_RECT)
	settings_hero_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	settings_hero_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	settings_hero_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	settings_hero_face.visible = false
	face_chip.add_child(settings_hero_face)
	settings_hero_name = _label("Flicker", 22, CREAM, title_font)
	settings_hero_name.position = Vector2(100, 18)
	settings_hero_name.size = Vector2(260, 32)
	hero.add_child(settings_hero_name)
	var hero_sub := _label("Club profile and match feel", 13, GOLD, bold_font)
	hero_sub.position = Vector2(100, 56)
	hero_sub.size = Vector2(260, 20)
	hero.add_child(hero_sub)
	box.add_child(hero)
	box.add_child(_kicker("Your name"))
	name_edit = LineEdit.new()
	name_edit.text = profile.player_name
	name_edit.max_length = 16
	name_edit.placeholder_text = "Unique nickname"
	name_edit.custom_minimum_size = Vector2(0, 52)
	_style_edit(name_edit)
	name_edit.text_submitted.connect(_commit_name)
	name_edit.focus_exited.connect(_commit_name_from_gear)
	box.add_child(name_edit)
	box.add_child(_row_button("Save nickname", _commit_name_from_gear))
	box.add_child(_kicker("Match feel"))
	sound_button = _switch_row("Game sounds", _toggle_sound)
	box.add_child(sound_button)
	game_volume_slider = _volume_slider(profile.game_volume, _on_game_volume)
	box.add_child(_slider_card("Game volume", game_volume_slider))
	music_button = _switch_row("Background music", _toggle_music)
	box.add_child(music_button)
	music_volume_slider = _volume_slider(profile.music_volume, _on_music_volume)
	box.add_child(_slider_card("Music volume", music_volume_slider))
	haptic_button = _switch_row("Haptics", _toggle_haptics)
	notify_button = _switch_row("Notifications", _toggle_notifications)
	effects_button = _switch_row("Match effects", _toggle_effects)
	box.add_child(haptic_button)
	box.add_child(notify_button)
	box.add_child(effects_button)
	box.add_child(_kicker("Game update"))
	update_button = _row_button("Check for update", _run_update)
	box.add_child(update_button)
	update_label = _wrapped("This copy can take game updates over the air. No new APK unless the engine itself changes.")
	box.add_child(update_label)
	box.add_child(_kicker("Look"))
	var look_row := HBoxContainer.new()
	look_row.add_theme_constant_override("separation", 10)
	var bowls_card := _look_tile("Your bowls", "customise", _show.bind("customise"))
	var face_card := _look_tile("Picture", "profile", _open_face_sheet)
	look_row.add_child(bowls_card)
	look_row.add_child(face_card)
	box.add_child(look_row)
	var how := PanelContainer.new()
	how.add_theme_stylebox_override("panel", _chrome(Color(0.07, 0.10, 0.20, 0.96), GOLD, 2, 16, 14, 0.8, Color(0.96, 0.72, 0.12, 0.16)))
	var how_col := VBoxContainer.new()
	how_col.add_theme_constant_override("separation", 8)
	how_col.add_child(_kicker("How a round works"))
	how_col.add_child(_wrapped("Drag the bowl back. The cream line is your finger. The blocks are where it will run. Let go — it leaves your hand and takes its bias as it slows.\n\nA match is four bowls each. Career is a 52-week year. Live Game is the club. Honours live on your profile."))
	how.add_child(how_col)
	box.add_child(how)


func _build_nav() -> void:
	nav = NavBar.new()
	root.add_child(nav)
	nav.attach(_on_tab)


func _build_choice_layer() -> void:
	choice_layer = Control.new()
	choice_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	choice_layer.visible = false
	root.add_child(choice_layer)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.72)
	dim.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			choice_layer.visible = false
	)
	choice_layer.add_child(dim)
	var panel := Panel.new()
	panel.position = Vector2(36, 280)
	panel.size = Vector2(468, 280)
	panel.add_theme_stylebox_override("panel", _flat(Color(0.05, 0.08, 0.16, 0.98), GOLD, 1, 26, 16))
	choice_layer.add_child(panel)
	choice_box = VBoxContainer.new()
	choice_box.position = Vector2(16, 16)
	choice_box.size = Vector2(436, 248)
	choice_box.add_theme_constant_override("separation", 8)
	panel.add_child(choice_box)


func _build_online_layer() -> void:
	online_layer = Control.new()
	online_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	online_layer.visible = false
	root.add_child(online_layer)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.72)
	online_layer.add_child(dim)
	var panel := Panel.new()
	panel.position = Vector2(30, 300)
	panel.size = Vector2(480, 300)
	panel.add_theme_stylebox_override("panel", _flat(Color(0.05, 0.08, 0.16, 0.98), GOLD, 1, 26, 16))
	online_layer.add_child(panel)
	online_title = _label("Online casual", 28, CREAM, title_font)
	online_title.position = Vector2(20, 18)
	online_title.size = Vector2(440, 40)
	panel.add_child(online_title)
	online_body = _label("", 15, MUTED, body_font)
	online_body.position = Vector2(20, 68)
	online_body.size = Vector2(440, 90)
	online_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(online_body)
	var play_here := _primary("Play on this device", func() -> void:
		online_layer.visible = false
		_launch(online_channel)
	)
	play_here.position = Vector2(20, 170)
	play_here.size = Vector2(440, 58)
	panel.add_child(play_here)
	var back := _row_button("Back", func() -> void: online_layer.visible = false)
	back.position = Vector2(20, 236)
	back.size = Vector2(440, 48)
	panel.add_child(back)


func _build_invite_layer() -> void:
	invite_layer = Control.new()
	invite_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	invite_layer.visible = false
	invite_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(invite_layer)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.72)
	invite_layer.add_child(dim)
	var panel := Panel.new()
	panel.name = "Panel"
	panel.position = Vector2(30, 280)
	panel.size = Vector2(480, 320)
	panel.add_theme_stylebox_override("panel", _flat(Color(0.05, 0.08, 0.16, 0.98), GOLD, 1, 26, 16))
	invite_layer.add_child(panel)
	invite_title = _label("Invite", 28, GOLD, title_font)
	invite_title.position = Vector2(20, 18)
	invite_title.size = Vector2(440, 40)
	invite_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(invite_title)
	invite_body = _label("", 16, CREAM, body_font)
	invite_body.position = Vector2(24, 70)
	invite_body.size = Vector2(432, 90)
	invite_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	invite_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(invite_body)
	var accept := _primary("Accept", _accept_invite)
	accept.position = Vector2(20, 178)
	accept.size = Vector2(440, 58)
	panel.add_child(accept)
	var decline := _row_button("Not now", _decline_invite)
	decline.position = Vector2(20, 248)
	decline.size = Vector2(440, 48)
	panel.add_child(decline)


func _build_live_layer() -> void:
	live_layer = Control.new()
	live_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	live_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	live_layer.visible = false
	live_layer.visibility_changed.connect(_on_live_layer)
	root.add_child(live_layer)
	live_wash = Backdrop.new()
	live_wash.texture = stage.texture()
	live_layer.add_child(live_wash)
	live_wash.grade({"soft": 0.0, "shade": 0.0, "shade_top": 0.6, "shade_low": 0.94, "low_from": 0.42}, 0.0)
	live_panel = Control.new()
	live_panel.name = "Stage"
	live_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	live_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	live_layer.add_child(live_panel)
	live_pulse = Ui.Pulse.new()
	live_panel.add_child(live_pulse)
	# A few bowls at the jack while the club looks for you.
	live_play = Control.new()
	live_play.gui_input.connect(_on_warm_drag)
	live_panel.add_child(live_play)
	live_cue = Ui.PullCue.new()
	live_cue.set_anchors_preset(Control.PRESET_FULL_RECT)
	live_panel.add_child(live_cue)
	stage.warm_rolled.connect(_on_warm_rolled)
	live_title = _title("Live game")
	live_panel.add_child(live_title)
	live_body = _label("", 15, CREAM, body_font)
	live_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	live_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	live_panel.add_child(live_body)
	live_you_chip = _face_chip(Vector2(52, 52), GOLD, "F")
	live_panel.add_child(live_you_chip)
	live_you_letter = live_you_chip.get_node("Mark") as Label
	live_you_photo = live_you_chip.get_node("Photo") as TextureRect
	live_them_chip = _face_chip(Vector2(52, 52), Color(0.07, 0.10, 0.18, 0.96), "?")
	live_panel.add_child(live_them_chip)
	live_them_letter = live_them_chip.get_node("Mark") as Label
	live_them_photo = live_them_chip.get_node("Photo") as TextureRect
	live_you_name = _live_name(HORIZONTAL_ALIGNMENT_LEFT)
	live_them_name = _live_name(HORIZONTAL_ALIGNMENT_RIGHT)
	live_you_rating = _label("", 13, MUTED, bold_font)
	live_panel.add_child(live_you_rating)
	live_them_rating = _label("", 13, MUTED, bold_font)
	live_them_rating.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	live_panel.add_child(live_them_rating)
	live_hold_vs = _label("VS", 58, GOLD, display_font)
	live_hold_vs.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	live_hold_vs.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	live_hold_vs.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	live_hold_vs.add_theme_constant_override("shadow_offset_y", 4)
	live_hold_vs.visible = false
	live_panel.add_child(live_hold_vs)
	live_rival_name = _label("Searching", 26, CREAM, display_font)
	live_rival_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	live_rival_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	live_panel.add_child(live_rival_name)
	live_rival_tag = _label("", 14, CREAM, bold_font)
	live_rival_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	live_panel.add_child(live_rival_tag)
	live_sheet = Panel.new()
	live_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	live_sheet.add_theme_stylebox_override("panel", Ui.glass(24))
	live_panel.add_child(live_sheet)
	live_log = []
	for i in 4:
		var row := Ui.LogRow.new(bold_font)
		live_sheet.add_child(row)
		live_log.append(row)
	live_bar = ProgressBar.new()
	live_bar.show_percentage = false
	live_bar.max_value = 1.0
	live_bar.step = 0.001
	_paint_bar(live_bar)
	live_bar.add_theme_stylebox_override("fill", Ui.box(GOLD, Color(0, 0, 0, 0), 0, 3, 0))
	live_sheet.add_child(live_bar)
	live_copy_button = _live_button("Copy table code", _copy_live_code)
	live_keep_button = _live_button("Keep looking", _keep_looking)
	live_ai_button = _live_button("Club player now", _play_club_ai)
	live_friend_button = _live_button("Invite a friend", _open_friends.bind("lobby"))
	live_cancel_button = _live_button("Cancel", _cancel_live_search)
	live_card = Panel.new()
	live_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	live_card.add_theme_stylebox_override("panel", Ui.glass(24))
	live_panel.add_child(live_card)
	live_wash.visible = false
	live_panel.visible = false
	match_layer = MatchLayer.new()
	match_layer.name = "MatchLayer"
	live_layer.add_child(match_layer)
	match_layer.attach(self)
	live_flash = ColorRect.new()
	live_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	live_flash.color = Color(1, 1, 1, 0)
	live_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	live_layer.add_child(live_flash)
	live_ask = HTTPRequest.new()
	live_ask.timeout = 5.0
	live_ask.request_completed.connect(_on_club_count)
	add_child(live_ask)


func _build_toast() -> void:
	toast = Panel.new()
	toast.position = Vector2(40, 800)
	toast.size = Vector2(460, 48)
	toast.visible = false
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast.add_theme_stylebox_override("panel", _flat(Color(0.05, 0.08, 0.16, 0.97), GOLD, 1, 25, 12))
	root.add_child(toast)
	toast_label = _label("", 14, CREAM, bold_font)
	toast_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	toast.add_child(toast_label)


func _connect_ota() -> void:
	var ota := get_node_or_null("/root/Ota")
	if ota == null:
		return
	if not ota.status_changed.is_connected(_on_ota_status):
		ota.status_changed.connect(_on_ota_status)
	if not ota.ready_to_restart.is_connected(_on_ota_ready):
		ota.ready_to_restart.connect(_on_ota_ready)
	_paint_ota()


func _build_ota_banner() -> void:
	ota_banner = PanelContainer.new()
	ota_banner.visible = false
	ota_banner.z_index = 90
	ota_banner.mouse_filter = Control.MOUSE_FILTER_STOP
	ota_banner.add_theme_stylebox_override("panel", _chrome(GOLD, GOLD, 2, 18, 10, 1.6, Color(0.96, 0.72, 0.12, 0.45)))
	root.add_child(ota_banner)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	ota_banner.add_child(row)
	ota_banner_label = _label("Game update", 14, INK, bold_font)
	ota_banner_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ota_banner_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(ota_banner_label)
	ota_banner_button = _button("Restart", 14)
	ota_banner_button.custom_minimum_size = Vector2(108, 40)
	_paint_button(ota_banner_button, INK, GOLD, GOLD, 14, 10, 1)
	ota_banner_button.pressed.connect(_run_update)
	row.add_child(ota_banner_button)
	ota_banner.minimum_size_changed.connect(_layout_ota_banner, CONNECT_DEFERRED)


func _on_ota_status(_text: String) -> void:
	_paint_ota()


func _on_ota_ready() -> void:
	_paint_ota()
	if screen != "splash":
		_toast("Update ready. Restart from the gold bar.")


func _run_update() -> void:
	var ota := get_node_or_null("/root/Ota")
	if ota == null:
		return
	_tap()
	ota.install()


func _paint_ota() -> void:
	if dump_quiet:
		if ota_banner != null:
			ota_banner.visible = false
		if toast != null:
			toast.visible = false
		return
	var ota := get_node_or_null("/root/Ota")
	var text := "This copy can take game updates over the air."
	var restart := false
	var busy := false
	if ota != null:
		text = str(ota.status)
		restart = bool(ota.restart_needed)
		busy = bool(ota.downloading)
		if str(ota.notes) != "" and not restart and not busy:
			text = "%s\n%s" % [text, ota.notes]
	if update_label != null:
		update_label.text = text
	if update_button != null:
		if restart:
			update_button.text = "Restart now"
		elif busy:
			update_button.text = "Downloading…"
		else:
			update_button.text = "Check for update"
	if ota_banner != null:
		var show := screen != "splash" and (restart or busy)
		ota_banner.visible = show
		if ota_banner_label != null:
			ota_banner_label.text = text.replace("\n", " ")
		if ota_banner_button != null:
			ota_banner_button.text = "Restart" if restart else "Wait"
			ota_banner_button.disabled = not restart
		_layout_ota_banner()
		if live_layer != null and live_layer.visible:
			_layout_live(_view_size(), _safe_pad())
	_redraw_soon()


func _layout_ota_banner() -> void:
	if ota_banner == null or not ota_banner.visible:
		return
	var view := _view_size()
	var pad := _safe_pad()
	ota_banner.set_anchors_preset(Control.PRESET_TOP_LEFT)
	ota_banner.position = Vector2(18.0, pad.x + 6.0)
	# The words need their width first. Squeezed to nothing, they stack one
	# letter to a line and the banner swells over the whole page.
	if ota_banner_label != null:
		ota_banner_label.custom_minimum_size.x = maxf(120.0, view.x - 36.0 - 108.0 - 10.0 - 44.0)
		ota_banner_label.max_lines_visible = 3
	ota_banner.size = Vector2(view.x - 36.0, 64.0)


func _open_kit(next_kind: String) -> void:
	kind = next_kind
	kit_tab = "bowl"
	_show("customise")


func _open_setup(next_kind: String) -> void:
	kind = next_kind
	# Range is a hub tab, not a PLAY table.
	if rink == "range":
		rink = "lawn"
	if not _arena_open(play_arena):
		play_arena = _hold_rink_ident()
	_fill_rink_pick()
	_show("setup")


## Straight to the round board from the main menu.
func _open_board() -> void:
	rink = "crokinole"
	_open_setup("classic")


func _arena_open(ident: String) -> bool:
	if ident == "" or ident == "club":
		return true
	if profile == null:
		return false
	return bool(profile.owns_item("arena_%s" % ident))


func _play_wind_id() -> String:
	return ["random", "none", "medium", "high"][clampi(play_wind, 0, 3)]


func _play_rain_id() -> String:
	return ["random", "none", "fine", "heavy"][clampi(play_rain, 0, 3)]


func _play_weather_pack() -> Dictionary:
	if bool(ClubEconomy.arena_of(play_arena).get("indoor", false)):
		return WeatherScript.compose("none", "none").to_dict()
	return WeatherScript.compose(_play_wind_id(), _play_rain_id()).to_dict()


func _fill_rink_pick() -> void:
	if rink_pick == null:
		return
	rink_pick.set_block_signals(true)
	rink_pick.clear()
	for i in ClubEconomy.ARENAS.size():
		var row: Dictionary = ClubEconomy.ARENAS[i]
		var ident := str(row.get("id", "club"))
		rink_pick.add_item(str(row.get("name", ident)))
		rink_pick.set_item_metadata(i, ident)
		rink_pick.set_item_disabled(i, not _arena_open(ident))
		if ident == play_arena:
			rink_pick.select(i)
	rink_pick.set_block_signals(false)


func _open_lobby() -> void:
	_tap()
	rink = "lawn"
	kind = "classic"
	live_options = _lobby_options()
	_show("lobby")
	_ensure_live_net()
	_ask_for_notifications()


func _selected_players() -> int:
	return [2, 4, 6, 8][clampi(player_count_index, 0, 3)]


func _bowls_each_for(players: int) -> int:
	if players == 8:
		return 2
	if players == 6:
		return 3
	return 4


func _lobby_options() -> Dictionary:
	var points := 7
	var ends := 0
	if lobby_race == 0:
		ends = 1
		points = 0
	elif lobby_race == 1:
		ends = 4
		points = 0
	elif lobby_race == 3:
		points = 10
	elif lobby_race == 4:
		points = 21
	else:
		points = 7
	return {
		"guide": lobby_guide,
		"ditch": lobby_ditch,
		"race": lobby_race,
		"points": points,
		"ends": ends,
		"players": _selected_players(),
		"coop": coop_on and _selected_players() >= 4,
	}


func _live_rules_line() -> String:
	var ends := int(live_options.get("ends", 0))
	var points := int(live_options.get("points", 7))
	var players := int(live_options.get("players", 2))
	var bowls := _bowls_each_for(players)
	var people := "%d-up · %d bowls" % [players, bowls]
	if ends > 0:
		var end_text := "1 end" if ends == 1 else "%d ends" % ends
		return "%s  ·  %s  ·  30s a shot." % [end_text, people]
	return "First to %d  ·  %s  ·  30s a shot." % [maxi(points, 1), people]


func _sync_lobby() -> void:
	live_options = _lobby_options()
	lobby_guide_seg.set_current(lobby_guide)
	lobby_ditch_seg.set_current(0 if lobby_ditch else 1)
	lobby_match_seg.set_current(lobby_race)
	lobby_player_seg.set_current(player_count_index)
	lobby_coop_seg.set_current(1 if coop_on else 0)
	_show_row(lobby_rows, lobby_coop_seg, _selected_players() >= 4)
	if profile != null:
		lobby_you.get_node("Name").text = str(profile.player_name)
		lobby_you.get_node("Line").text = _you_rating_line()
	_layout_lobby(_view_size(), _safe_pad())
	_redraw_soon()


## A live ranked match is the first to this many.
const RANKED_POINTS := 5


func _quick_live() -> void:
	live_options = {
		"guide": 0,
		"ditch": true,
		"race": 2,
		"points": RANKED_POINTS,
		"ends": 0,
	}
	_launch_live()


func _layout_lobby(view: Vector2, pad: Vector2) -> void:
	if lobby_sheet == null:
		return
	var wide := view.x
	var x := 16.0
	var w := wide - 32.0
	_set_box(lobby_title, Vector2(70.0, pad.x + 4.0), Vector2(wide - 140.0, 44.0))
	_set_box(lobby_kit_btn, Vector2(wide - x - 108.0, pad.x + 4.0), Vector2(108.0, 44.0))
	var foot := view.y - pad.y - 8.0
	var btn_h := 54.0
	var half := (w - 10.0) * 0.5
	_set_box(lobby_play_btn, Vector2(x, foot - btn_h), Vector2(half, btn_h))
	_set_box(lobby_invite_btn, Vector2(x + half + 10.0, foot - btn_h), Vector2(half, btn_h))
	foot -= btn_h + 14.0
	var rows := _count_rows(lobby_rows)
	var row_h := clampf(view.y * 0.040, 38.0, 46.0)
	var sheet_h := 48.0 + float(rows) * (row_h + 8.0) + 16.0 + 58.0 + 10.0
	var sheet_y := foot - sheet_h
	_set_box(lobby_sheet, Vector2(x, sheet_y), Vector2(w, sheet_h))
	_set_box(lobby_sub, Vector2(x + 18.0, sheet_y + 10.0), Vector2(w - 36.0, 32.0))
	_lay_rows(lobby_rows, Vector2(x, sheet_y + 38.0), w, row_h, 8.0)
	_set_box(lobby_search_btn, Vector2(x + 10.0, sheet_y + sheet_h - 68.0), Vector2(w - 20.0, 58.0))
	var quick_h := clampf(view.y * 0.082, 80.0, 98.0)
	var quick_y := sheet_y - 14.0 - quick_h
	_set_box(lobby_quick, Vector2(x, quick_y), Vector2(w, quick_h))
	_set_box(lobby_quick_score, Vector2(24.0, quick_h * 0.5 - 35.0), Vector2(w - 110.0, 42.0))
	_set_box(lobby_quick_body, Vector2(25.0, quick_h * 0.5 + 9.0), Vector2(w - 100.0, 20.0))
	_set_box(lobby_quick_go, Vector2(w - 66.0, quick_h * 0.5 - 21.0), Vector2(42.0, 42.0))
	var name_y := quick_y - 64.0
	_set_box(lobby_you, Vector2(x + 6.0, name_y), Vector2(w * 0.48, 52.0))
	_set_box(lobby_them, Vector2(x + w * 0.52 - 6.0, name_y), Vector2(w * 0.48, 52.0))
	if screen == "lobby" and stage != null and not live_layer.visible:
		var top := pad.x + 56.0
		stage.frame_at((top + (name_y - top) * 0.64) / view.y)


func _layout_invite(view: Vector2, _pad: Vector2) -> void:
	if invite_layer == null or not invite_layer.visible:
		return
	var panel := invite_layer.get_node_or_null("Panel") as Control
	if panel == null:
		return
	panel.position = Vector2((view.x - panel.size.x) * 0.5, maxf(180.0, (view.y - panel.size.y) * 0.42))


func _lobby_search() -> void:
	live_options = _lobby_options()
	live_options["players"] = 2
	live_options["coop"] = false
	_launch_live()


func _lobby_play_now() -> void:
	live_options = _lobby_options()
	_open_live_board("Finding you a club player.", false)
	var rival: Dictionary = LiveFaces.random_rival()
	_lock_live_rival(false, str(rival["name"]), rival, true)


func _sync_setup() -> void:
	if title_label == null:
		return
	var classic := kind == "classic"
	var lawn := rink == "lawn"
	var players := _selected_players()
	var open := _arena_open(view_arena)
	title_label.text = "Play" if classic else "2 V 2"
	if lawn:
		var row: Dictionary = ClubEconomy.arena_of(view_arena)
		rink_title.text = str(row.get("name", "Club green"))
		rink_kicker.text = "Rink" if open else "Locked  ·  %d gold or %d diamonds" % [int(row.get("gold", 0)), int(row.get("diamonds", 0))]
		sub_label.text = str(row.get("blurb", ""))
	else:
		rink_kicker.text = "The round board"
		rink_title.text = "Crock & Hole"
		sub_label.text = "Flick for the hole. Four rounds make a game."
	if not classic:
		big_play.text = "Play local"
		sub_label.text = "Two teams. Pass the phone each shot."
	elif lawn and not open:
		big_play.text = "Unlock in the shop"
	elif coop_on and players >= 4:
		big_play.text = "Play co-op"
		sub_label.text = "You and %s. Pass the phone. %d bowls each." % [["a partner", "two partners", "three partners"][players / 2 - 2], _bowls_each_for(players)]
	elif lawn and players == 4:
		big_play.text = "Play pairs"
	elif lawn and players == 6:
		big_play.text = "Play triples"
	elif lawn and players == 8:
		big_play.text = "Play fours"
	else:
		big_play.text = "Play versus AI"
	friend_button.visible = classic
	var match_captions := PackedStringArray(["1 end", "4 ends", "To 10", "To 21"])
	if not lawn:
		match_captions = PackedStringArray(["4 rounds"])
		race = 0
	match_seg.set_names(match_captions)
	race = mini(race, match_captions.size() - 1)
	table_seg.set_current(0 if lawn else 1)
	match_seg.set_current(race)
	skill_seg.set_current(difficulty)
	player_seg.set_current(player_count_index)
	coop_seg.set_current(1 if coop_on else 0)
	guide_seg.set_current(guide)
	ditch_seg.set_current(0 if ditch_on else 1)
	wind_seg.set_current(play_wind)
	rain_seg.set_current(play_rain)
	customize_button.visible = lawn
	rink_prev.visible = lawn
	rink_next.visible = lawn
	var weather := lawn and not bool(ClubEconomy.arena_of(view_arena).get("indoor", false))
	_show_row(setup_rows, player_seg, lawn)
	_show_row(setup_rows, coop_seg, lawn and classic and players >= 4)
	_show_row(setup_rows, skill_seg, classic)
	_show_row(setup_rows, guide_seg, lawn)
	_show_row(setup_rows, ditch_seg, lawn)
	_show_row(setup_rows, wind_seg, weather)
	_show_row(setup_rows, rain_seg, weather)
	_wet_stage()
	_layout_setup(_view_size(), _safe_pad())
	_redraw_soon()


func _layout_setup(view: Vector2, pad: Vector2) -> void:
	if title_label == null or setup_sheet == null:
		return
	var wide := view.x
	var x := 16.0
	var w := wide - 32.0
	_set_box(title_label, Vector2(130.0, pad.x + 4.0), Vector2(wide - 260.0, 44.0))
	_set_box(customize_button, Vector2(wide - x - 108.0, pad.x + 4.0), Vector2(108.0, 44.0))
	var foot := view.y - pad.y - 8.0
	var friend_h := 50.0
	var play_h := clampf(view.y * 0.062, 60.0, 76.0)
	if friend_button.visible:
		_set_box(friend_button, Vector2(x, foot - friend_h), Vector2(w, friend_h))
		foot -= friend_h + 10.0
	_set_box(big_play, Vector2(x, foot - play_h), Vector2(w, play_h))
	foot -= play_h + 12.0
	var rows := _count_rows(setup_rows)
	var room := foot - (pad.x + 56.0) - 190.0
	var row_h := clampf(room / float(maxi(rows, 1)) - 8.0, 36.0, 46.0)
	var gap := 8.0
	var sheet_h := float(rows) * (row_h + gap) - gap + 24.0
	var sheet_y := foot - sheet_h
	_set_box(setup_sheet, Vector2(x, sheet_y), Vector2(w, sheet_h))
	_lay_rows(setup_rows, Vector2(x, sheet_y), w, row_h, gap)
	_set_box(table_seg, Vector2(x, sheet_y - 56.0), Vector2(w, 46.0))
	var name_y := sheet_y - 56.0 - 116.0
	_set_box(rink_kicker, Vector2(x, name_y), Vector2(w, 18.0))
	if screen == "setup" and stage != null:
		var top := pad.x + 56.0
		stage.frame_at((top + (name_y - top) * (0.62 if rink == "lawn" else 0.52)) / view.y)
	_set_box(rink_title, Vector2(64.0, name_y + 18.0), Vector2(wide - 128.0, 48.0))
	rink_title.add_theme_font_size_override("font_size", 28 if rink_title.text.length() > 15 else 36)
	_set_box(sub_label, Vector2(56.0, name_y + 68.0), Vector2(wide - 112.0, 38.0))
	_set_box(rink_prev, Vector2(x, name_y + 18.0), Vector2(48.0, 48.0))
	_set_box(rink_next, Vector2(wide - x - 48.0, name_y + 18.0), Vector2(48.0, 48.0))


func _open_choices(options: PackedStringArray, current: int, pick: Callable, title: String = "Are you sure?", more: Dictionary = {}) -> void:
	choice_pick = pick
	for child in choice_box.get_children():
		child.queue_free()
	for i in options.size():
		var option := _row_button(options[i], _pick_choice.bind(i))
		if i == current:
			_paint_button(option, Ui.LIT, Ui.LIT_RIM, CREAM, 16, 18)
		choice_box.add_child(option)
	var asked := {"words": Array(options), "current": current, "title": title}
	asked.merge(more)
	covers["ask"].open("ask", asked)
	choice_layer.visible = true


func _pick_choice(index: int) -> void:
	choice_layer.visible = false
	if choice_pick.is_valid():
		choice_pick.call(index)


func _show_online(channel: String) -> void:
	online_channel = channel
	if channel == "ranked":
		online_title.text = "Online ranked"
		online_body.text = "Ranked rooms need a club server. Play this setup on this device and a win still lands on your record."
	else:
		online_title.text = "Online casual"
		online_body.text = "Casual matchmaking needs a club server. This device can play the same Crokinmode or long rink now."
	online_layer.visible = true


func _launch_solo() -> void:
	_tap()
	_emit_play({
		"rink": "lawn",
		"solo": true,
		"distance": false,
		"back": "home",
		"opponent": "local",
		"match_index": 0,
		"ditch": true,
		"goal": "solo",
		"challenge": "",
		"difficulty": 0,
		"level": 0,
		"target": 100,
	})


## Three goes a day are free. After that, ask before taking any gold.
func _with_go(game: String, go: Callable) -> void:
	_tap()
	var price: int = profile.go_price(game)
	if price == 0:
		go.call()
		return
	if profile.gold() < price:
		_open_choices(PackedStringArray(["Play a match", "Not now"]), 0, func(index: int) -> void:
			if index == 0:
				_open_play()
		, "Out of goes", {"note": "Another go is %d gold and you have %d. Win more in a match, or come back tomorrow." % [price, profile.gold()]})
		return
	_open_choices(PackedStringArray(["Play for %d gold" % price, "Not now"]), 0, func(index: int) -> void:
		if index == 0:
			go.call()
	, "Another go?", {"note": "You have used today's %d free goes. Three more come back tomorrow. Matches are always free." % ClubEconomy.FREE_GOES})


func _launch_range(back: String = "home") -> void:
	_with_go("range", _play_range.bind(back))


func _launch_pins() -> void:
	_with_go("pins", _emit_play.bind({"rink": "pins", "back": "games"}))


func _play_range(back: String = "home") -> void:
	_emit_play({
		"rink": "range",
		"back": back,
		"opponent": "local",
		"match_index": 0,
		"ditch": false,
		"goal": "range",
		"challenge": "",
		"difficulty": 0,
		"level": 0,
		"target": 100,
	})


func _launch_drive() -> void:
	_launch_live()


func _launch_crazy() -> void:
	_with_go("crazy", _emit_play.bind({"rink": "crazy", "back": "holes"}))


## One hole from the picker. Always free, and it pays nothing.
func _play_hole(index: int) -> void:
	_tap()
	_emit_play({"rink": "crazy", "only": index, "back": "holes"})


func _launch_live() -> void:
	if profile != null and profile.needs_username():
		_open_identity_sheet(true)
		_toast("Pick your unique nickname first.")
		return
	_tap()
	_open_live_board("", true)
	_ensure_live_net()
	var me: String = str(profile.player_name) if profile != null else "Flicker"
	var device: String = str(profile.device_id()) if profile != null else ""
	live_net.start_search(me, room_code, device)


func _open_live_board(line: String, hunt: bool) -> int:
	live_mode = "open"
	live_table_code = room_code
	live_token += 1
	live_found_live = false
	live_found_name = ""
	live_hosting = true
	live_searching = hunt
	live_spin_phase = "spin"
	live_clock = 0.0
	live_warm_best = -1.0
	live_auto = true
	live_club_note = ""
	_paint_player_face()
	live_title.text = "Finding a match"
	live_body.text = _live_rules_line()
	live_rival_tag.text = "Warm up  ·  pull back on your bowl and let go"
	live_hold_vs.visible = false
	live_layer.visible = true
	if hunt:
		live_keep_button.text = "Keep looking"
		live_log[0].say("run", "Reaching the club")
		live_log[1].say("wait", "Signing in")
		live_log[2].say("wait", "Looking for a live player")
		live_log[3].say("wait", "Club player on standby")
		live_ask.cancel_request()
		live_ask.request("https://bowl-roll-club.fly.dev/health")
	else:
		live_rival_tag.text = line
	live_reached = false
	live_part = 0.0
	live_left = LIVE_OFFLINE_WAIT
	_paint_live_stage()
	match_layer.open("search")
	_ask_for_notifications()
	return live_token


func _play_club_ai() -> void:
	if live_mode != "open" or live_found_live:
		return
	if live_spin_phase == "land" or live_spin_phase == "locked":
		return
	var rival: Dictionary = LiveFaces.random_rival()
	_lock_live_rival(false, str(rival["name"]), rival, true)


func _on_live_pulse(_code: String) -> void:
	pass


func _on_live_found(hosting: bool, peer_name: String) -> void:
	var shown := peer_name.strip_edges()
	if shown == "" or shown == "Friend" or shown == "Opponent":
		if live_found_name != "":
			shown = live_found_name
	if shown == "":
		shown = "Live player"
	if live_mode == "host" or live_mode == "join":
		if not live_searching:
			return
		live_hosting = hosting
		live_found_live = true
		live_found_name = shown
		# The host sets the rules. Both phones have to play the same match.
		if not hosting and not live_net.table_options.is_empty():
			live_options = live_net.table_options.duplicate()
		if live_body != null:
			live_body.text = "%s stepped up. Opening the green.\n%s" % [shown, _live_rules_line()]
		_paint_friend_hold()
		_lock_live_rival(true, shown, {}, true)
		return
	if live_mode != "open":
		return
	if live_spin_phase == "locked":
		return
	if not live_searching and live_spin_phase != "spin" and live_spin_phase != "land":
		return
	if live_found_live and live_spin_phase == "land":
		return
	live_hosting = hosting
	live_found_live = true
	# Both phones have to stop at the same score. Somebody on an older game
	# still plays to 7, so the club says which it is.
	live_options["points"] = int(live_net.table_options.get("points", 7))
	_lock_live_rival(true, shown, {}, true)


func _lock_live_rival(is_live: bool, rival_name: String, rival: Dictionary, start_match: bool = true) -> void:
	live_token += 1
	var token := live_token
	live_searching = false
	live_found_live = is_live
	live_found_name = rival_name
	if not is_live:
		live_peer_rating = ClubRating.ai_rating(int(rival.get("skill", 1)))
		live_peer_games = 1
	elif live_net != null:
		live_peer_rating = live_net.peer_rating if live_net.peer_rating > 0 else ClubRating.START
		live_peer_games = live_net.peer_games
	if live_net != null:
		if is_live:
			live_net.stop_search()
		else:
			live_net.close_table()
	var friend_hold := live_mode == "host" or live_mode == "join"
	var skill: int = int(rival.get("skill", 1))
	var fill: Color = BLUE if is_live else LiveFaces.color_at(int(rival.get("color", 0)))
	var tag := "Live player" if is_live else "Club player  ·  %s" % ["Easy", "Medium", "Hard"][clampi(skill, 0, 2)]
	live_layer.visible = true
	if friend_hold:
		live_body.text = "%s stepped up. Opening the green.\n%s" % [rival_name, _live_rules_line()]
		_paint_friend_hold()
		_layout_live(_view_size(), _safe_pad())
		_slam_versus(fill, _initial_of(rival_name), rival_name, "They're in")
		if not start_match:
			return
		await get_tree().create_timer(0.9).timeout
		if token == live_token:
			_start_live_table(is_live, rival_name, skill)
		return
	# Found somebody. They roll in, the names land, and out you both go.
	# The whole walk-on lasts the same on both phones.
	live_spin_phase = "land"
	var walk := {
		"name": rival_name,
		"bowl": PremiumKit.bowl_id("", rival_name),
		"rating": live_peer_rating,
		"live": is_live,
		"line": "" if is_live else ["Easy", "Medium", "Hard"][clampi(skill, 0, 2)],
	}
	match_layer.land(walk, 1.05)
	stage.warm_up(false)
	stage.set_rival_color(fill)
	stage.go("versus")
	stage.roll_in()
	live_title.text = "Match found" if is_live else "Club player"
	live_body.text = _live_rules_line() if is_live else "Nobody live was free, so %s is stepping in." % rival_name
	live_rival_tag.text = ""
	live_hold_vs.visible = false
	live_them_name.text = ""
	live_them_rating.text = ""
	live_them_letter.text = ""
	live_them_chip.modulate.a = 0.0
	_layout_live(_view_size(), _safe_pad())
	live_you_chip.modulate.a = 0.0
	create_tween().tween_property(live_you_chip, "modulate:a", 1.0, 0.4)
	await get_tree().create_timer(1.15).timeout
	if token != live_token:
		return
	live_spin_phase = "locked"
	_fill_live_card()
	_layout_live(_view_size(), _safe_pad())
	match_layer.meet(walk)
	_slam_versus(fill, str(rival.get("mark", _initial_of(rival_name))), rival_name, tag)
	if not start_match:
		return
	await get_tree().create_timer(1.1).timeout
	for count in ["3", "2", "1"]:
		if token != live_token:
			return
		match_layer.count(count)
		live_hold_vs.text = count
		live_hold_vs.scale = Vector2(1.9, 1.9)
		create_tween().tween_property(live_hold_vs, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_tap()
		await get_tree().create_timer(0.75).timeout
	if token != live_token:
		return
	_start_live_table(is_live, rival_name, skill)


func _start_live_table(is_live: bool, rival_name: String, skill: int) -> void:
	if live_net != null:
		live_net.stop_search()
	if live_layer != null:
		live_layer.visible = false
	live_searching = false
	_reset_live_spin()
	var opt := live_options
	var ends := int(opt.get("ends", 0))
	var points := int(opt.get("points", 7))
	var mode := "random"
	if profile != null:
		mode = str(profile.season().get("mode", "random"))
	var packed: Dictionary
	var table := ""
	if live_net != null:
		table = str(live_net.code)
	if is_live and table != "":
		# Same table, same weather. Each phone simulates the roll.
		packed = WeatherScript.roll_for_table("random", table).to_dict()
		mode = "random"
	else:
		packed = WeatherScript.roll(mode).to_dict()
	_emit_play({
		"rink": "lawn",
		"live": true,
		"live_host": live_hosting,
		"solo": false,
		"distance": false,
		"back": "home",
		"opponent": "live" if is_live else "ai",
		"rival": rival_name,
		"match_index": 0 if ends == 1 else 1,
		"live_points": points,
		"live_ends": ends,
		"ditch": bool(opt.get("ditch", true)),
		"goal": "",
		"challenge": "",
		"difficulty": skill if not is_live else 1,
		"level": 0,
		"target": points if points > 0 else 7,
		"guide": int(opt.get("guide", guide)),
		"players": 2 if is_live else int(opt.get("players", 2)),
		"coop": bool(opt.get("coop", false)) and not is_live,
		"weather_mode": mode,
		"weather": packed,
	})


func _cancel_live_search() -> void:
	live_token += 1
	live_searching = false
	_reset_live_spin()
	if live_net != null:
		live_net.close_table()
	if live_layer != null:
		live_layer.visible = false


func _face_chip(size: Vector2, fill: Color, mark: String) -> Panel:
	var chip := Panel.new()
	chip.custom_minimum_size = size
	chip.size = size
	chip.clip_children = Control.CLIP_CHILDREN_AND_DRAW
	chip.add_theme_stylebox_override("panel", Ui.box(fill, Color(1, 1, 1, 0.8), 2, int(size.x * 0.5), 0))
	var photo := TextureRect.new()
	photo.name = "Photo"
	photo.set_anchors_preset(Control.PRESET_FULL_RECT)
	photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	photo.visible = false
	chip.add_child(photo)
	var letter := _label(mark, 22, LiveFaces.ink_for(fill), title_font)
	letter.name = "Mark"
	letter.set_anchors_preset(Control.PRESET_FULL_RECT)
	letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	chip.add_child(letter)
	return chip


## What you are about to play, dealt up under the two names.
func _fill_live_card() -> void:
	for child in live_card.get_children():
		live_card.remove_child(child)
		child.queue_free()
	var ends := int(live_options.get("ends", 0))
	var race_text := "%d end%s" % [ends, "" if ends == 1 else "s"] if ends > 0 else "To %d" % int(live_options.get("points", 7))
	var facts := [
		["Match", race_text],
		["Bowls", "%d each" % _bowls_each_for(int(live_options.get("players", 2)))],
		["Shot", "30 sec"],
		["Ditch", "On" if bool(live_options.get("ditch", true)) else "Off"],
	]
	var wide := (_view_size().x - 32.0) / float(facts.size())
	var rise := create_tween().set_parallel(true)
	for i in facts.size():
		var cell := Control.new()
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.size = Vector2(wide, 128.0)
		live_card.add_child(cell)
		var head := _label(str(facts[i][0]), 12, MUTED, bold_font)
		head.position = Vector2(0.0, 32.0)
		head.size = Vector2(wide, 18.0)
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(head)
		var fact := _label(str(facts[i][1]), 26, CREAM, display_font)
		fact.position = Vector2(0.0, 52.0)
		fact.size = Vector2(wide, 40.0)
		fact.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(fact)
		cell.position = Vector2(wide * float(i), 26.0)
		cell.modulate.a = 0.0
		var wait := 0.10 + 0.09 * float(i)
		rise.tween_property(cell, "position:y", 0.0, 0.34).set_delay(wait).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		rise.tween_property(cell, "modulate:a", 1.0, 0.22).set_delay(wait)


func _paint_live_stage() -> void:
	live_copy_button.visible = live_mode == "host"
	if live_copy_button.visible:
		live_copy_button.text = "Share table code"
	_layout_live(_view_size(), _safe_pad())


func _reset_live_spin() -> void:
	live_spin_phase = "idle"


func _initial_of(value: String) -> String:
	var trimmed := value.strip_edges()
	if trimmed == "":
		return "B"
	return trimmed.substr(0, 1).to_upper()


func _build_face_layer() -> void:
	face_layer = Control.new()
	face_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	face_layer.visible = false
	root.add_child(face_layer)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.05, 0.12, 0.82)
	dim.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			face_layer.visible = false
	)
	face_layer.add_child(dim)
	var panel := Panel.new()
	panel.position = Vector2(24, 160)
	panel.size = Vector2(492, 620)
	panel.add_theme_stylebox_override("panel", _chrome(Color(0.07, 0.12, 0.30, 0.97), GOLD, 2, 22, 16, 1.8, Color(0.08, 0.16, 0.55, 0.42)))
	face_layer.add_child(panel)
	var heading := _label("Change picture", 28, GOLD, title_font)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.position = Vector2(16, 16)
	heading.size = Vector2(460, 36)
	panel.add_child(heading)
	var note := _label("Club colours, or a photo from this device.", 14, MUTED, body_font)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.position = Vector2(20, 56)
	note.size = Vector2(452, 24)
	panel.add_child(note)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.position = Vector2(28, 96)
	grid.size = Vector2(436, 236)
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	panel.add_child(grid)
	for i in LiveFaces.FACE_COLORS.size():
		var fill: Color = LiveFaces.color_at(i)
		var chip := Button.new()
		chip.custom_minimum_size = Vector2(100, 100)
		chip.text = _initial()
		chip.add_theme_font_override("font", title_font)
		chip.add_theme_font_size_override("font_size", 28)
		chip.add_theme_color_override("font_color", LiveFaces.ink_for(fill))
		_paint_button(chip, fill, GOLD, LiveFaces.ink_for(fill), 50, 0, 2)
		chip.pressed.connect(_pick_face.bind(i))
		grid.add_child(chip)
	var photo_btn := _primary("Use a photo", _pick_face_photo)
	photo_btn.position = Vector2(20, 360)
	photo_btn.size = Vector2(452, 64)
	panel.add_child(photo_btn)
	var back := _row_button("Back", func() -> void:
		face_layer.visible = false
	)
	back.position = Vector2(20, 440)
	back.size = Vector2(452, 56)
	panel.add_child(back)


func _build_identity_layer() -> void:
	identity_layer = Control.new()
	identity_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	identity_layer.visible = false
	identity_layer.z_index = 110
	identity_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(identity_layer)
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.03, 0.08, 0.28)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	identity_layer.add_child(dim)
	var logo := _mark_rect()
	logo.name = "Logo"
	identity_layer.add_child(logo)
	var bowl_l := Ui.Orb.new(RED, 0.35)
	bowl_l.name = "BowlL"
	identity_layer.add_child(bowl_l)
	var bowl_r := Ui.Orb.new(BLUE, -0.35)
	bowl_r.name = "BowlR"
	identity_layer.add_child(bowl_r)
	identity_heading = _label("Welcome to the club", 38, CREAM, display_font)
	identity_heading.name = "Heading"
	identity_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	identity_layer.add_child(identity_heading)
	identity_note = _label("This is it. Your name on the green.", 22, CREAM, body_font)
	identity_note.name = "Note"
	identity_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	identity_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	identity_layer.add_child(identity_note)
	var avatar := Panel.new()
	avatar.name = "Avatar"
	avatar.clip_children = Control.CLIP_CHILDREN_AND_DRAW
	avatar.add_theme_stylebox_override("panel", _chrome(GOLD, Color("#FFE9A0"), 3, 84, 0, 2.0, Color(0.96, 0.72, 0.12, 0.55)))
	identity_letter = _label("?", 56, INK, title_font)
	identity_letter.set_anchors_preset(Control.PRESET_FULL_RECT)
	identity_letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	identity_letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	avatar.add_child(identity_letter)
	identity_photo = TextureRect.new()
	identity_photo.set_anchors_preset(Control.PRESET_FULL_RECT)
	identity_photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	identity_photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	identity_photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	identity_photo.visible = false
	avatar.add_child(identity_photo)
	identity_layer.add_child(avatar)
	identity_edit = LineEdit.new()
	identity_edit.name = "Name"
	identity_edit.placeholder_text = "Your unique nickname"
	identity_edit.max_length = 16
	identity_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_edit(identity_edit)
	identity_edit.add_theme_font_override("font", title_font)
	identity_edit.add_theme_font_size_override("font_size", 26)
	identity_edit.text_submitted.connect(func(_value: String) -> void: _submit_identity_name())
	identity_edit.text_changed.connect(func(_value: String) -> void: _paint_identity_face())
	identity_layer.add_child(identity_edit)
	var photo_btn := _button("Add a photo", 18)
	photo_btn.name = "Photo"
	_paint_button(photo_btn, Color(0.08, 0.12, 0.28, 0.86), GOLD, CREAM, 18, 12, 2)
	photo_btn.pressed.connect(_pick_face_photo)
	identity_layer.add_child(photo_btn)
	var save_btn := _button("Enter the club", 22)
	save_btn.name = "Save"
	save_btn.set_meta("cta", true)
	save_btn.add_theme_font_override("font", display_font)
	_paint_button(save_btn, GOLD, Color("#FFE9A0"), INK, 22, 0, 2)
	save_btn.pressed.connect(_submit_identity_name)
	identity_layer.add_child(save_btn)
	var later := _button("Not now", 16)
	later.name = "Later"
	_paint_button(later, Color(0, 0, 0, 0), Color(0, 0, 0, 0), MUTED, 16, 0)
	later.pressed.connect(_skip_identity)
	identity_layer.add_child(later)
	var kicker := _label("Pick the table. Then bowl.", 18, MUTED, body_font)
	kicker.name = "Kicker"
	kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	identity_layer.add_child(kicker)


func _layout_identity(view: Vector2, pad: Vector2) -> void:
	if identity_layer == null or not identity_layer.visible:
		return
	var wide := view.x
	var extra := maxf(0.0, view.y - 960.0)
	var logo := identity_layer.get_node_or_null("Logo") as Control
	var bowl_l := identity_layer.get_node_or_null("BowlL") as Control
	var bowl_r := identity_layer.get_node_or_null("BowlR") as Control
	var avatar := identity_layer.get_node_or_null("Avatar") as Control
	var photo := identity_layer.get_node_or_null("Photo") as Control
	var save := identity_layer.get_node_or_null("Save") as Control
	var later := identity_layer.get_node_or_null("Later") as Control
	var logo_h := clampf(200.0 + extra * 0.16, 188.0, 248.0)
	var y := pad.x + 4.0
	if logo != null:
		logo.position = Vector2(20.0, y)
		logo.size = Vector2(wide - 40.0, logo_h)
	y += logo_h + 2.0
	if identity_heading != null:
		identity_heading.position = Vector2(16.0, y)
		identity_heading.size = Vector2(wide - 32.0, 46.0)
		identity_heading.add_theme_font_size_override("font_size", 34 if extra < 80.0 else 40)
	y += 48.0
	if identity_note != null:
		identity_note.position = Vector2(28.0, y)
		identity_note.size = Vector2(wide - 56.0, 48.0)
		identity_note.add_theme_font_size_override("font_size", 20)
	y += 52.0
	var face_d := clampf(156.0 + extra * 0.1, 148.0, 188.0)
	if avatar != null:
		avatar.position = Vector2((wide - face_d) * 0.5, y)
		avatar.size = Vector2(face_d, face_d)
		avatar.add_theme_stylebox_override("panel", _chrome(GOLD, Color("#FFE9A0"), 3, int(round(face_d * 0.5)), 0, 2.0, Color(0.96, 0.72, 0.12, 0.55)))
	if identity_letter != null:
		identity_letter.add_theme_font_size_override("font_size", int(round(face_d * 0.38)))
	var bowl_d := clampf(86.0 + extra * 0.05, 80.0, 108.0)
	if bowl_l != null:
		bowl_l.position = Vector2(10.0, y + (face_d - bowl_d) * 0.62)
		bowl_l.size = Vector2(bowl_d, bowl_d)
	if bowl_r != null:
		bowl_r.position = Vector2(wide - 10.0 - bowl_d, y + (face_d - bowl_d) * 0.62)
		bowl_r.size = Vector2(bowl_d, bowl_d)
	y += face_d + 16.0
	if identity_edit != null:
		identity_edit.position = Vector2(28.0, y)
		identity_edit.size = Vector2(wide - 56.0, 64.0)
	y += 80.0
	var floor := view.y - pad.y - 16.0
	var later_h := 44.0 if later != null and later.visible else 0.0
	var kicker := identity_layer.get_node_or_null("Kicker") as Control
	var kicker_h := 28.0
	var save_h := 68.0
	var photo_h := 56.0
	var photo_y := y
	var save_y := photo_y + photo_h + 12.0
	var limit := floor - kicker_h - 8.0 - later_h
	if save_y + save_h > limit:
		var shift := (save_y + save_h) - limit
		photo_y -= shift
		save_y -= shift
	if photo != null:
		photo.position = Vector2(28.0, photo_y)
		photo.size = Vector2(wide - 56.0, photo_h)
	if save != null:
		save.position = Vector2(28.0, save_y)
		save.size = Vector2(wide - 56.0, save_h)
	if later != null:
		later.position = Vector2(28.0, floor - later_h)
		later.size = Vector2(wide - 56.0, later_h)
	if kicker != null:
		kicker.position = Vector2(24.0, floor - later_h - kicker_h)
		kicker.size = Vector2(wide - 48.0, kicker_h)


func _enter_hub() -> void:
	_show("home")
	if dump_quiet:
		return
	if profile != null and profile.needs_username():
		_open_identity_sheet(true)


func _open_identity_sheet(first_time: bool = false) -> void:
	_tap()
	identity_first = first_time
	if identity_layer == null:
		return
	if identity_edit != null and profile != null:
		var shown: String = str(profile.player_name).strip_edges()
		identity_edit.text = "" if shown.to_lower() == "flicker" else shown
	if identity_heading != null:
		identity_heading.text = "Welcome to the club" if first_time else "Your name on the green"
	if identity_note != null:
		if first_time:
			identity_note.text = "This is it. Your name on the green. Friends search this."
		else:
			identity_note.text = "Change the unique nickname friends search."
	var save := identity_layer.get_node_or_null("Save") as Button
	if save != null:
		save.text = "Enter the club" if first_time else "Save name"
	var later := identity_layer.get_node_or_null("Later") as Control
	if later != null:
		later.visible = not first_time
	_paint_identity_face()
	if covers.has("welcome"):
		covers["welcome"].rebuild()
	identity_layer.visible = true
	_sync_welcome_cover()
	_layout_identity(_view_size(), _safe_pad())


func _paint_identity_face() -> void:
	if profile == null:
		return
	var photo: Texture2D = LiveFaces.load_photo() if profile.face_photo else null
	if identity_letter != null:
		var shown: String = identity_edit.text.strip_edges() if identity_edit != null else str(profile.player_name)
		if shown == "":
			shown = "?"
		identity_letter.text = shown.substr(0, 1).to_upper()
		identity_letter.visible = photo == null
	if covers.has("welcome"):
		covers["welcome"].letter()
	if identity_photo != null:
		identity_photo.texture = photo
		identity_photo.visible = photo != null


func _skip_identity() -> void:
	if identity_first:
		return
	if identity_layer != null:
		identity_layer.visible = false
	_sync_welcome_cover()


func _welcome_cover_on() -> bool:
	return (identity_layer != null and identity_layer.visible) \
		or (photo_gallery != null and photo_gallery.visible) \
		or (photo_crop != null and photo_crop.visible)


func _sync_welcome_cover() -> void:
	var cover := _welcome_cover_on()
	if nav != null:
		nav.visible = not cover
	for key in pages:
		var page := pages[key] as Control
		if page == null:
			continue
		page.visible = (not cover) and key == screen
	if backdrop != null:
		backdrop.visible = true


func _submit_identity_name() -> void:
	var typed := ""
	if identity_edit != null:
		typed = identity_edit.text.strip_edges()
	_request_unique_name(typed)


func _commit_name_from_gear() -> void:
	if name_edit == null:
		return
	_request_unique_name(name_edit.text.strip_edges())


func _commit_name(value: String) -> void:
	_request_unique_name(value)


func _request_unique_name(value: String) -> void:
	if profile == null:
		return
	var ident: String = str(profile.clean_name(value))
	if ident.length() < 2:
		_toast("Pick a name at least two letters long.")
		return
	identity_pending = ident
	_ensure_live_net()
	if live_net != null:
		live_net.check_name(ident, profile.device_id())
	_toast("Checking %s in the club…" % ident)


func _on_name_free(who: String) -> void:
	if profile == null:
		return
	var ident: String = who if who != "" else identity_pending
	if ident == "":
		return
	var err: String = profile.claim_name(ident)
	if err != "":
		_toast(err)
		return
	identity_pending = ""
	if live_net != null:
		live_net.sign_in(profile.player_name, profile.device_id())
		_push_face_to_club()
	if identity_layer != null:
		identity_layer.visible = false
	_sync_welcome_cover()
	_sync_identity()
	_toast("%s is yours." % profile.player_name)


func _push_face_to_club() -> void:
	if live_net == null or profile == null or not profile.face_photo:
		return
	if not FileAccess.file_exists(LiveFaces.photo_path()):
		return
	var bytes := FileAccess.get_file_as_bytes(LiveFaces.photo_path())
	if bytes.is_empty() or bytes.size() > 220000:
		return
	live_net.send_face(Marshalls.raw_to_base64(bytes))


func _open_face_sheet() -> void:
	_tap()
	if face_layer == null:
		return
	_paint_face_sheet()
	covers["face"].open("face")
	face_layer.visible = true


func _paint_face_sheet() -> void:
	if face_layer == null:
		return
	var panel := face_layer.get_child(1) as Panel
	if panel == null:
		return
	var grid: GridContainer = null
	for child in panel.get_children():
		if child is GridContainer:
			grid = child
			break
	if grid == null:
		return
	for i in grid.get_child_count():
		var chip := grid.get_child(i) as Button
		if chip == null:
			continue
		chip.text = _initial()
		var selected: bool = profile != null and int(profile.face_id) == i and not bool(profile.face_photo)
		chip.add_theme_stylebox_override("normal", _flat(LiveFaces.color_at(i), GOLD if selected else Color("#FFE9A0"), 3 if selected else 2, 50, 0))


func _pick_face(index: int) -> void:
	if profile == null:
		return
	profile.face_id = clampi(index, 0, 7)
	profile.face_photo = false
	profile.save_profile()
	if face_layer != null:
		face_layer.visible = false
	_sync_identity()


func _pick_face_photo() -> void:
	_pick_photo("face")


func _paint_player_face() -> void:
	if profile == null:
		return
	_paint_nav(screen)
	var fill: Color = profile.face_color()
	var ink: Color = LiveFaces.ink_for(fill)
	var photo: Texture2D = null
	if profile.face_photo:
		photo = LiveFaces.load_photo()
	if home_avatar != null:
		home_avatar.add_theme_stylebox_override("panel", _flat(fill, Color(1, 1, 1, 0.8), 2, 21, 0))
	if home_letter != null:
		home_letter.add_theme_color_override("font_color", ink)
		home_letter.visible = photo == null
	if home_face != null:
		home_face.texture = photo
		home_face.visible = photo != null
	if profile_avatar != null:
		profile_avatar.add_theme_stylebox_override("panel", _flat(fill, Color("#FFE9A0"), 2, 48, 0))
	if profile_letter != null:
		profile_letter.add_theme_color_override("font_color", ink)
		profile_letter.visible = photo == null
	if profile_face != null:
		profile_face.texture = photo
		profile_face.visible = photo != null
	if settings_hero_letter != null:
		settings_hero_letter.add_theme_color_override("font_color", ink)
		settings_hero_letter.visible = photo == null
		settings_hero_letter.text = _initial()
	if settings_hero_face != null:
		settings_hero_face.texture = photo
		settings_hero_face.visible = photo != null
	if live_you_letter != null:
		var chip := live_you_letter.get_parent() as Panel
		if chip != null:
			var rad := int(chip.size.x * 0.5)
			chip.add_theme_stylebox_override("panel", _flat(fill, Color(1, 1, 1, 0.8), 2, rad, 0))
		live_you_letter.text = _initial()
		live_you_letter.add_theme_color_override("font_color", ink)
		live_you_letter.visible = photo == null
	if live_you_photo != null:
		live_you_photo.texture = photo
		live_you_photo.visible = photo != null
	if live_you_name != null:
		live_you_name.text = profile.player_name


func _tap() -> void:
	if feel != null:
		feel.tap()


func _emit_play(setup: Dictionary) -> void:
	# Paint the acknowledgement before the rink is built, so the press
	# does not look like it missed while the green loads.
	if starting != null:
		if covers.has("starting"):
			covers["starting"].open(setup)
		starting.visible = true
	if starting_dial != null:
		starting_dial.spinning = true
		starting_dial.progress = 0.28
	await get_tree().process_frame
	play_requested.emit(setup)


func _build_starting() -> void:
	starting = Control.new()
	starting.set_anchors_preset(Control.PRESET_FULL_RECT)
	starting.visible = false
	starting.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(starting)
	var wash := Backdrop.new()
	wash.texture = stage.texture()
	starting.add_child(wash)
	wash.grade({"soft": 0.0, "shade": 0.38, "shade_top": 0.4, "shade_low": 0.9, "low_from": 0.5}, 0.0)
	var mark := _mark_rect()
	mark.name = "StartingMark"
	_place(starting, mark, Vector2(80, 220), Vector2(380, 280))
	starting_dial = SplashDial.new()
	starting_dial.spinning = true
	_place(starting, starting_dial, Vector2(214, 520), Vector2(64, 64))
	var label := _label("Walking out", 13, GOLD, bold_font)
	label.name = "StartingLoad"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(starting, label, Vector2(20, 668), Vector2(500, 22))
	var brand := _label("Good luck out there.", 20, CREAM, body_font)
	brand.name = "StartingBrand"
	brand.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(starting, brand, Vector2(20, 690), Vector2(500, 34))


func _launch(channel: String) -> void:
	if rink == "range":
		_launch_range()
		return
	var setup := {
		"channel": channel,
		"back": "home",
		"rink": rink,
		"goal": "",
		"challenge": "",
		"ditch": false,
		"level": 0,
		"target": 100,
		"match_index": 1,
	}
	if rink == "lawn":
		setup["match_index"] = mini(race, 3)
		setup["opponent"] = "ai" if channel == "ai" else "local"
		setup["difficulty"] = difficulty
		setup["ditch"] = ditch_on
		setup["guide"] = guide
		setup["players"] = _selected_players()
		setup["coop"] = coop_on and _selected_players() >= 4 and channel == "ai"
		setup["arena"] = play_arena
		if channel == "ai":
			setup["weather"] = _play_weather_pack()
			setup["weather_mode"] = "still" if bool(ClubEconomy.arena_of(play_arena).get("indoor", false)) else "random"
		else:
			var mode := "random"
			if profile != null:
				mode = str(profile.season().get("mode", "random"))
			setup["weather_mode"] = mode
	else:
		setup["target"] = [50, 100, 150][mini(race, 2)]
		setup["level"] = [0, 1, 4][mini(difficulty, 2)]
	_emit_play(setup)


func _practice(which: String) -> void:
	var setup := {
		"channel": "practice",
		"back": "practice",
		"goal": "",
		"challenge": "",
		"ditch": false,
		"match_index": 0,
		"target": 100,
		"level": 0,
		"rink": "crokinole",
	}
	if which == "guard":
		setup["level"] = 1
	elif which == "jack":
		setup["rink"] = "lawn"
		setup["match_index"] = 0
		setup["ditch"] = true
	_emit_play(setup)


func _challenge(ident: String) -> void:
	var setup := {
		"channel": "challenge",
		"back": "practice",
		"goal": ident,
		"challenge": ident,
		"ditch": false,
		"match_index": 0,
		"target": 100,
		"level": 0,
		"rink": "crokinole",
	}
	if ident == "draw":
		setup["rink"] = "lawn"
		setup["goal"] = "draw"
		setup["ditch"] = true
	_emit_play(setup)


func _create_room() -> void:
	room_code = _make_code()
	if code_label != null:
		code_label.text = room_code
	if friend_code != null:
		friend_code.text = room_code
	if join_edit != null:
		join_edit.text = room_code
	_toast("Room %s is open on this device." % room_code)


func _join_room() -> void:
	_join_friend_code()


func _copy_code() -> void:
	DisplayServer.clipboard_set(room_code)
	_toast("Copied %s" % room_code)


func _copy_live_code() -> void:
	var table := live_table_code if live_table_code != "" else room_code
	DisplayServer.clipboard_set(table)
	_toast("Copied %s" % table)


func _go_back(page: Control, target: String) -> void:
	if pages.get("friends") == page:
		_show(friends_back if friends_back != "" else "home")
		return
	_show(target)


func _open_friends(back: String = "home") -> void:
	_tap()
	friends_back = back if back != "" else "home"
	_show("friends")


func _ensure_live_net() -> void:
	if live_net != null:
		_sign_live_net()
		return
	live_net = LiveNetScript.new()
	live_net.name = "LiveNet"
	add_child(live_net)
	live_net.found_peer.connect(_on_live_found)
	live_net.search_pulse.connect(_on_live_pulse)
	live_net.player_found.connect(_on_player_found)
	live_net.player_list.connect(_on_player_list)
	live_net.player_missing.connect(_on_player_missing)
	live_net.invite_received.connect(_on_invite_received)
	live_net.invite_sent.connect(_on_invite_sent)
	live_net.invite_failed.connect(_on_invite_failed)
	live_net.name_taken.connect(_on_name_taken)
	live_net.name_free.connect(_on_name_free)
	live_net.standing_ready.connect(_on_standing)
	live_net.board_ready.connect(_on_board)
	live_net.rated.connect(_on_rated)
	live_net.event_message.connect(events.take)
	_sign_live_net()


func _sign_live_net() -> void:
	if live_net == null or profile == null:
		return
	if profile.needs_username():
		return
	live_net.set_card(profile.rating_card())
	live_net.sign_in(profile.player_name, profile.device_id())


func _host_friend_table() -> void:
	if profile != null and profile.needs_username():
		_open_identity_sheet(true)
		_toast("Pick your unique nickname first.")
		return
	if room_code == "":
		room_code = _make_code()
	if friend_code != null:
		friend_code.text = room_code
	_begin_friend_wait("host", room_code, "")


func _join_friend_code() -> void:
	if profile != null and profile.needs_username():
		_open_identity_sheet(true)
		_toast("Pick your unique nickname first.")
		return
	var source := friend_join_edit if friend_join_edit != null else join_edit
	var entered := ""
	if source != null:
		entered = source.text.strip_edges().to_upper()
	if entered.length() < 4:
		_toast("Type the code your friend sent.")
		return
	_begin_friend_wait("join", entered, "")


func _challenge_friend(who: String) -> void:
	if profile != null and profile.needs_username():
		_open_identity_sheet(true)
		_toast("Pick your unique nickname first.")
		return
	live_options = _lobby_options()
	_ensure_live_net()
	_ask_for_notifications()
	_open_friend_hold(who)
	live_net.host_options = live_options.duplicate()
	live_net.invite_player(who, live_options)


func _begin_friend_wait(kind: String, table: String, rival_hint: String) -> void:
	_tap()
	var who := rival_hint if rival_hint != "" else (table if kind == "host" else "your friend")
	_open_friend_hold(who, table, kind == "join")
	if kind == "host" and rival_hint == "":
		if live_body != null:
			live_body.text = "The rink is held. Share this code. Stay here until they step up.\n%s" % _live_rules_line()
		if live_them_name != null:
			live_them_name.text = table
	_ensure_live_net()
	var me: String = str(profile.player_name) if profile != null else "Flicker"
	var device: String = str(profile.device_id()) if profile != null else ""
	if kind == "host":
		live_net.host_options = live_options.duplicate()
		live_net.start_host(me, table, device)
	else:
		live_net.start_join(me, table, device)


func _name_add_row(which: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var edit := LineEdit.new()
	edit.placeholder_text = "Username"
	edit.max_length = 16
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.custom_minimum_size = Vector2(0, 48)
	_style_edit(edit)
	row.add_child(edit)
	var add_btn := _button("Search", 13)
	add_btn.custom_minimum_size = Vector2(108, 48)
	_paint_button(add_btn, GOLD, Color("#FFE9A0"), INK, 12, 8)
	add_btn.add_theme_color_override("font_hover_color", INK)
	add_btn.add_theme_color_override("font_pressed_color", INK)
	add_btn.pressed.connect(_search_friend_from.bind(which))
	row.add_child(add_btn)
	if which == "profile":
		profile_friend_edit = edit
	else:
		friend_add_edit = edit
	return row


func _search_friend_from(which: String) -> void:
	if profile != null and profile.needs_username():
		_open_identity_sheet(true)
		_toast("Pick your unique nickname first.")
		return
	var edit := profile_friend_edit if which == "profile" else friend_add_edit
	var typed := ""
	if edit != null:
		typed = edit.text.strip_edges()
	if typed.length() < 2:
		_toast("Type a username to search.")
		return
	_ensure_live_net()
	live_net.find_player(typed)
	_toast("Searching the club…")


func _add_found_friend(who: String) -> void:
	if profile == null:
		return
	var err: String = profile.add_friend(who)
	if err != "":
		_toast(err)
		return
	_paint_friends()
	_toast("Added %s. Challenge them from your friends list." % who)


func _on_player_found(who: String, online: bool) -> void:
	_show_search_hits([{ "name": who, "online": online }])


func _on_player_list(matches: Array) -> void:
	_show_search_hits(matches)


func _on_player_missing(who: String) -> void:
	_show_search_hits([])
	var shown := who if who != "" else "That name"
	_toast("%s is not in the club yet." % shown)


func _show_search_hits(matches: Array) -> void:
	_fill_search_box(friend_search_box, matches)
	_fill_search_box(profile_search_box, matches)


func _fill_search_box(box: VBoxContainer, matches: Array) -> void:
	if box == null:
		return
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()
	if matches.is_empty():
		box.add_child(_wrapped("Nobody in the club uses that name."))
		return
	for item in matches:
		var who := ""
		var online := false
		var rating := -1
		var games := 0
		var won := 0
		if typeof(item) == TYPE_DICTIONARY:
			who = str(item.get("name", ""))
			online = bool(item.get("online", false))
			if item.has("rating") or item.has("games"):
				rating = int(item.get("rating", ClubRating.START))
				games = int(item.get("games", 0))
				won = int(item.get("wins", 0))
		else:
			who = str(item)
		if who == "":
			continue
		box.add_child(_search_hit_row(who, online, rating, games, won))


func _search_hit_row(who: String, online: bool, rating: int = -1, games: int = 0, won: int = 0) -> Control:
	var row := PanelContainer.new()
	row.add_theme_stylebox_override("panel", _flat(PLUM, GOLD, 1, 14, 10))
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	var name_stack := VBoxContainer.new()
	name_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var name_lab := _label(who, 16, CREAM, bold_font)
	name_stack.add_child(name_lab)
	var rate_text := "Rating pending"
	if rating > 0 or games > 0:
		rate_text = Ui.plain("%s  ·  %dW" % [ClubRating.line(rating, games), won])
	name_stack.add_child(_label(rate_text, 12, GOLD, bold_font))
	bar.add_child(name_stack)
	var tag := _label("Online" if online else "Offline", 11, GOLD if online else MUTED, bold_font)
	tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bar.add_child(tag)
	var already := false
	if profile != null:
		for existing in profile.friends:
			if str(existing).to_upper() == who.to_upper():
				already = true
				break
	if already:
		var invite := _button("Play", 13)
		invite.custom_minimum_size = Vector2(96, 44)
		_paint_button(invite, GOLD, Color("#FFE9A0"), INK, 12, 8)
		invite.add_theme_color_override("font_hover_color", INK)
		invite.add_theme_color_override("font_pressed_color", INK)
		invite.pressed.connect(_challenge_friend.bind(who))
		bar.add_child(invite)
	else:
		var add := _button("Add", 13)
		add.custom_minimum_size = Vector2(88, 44)
		_paint_button(add, GOLD, Color("#FFE9A0"), INK, 12, 8)
		add.add_theme_color_override("font_hover_color", INK)
		add.add_theme_color_override("font_pressed_color", INK)
		add.pressed.connect(_add_found_friend.bind(who))
		bar.add_child(add)
	row.add_child(bar)
	return row


func _on_invite_received(from_name: String, table: String, options: Dictionary) -> void:
	if live_searching and live_table_code == table:
		return
	invite_from = from_name
	invite_code = table
	if not options.is_empty():
		live_options = options
	if invite_title != null:
		invite_title.text = "Invite"
	if invite_body != null:
		invite_body.text = "%s wants to bowl.\n%s" % [from_name, _live_rules_line()]
	if invite_layer != null:
		covers["invite"].open("invite", {"who": from_name, "race": match_layer._rules()})
		invite_layer.visible = true
		_layout_invite(_view_size(), _safe_pad())


func _accept_invite() -> void:
	if invite_layer != null:
		invite_layer.visible = false
	var table := invite_code
	var who := invite_from
	if table == "":
		_toast("That invite expired.")
		return
	_begin_friend_wait("join", table, who)


func _decline_invite() -> void:
	if invite_layer != null:
		invite_layer.visible = false
	invite_code = ""
	invite_from = ""


func _on_invite_sent(to_name: String, table: String, options: Dictionary) -> void:
	if not options.is_empty():
		live_options = options
	live_mode = "host"
	live_table_code = table
	live_found_live = false
	live_found_name = to_name
	live_hosting = true
	live_searching = true
	if live_net != null:
		live_net.searching = true
		live_net.hosting = true
		live_net.mode = "host"
		live_net.code = table
	if live_layer == null or not live_layer.visible:
		_open_friend_hold(to_name, table)
	if live_title != null:
		live_title.text = "Play a friend"
	if live_body != null:
		live_body.text = _friend_hold_copy(to_name, bool(options.get("pushed", false)))
	_paint_friend_hold()
	_paint_live_stage()


func _on_invite_failed(reason: String, player: String) -> void:
	var who := player if player != "" else "That player"
	if reason == "offline":
		_toast("%s is not in the club right now." % who)
	elif reason == "self":
		_toast("That's your own name.")
	elif reason == "full":
		_cancel_live_search()
		_toast("That table already has two players.")
	else:
		_toast("Could not invite %s." % who)


func _on_name_taken(player: String) -> void:
	var shown := player if player != "" else identity_pending
	_toast("%s is taken. Pick another unique nickname." % shown)
	if identity_layer != null and identity_layer.visible:
		return
	if profile != null and profile.needs_username():
		_open_identity_sheet(true)


func _add_friend_from(which: String) -> void:
	_search_friend_from(which)


func _drop_friend(who: String) -> void:
	if profile == null:
		return
	profile.drop_friend(who)
	_paint_friends()


func _paint_friends() -> void:
	_fill_friend_box(friend_list_box)
	_fill_friend_box(profile_friend_box)
	if friend_code != null and room_code != "":
		friend_code.text = room_code
	_redraw_soon()


func _fill_friend_box(box: VBoxContainer) -> void:
	if box == null:
		return
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()
	if profile == null or profile.friends.is_empty():
		var empty := _wrapped("Nobody on your list yet. Search a username.")
		box.add_child(empty)
		return
	for who in profile.friends:
		box.add_child(_friend_row(str(who)))


func _friend_row(who: String) -> Control:
	var row := PanelContainer.new()
	row.add_theme_stylebox_override("panel", _flat(PLUM, GOLD, 1, 14, 10))
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	var name_stack := VBoxContainer.new()
	name_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var name_lab := _label(who, 16, CREAM, bold_font)
	name_stack.add_child(name_lab)
	name_stack.add_child(_label(Ui.plain(_standing_line(who)), 12, GOLD, bold_font))
	bar.add_child(name_stack)
	var play := _button("Play", 13)
	play.custom_minimum_size = Vector2(96, 44)
	_paint_button(play, GOLD, Color("#FFE9A0"), INK, 12, 8)
	play.add_theme_color_override("font_hover_color", INK)
	play.add_theme_color_override("font_pressed_color", INK)
	play.pressed.connect(_challenge_friend.bind(who))
	bar.add_child(play)
	var drop := _button("✕", 14)
	drop.custom_minimum_size = Vector2(44, 44)
	_paint_button(drop, CARD, GOLD, CREAM, 12, 4)
	drop.pressed.connect(_drop_friend.bind(who))
	bar.add_child(drop)
	row.add_child(bar)
	return row


func _toast(message: String) -> void:
	if dump_quiet:
		return
	toast_token += 1
	var token := toast_token
	toast_label.text = message
	toast.visible = true
	toast.pivot_offset = toast.size * 0.5
	toast.scale = Vector2(0.86, 0.86)
	toast.modulate.a = 0.0
	var rise := create_tween().set_parallel(true)
	rise.tween_property(toast, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	rise.tween_property(toast, "modulate:a", 1.0, 0.14)
	if live_layer != null and live_layer.visible:
		_layout_live(_view_size(), _safe_pad())
	get_tree().create_timer(2.3).timeout.connect(func() -> void:
		if token == toast_token:
			toast.visible = false
			if live_layer != null and live_layer.visible:
				_layout_live(_view_size(), _safe_pad())
	)


func _make_code() -> String:
	var alphabet := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
	var code := ""
	for _i in 5:
		code += alphabet[randi() % alphabet.length()]
	return code


func _sync_identity() -> void:
	if profile == null or home_name == null:
		return
	var initial := _initial()
	home_name.text = profile.player_name
	home_level.text = "Level %d" % profile.level()
	home_letter.text = initial
	home_letter.visible = not home_face.visible
	home_record.text = profile.record_text()
	if home_tally != null:
		home_tally.text = "Ends %d / 8  ·  %s" % [profile.solo_cleared, Ui.plain(profile.live_text())]
	home_xp.value = profile.xp_ratio()
	_paint_purse()
	if profile_name != null:
		profile_name.text = profile.player_name
		profile_level.text = "Level %d" % profile.level()
		profile_letter.text = initial
		profile_record.text = profile.record_text()
		if profile_live != null:
			profile_live.text = Ui.plain(profile.rating_line())
		profile_rounds.text = "%d rounds" % profile.rounds
		profile_disc.text = profile.disc_name()
		profile_xp.value = profile.xp_ratio()
		if profile_title != null:
			profile_title.text = str(ClubEconomy.title_of(str(profile.purse().get("title", "clubmate"))).get("name", "Club mate"))
		if profile_purse != null:
			var bag: Dictionary = profile.purse()
			var venue := str(ClubEconomy.arena_of(str(bag.get("arena", "club"))).get("name", "Club green"))
			if bool(ClubEconomy.arena_of(str(bag.get("arena", "club"))).get("indoor", false)):
				venue = "%s / %s" % [venue, str(ClubEconomy.carpet_of(str(bag.get("carpet", "carpet_blue"))).get("name", "carpet"))]
			profile_purse.text = "Gold %d  ·  Diamonds %d  ·  %s" % [profile.gold(), profile.diamonds(), venue]
		if profile_specials != null:
			var bits: PackedStringArray = PackedStringArray()
			for row in ClubEconomy.SPECIALS:
				bits.append("%s %d" % [Ui.plain(str(row["name"])), profile.special_count(str(row["id"]))])
			profile_specials.text = "  ·  ".join(bits)
	if rank_name != null:
		rank_name.text = profile.player_name
		rank_record.text = "%d wins" % profile.wins
	if board_solo != null:
		board_solo.text = "%d / 8" % profile.solo_cleared
	if board_drive != null:
		board_drive.text = Ui.plain(profile.rating_line())
	if board_elo_note != null:
		board_elo_note.text = profile.rating_detail()
	if board_mark != null:
		board_mark.text = profile.mark_text()
	if board_recent != null:
		board_recent.text = profile.results[0] if profile.results.size() > 0 else "No rounds yet"
	if friend_code != null:
		friend_code.text = room_code
	_paint_friends()
	_paint_player_face()
	_paint_honours()
	_redraw_soon()


func _paint_honours() -> void:
	if dump_quiet or profile_honours == null or profile == null:
		return
	for child in profile_honours.get_children():
		child.queue_free()
	for row in Honours.LIST:
		profile_honours.add_child(_honour_tile(row))


func _honour_tile(row: Dictionary) -> Control:
	var ident := str(row["id"])
	var on: bool = bool(profile.has_honour(ident))
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(0, 214)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var fill := Color(0.06, 0.10, 0.22, 0.96) if on else Color(0.05, 0.08, 0.16, 0.78)
	var border := GOLD if on else Color(0.32, 0.38, 0.52, 0.55)
	var lift := 1.6 if on else 0.0
	var shade := Color(0.96, 0.72, 0.12, 0.32) if on else Color(0, 0, 0, 0)
	card.add_theme_stylebox_override("panel", _chrome(fill, border, 2 if on else 1, 16, 10, lift, shade))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	var art := TextureRect.new()
	art.custom_minimum_size = Vector2(0, 112)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.texture = Honours.texture_of(ident)
	art.modulate = Color.WHITE if on else Color(0.40, 0.44, 0.52, 0.62)
	col.add_child(art)
	var title := _label(str(row["title"]), 13, GOLD if on else MUTED, bold_font)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	var body := _label(str(row["body"]), 11, MUTED, body_font)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(body)
	if not on:
		var prog: Vector2i = Honours.progress_of(ident, int(profile.wins), int(profile.losses))
		if prog.y > 0:
			var have := clampi(prog.x, 0, prog.y)
			var bar := _label("%d / %d" % [have, prog.y], 11, GOLD_DEEP, bold_font)
			bar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			col.add_child(bar)
	return card


func _sync_settings() -> void:
	_set_switch(sound_button, profile.sound, "On", "Off")
	_set_switch(music_button, profile.music, "On", "Off")
	if game_volume_slider != null and absf(game_volume_slider.value - profile.game_volume) > 0.01:
		game_volume_slider.value = profile.game_volume
	if music_volume_slider != null and absf(music_volume_slider.value - profile.music_volume) > 0.01:
		music_volume_slider.value = profile.music_volume
	_set_switch(haptic_button, profile.haptics, "On", "Off")
	_set_switch(notify_button, profile.notifications, "On", "Off")
	_set_switch(effects_button, not bool(profile.purse().get("effects_off", false)), "On", "Off")
	if name_edit != null and not name_edit.has_focus():
		name_edit.text = profile.player_name
	if settings_hero_name != null:
		settings_hero_name.text = profile.player_name
	_paint_ota()
	_redraw_soon()


func _set_switch(button: Button, on: bool, _on_text: String, _off_text: String) -> void:
	if button == null:
		return
	var pill := button.get_node_or_null("Pill") as Ui.Toggle
	if pill != null:
		pill.set_on(on)


func _toggle_sound() -> void:
	profile.sound = not profile.sound
	profile.save_profile()
	Feel.push_mix(get_tree(), profile)
	_sync_settings()


func _toggle_music() -> void:
	profile.music = not profile.music
	profile.save_profile()
	Feel.push_mix(get_tree(), profile)
	_sync_settings()


func _toggle_effects() -> void:
	var bag: Dictionary = profile.purse()
	bag["effects_off"] = not bool(bag.get("effects_off", false))
	profile.save_wallet(bag)
	if stage != null:
		stage.set_still(_effects_off())
	_sync_settings()


func _on_game_volume(value: float) -> void:
	profile.game_volume = clampf(value, 0.0, 1.0)
	profile.save_profile()
	Feel.push_mix(get_tree(), profile)


func _on_music_volume(value: float) -> void:
	profile.music_volume = clampf(value, 0.0, 1.0)
	profile.save_profile()
	Feel.push_mix(get_tree(), profile)


func _volume_slider(value: float, on_change: Callable) -> HSlider:
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.01
	slider.value = value
	slider.custom_minimum_size = Vector2(0, 28)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.value_changed.connect(on_change)
	var rail := Ui.box(Color(1, 1, 1, 0.16), Color(0, 0, 0, 0), 0, 4, 0)
	rail.content_margin_top = 4
	rail.content_margin_bottom = 4
	slider.add_theme_stylebox_override("slider", rail)
	for part in ["grabber_area", "grabber_area_highlight"]:
		slider.add_theme_stylebox_override(part, Ui.box(Ui.GREEN, Color(0, 0, 0, 0), 0, 4, 0))
	return slider


func _paint_bar(bar: ProgressBar) -> void:
	for part in [["background", Color(1, 1, 1, 0.18)], ["fill", Ui.GREEN]]:
		var skin := Ui.box(part[1], Color(0, 0, 0, 0), 0, 3, 0)
		skin.content_margin_top = 0
		skin.content_margin_bottom = 0
		bar.add_theme_stylebox_override(part[0], skin)
	bar.add_theme_font_size_override("font_size", 1)


func _slider_card(caption: String, slider: HSlider) -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _chrome(Color(0.07, 0.10, 0.18, 0.94), GOLD, 1, 16, 14, 0.4, Color(0.96, 0.72, 0.12, 0.12)))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	col.add_child(_kicker(caption))
	col.add_child(slider)
	card.add_child(col)
	return card


func _toggle_haptics() -> void:
	profile.haptics = not profile.haptics
	profile.save_profile()
	get_tree().root.set_meta("flickdisc_haptics", profile.haptics)
	_sync_settings()


func _toggle_notifications() -> void:
	if profile == null:
		return
	profile.notifications = not profile.notifications
	profile.save_profile()
	var push := get_node_or_null("/root/Push")
	if push != null and push.has_method("set_enabled"):
		push.set_enabled(profile.notifications)
	_sync_settings()


func _ask_for_notifications() -> void:
	var push := get_node_or_null("/root/Push")
	if push != null and push.has_method("consider"):
		push.consider(profile)


func _connect_push() -> void:
	var push := get_node_or_null("/root/Push")
	if push == null or not push.has_signal("open_club"):
		return
	if not push.open_club.is_connected(_on_push_open):
		push.open_club.connect(_on_push_open)
	if push.has_method("take_pending"):
		var pending: Dictionary = push.take_pending()
		if not pending.is_empty():
			_on_push_open(str(pending.get("event", "")), str(pending.get("table", "")), str(pending.get("from", "")), str(pending.get("summary", "")))


func _on_push_open(event: String, table: String, from_name: String, summary: String) -> void:
	if event == "match_finished":
		_toast(summary if summary != "" else "Match finished")
		_show("home")
		return
	if event == "dare" or event == "dare_beaten":
		pages["events"].tab = "dares"
		_show("events")
		return
	if table == "":
		if summary != "":
			_toast(summary)
		return
	if live_net != null and live_net.matched and str(live_net.code) == table:
		_toast("It's your bowl.")
		return
	_begin_friend_wait("join", table, from_name)


## Offers something the player has not bought, and carries on once it is theirs.
func _offer(ident: String, picture: Texture2D, then: Callable) -> void:
	var product: Dictionary = ClubEconomy.product_of(ident)
	if product.is_empty():
		return
	_tap()
	var what := str(product["name"]).trim_suffix(" set")
	var gold := int(product["gold"])
	if profile.gold() < gold:
		_open_choices(PackedStringArray(["See the shop", "Not now"]), 0, func(index: int) -> void:
			if index == 0:
				_set_shop_cat("cosmetics")
				_show("shop")
		, what, {"note": "%s It costs %d gold, and you have %d." % [product["blurb"], gold, profile.gold()], "picture": picture})
		return
	_open_choices(PackedStringArray(["Buy for %d gold" % gold, "Not now"]), 0, func(index: int) -> void:
		if index != 0:
			return
		var err: String = profile.unlock(ident)
		if err != "":
			_toast(err)
			return
		_toast("%s is yours." % what)
		then.call()
	, what, {"note": "%s You have %d gold." % [product["blurb"], profile.gold()], "picture": picture})


func _pick_swatch(index: int) -> void:
	var on_disc := kit_tab != "bowl"
	if not profile.may_colour(index, on_disc):
		var shown := disc_picture("both", index) if on_disc else bowl_picture({"bowl_skin": "both", "bowl_color": index})
		_offer("bowl_%s" % Kit.palette(index)["id"], shown, _pick_swatch.bind(index))
		return
	if kit_tab == "bowl":
		profile.bowl_color = index
		# The club bowl is red and only red, and a wrap hides the colour. A
		# colour pick means a solid bowl, or the choice never reached the green.
		if Kit.hides_colour(str(profile.bowl_skin)):
			profile.bowl_skin = "both"
		profile.set_slot(profile.bowl_slot, profile.bowl_skin, index)
	else:
		profile.disc_index = index
	profile.save_profile()
	if studio != null and kit_tab == "bowl":
		studio.refresh()
	_paint_kit()
	_sync_identity()


func _pick_skin(skin_id: String) -> void:
	if not profile.may_wear(skin_id):
		var shown := bowl_picture({"bowl_skin": skin_id, "bowl_color": profile.bowl_color}) if kit_tab == "bowl" else disc_picture(skin_id, profile.disc_index)
		_offer(Kit.sold_as(skin_id), shown, _pick_skin.bind(skin_id))
		return
	if kit_tab == "bowl":
		if studio != null and studio.has_method("apply_theme"):
			studio.apply_theme(skin_id)
		else:
			profile.bowl_skin = skin_id
			profile.set_slot(profile.bowl_slot, skin_id, profile.bowl_color)
			profile.save_profile()
	else:
		if Kit.is_photo_skin(skin_id):
			return
		profile.disc_skin = skin_id
		profile.save_profile()
	_paint_kit()
	_sync_identity()


func _on_studio_changed() -> void:
	if stand != null:
		stand.repaint()
	_paint_kit()
	_sync_identity()


func _build_photo_picker() -> void:
	if photo_picker != null:
		return
	photo_picker = FileDialog.new()
	photo_picker.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	photo_picker.access = FileDialog.ACCESS_FILESYSTEM
	photo_picker.title = "Choose a photo"
	photo_picker.filters = PackedStringArray(["*.jpg,*.jpeg ; JPEG", "*.png ; PNG", "*.webp ; WebP"])
	photo_picker.use_native_dialog = true
	photo_picker.size = Vector2i(720, 520)
	photo_picker.visible = false
	photo_picker.file_selected.connect(_on_photo_picked)
	root.add_child(photo_picker)


func _pick_photo(slot: String) -> void:
	if slot != "face" and not profile.may_paint():
		_offer("bowl_paint", null, _pick_photo.bind(slot))
		return
	_tap()
	photo_slot = slot
	kit_tab = "bowl"
	if OS.get_name() == "Android":
		OS.request_permissions()
	_open_photo_gallery()


func _browse_photo_files() -> void:
	_tap()
	if DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE):
		DisplayServer.file_dialog_show(
			"Choose a photo",
			OS.get_system_dir(OS.SYSTEM_DIR_PICTURES),
			"",
			false,
			DisplayServer.FILE_DIALOG_MODE_OPEN_FILE,
			PackedStringArray(["*.jpg,*.jpeg ; JPEG", "*.png ; PNG", "*.webp ; WebP"]),
			_on_native_photo
		)
		return
	_build_photo_picker()
	if photo_picker != null:
		photo_picker.popup_centered()


func _on_native_photo(status: bool, selected_paths: PackedStringArray, _filter_index: int) -> void:
	if not status or selected_paths.is_empty():
		_toast("No photo selected.")
		return
	_on_photo_picked(selected_paths[0])


func _on_photo_picked(path: String) -> void:
	var image: Image = LiveFaces.load_from_path(path)
	if image == null:
		_toast("Could not open that photo. Try a JPG or PNG.")
		return
	_open_photo_crop(image)


func _apply_picked_photo(image: Image) -> void:
	if image == null:
		return
	if photo_slot == "face":
		LiveFaces.save_photo(image)
		if profile != null:
			profile.face_photo = true
			profile.save_profile()
		if face_layer != null:
			face_layer.visible = false
		_sync_identity()
		_paint_identity_face()
		_push_face_to_club()
		_toast("Photo framed.")
		return
	Kit.save_user_photo(photo_slot, image)
	if profile != null:
		if photo_slot == "b":
			profile.bowl_skin = "photo_split"
		elif not Kit.is_photo_skin(profile.bowl_skin):
			profile.bowl_skin = "photo_left"
		profile.save_profile()
	stand.repaint()
	_paint_kit()
	_sync_identity()
	_toast("Photo framed.")


func _dress_photo_page(page: Control, dim: ColorRect) -> void:
	dim.color = PremiumKit.NIGHT
	var hall := TextureRect.new()
	hall.texture = PremiumKit.tex("scenes/hall.webp")
	hall.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hall.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	hall.set_anchors_preset(Control.PRESET_FULL_RECT)
	hall.modulate = Color(0.34, 0.36, 0.48)
	hall.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(hall)


func _build_photo_gallery() -> void:
	photo_gallery = Control.new()
	photo_gallery.set_anchors_preset(Control.PRESET_FULL_RECT)
	photo_gallery.visible = false
	photo_gallery.z_index = 120
	photo_gallery.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(photo_gallery)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.03, 0.08, 0.42)
	photo_gallery.add_child(dim)
	_dress_photo_page(photo_gallery, dim)
	var panel := Panel.new()
	panel.name = "Panel"
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	photo_gallery.add_child(panel)
	var heading := _label("Choose a photo", 38, CREAM, PremiumKit.BLACK)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.position = Vector2(16, 16)
	heading.size = Vector2(460, 42)
	panel.add_child(heading)
	var note := _label("Tap a photo, then drag to frame it in the circle.", 18, CREAM, body_font)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.position = Vector2(20, 54)
	note.size = Vector2(452, 40)
	panel.add_child(note)
	var scroller : ScrollContainer = TouchScrollScript.new()
	scroller.name = "Scroller"
	scroller.position = Vector2(16, 100)
	scroller.size = Vector2(460, 430)
	scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroller)
	photo_gallery_grid = GridContainer.new()
	photo_gallery_grid.columns = 3
	photo_gallery_grid.add_theme_constant_override("h_separation", 8)
	photo_gallery_grid.add_theme_constant_override("v_separation", 8)
	scroller.add_child(photo_gallery_grid)
	photo_gallery_empty = _label("No photos found yet. Use Browse files.", 14, MUTED, body_font)
	photo_gallery_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	photo_gallery_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	photo_gallery_empty.position = Vector2(24, 180)
	photo_gallery_empty.size = Vector2(444, 80)
	panel.add_child(photo_gallery_empty)
	var browse := _primary("Browse files", _browse_photo_files)
	browse.name = "Browse"
	browse.position = Vector2(20, 544)
	browse.size = Vector2(452, 56)
	panel.add_child(browse)
	var cancel := _button("Cancel", 16)
	cancel.name = "Cancel"
	_paint_button(cancel, Color(0.08, 0.12, 0.24, 0.72), GOLD, CREAM, 16, 12, 1)
	cancel.pressed.connect(_close_photo_gallery)
	cancel.position = Vector2(20, 612)
	cancel.size = Vector2(452, 48)
	panel.add_child(cancel)


func _open_photo_gallery() -> void:
	if photo_gallery == null:
		_build_photo_gallery()
	_refresh_photo_gallery()
	photo_gallery.visible = true
	_sync_welcome_cover()
	_layout_photo_gallery(_view_size(), _safe_pad())
	call_deferred("_refresh_photo_gallery")
	if OS.get_name() == "Android":
		get_tree().create_timer(0.6).timeout.connect(_refresh_photo_gallery)


func _close_photo_gallery() -> void:
	if photo_gallery != null:
		photo_gallery.visible = false
	_sync_welcome_cover()
	if identity_layer != null and identity_layer.visible:
		_layout_identity(_view_size(), _safe_pad())


func _refresh_photo_gallery() -> void:
	if photo_gallery_grid == null:
		return
	for child in photo_gallery_grid.get_children():
		child.queue_free()
	var paths := LiveFaces.list_device_photos(18)
	if photo_gallery_empty != null:
		photo_gallery_empty.visible = paths.is_empty()
	for path in paths:
		photo_gallery_grid.add_child(_photo_thumb(path))


func _photo_thumb(path: String) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(144, 144)
	button.clip_contents = true
	button.focus_mode = Control.FOCUS_NONE
	button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	_paint_button(button, Color(0.08, 0.12, 0.22), GOLD, CREAM, 12, 10, 1)
	var image: Image = LiveFaces.load_from_path(path)
	if image != null:
		var thumb := image.duplicate() as Image
		var side := mini(thumb.get_width(), thumb.get_height())
		if side > 160:
			var scale := 160.0 / float(side)
			thumb.resize(maxi(1, int(round(float(thumb.get_width()) * scale))), maxi(1, int(round(float(thumb.get_height()) * scale))), Image.INTERPOLATE_BILINEAR)
		var pic := TextureRect.new()
		pic.set_anchors_preset(Control.PRESET_FULL_RECT)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic.texture = ImageTexture.create_from_image(thumb)
		button.add_child(pic)
	button.pressed.connect(_on_photo_picked.bind(path))
	return button


func _layout_photo_gallery(view: Vector2, pad: Vector2) -> void:
	if photo_gallery == null or not photo_gallery.visible:
		return
	var panel := photo_gallery.get_node_or_null("Panel") as Control
	if panel == null:
		return
	var wide := view.x - 20.0
	var tall := view.y - pad.x - pad.y - 20.0
	panel.size = Vector2(wide, tall)
	panel.position = Vector2((view.x - wide) * 0.5, pad.x + 8.0)
	var scroller := panel.get_node_or_null("Scroller") as Control
	if scroller != null:
		scroller.position = Vector2(16, 100)
		scroller.size = Vector2(wide - 32.0, tall - 232.0)
	var browse := panel.get_node_or_null("Browse") as Control
	if browse != null:
		browse.position = Vector2(20, tall - 128.0)
		browse.size = Vector2(wide - 40.0, 56.0)
	var cancel := panel.get_node_or_null("Cancel") as Control
	if cancel != null:
		cancel.position = Vector2(20, tall - 64.0)
		cancel.size = Vector2(wide - 40.0, 48.0)
	if photo_gallery_grid != null:
		var cell := floorf((wide - 48.0) / 3.0)
		photo_gallery_grid.add_theme_constant_override("h_separation", 8)
		for child in photo_gallery_grid.get_children():
			if child is Control:
				(child as Control).custom_minimum_size = Vector2(cell, cell)


func _build_photo_crop() -> void:
	photo_crop = Control.new()
	photo_crop.set_anchors_preset(Control.PRESET_FULL_RECT)
	photo_crop.visible = false
	photo_crop.z_index = 130
	photo_crop.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(photo_crop)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.03, 0.08, 0.55)
	photo_crop.add_child(dim)
	_dress_photo_page(photo_crop, dim)
	var heading := _label("Frame your photo", 38, CREAM, PremiumKit.BLACK)
	heading.name = "Heading"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	photo_crop.add_child(heading)
	var note := _label("Drag to place. Use + and − to zoom, then accept.", 18, CREAM, body_font)
	note.name = "Note"
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	photo_crop.add_child(note)
	photo_crop_view = Control.new()
	photo_crop_view.name = "Crop"
	photo_crop_view.clip_contents = true
	photo_crop_view.mouse_filter = Control.MOUSE_FILTER_STOP
	photo_crop_view.gui_input.connect(_on_crop_input)
	photo_crop.add_child(photo_crop_view)
	photo_crop_image = TextureRect.new()
	photo_crop_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	photo_crop_image.stretch_mode = TextureRect.STRETCH_KEEP
	photo_crop_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	photo_crop_view.add_child(photo_crop_image)
	var ring := Panel.new()
	ring.name = "Ring"
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ring_style := StyleBoxFlat.new()
	ring_style.bg_color = Color(0, 0, 0, 0)
	ring_style.border_color = GOLD
	ring_style.set_border_width_all(4)
	ring_style.set_corner_radius_all(200)
	ring.add_theme_stylebox_override("panel", ring_style)
	photo_crop.add_child(ring)
	var minus := _button("−", 28)
	minus.name = "Minus"
	minus.custom_minimum_size = Vector2(64, 56)
	_paint_button(minus, Color(0.08, 0.12, 0.22), GOLD, CREAM, 28, 12, 1)
	minus.pressed.connect(func() -> void: _nudge_crop_zoom(-0.2))
	photo_crop.add_child(minus)
	var plus := _button("+", 28)
	plus.name = "Plus"
	plus.custom_minimum_size = Vector2(64, 56)
	_paint_button(plus, Color(0.08, 0.12, 0.22), GOLD, CREAM, 28, 12, 1)
	plus.pressed.connect(func() -> void: _nudge_crop_zoom(0.2))
	photo_crop.add_child(plus)
	var accept := _button("Use photo", 22)
	accept.name = "Accept"
	_paint_button(accept, GOLD, Color("#FFE9A0"), INK, 22, 0, 2)
	accept.pressed.connect(_accept_photo_crop)
	photo_crop.add_child(accept)
	var cancel := _button("Cancel", 16)
	cancel.name = "Cancel"
	_paint_button(cancel, Color(0.08, 0.12, 0.24, 0.72), GOLD, CREAM, 16, 12, 1)
	cancel.pressed.connect(_close_photo_crop)
	photo_crop.add_child(cancel)


func _open_photo_crop(image: Image) -> void:
	if image == null:
		return
	if photo_crop == null:
		_build_photo_crop()
	photo_crop_source = image
	photo_crop_zoom = 1.0
	photo_crop_pan = Vector2.ZERO
	photo_crop_image.texture = ImageTexture.create_from_image(image)
	if photo_gallery != null:
		photo_gallery.visible = false
	photo_crop.visible = true
	_sync_welcome_cover()
	_layout_photo_crop(_view_size(), _safe_pad())
	_layout_crop_image()


func _close_photo_crop() -> void:
	photo_crop_dragging = false
	if photo_crop != null:
		photo_crop.visible = false
	if photo_gallery != null:
		photo_gallery.visible = true
		_layout_photo_gallery(_view_size(), _safe_pad())
	_sync_welcome_cover()


func _nudge_crop_zoom(delta: float) -> void:
	photo_crop_zoom = clampf(photo_crop_zoom + delta, 1.0, 4.0)
	_clamp_crop_pan()
	_layout_crop_image()


func _on_crop_input(event: InputEvent) -> void:
	if event is InputEventMagnifyGesture:
		_nudge_crop_zoom((event as InputEventMagnifyGesture).factor - 1.0)
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		photo_crop_dragging = touch.pressed
		photo_crop_last = touch.position
		return
	if event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		photo_crop_pan += drag.relative
		_clamp_crop_pan()
		_layout_crop_image()
		return
	if event is InputEventMouseButton:
		var click := event as InputEventMouseButton
		if click.button_index == MOUSE_BUTTON_LEFT:
			photo_crop_dragging = click.pressed
			photo_crop_last = click.position
		elif click.pressed and click.button_index == MOUSE_BUTTON_WHEEL_UP:
			_nudge_crop_zoom(0.12)
		elif click.pressed and click.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_nudge_crop_zoom(-0.12)
		return
	if event is InputEventMouseMotion and photo_crop_dragging:
		var motion := event as InputEventMouseMotion
		photo_crop_pan += motion.relative
		_clamp_crop_pan()
		_layout_crop_image()


func _crop_display_size() -> Vector2:
	if photo_crop_source == null or photo_crop_view == null:
		return Vector2(256, 256)
	var side := maxf(photo_crop_view.size.x, 8.0)
	var base := float(mini(photo_crop_source.get_width(), photo_crop_source.get_height()))
	var scale := side / maxf(base, 1.0) * photo_crop_zoom
	return Vector2(photo_crop_source.get_width(), photo_crop_source.get_height()) * scale


func _clamp_crop_pan() -> void:
	if photo_crop_view == null:
		return
	var side := photo_crop_view.size.x
	var display := _crop_display_size()
	var max_x := maxf(0.0, (display.x - side) * 0.5)
	var max_y := maxf(0.0, (display.y - side) * 0.5)
	photo_crop_pan.x = clampf(photo_crop_pan.x, -max_x, max_x)
	photo_crop_pan.y = clampf(photo_crop_pan.y, -max_y, max_y)


func _layout_crop_image() -> void:
	if photo_crop_image == null or photo_crop_view == null:
		return
	_clamp_crop_pan()
	var side := photo_crop_view.size.x
	var display := _crop_display_size()
	photo_crop_image.size = display
	photo_crop_image.position = Vector2(side, side) * 0.5 - display * 0.5 + photo_crop_pan


func _accept_photo_crop() -> void:
	if photo_crop_source == null or photo_crop_view == null:
		return
	var side := maxf(photo_crop_view.size.x, 8.0)
	var display := _crop_display_size()
	var pos := Vector2(side, side) * 0.5 - display * 0.5 + photo_crop_pan
	var scale := display.x / maxf(float(photo_crop_source.get_width()), 1.0)
	var origin := -pos / maxf(scale, 0.001)
	var crop_side := side / maxf(scale, 0.001)
	var framed: Image = LiveFaces.crop_rect(photo_crop_source, origin, crop_side)
	if photo_crop != null:
		photo_crop.visible = false
	if photo_gallery != null:
		photo_gallery.visible = false
	_sync_welcome_cover()
	_apply_picked_photo(framed)
	if identity_layer != null and identity_layer.visible:
		_layout_identity(_view_size(), _safe_pad())


func _layout_photo_crop(view: Vector2, pad: Vector2) -> void:
	if photo_crop == null or not photo_crop.visible:
		return
	var heading := photo_crop.get_node_or_null("Heading") as Control
	var note := photo_crop.get_node_or_null("Note") as Control
	var ring := photo_crop.get_node_or_null("Ring") as Control
	var minus := photo_crop.get_node_or_null("Minus") as Control
	var plus := photo_crop.get_node_or_null("Plus") as Control
	var accept := photo_crop.get_node_or_null("Accept") as Control
	var cancel := photo_crop.get_node_or_null("Cancel") as Control
	var crop_d := clampf(minf(view.x, view.y) - 100.0, 240.0, 380.0)
	var crop_x := (view.x - crop_d) * 0.5
	var crop_y := pad.x + 108.0
	if heading != null:
		heading.position = Vector2(16, pad.x + 10.0)
		heading.size = Vector2(view.x - 32.0, 42.0)
	if note != null:
		note.position = Vector2(24, pad.x + 54.0)
		note.size = Vector2(view.x - 48.0, 44.0)
	if photo_crop_view != null:
		photo_crop_view.position = Vector2(crop_x, crop_y)
		photo_crop_view.size = Vector2(crop_d, crop_d)
	if ring != null:
		ring.position = Vector2(crop_x - 4.0, crop_y - 4.0)
		ring.size = Vector2(crop_d + 8.0, crop_d + 8.0)
	var tools_y := crop_y + crop_d + 18.0
	if minus != null:
		minus.position = Vector2(view.x * 0.5 - 76.0, tools_y)
		minus.size = Vector2(64, 56)
	if plus != null:
		plus.position = Vector2(view.x * 0.5 + 12.0, tools_y)
		plus.size = Vector2(64, 56)
	if accept != null:
		accept.position = Vector2(24, view.y - pad.y - 128.0)
		accept.size = Vector2(view.x - 48.0, 56.0)
	if cancel != null:
		cancel.position = Vector2(24, view.y - pad.y - 64.0)
		cancel.size = Vector2(view.x - 48.0, 48.0)
	_layout_crop_image()


func _paint_swatches() -> void:
	_paint_kit()


func _paint_kit() -> void:
	if profile == null or kit_sheet == null:
		return
	var kit: Dictionary = profile.kit()
	if stage != null:
		get_tree().root.set_meta("flickdisc_kit", kit)
		stage.repaint()
	var bowls := kit_tab == "bowl"
	var color_index: int = profile.bowl_color if bowls else profile.disc_index
	var pal: Dictionary = Kit.palette(color_index)
	var skin_id: String = profile.bowl_skin if bowls else profile.disc_skin
	var look: Dictionary = Kit.skin(skin_id)
	kit_title.text = "Your bowls" if bowls else "Your discs"
	kit_caption.text = "%s  ·  %s" % [Ui.plain(str(look["name"])), str(pal["name"])]
	kit_use.text = "Play with this bowl" if bowls else "Play with this disc"
	kit_kind_seg.set_current(0 if bowls else 1)
	kit_slot_seg.visible = bowls
	kit_slot_seg.set_current(int(profile.bowl_slot))
	kit_cover_seg.visible = bowls
	kit_cover_seg.set_current(1 if studio.coverage == "half" else 0)
	kit_pane_seg.set_names(PackedStringArray(["Colour", "Themes", "Paint"] if bowls else ["Colour", "Themes"]))
	kit_pane_seg.set_current(kit_pane)
	kit_colours.visible = kit_pane == 0
	kit_skin_row.visible = kit_pane == 1
	look_panel.visible = kit_pane != 2
	studio.show_paint(bowls and kit_pane == 2)
	for i in kit_skin_row.get_child_count():
		var chip := kit_skin_row.get_child(i) as Button
		var id := str(chip.get_meta("skin_id"))
		var mark := skin_id
		if str(studio.picked_theme) != "" and Kit.is_photo_skin(skin_id):
			mark = str(studio.picked_theme)
		var on: bool = id == mark
		_paint_button(chip, Color(1, 1, 1, 0.16) if on else Color(1, 1, 1, 0.05), CREAM if on else Color(1, 1, 1, 0.08), CREAM, 16, 6, 2 if on else 1)
		var orb := chip.find_child("Orb", true, false) as TextureRect
		if orb != null and kit_pane == 1:
			orb.texture = Kit.preview({"bowl_skin": id, "bowl_color": color_index, "disc_skin": id, "disc_color": color_index}, not bowls)
	studio.visible = bowls
	disc_block.visible = not bowls
	var host: Node = studio.look_box if bowls else disc_look_host
	if look_panel.get_parent() != host:
		look_panel.get_parent().remove_child(look_panel)
		host.add_child(look_panel)
	for i in swatch_buttons.size():
		var on: bool = i == color_index
		var fill: Color = Kit.palette(i)["a"]
		_paint_button(swatch_buttons[i], fill, CREAM if on else Color(1, 1, 1, 0.20), CREAM, 26, 0, 4 if on else 1)
	_layout_kit(_view_size(), _safe_pad())
	_redraw_soon()


func _paint_challenges() -> void:
	if profile == null:
		return
	var rewards := {"hole": "+25 XP", "fifteen": "+15 XP", "draw": "+20 XP"}
	for ident in challenge_trails.keys():
		var trail := challenge_trails[ident] as Label
		if profile.is_cleared(str(ident)):
			trail.text = "Cleared"
			trail.add_theme_color_override("font_color", Color("#ffe27a"))
		else:
			trail.text = str(rewards[str(ident)])
			trail.add_theme_color_override("font_color", GOLD)


func _paint_nav(current: String) -> void:
	if nav != null and ranked != null:
		nav.paint(current, RankedData.tier(ranked.rating()), bowl_face(), _safe_pad().y, {
			"fill": profile.face_color(),
			"ink": LiveFaces.ink_for(profile.face_color()),
			"photo": LiveFaces.load_photo() if profile.face_photo else null,
			"letter": _initial(),
		})


func _initial() -> String:
	var trimmed: String = str(profile.player_name).strip_edges()
	if trimmed == "":
		return "F"
	return trimmed.substr(0, 1).to_upper()


func _column_page(top: float, bottom: float, hub: bool = false, fill_width: bool = false) -> Dictionary:
	var page := Control.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var scroll: ScrollContainer = TouchScrollScript.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	scroll.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	page.add_child(scroll)
	var inner := PanelContainer.new()
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	inner.custom_minimum_size = Vector2(0 if fill_width else 508, 720)
	inner.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	scroll.add_child(inner)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", int(top))
	margin.add_theme_constant_override("margin_bottom", int(bottom))
	inner.add_child(margin)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	box.custom_minimum_size = Vector2(0 if fill_width else 508, 0)
	box.add_theme_constant_override("separation", 10)
	margin.add_child(box)
	if hub:
		hub_page_margins.append(margin)
		hub_scrolls.append(scroll)
		hub_scroll_inners.append(inner)
		scroll.offset_bottom = 0.0
	return {"page": page, "box": box}


func _back_on(page: Control, target: String, _with_mark: bool = true) -> Button:
	var button := _round_button("back", _go_back.bind(page, target))
	page.add_child(button)
	back_buttons.append(button)
	return button


func _code_row() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _flat(PLUM, GOLD, 1, 14, 12))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	code_label = _label(room_code, 28, CREAM, title_font)
	code_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	code_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(code_label)
	var copy := _button("Copy", 14)
	copy.custom_minimum_size = Vector2(96, 44)
	_paint_button(copy, Ui.GLASS_LIFT, Ui.HAIR, CREAM, 12, 8)
	copy.pressed.connect(_copy_code)
	row.add_child(copy)
	panel.add_child(row)
	return panel


func _wide_card(title: String, body: String, trailing: String) -> Button:
	var button := _button("", 14)
	button.custom_minimum_size = Vector2(0, 76)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_paint_button(button, Ui.GLASS, Ui.HAIR, CREAM, 18, 14)
	var heading := _label(title, 16, CREAM, bold_font)
	heading.name = "Heading"
	heading.position = Vector2(18, 15)
	heading.size = Vector2(300, 22)
	button.add_child(heading)
	var detail := _label(body, 13, MUTED, body_font)
	detail.name = "Detail"
	detail.position = Vector2(18, 40)
	detail.size = Vector2(440, 20)
	detail.clip_text = true
	button.add_child(detail)
	var trail := _label(trailing, 14, GOLD, bold_font)
	trail.name = "Trail"
	trail.anchor_left = 1.0
	trail.anchor_right = 1.0
	trail.offset_left = -190.0
	trail.offset_right = -18.0
	trail.offset_top = 16.0
	trail.offset_bottom = 36.0
	trail.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	button.add_child(trail)
	return button


func _set_shop_cat(ident: String) -> void:
	shop_cat = ident
	_paint_shop()


func _paint_shop() -> void:
	if profile != null:
		_paint_purse()
	if premium.has("shop"):
		_redraw_soon()
		return
	if shop_list == null or shop_seg == null:
		return
	shop_seg.set_current(maxi(0, ClubEconomy.CATS.find(shop_cat)))
	if screen != "shop":
		return
	for child in shop_list.get_children():
		shop_list.remove_child(child)
		child.queue_free()
	# Rinks earn a full-width picture. Everything else sits two up.
	shop_list.columns = 1 if shop_cat == "rinks" else 2
	var step := 0
	for product in ClubEconomy.products():
		if str(product.get("cat", "")) != shop_cat:
			continue
		var card := _product_card(product)
		shop_list.add_child(card)
		if step < 8 and not dump_quiet and not _effects_off():
			card.modulate.a = 0.0
			create_tween().tween_property(card, "modulate:a", 1.0, 0.25).set_delay(0.04 * float(step))
		step += 1
	_redraw_soon()


func _open_shop(cat: String) -> void:
	shop_cat = cat
	_show("shop")


func _product_card(product: Dictionary) -> Control:
	var ident := str(product["id"])
	var kind := str(product.get("kind", ""))
	var gold := int(product.get("gold", 0))
	var diamonds := int(product.get("diamonds", 0))
	var owned: bool = profile != null and bool(profile.owns_item(ident))
	var qty := 0
	if kind == "pack" or kind == "pack3":
		qty = profile.special_count(str(product.get("payload", ""))) if profile != null else 0
		owned = false
	var equipped := _product_equipped(product)
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_FILL
	card.clip_children = Control.CLIP_CHILDREN_AND_DRAW
	var skin := Ui.box(Color(0.055, 0.085, 0.17, 0.97), CREAM if equipped else Color(1, 1, 1, 0.14), 2 if equipped else 1, 22, 0)
	skin.content_margin_top = 0
	skin.content_margin_bottom = 0
	card.add_theme_stylebox_override("panel", skin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	card.add_child(col)
	var art := _product_art(product)
	if art != null:
		col.add_child(art)
	var pad := MarginContainer.new()
	pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		pad.add_theme_constant_override(side, 14)
	col.add_child(pad)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 6)
	pad.add_child(body)
	var head := HBoxContainer.new()
	body.add_child(head)
	var name_lab := _label(Ui.plain(str(product["name"])), 20 if kind != "arena" else 26, CREAM, display_font)
	name_lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_child(name_lab)
	if qty > 0 or equipped:
		var tag := _label("×%d" % qty if qty > 0 else "In use", 13, GOLD if qty > 0 else Ui.GREEN, bold_font)
		tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		head.add_child(tag)
	var detail := _label(str(product.get("blurb", "")), 13, MUTED, body_font)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(detail)
	var pay := HBoxContainer.new()
	pay.add_theme_constant_override("separation", 8)
	body.add_child(pay)
	if owned and kind not in ["pack", "pack3", "exchange"]:
		var use := _button("Equipped" if equipped else "Equip", 14)
		use.custom_minimum_size = Vector2(0, 44)
		use.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_paint_button(use, Color(1, 1, 1, 0.08) if equipped else Ui.LIT, Color(1, 1, 1, 0.12), MUTED if equipped else CREAM, 15, 8)
		use.disabled = equipped
		use.pressed.connect(_buy_product.bind(ident, "gold"))
		pay.add_child(use)
	else:
		if gold > 0:
			var gold_btn := _price_button(gold, "coin")
			gold_btn.pressed.connect(_buy_product.bind(ident, "gold"))
			pay.add_child(gold_btn)
		if diamonds > 0:
			var dia_btn := _price_button(diamonds, "gem")
			dia_btn.pressed.connect(_buy_product.bind(ident, "diamonds"))
			pay.add_child(dia_btn)
		if gold <= 0 and diamonds <= 0:
			var note := _button("How to earn" if kind == "title" else "Info", 14)
			note.custom_minimum_size = Vector2(0, 44)
			note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_paint_button(note, Ui.GLASS_LIFT, Ui.HAIR, CREAM, 15, 8)
			note.pressed.connect(_buy_product.bind(ident, "gold"))
			pay.add_child(note)
	return card


func _bowl_frame(ident: String) -> Control:
	# The set of four, lit from behind in its own colour.
	var tint: Color = ClubEconomy.special_of(ident).get("fill", RED)
	var plate := Ui.Plate.new()
	plate.custom_minimum_size = Vector2(0, 120)
	plate.dress(Color(tint.r, tint.g, tint.b, 0.55), Color(tint.r * 0.4, tint.g * 0.4, tint.b * 0.4, 0.35), 0.0, Color(0, 0, 0, 0))
	var frame := TextureRect.new()
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(frame)
	if bowl_poster == null:
		return null
	frame.texture = bowl_poster.texture_of(ident) as Texture2D
	if frame.texture == null:
		bowl_poster.request(ident)
		bowl_poster.frame_ready.connect(func(done: String) -> void:
			if done == ident and is_instance_valid(frame) and bowl_poster != null:
				frame.texture = bowl_poster.texture_of(ident) as Texture2D
		)
	return plate


func _rink_frame(ident: String) -> Control:
	var frame := TextureRect.new()
	frame.custom_minimum_size = Vector2(0, 210)
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if rink_poster == null:
		return frame
	var ready: Texture2D = rink_poster.texture_of(ident) as Texture2D
	if ready != null:
		frame.texture = ready
		return frame
	rink_poster.request(ident)
	rink_poster.frame_ready.connect(func(done: String) -> void:
		if done != ident or not is_instance_valid(frame) or rink_poster == null:
			return
		frame.texture = rink_poster.texture_of(ident)
	)
	return frame


func _product_equipped(product: Dictionary) -> bool:
	if profile == null:
		return false
	var kind := str(product.get("kind", ""))
	var payload := str(product.get("payload", ""))
	var bag: Dictionary = profile.purse()
	match kind:
		"arena":
			return str(bag.get("arena", "club")) == payload
		"grass":
			return str(bag.get("grass", "championship")) == payload and str(bag.get("surface", "")) == ""
		"carpet":
			return str(bag.get("carpet", "carpet_blue")) == payload and str(bag.get("surface", "")) == ""
		"surface":
			return str(bag.get("surface", "")) == payload
		"light":
			return str(bag.get("light", "day")) == payload
		"frame":
			return str(bag.get("frame", "none")) == payload
		"title":
			return str(bag.get("title", "clubmate")) == payload
		"kit_skin":
			return str(profile.bowl_skin) == payload
		"kit_pal":
			return payload.is_valid_int() and int(profile.bowl_color) == int(payload) and not Kit.hides_colour(str(profile.bowl_skin))
	return false


func _product_art(product: Dictionary) -> Control:
	var kind := str(product.get("kind", ""))
	var payload := str(product.get("payload", ""))
	if kind == "arena":
		return _rink_frame(payload)
	if kind == "grass":
		var grass: Dictionary = ClubEconomy.grass_of(payload)
		return ShopArt.swatch(grass.get("a", Color(0.3, 0.7, 0.2)), grass.get("b", Color(0.15, 0.4, 0.14)), 48.0)
	if kind == "carpet":
		var carpet: Dictionary = ClubEconomy.carpet_of(payload)
		return ShopArt.swatch(carpet.get("a", Color(0.4, 0.6, 0.9)), carpet.get("b", Color(0.2, 0.4, 0.7)), 48.0)
	if kind == "light":
		var light: Dictionary = ClubEconomy.light_of(payload)
		var sky := float(light.get("sky", 0.0))
		var top := Color(0.34, 0.60, 0.95).lerp(Color(0.04, 0.06, 0.14), sky)
		var bottom := Color(0.70, 0.84, 0.96).lerp(Color(0.16, 0.18, 0.28), sky)
		return ShopArt.swatch(top, bottom, 48.0)
	if kind == "pack" or kind == "pack3":
		var shot := _bowl_frame(payload)
		if shot != null:
			return shot
		return ShopArt.specials(payload, 124.0)
	if kind == "kit_skin" or kind == "kit_pal":
		var fill := _bowl_fill(kind, payload)
		return ShopArt.bowls(fill, fill.lightened(0.55), 78.0)
	if kind == "frame":
		var frame: Dictionary = ClubEconomy.frame_of(payload)
		return ShopArt.swatch(frame.get("color", GOLD), INK, 36.0)
	return null


func _bowl_fill(kind: String, payload: String) -> Color:
	if kind == "pack" or kind == "pack3":
		return ClubEconomy.special_of(payload).get("fill", RED)
	if kind == "kit_pal" and payload.is_valid_int():
		return Kit.palette(int(payload)).get("a", RED)
	match payload:
		"carbon":
			return Color(0.16, 0.16, 0.18)
		"marble":
			return Color(0.90, 0.90, 0.92)
		"metal":
			return Color(0.72, 0.76, 0.82)
		"flame":
			return Color(0.92, 0.32, 0.08)
		"galaxy":
			return Color(0.28, 0.16, 0.62)
		"camo":
			return Color(0.28, 0.42, 0.18)
		"arctic":
			return Color(0.78, 0.88, 0.94)
		"desert":
			return Color(0.76, 0.58, 0.32)
		"digital":
			return Color(0.22, 0.48, 0.28)
		"urban":
			return Color(0.42, 0.44, 0.48)
		"both":
			return RED
	return RED


func _buy_product(ident: String, pay: String = "gold") -> void:
	if profile == null:
		return
	var product: Dictionary = ClubEconomy.product_of(ident)
	var kind := str(product.get("kind", ""))
	if kind == "info":
		_toast("Gold from play. Diamonds from exchange or the store.")
		return
	if kind == "iap":
		_toast("Apple and Google diamond packs wait for the store build.")
		return
	if kind == "kit_paint" and profile.may_paint():
		kit_tab = "bowl"
		kit_pane = 2
		_show("customise")
		return
	if ClubEconomy.owns(profile.purse(), ident) and kind not in ["pack", "pack3", "exchange"]:
		profile.equip_look(kind, str(product.get("payload", "")))
		_toast("Equipped %s." % product.get("name", ident))
		_paint_shop()
		_sync_identity()
		return
	var err: String = profile.buy_product(ident, pay)
	if err != "":
		_toast(err)
		return
	_toast("Bought %s." % product.get("name", ident))
	_paint_shop()
	_sync_identity()


func _theme_orb(skin_id: String, caption: String) -> Button:
	var button := _button("", 11)
	button.custom_minimum_size = Vector2(0, 92)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.set_meta("skin_id", skin_id)
	button.pressed.connect(_pick_skin.bind(skin_id))
	var orb := TextureRect.new()
	orb.name = "Orb"
	orb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	orb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	orb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	orb.set_anchors_preset(Control.PRESET_TOP_WIDE)
	orb.offset_top = 9.0
	orb.offset_bottom = 65.0
	button.add_child(orb)
	var label := _label(Ui.plain(caption), 12, CREAM, bold_font)
	label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	label.offset_top = -23.0
	label.offset_bottom = -7.0
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.add_child(label)
	return button


func _title(text: String) -> Label:
	var label := _label(text, 36, CREAM, display_font)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
	label.add_theme_constant_override("shadow_offset_y", 3)
	return label


func _kicker(text: String) -> Label:
	return _label(text, 13, MUTED, bold_font)


func _glyph(text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if emoji_font != null:
		label.add_theme_font_override("font", emoji_font)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", CREAM)
	return label


func _wrapped(text: String) -> Label:
	var label := _label(text, 15, MUTED, body_font)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _switch_row(title: String, on_press: Callable) -> Button:
	var button := _button("", 14)
	button.custom_minimum_size = Vector2(0, 60)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_paint_button(button, Ui.GLASS, Ui.HAIR, CREAM, 18, 16)
	var heading := _label(title, 16, CREAM, bold_font)
	heading.position = Vector2(18, 0)
	heading.size = Vector2(300, 60)
	heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	button.add_child(heading)
	var pill := Ui.Toggle.new()
	pill.name = "Pill"
	pill.anchor_left = 1.0
	pill.anchor_right = 1.0
	pill.offset_left = -72.0
	pill.offset_right = -16.0
	pill.offset_top = 14.0
	pill.offset_bottom = 46.0
	button.add_child(pill)
	button.pressed.connect(_tap)
	if on_press.is_valid():
		button.pressed.connect(on_press)
	return button


func _stat_cell(grid: GridContainer, caption: String) -> Label:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var skin := Ui.box(Ui.GLASS, Ui.HAIR, 1, 18, 14)
	skin.content_margin_top = 12
	skin.content_margin_bottom = 12
	card.add_theme_stylebox_override("panel", skin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	col.add_child(_label(caption, 12, MUTED, bold_font))
	var value := _label("—", 18, CREAM, bold_font)
	value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(value)
	card.add_child(col)
	grid.add_child(card)
	return value


func _look_tile(title: String, icon: String, on_press: Callable) -> Button:
	var button := _button(title, 15)
	button.custom_minimum_size = Vector2(0, 64)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_paint_button(button, Ui.GLASS, Ui.HAIR, CREAM, 18, 56)
	var mark := Ui.Icon.new(icon, GOLD)
	mark.position = Vector2(18, 20)
	mark.size = Vector2(24, 24)
	button.add_child(mark)
	button.pressed.connect(_tap)
	if on_press.is_valid():
		button.pressed.connect(on_press)
	return button


func _row_button(text: String, on_press: Callable) -> Button:
	var button := _button(text, 16)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size = Vector2(0, 56)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_paint_button(button, Ui.GLASS_LIFT, Ui.HAIR, CREAM, 18, 18)
	button.pressed.connect(_tap)
	_chevron(button)
	if on_press.is_valid():
		button.pressed.connect(on_press)
	return button


func _primary(text: String, on_press: Callable) -> Button:
	var button := _button(text, 24)
	button.set_meta("cta", true)
	button.add_theme_font_override("font", display_font)
	button.custom_minimum_size = Vector2(0, 64)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_paint_button(button, GOLD, GOLD, INK, 22, 12)
	button.pressed.connect(_tap)
	button.pressed.connect(on_press)
	return button


func _chevron(button: Button) -> void:
	var mark := Ui.Icon.new("next", CREAM)
	mark.name = "Chevron"
	mark.anchor_left = 1.0
	mark.anchor_right = 1.0
	mark.anchor_top = 0.5
	mark.anchor_bottom = 0.5
	mark.offset_left = -34.0
	mark.offset_right = -16.0
	mark.offset_top = -9.0
	mark.offset_bottom = 9.0
	button.add_child(mark)


func _price_button(amount: int, kind: String) -> Button:
	var button := _button("", 14)
	button.custom_minimum_size = Vector2(0, 44)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if kind == "gem":
		_paint_button(button, Color(0.13, 0.30, 0.62), Color(0.60, 0.84, 1.0, 0.55), CREAM, 15, 8)
		row.add_child(ShopArt.gem(18))
		row.add_child(_label(str(amount), 15, CREAM, bold_font))
	else:
		_paint_button(button, GOLD, GOLD, INK, 15, 8)
		row.add_child(ShopArt.coin(20))
		row.add_child(_label(str(amount), 15, INK, bold_font))
	button.add_child(row)
	return button


func _button(text: String, font_size: int) -> Button:
	var button := Button.new()
	button.text = text
	button.add_theme_font_override("font", bold_font)
	button.add_theme_font_size_override("font_size", font_size)
	button.focus_mode = Control.FOCUS_NONE
	# Fire on the press. Waiting for release made a small finger move
	# cancel the tap, so it felt like the button clicked off.
	button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	Ui.springy(button)
	return button


func _label(text: String, font_size: int, color: Color, font: Font) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _gap(height: float) -> Control:
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, height)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return gap


func _mark_rect() -> TextureRect:
	var mark := TextureRect.new()
	mark.texture = logo_tex
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return mark


func _set_box(node: Control, pos: Vector2, box: Vector2) -> void:
	if node == null:
		return
	node.custom_minimum_size = box
	node.position = pos
	node.size = box


func _place(parent: Control, node: Control, pos: Vector2, box: Vector2) -> void:
	_set_box(node, pos, box)
	parent.add_child(node)


func _paint_button(button: Button, fill: Color, border: Color, font_color: Color, radius: int, side: int, width: int = 1) -> void:
	Ui.paint(button, fill, border, font_color, radius, side, width)


func _flat(fill: Color, border: Color, width: int, radius: int, side: int) -> StyleBoxFlat:
	return Ui.box(fill, border, width, radius, side)


func _chrome(fill: Color, border: Color, width: int, radius: int, side: int, _lift: float, _shade: Color) -> StyleBoxFlat:
	return Ui.box(fill, border, width, radius, side)


func _style_edit(edit: LineEdit) -> void:
	edit.add_theme_font_override("font", bold_font)
	edit.add_theme_font_size_override("font_size", 18)
	edit.add_theme_color_override("font_color", CREAM)
	edit.add_theme_color_override("font_placeholder_color", Color(1, 1, 1, 0.42))
	edit.add_theme_color_override("caret_color", GOLD)
	edit.add_theme_stylebox_override("normal", Ui.box(Color(0.0, 0.01, 0.05, 0.55), Color(1, 1, 1, 0.16), 1, 16, 16))
	edit.add_theme_stylebox_override("focus", Ui.box(Color(0.0, 0.01, 0.05, 0.72), CREAM, 2, 16, 16))


func _effects_off() -> bool:
	return profile != null and bool(profile.purse().get("effects_off", false))


## Which shot of the green sits behind each screen, and how dark it runs.
func _stage_for(next: String, secs: float = 0.45) -> void:
	if stage == null or backdrop == null:
		return
	var shot := "wide"
	var grade := {"soft": 1.0, "shade": 0.52, "shade_top": 0.5, "shade_low": 0.6, "low_from": 0.5}
	match next:
		"splash":
			shot = "splash"
			grade = {"soft": 0.0, "shade": 0.0, "shade_top": 0.2, "shade_low": 0.75, "low_from": 0.55}
		"home":
			shot = "home"
			grade = {"soft": 0.0, "shade": 0.0, "shade_top": 0.45, "shade_low": 0.90, "low_from": 0.52}
		"setup":
			shot = "board" if rink == "crokinole" else "rink"
			grade = {"soft": 0.0, "shade": 0.0, "shade_top": 0.45, "shade_low": 0.92, "low_from": 0.22}
		"lobby":
			shot = "lobby"
			grade = {"soft": 0.0, "shade": 0.0, "shade_top": 0.55, "shade_low": 0.92, "low_from": 0.32}
		"customise":
			shot = "studio" if kit_tab == "bowl" else "disc"
			grade = {"soft": 0.0, "shade": 0.0, "shade_top": 0.5, "shade_low": 0.90, "low_from": 0.34}
		"profile":
			shot = "home"
			grade = {"soft": 0.0, "shade": 0.12, "shade_top": 0.5, "shade_low": 0.94, "low_from": 0.26}
	stage.set_arena(view_arena if next == "setup" else _hold_rink_ident())
	stage.go(shot, secs <= 0.0)
	stage.set_view(_view_size(), float(grade["soft"]) > 0.5)
	backdrop.grade(grade, secs)
	_wet_stage()


## Screens arrive in a short wave, top to bottom, instead of all at once.
func _enter(next: String) -> void:
	for item in _entering:
		if is_instance_valid(item[0]):
			item[0].modulate.a = item[1]
	_entering.clear()
	if _enter_tween != null:
		_enter_tween.kill()
	var page := pages.get(next) as Control
	if page == null or dump_quiet or _effects_off() or not is_inside_tree():
		return
	if next == "splash":
		return
	if premium.has(next):
		# Painted pages are simply there when you tap.
		return
	var parts: Array = []
	for child in page.get_children():
		if child is ScrollContainer:
			for box in child.find_children("*", "VBoxContainer", true, false):
				parts.append_array(box.get_children())
				break
		else:
			parts.append(child)
	_enter_tween = create_tween().set_parallel(true)
	_enter_tween.tween_interval(0.01)
	var step := 0
	for part in parts:
		if not (part is Control) or not part.visible or part is ColorRect or step > 14:
			continue
		var goal: float = part.modulate.a
		_entering.append([part, goal])
		part.modulate.a = 0.0
		var wait := 0.035 * float(step)
		_enter_tween.tween_property(part, "modulate:a", goal, 0.26).set_delay(wait)
		if part.size.y > 1.0 and part.size.y < 420.0:
			part.pivot_offset = part.size * 0.5
			part.scale = Vector2(0.93, 0.93)
			_enter_tween.tween_property(part, "scale", Vector2.ONE, 0.38).set_delay(wait).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		step += 1


func stage_soft() -> bool:
	if live_layer != null and live_layer.visible:
		return false
	return screen not in ["splash", "home", "setup", "lobby", "profile", "customise"]


func _home_pick(target: String) -> void:
	match target:
		"solo":
			_launch_solo()
		"live":
			_open_lobby()
		"range":
			_launch_range()
		_:
			_tap()
			_show(target)


## Gold and diamonds, one tap from the shop.
func _purse_pill() -> Button:
	var pill := _button("", 14)
	pill.custom_minimum_size = Vector2(0, 40)
	_paint_button(pill, Ui.GLASS, Ui.HAIR, CREAM, 20, 0)
	pill.pressed.connect(func() -> void:
		_tap()
		_show("shop")
	)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 6)
	row.position = Vector2(12, 9)
	pill.add_child(row)
	row.add_child(ShopArt.coin(20))
	var gold := _label("0", 15, CREAM, bold_font)
	row.add_child(gold)
	row.add_child(_gap(0))
	row.add_child(ShopArt.gem(16))
	var gems := _label("0", 15, CREAM, bold_font)
	row.add_child(gems)
	purse_pills.append([pill, row, gold, gems])
	return pill


func _paint_purse() -> void:
	for item in purse_pills:
		item[2].text = str(profile.gold())
		item[3].text = str(profile.diamonds())
		item[0].custom_minimum_size = Vector2(item[1].get_combined_minimum_size().x + 26.0, 40.0)


func _segment(captions: Array, pick: Callable) -> Ui.Segment:
	var seg := Ui.Segment.new(PackedStringArray(captions), bold_font, 13)
	seg.picked.connect(func(i: int) -> void:
		_tap()
		pick.call(i)
	)
	return seg


func _sheet_row(page: Control, title: String, seg: Ui.Segment) -> Array:
	var name_lab := _label(title, 12, MUTED, bold_font)
	name_lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	page.add_child(name_lab)
	page.add_child(seg)
	return [name_lab, seg]


## Label on the left, choices on the right. Returns how tall the sheet ran.
func _lay_rows(rows: Array, at: Vector2, w: float, row_h: float, gap: float) -> float:
	var y := at.y + 12.0
	for row in rows:
		if not row[1].visible:
			continue
		_set_box(row[0], Vector2(at.x + 16.0, y), Vector2(92.0, row_h))
		_set_box(row[1], Vector2(at.x + 108.0, y), Vector2(w - 118.0, row_h))
		y += row_h + gap
	return y - gap + 12.0 - at.y


func _show_row(rows: Array, seg: Ui.Segment, on: bool) -> void:
	for row in rows:
		if row[1] == seg:
			row[0].visible = on
			row[1].visible = on


func _count_rows(rows: Array) -> int:
	var out := 0
	for row in rows:
		if row[1].visible:
			out += 1
	return out


func _step_rink(by: int) -> void:
	_tap()
	var at := 0
	for i in ClubEconomy.ARENAS.size():
		if str(ClubEconomy.ARENAS[i]["id"]) == view_arena:
			at = i
	view_arena = str(ClubEconomy.ARENAS[posmod(at + by, ClubEconomy.ARENAS.size())]["id"])
	if _arena_open(view_arena):
		play_arena = view_arena
	_sync_setup()
	backdrop.blink(func() -> void:
		if screen == "setup":
			stage.set_arena(view_arena)
			_wet_stage()
	)


func _wet_stage() -> void:
	if stage != null:
		stage.set_rain([0.0, 0.0, 0.42, 1.0][clampi(play_rain, 0, 3)] if screen == "setup" and rink == "lawn" else 0.0)


## A rink you do not own yet can be looked at, not played.
func _press_play() -> void:
	if rink == "lawn" and not _arena_open(view_arena):
		_open_shop("rinks")
		return
	_launch("ai" if kind == "classic" else "local")


## A name and one line under it, sat beneath a bowl on the green.
func _plate_name(align: HorizontalAlignment) -> Control:
	var out := Control.new()
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var who := _label("", 26, CREAM, display_font)
	who.name = "Name"
	who.set_anchors_preset(Control.PRESET_TOP_WIDE)
	who.offset_bottom = 32.0
	who.horizontal_alignment = align
	who.clip_text = true
	who.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	who.add_theme_constant_override("shadow_offset_y", 2)
	out.add_child(who)
	var line := _label("", 13, MUTED, bold_font)
	line.name = "Line"
	line.set_anchors_preset(Control.PRESET_TOP_WIDE)
	line.offset_top = 32.0
	line.offset_bottom = 50.0
	line.horizontal_alignment = align
	out.add_child(line)
	return out


func _live_name(align: HorizontalAlignment) -> Label:
	var out := _label("", 30, CREAM, display_font)
	out.horizontal_alignment = align
	out.clip_text = true
	out.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	out.add_theme_constant_override("shadow_offset_y", 2)
	live_panel.add_child(out)
	return out


func _live_button(text: String, on_press: Callable) -> Button:
	var button := _button(text, 16)
	_paint_button(button, Ui.GLASS_LIFT, Ui.HAIR, CREAM, 18, 12)
	button.pressed.connect(on_press)
	live_panel.add_child(button)
	return button


## The camera walks over to the green when a search opens, and back after.
## A premium page paints the whole screen, so the 3D green behind it rests.
## A search opened from one of those pages puts the page away for a while.
func _rest_stage() -> bool:
	var live: bool = live_layer != null and live_layer.visible
	var over: bool = (premium.has(screen) or live) and not _welcome_cover_on()
	if premium.has(screen):
		premium[screen].visible = over and not live
	nav.visible = screen in HUB_PAGES and not live and not _welcome_cover_on()
	stage.set_open(not over)
	backdrop.visible = not over
	return over


func _on_live_layer() -> void:
	if stage == null or root == null or not root.visible:
		return
	var covered := _rest_stage()
	if live_layer.visible:
		stage.set_arena(_hold_rink_ident())
		stage.set_rain(0.0)
		stage.go("search" if live_mode == "open" else "versus")
		stage.set_view(_view_size(), false)
	else:
		_redraw_soon()
		stage.warm_up(false)
		if not covered and (starting == null or not starting.visible):
			_stage_for(screen)
			_layout_lobby(_view_size(), _safe_pad())


## The hit when two players are set: flash, the letters land, the camera leans in.
func _slam_versus(fill: Color, mark: String, who: String, line: String) -> void:
	live_pulse.on = false
	live_pulse.queue_redraw()
	live_them_name.text = who
	live_them_rating.text = line
	live_them_letter.text = mark
	live_them_letter.add_theme_color_override("font_color", LiveFaces.ink_for(fill))
	live_them_chip.add_theme_stylebox_override("panel", Ui.box(fill, Color(1, 1, 1, 0.85), 2, int(live_them_chip.size.x * 0.5), 0))
	live_them_chip.modulate.a = 1.0
	stage.set_rival_color(fill)
	stage.punch()
	if feel != null:
		feel.ding()
	live_hold_vs.text = "VS"
	live_hold_vs.visible = true
	live_hold_vs.scale = Vector2(3.2, 3.2)
	live_hold_vs.modulate.a = 0.0
	live_flash.color = Color(1, 1, 1, 0.0 if _effects_off() else 0.45)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(live_hold_vs, "scale", Vector2.ONE, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(live_hold_vs, "modulate:a", 1.0, 0.12)
	tween.tween_property(live_flash, "color:a", 0.0, 0.40)


## Drag the bowl and it turns with you. Let go and it carries on.
func _on_kit_spin(event: InputEvent) -> void:
	if stage == null:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		stage.hold(event.pressed)
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		stage.turn(event.relative)


func _layout_kit(view: Vector2, pad: Vector2) -> void:
	if kit_sheet == null or nav == null:
		return
	var wide := view.x
	var x := 16.0
	var w := wide - 32.0
	var foot := nav.position.y - 10.0
	var sheet_y := maxf(view.y * 0.47, pad.x + 330.0)
	_set_box(kit_title, Vector2(x + 4.0, pad.x + 4.0), Vector2(w - 180.0, 44.0))
	_set_box(kit_kind_seg, Vector2(wide - x - 160.0, pad.x + 5.0), Vector2(160.0, 44.0))
	var top := pad.x + 56.0
	_set_box(kit_spin, Vector2(0.0, top), Vector2(wide, sheet_y - 60.0 - top))
	_set_box(kit_caption, Vector2(x, sheet_y - 84.0), Vector2(w, 20.0))
	_set_box(kit_slot_seg, Vector2(x, sheet_y - 56.0), Vector2(w, 46.0))
	_set_box(kit_sheet, Vector2(x, sheet_y), Vector2(w, foot - sheet_y))
	_set_box(kit_pane_seg, Vector2(x + 10.0, sheet_y + 10.0), Vector2(w - 20.0, 44.0))
	var y := sheet_y + 62.0
	if kit_cover_seg.visible:
		_set_box(kit_cover_seg, Vector2(x + 10.0, y), Vector2(w - 20.0, 40.0))
		y += 48.0
	_set_box(kit_use, Vector2(x + 10.0, foot - 70.0), Vector2(w - 20.0, 60.0))
	_set_box(kit_scroll, Vector2(x + 12.0, y + 4.0), Vector2(w - 24.0, foot - 78.0 - y - 4.0))
	if screen == "customise" and stage != null:
		stage.frame_at((top + (sheet_y - 90.0 - top) * 0.52) / view.y)


func _round_button(icon: String, on_press: Callable) -> Button:
	var button := _button("", 14)
	button.custom_minimum_size = Vector2(54, 54)
	button.size = Vector2(54, 54)
	_paint_button(button, Ui.GLASS_LIFT, Ui.HAIR, CREAM, 19, 0)
	var mark := Ui.Icon.new(icon, CREAM)
	mark.set_anchors_preset(Control.PRESET_FULL_RECT)
	mark.offset_left = 16.0
	mark.offset_right = -16.0
	mark.offset_top = 13.0
	mark.offset_bottom = -19.0
	button.add_child(mark)
	if on_press.is_valid():
		button.pressed.connect(on_press)
	return button


func _live_searching_now() -> bool:
	return live_mode == "open" and live_spin_phase == "spin"


func _on_club_count(_result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if code != 200:
		return
	var seen: Variant = JSON.parse_string(body.get_string_from_utf8())
	if typeof(seen) == TYPE_DICTIONARY:
		var tables := int(seen.get("tables", 0))
		if tables > 0:
			live_club_note = "1 match on now" if tables == 1 else "%d matches on now" % tables


## The log only says what has happened. Reached, signed in, in the queue.
func _tick_search(delta: float) -> void:
	if not live_searching or not _live_searching_now():
		return
	live_clock += delta
	var reached: bool = live_net != null and live_net._ws != null and live_net._ws.get_ready_state() == WebSocketPeer.STATE_OPEN
	var signed: bool = reached and bool(live_net.signed)
	var limit := LIVE_SEARCH_WAIT if reached else LIVE_OFFLINE_WAIT
	var left := maxf(0.0, limit - live_clock)
	live_reached = reached
	live_left = left
	live_part = clampf(live_clock / limit, 0.0, 1.0)
	if reached:
		live_log[0].say("done", "In the club", live_club_note)
	elif live_clock > 2.5:
		live_log[0].say("run", "Still trying the club", "no answer yet")
	if signed:
		live_log[1].say("done", "Signed in as %s" % str(profile.player_name))
	elif reached and live_clock > 5.0:
		# The search does not wait on the name, so neither does the player.
		live_log[1].say("miss", "Name not confirmed, still searching")
	elif reached:
		live_log[1].say("run", "Signing in")
	if reached:
		live_log[2].say("run", "Looking for a live player", "0:%02d" % mini(59, int(live_clock)))
	if live_auto:
		live_log[3].say("wait" if left > 4.0 else "run", "Club player steps in", "in %d" % int(ceil(left)))
		live_bar.value = clampf(live_clock / limit, 0.0, 1.0)
		if left <= 0.0:
			_play_club_ai()
	else:
		live_log[3].say("wait", "Club player on standby", "when you say")
		live_bar.value = 0.0


func _keep_looking() -> void:
	_tap()
	live_auto = not live_auto
	live_keep_button.text = "Keep looking" if live_auto else "Bring one in"
	if live_auto:
		live_clock = 0.0


func _on_warm_drag(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			live_drag_from = event.position
			return
		var by: Vector2 = event.position - live_drag_from
		live_cue.show_pull(Vector2.ZERO, Vector2.ZERO)
		if by.length() > 14.0 and stage.flick(by):
			live_rival_tag.text = "Rolling"
			if feel != null:
				feel.release(clampf(by.length() / 170.0, 0.0, 1.0))
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		if stage.can_flick():
			live_cue.show_pull(stage.bowl_on_screen() * _view_size(), event.position - live_drag_from)


func _on_warm_rolled(gap: float) -> void:
	if not _live_searching_now():
		return
	var word := "Toucher" if gap < 0.02 else "%.2f m from the jack" % gap
	if live_warm_best < 0.0 or gap < live_warm_best:
		live_warm_best = gap
		live_rival_tag.text = "%s  ·  best yet" % word
		if feel != null:
			feel.ding()
	else:
		live_rival_tag.text = "%s  ·  best %.2f m" % [word, live_warm_best]


func _build_premium() -> void:
	ranked = RankedData.new()
	ranked.profile = profile
	events = EventsData.new(self)
	stand = BowlStand.new()
	stand.visible = true
	root.add_child(stand)
	stand.position = Vector2(-4000, 0)
	stand.photographed.connect(_paint_my_bowl)
	for ident in PREMIUM_PAGES:
		if pages.has(ident):
			var before := pages[ident] as Control
			before.visible = false
			pages.erase(ident)
			before.name = "Before_%s" % ident
		var page = PREMIUM_PAGES[ident].new()
		page.name = "Premium_%s" % ident
		page.visible = false
		root.add_child(page)
		page.attach(self)
		premium[ident] = page
		pages[ident] = page
	if career_sheet != null:
		# The settings sheet lived inside the old career page.
		career_sheet.get_parent().remove_child(career_sheet)
		root.add_child(career_sheet)
		career_sheet.z_index = 6


## A picture of any bowl. Plain colours are painted already.
func bowl_picture(kit: Dictionary, slot: int = -1) -> Texture2D:
	var skin := str(kit.get("bowl_skin", ""))
	if not kit.has("special") and skin in ["both", "club"]:
		return PremiumKit.bowl_tex(str(Kit.palette(int(kit.get("bowl_color", 0)))["id"]))
	return stand.photo(kit, slot)


func disc_picture(skin: String, color: int) -> Texture2D:
	return stand.photo({"disc": true, "disc_skin": skin, "disc_color": color})


func bowl_face() -> String:
	if str(profile.bowl_skin) in ["both", "club"]:
		return profile.bowl_ident()
	var shot: Texture2D = stand.photo(profile.kit(), int(profile.bowl_slot))
	if shot == null:
		return profile.bowl_ident()
	PremiumKit.mine = shot
	return "me"


func _paint_my_bowl() -> void:
	# New tabs under a finger would lose the tap.
	while Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		await get_tree().process_frame
	_paint_nav(screen)
	if premium.has(screen):
		_redraw_soon()


## Your picture in a ring, or your letter on your colour.
func face_badge(parent: Node, x: float, y: float, side: float, ring: Color, letter_of: String = "") -> void:
	var rim := PremiumKit.picture(parent, null, x, y, side, side, side * 0.5, ring)
	rim.clip_children = CanvasItem.CLIP_CHILDREN_DISABLED
	var gap := maxf(3.0, side * 0.045)
	var photo: Texture2D = LiveFaces.load_photo() if profile.face_photo else null
	var fill: Color = profile.face_color()
	PremiumKit.picture(parent, photo, x + gap, y + gap, side - gap * 2.0, side - gap * 2.0, side * 0.5, fill)
	if photo == null:
		var letter := PremiumKit.text(parent, letter_of if letter_of != "" else _initial(), x, y, side, side, side * 0.5, LiveFaces.ink_for(fill), "black", HORIZONTAL_ALIGNMENT_CENTER)
		letter.remove_theme_color_override("font_shadow_color")


## Redraw the page once the finger is off it. Drawing it again under a press
## would throw away the button being pressed.
func _redraw_soon() -> void:
	if _redraw_queued or not is_inside_tree():
		return
	_redraw_queued = true
	await get_tree().process_frame
	while Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		await get_tree().process_frame
	_redraw_queued = false
	if premium.has(screen) and premium[screen].visible:
		premium[screen].rebuild()


func _build_covers() -> void:
	for made in [["starting", starting, StartingLayer], ["welcome", identity_layer, WelcomeLayer], ["face", face_layer, PopupLayer], ["invite", invite_layer, PopupLayer], ["ask", choice_layer, PopupLayer]]:
		var host := made[1] as Control
		for child in host.get_children():
			child.visible = child == identity_edit
		var page = made[2].new()
		page.name = "Cover"
		host.add_child(page)
		page.attach(self)
		covers[made[0]] = page
	rink_poster.request(_hold_rink_ident())
	# The little message bar, in the same metal as the buttons.
	toast.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var bar := PremiumKit.PlateScript.new()
	bar.dress(PremiumKit.box("goldcard"), 32.0 * PremiumKit.S)
	bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	toast.add_child(bar)
	toast.move_child(bar, 0)
	toast_label.add_theme_font_override("font", PremiumKit.EXTRA)
	toast_label.add_theme_font_size_override("font_size", 20)


func _build_result_layer() -> void:
	result_layer = ResultLayer.new()
	result_layer.name = "ResultLayer"
	result_layer.visible = false
	root.add_child(result_layer)
	result_layer.attach(self)


func _fill_board_box(box: VBoxContainer, rows: Array, monthly: bool) -> void:
	if box == null:
		return
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()
	if rows.is_empty():
		box.add_child(_wrapped("Nobody is on this board yet. A new player starts at 1000."))
		return
	var place := 1
	for item in rows:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var row: Dictionary = item
		var rating := int(row.get("rating", ClubRating.START))
		var games := int(row.get("games", 0))
		var wins := int(row.get("wins", 0))
		var losses := int(row.get("losses", 0))
		var heading := "%d  %s" % [place, str(row.get("name", "Player"))]
		var trail := ""
		if monthly:
			trail = "%d wins  ·  %d games" % [int(row.get("month_wins", 0)), int(row.get("month_games", games))]
		else:
			trail = "%s  ·  %dW %dL  ·  %d games" % [ClubRating.line(rating, games), wins, losses, games]
		var card := _wide_card(heading, trail, "")
		var trail_lab := card.get_node_or_null("Trail") as Label
		if trail_lab != null:
			trail_lab.text = ""
		for child in card.get_children():
			if child is Label and str(child.name) != "Heading" and str(child.name) != "Trail":
				var detail := child as Label
				detail.size = Vector2(640, 40)
				detail.clip_text = true
		card.disabled = true
		box.add_child(card)
		place += 1


func _index_standings(payload: Dictionary) -> void:
	club_standings = {}
	for key in ["rating", "month_wins"]:
		var rows: Variant = payload.get(key, [])
		if typeof(rows) != TYPE_ARRAY:
			continue
		for item in rows:
			if typeof(item) != TYPE_DICTIONARY:
				continue
			var who := str(item.get("name", "")).strip_edges().to_lower()
			if who != "":
				club_standings[who] = item


func _local_board_payload() -> Dictionary:
	var you := _you_board_row()
	return {
		"month": str(you.get("month", ClubRating.month_key())),
		"month_title": ClubRating.month_title(str(you.get("month", ""))),
		"rating": [you],
		"month_wins": [you],
	}


func _on_board(msg: Dictionary) -> void:
	last_board = msg
	ranked.take_board(msg)
	_redraw_soon()
	_index_standings(msg)
	_paint_rating_board(msg)
	_paint_friends()


func _on_rated(change: Dictionary) -> void:
	if result_layer != null:
		result_layer.correct(int(change.get("after", 0)), int(change.get("delta", 0)))
	_request_rating_board()


func _on_standing(card: Dictionary) -> void:
	if profile == null:
		return
	ranked.take_standing(card)
	profile.apply_server_card(card)
	_take_league_prize(card)
	send_owed_club()
	events.send_owed()
	_sync_identity()
	_redraw_soon()
	if screen == "rankings":
		var payload := last_board if not last_board.is_empty() else _local_board_payload()
		_paint_rating_board(payload)


func _on_tab(ident: String) -> void:
	_tap()
	_show(ident)



func _open_play() -> void:
	_tap()
	_show("games")



func _play_ranked() -> void:
	_quick_live()


func _paint_rating_board(payload: Dictionary) -> void:
	if payload.is_empty():
		return
	last_board = payload
	_index_standings(payload)
	if board_season != null:
		var title := str(payload.get("month_title", ClubRating.month_title()))
		var you := _you_board_row()
		board_season.text = "%s is the online season. You are %s. This month %d wins and %d losses in %d games. All-time %d wins and %d losses. Wins on this board reset on the 1st. The rating stays." % [
			title,
			ClubRating.line(int(you.get("rating", ClubRating.START)), int(you.get("games", 0))),
			int(you.get("month_wins", 0)),
			int(you.get("month_losses", 0)),
			int(you.get("month_games", 0)),
			int(you.get("wins", 0)),
			int(you.get("losses", 0)),
		]
	_fill_board_box(board_rating_box, _with_you(payload.get("rating", []) if typeof(payload.get("rating", [])) == TYPE_ARRAY else []), false)
	_fill_board_box(board_month_box, _with_you(payload.get("month_wins", []) if typeof(payload.get("month_wins", [])) == TYPE_ARRAY else []), true)


func _preview_board() -> Dictionary:
	var month := ClubRating.month_title()
	return {
		"month_title": month,
		"rating": [
			{"name": "Sable", "rating": 1280, "games": 22, "wins": 16, "losses": 6, "month_wins": 4},
			{"name": "Vesper", "rating": 1000, "games": 0, "wins": 0, "losses": 0, "month_wins": 0},
			{"name": "Marlow", "rating": 880, "games": 9, "wins": 3, "losses": 6, "month_wins": 1},
			_you_board_row(),
		],
		"month_wins": [
			{"name": "Sable", "rating": 1280, "games": 22, "wins": 16, "losses": 6, "month_wins": 4, "month_losses": 1, "month_games": 5},
			{"name": "Marlow", "rating": 880, "games": 9, "wins": 3, "losses": 6, "month_wins": 1, "month_losses": 2, "month_games": 3},
			_you_board_row(),
		],
	}


func _redraw_premium() -> void:
	if premium.has(screen):
		premium[screen].rebuild()


func _request_rating_board() -> void:
	_ensure_live_net()
	if live_net != null:
		live_net.request_board(Array(profile.friends) if profile != null else [])


func _standing_line(who: String) -> String:
	var key := who.strip_edges().to_lower()
	if not club_standings.has(key):
		return ClubRating.line(ClubRating.START, 0)
	var row: Dictionary = club_standings[key]
	return "%s  ·  %dW" % [ClubRating.line(int(row.get("rating", ClubRating.START)), int(row.get("games", 0))), int(row.get("wins", 0))]


func _sync_career_labels() -> void:
	if profile == null:
		return
	var season: Dictionary = ClubCareer.skip_idle_weeks(profile.season())
	profile.career = season
	profile.save_profile()
	var fixture: Dictionary = ClubCareer.next_fixture(season)
	var week := int(season.get("week", 0))
	if career_week_label != null:
		career_week_label.text = "Year %d  ·  %s  ·  Week %d / 52" % [
			int(season.get("year", 1)),
			ClubCareer.division_title(ClubCareer.division_of(season)),
			clampi(week + 1, 1, 52),
		]
	if career_bulletin != null:
		career_bulletin.text = str(season.get("bulletin", ""))
	_paint_career_path(season)
	_paint_career_form(season)
	if fixture.is_empty():
		if career_kind_label != null:
			career_kind_label.text = "Year done"
		if career_fixture_title != null:
			career_fixture_title.text = "Season done"
		if career_fixture_body != null:
			career_fixture_body.text = "The table is final. A new year starts when you are ready."
		if career_forecast != null:
			career_forecast.text = "Still"
		if career_play_btn != null:
			career_play_btn.text = "New year"
	else:
		var kind := str(fixture.get("kind", "bye"))
		var them := str(fixture.get("them", ""))
		var playable := ClubCareer.is_playable(season, fixture)
		if career_kind_label != null:
			career_kind_label.text = ClubCareer.kind_title(kind)
		if career_fixture_title != null:
			if playable:
				career_fixture_title.text = them
			elif kind == "bye":
				career_fixture_title.text = "Table week"
			else:
				career_fixture_title.text = "Not called"
		if career_fixture_body != null:
			season["arena"] = str(profile.purse().get("arena", "club"))
			career_fixture_body.text = ClubCareer.format_line(fixture, season)
			if playable and them != "":
				career_fixture_body.text += " " + ClubCareer.quality_line(season, them)
		var weather = ClubCareer.fixture_weather(season, fixture)
		if career_forecast != null:
			career_forecast.text = weather.line()
		if career_play_btn != null:
			if playable:
				career_play_btn.text = "Play %s" % them
			else:
				career_play_btn.text = "Continue week"
	_paint_career_faces(season, fixture)
	_paint_career_table(season)
	if career_record_label != null:
		career_record_label.text = ClubCareer.record_line(season)
	if career_mode_row != null:
		var mode := str(season.get("mode", "random"))
		for row in career_mode_row.get_children():
			for chip in row.get_children():
				var ident := str(chip.get_meta("career_mode", ""))
				var on := ident == mode
				_paint_button(chip as Button, Ui.LIT if on else PLUM, Ui.HAIR, CREAM, 14, 8, 1)
	if career_race_row != null:
		var race := ClubCareer.race_of(season)
		for chip in career_race_row.get_children():
			var ident := str(chip.get_meta("career_race", ""))
			var on := ident == race
			_paint_button(chip as Button, Ui.LIT if on else PLUM, Ui.HAIR, CREAM, 14, 8, 1)


func _take_league_prize(card: Dictionary) -> void:
	var prize: Variant = card.get("prize", null)
	if typeof(prize) != TYPE_DICTIONARY:
		return
	var gold: int = profile.take_prize(prize)
	if gold > 0:
		_toast("You finished %s last week. %d gold" % [ClubCareer._ordinal(int(prize.get("place", 1))), gold])
	# Tell the club either way, so a prize already taken is not offered again.
	live_net.claim_prize(str(prize.get("week", "")))



func _with_you(rows: Array) -> Array:
	var you := _you_board_row()
	var ident := str(you.get("name", "")).strip_edges().to_lower()
	for item in rows:
		if typeof(item) == TYPE_DICTIONARY and str(item.get("name", "")).strip_edges().to_lower() == ident:
			return rows
	var copy := rows.duplicate()
	copy.append(you)
	return copy


func _you_board_row() -> Dictionary:
	var card := {}
	if profile != null:
		card = profile.rating_card()
	else:
		card = {"rating": ClubRating.START, "games": 0, "wins": 0, "losses": 0, "month_wins": 0, "month_losses": 0, "month_games": 0}
	card["name"] = str(profile.player_name) if profile != null else "You"
	return card


func post_rating() -> void:
	if profile == null:
		return
	_ensure_live_net()
	if live_net != null:
		live_net.post_card(profile.rating_card())


func send_owed_club() -> void:
	if profile == null or live_net == null or profile.owed_club.is_empty() or not live_net.connected():
		return
	live_net.send_club_results(profile.owed_club)
	profile.owed_club = []
	profile.save_profile()


func show_result(night: Dictionary, again: Callable) -> void:
	nav.visible = false
	result_layer.open(night, again)


## Games against the club that it has not counted yet.
