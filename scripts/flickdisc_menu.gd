extends CanvasLayer

## Bowl & Roll club. Splash, home, and the 1v1 table select in front of the two rinks.

signal play_requested(setup: Dictionary)

const GOLD := Color("#F5C84B")
const GOLD_DEEP := Color("#E0A21A")
const GOLD_GLOW := Color("#FFE08A")
const BLUE := Color("#1C6CFF")
const BLUE_LIT := Color("#2A7BFF")
const RED := Color("#E12A32")
const INK := Color("#050814")
const CARD := Color(0.06, 0.13, 0.26, 0.94)
const PLUM := Color(0.08, 0.16, 0.34, 0.96)
const MUTED := Color("#A9C6EA")
const CREAM := Color("#F4F7FF")
const CHROME := Color("#E8EEF8")
const NAVY := Color("#07101C")

var profile
var feel
var root: Control
var backdrop: Control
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
var script_font: Font
var body_font: Font
var bold_font: Font
var logo_tex: Texture2D
var bowl_tex: Texture2D
var _home_art := {}

var home_name: Label
var home_level: Label
var home_letter: Label
var home_record: Label
var home_tally: Label
var home_record_box: Panel
var home_play: Button
var home_mark: TextureRect
var home_pill: Button
var home_gear: Button
var home_cards: Array = []
var splash_mark: TextureRect
var splash_line: Label
var splash_dial: SplashDial
var splash_load: Label
var starting: Control
var starting_dial: SplashDial
var home_xp: ColorRect
var chip_wins: Label
var chip_losses: Label
var title_label: Label
var sub_label: Label
var hint_label: Label
var difficulty_button: Button
var race_button: Button
var big_play: Button
var friend_button: Button
var online_box: Control
var duo_note: Label
var crokin_card: Button
var lawn_card: Button
var range_card: Button
var crokin_tag: Label
var lawn_tag: Label
var range_tag: Label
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
var profile_xp: ColorRect
var rank_name: Label
var rank_record: Label
var board_solo: Label
var board_drive: Label
var board_mark: Label
var board_recent: Label
var friend_code: Label
var nav: Control
var match_chips: Array = []
var skill_chips: Array = []
var match_kicker: Label
var skill_kicker: Label
var player_count_index := 0
var coop_on := false
var player_chips: Array = []
var coop_chips: Array = []
var player_kicker: Label
var coop_kicker: Label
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
var live_reel: Control
var live_sweep: TextureRect
var live_sweep_t := 0.0
var live_you_plate: Panel
var live_strip: Control
var live_searching := false
var live_reel_x := 0.0
var live_reel_y := 0.0
var live_card_step := 176.0
var live_built_step := 0.0
var live_spin_speed := 0.0
var live_spin_phase := "idle"
var live_land_from := 0.0
var live_land_to := 0.0
var live_land_t := 0.0
var live_land_secs := 1.1
var live_land_peak := 0.0
var live_land_settle := false
var live_reel_rows: Array = []
var live_win_card: Control
var live_panel: Control
var live_you_chip: Panel
var live_you_tag: Label
var live_hold: Panel
var live_them_chip: Panel
var live_them_letter: Label
var live_them_photo: TextureRect
var live_them_name: Label
var live_them_tag: Label
var live_hold_vs: Label
var live_hold_pulse := 0.0
var live_focus: Control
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
var live_gate: Panel
var live_offer: Panel
var live_peer_rating := 1000
var live_peer_games := 0
var live_wash: TextureRect
var live_dim: ColorRect
var live_logo: TextureRect
var live_you_bowl: TextureRect
var live_them_bowl: TextureRect
var live_you_rating: Label
var live_them_rating: Label
var live_vignette_top: TextureRect
var live_vignette_bot: TextureRect
var _hold_rink_hooked := false
var live_reel_frame: Control
var live_fade_top: TextureRect
var live_fade_bot: TextureRect
var live_sight_top: ColorRect
var live_sight_bot: ColorRect
var live_streak_l: TextureRect
var live_streak_r: TextureRect
var live_lock_body := ""
var live_lock_tag := ""
var live_spin_hold := 0.0
var live_halo: TextureRect
var live_orbit: TextureRect
var live_orbit_spin := 0.0
var live_orbit_at := Vector2.ZERO
var live_crest_d := 156.0
var live_crest_top := 18.0
var _crest_cache := {}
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
var settings_hero_bowl: TextureRect
const LiveFaces := preload("res://scripts/live_faces.gd")
const Honours := preload("res://scripts/honours.gd")
const ClubRating := preload("res://scripts/club_rating.gd")
const ClubCareer := preload("res://scripts/career.gd")
const WeatherScript := preload("res://scripts/weather.gd")
const ClubEconomy := preload("res://scripts/economy.gd")
const TouchScrollScript := preload("res://scripts/touch_scroll.gd")
const RankedData := preload("res://scripts/premium/ranked_data.gd")
const NavBar := preload("res://scripts/premium/nav_bar.gd")
const ResultLayer := preload("res://scripts/premium/result_layer.gd")
const PREMIUM_PAGES := {
	"home": preload("res://scripts/premium/home_screen.gd"),
	"rankings": preload("res://scripts/premium/board_screen.gd"),
	"rank_home": preload("res://scripts/premium/rank_screen.gd"),
	"ranks": preload("res://scripts/premium/ranks_screen.gd"),
	"career": preload("res://scripts/premium/career_screen.gd"),
	"career_table": preload("res://scripts/premium/career_table_screen.gd"),
}
## Pages that keep the tab bar.
const HUB_PAGES: PackedStringArray = ["home", "rankings", "rank_home", "career", "career_table", "profile", "customise", "shop", "settings"]
var ranked
var result_layer
var premium := {}
const LIVE_SEARCH_WAIT := 7.5
const LIVE_SPIN_CARDS := 5.6
const LIVE_SPIN_ACCEL := 7.6
const LIVE_LAND_LEAD := 6
const LIVE_HOLD_SECS := 1.35
const LIVE_CARD_GAP := 10.0
var lobby_race := 2
var lobby_guide := 0
var lobby_ditch := true
var lobby_guide_chips: Array = []
var lobby_ditch_chips: Array = []
var lobby_match_chips: Array = []
var lobby_player_chips: Array = []
var lobby_coop_chips: Array = []
var lobby_player_kicker: Label
var lobby_coop_kicker: Label
var lobby_title: Label
var lobby_sub: Label
var lobby_note: Label
var lobby_guide_kicker: Label
var lobby_ditch_kicker: Label
var lobby_match_kicker: Label
var lobby_search_btn: Button
var lobby_play_btn: Button
var lobby_invite_btn: Button
var lobby_kit_btn: Button
var lobby_mark: TextureRect
var lobby_quick: Button
var lobby_quick_art: TextureRect
var lobby_quick_art_b: TextureRect
var lobby_quick_wash: ColorRect
var lobby_quick_title: Label
var lobby_quick_score: Label
var lobby_quick_body: Label
var _quick_glow := 0.0
var lobby_back: Button
var setup_back: Button
var setup_mark: TextureRect
var setup_scroll: ScrollContainer
var setup_body: Control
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
var kit_preview_bowl: TextureRect
var kit_preview_disc: TextureRect
var kit_skin_row: GridContainer
var kit_caption: Label
var kit_bowl_tab: Button
var kit_disc_tab: Button
var customize_button: Button
var guide := 0
var ditch_on := true
var play_wind := 0
var play_rain := 0
var play_arena := "club"
var guide_kicker: Label
var ditch_kicker: Label
var wind_kicker: Label
var rain_kicker: Label
var rink_kicker: Label
var rink_pick: OptionButton
var guide_chips: Array = []
var ditch_chips: Array = []
var wind_chips: Array = []
var rain_chips: Array = []
var photo_kicker: Label
var photo_blurb: Label
var photo_a_button: Button
var photo_b_button: Button
var photo_place_row: Control
var photo_place_chips: Array = []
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
var studio_box: Control
var theme_kicker: Label
var look_panel: VBoxContainer
var disc_block: VBoxContainer
var disc_look_host: VBoxContainer
var hub_page_margins: Array = []
var hub_scrolls: Array = []
var hub_scroll_inners: Array = []
var profile_bowl: TextureRect
var profile_title: Label
var profile_purse: Label
var profile_specials: Label
const RinkPoster := preload("res://scripts/rink_poster.gd")
const BowlPoster := preload("res://scripts/bowl_poster.gd")
var shop_cat := "bowls"
var rink_poster
var bowl_poster
var shop_gold: Label
var shop_dia: Label
var shop_list: VBoxContainer
var shop_chips: Array = []
var effects_button: Button


func setup(player_profile) -> void:
	profile = player_profile
	feel = preload("res://scripts/feel.gd").new()
	feel.name = "MenuFeel"
	add_child(feel)
	rink_poster = RinkPoster.new()
	rink_poster.name = "RinkPoster"
	add_child(rink_poster)
	rink_poster.request_all()
	bowl_poster = BowlPoster.new()
	bowl_poster.name = "BowlPoster"
	add_child(bowl_poster)
	bowl_poster.request_all()
	room_code = _make_code()
	_prepare_fonts()
	logo_tex = _logo_texture()
	_home_art = {
		"crazy": _tex("res://assets/home_crazy.png"),
		"solo": _tex("res://assets/home_solo.png"),
		"practice": _tex("res://assets/home_practice.png"),
		"board": _tex("res://assets/home_board.png"),
	}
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
	backdrop = preload("res://scripts/flickdisc_backdrop.gd").new()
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
	get_viewport().size_changed.connect(_layout_shell)
	call_deferred("_layout_shell")
	_ensure_live_net()
	_connect_push()
	_show("splash")


func set_open(is_open: bool) -> void:
	root.visible = is_open
	if starting != null:
		starting.visible = false


func open_screen(screen_name: String) -> void:
	root.visible = true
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


const FONT_ANTON := preload("res://assets/fonts/Anton-Regular.ttf")
const FONT_PACIFICO := preload("res://assets/fonts/Pacifico-Regular.ttf")
const FONT_INTER := preload("res://assets/fonts/Inter-Regular.ttf")
const FONT_INTER_BOLD := preload("res://assets/fonts/Inter-Bold.ttf")


func _prepare_fonts() -> void:
	# Preload packs the font files into the web export. A runtime file load
	# does not, which is why the hosted menu was missing these four faces.
	title_font = FONT_ANTON
	script_font = FONT_PACIFICO
	body_font = FONT_INTER
	bold_font = FONT_INTER_BOLD
	emoji_font = SystemFont.new()
	emoji_font.font_names = PackedStringArray(["Noto Color Emoji", "Apple Color Emoji", "Segoe UI Emoji"])
	var marks := SystemFont.new()
	marks.font_names = PackedStringArray(["Noto Sans Symbols2", "DejaVu Sans"])
	var stack: Array[Font] = [emoji_font, marks]
	var faces: Array[FontFile] = [FONT_ANTON, FONT_INTER, FONT_INTER_BOLD, FONT_PACIFICO]
	for face in faces:
		face.fallbacks = stack


const LOGO := preload("res://assets/bowl_and_roll_logo.png")
const BOWLS_ART := preload("res://assets/bowls_card.png")
const CROCK_ART := preload("res://assets/crock_and_hole_card.png")
const QUICK_BOWL_RED := preload("res://assets/quick_bowl_red.png")
const QUICK_BOWL_BLUE := preload("res://assets/quick_bowl_blue.png")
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
	screen = next
	for key in pages.keys():
		var page := pages[key] as Control
		page.visible = str(key) == next
	nav.visible = next in HUB_PAGES
	if result_layer != null:
		result_layer.visible = false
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
	if next == "rankings" or next == "rank_home" or next == "home":
		_request_rating_board()
	_sync_identity()
	if next == "career":
		_sync_career()
		if career_sheet != null:
			career_sheet.visible = false
	if next == "career_green":
		_paint_career_green()
	if next == "settings":
		_sync_settings()
	_paint_ota()
	_layout_shell()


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


func _layout_shell() -> void:
	if root == null:
		return
	var view := _view_size()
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
		var nav_tall := 80.0 * 540.0 / 390.0 + pad.y
		nav.position = Vector2(0.0, tall - nav_tall)
		nav.size = Vector2(wide, nav_tall)
	if toast != null:
		toast.position = Vector2(40.0, maxf(80.0, nav.position.y - 56.0))
		toast.size = Vector2(wide - 80.0, 48.0)
	_layout_ota_banner()
	if backdrop != null:
		backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
		backdrop.offset_left = 0.0
		backdrop.offset_top = 0.0
		backdrop.offset_right = 0.0
		backdrop.offset_bottom = 0.0
		backdrop.size = view
		backdrop.queue_redraw()
	var top_m := int(round(pad.x + 6.0))
	var tab_clear := 16
	if nav != null:
		tab_clear = int(round(tall - nav.position.y + 24.0))
	for margin in hub_page_margins:
		if margin is MarginContainer:
			(margin as MarginContainer).add_theme_constant_override("margin_top", top_m)
			(margin as MarginContainer).add_theme_constant_override("margin_bottom", tab_clear)
	var scroll_h := tall
	if nav != null:
		scroll_h = nav.position.y
	for item in hub_scrolls:
		if item is ScrollContainer:
			var scroller := item as ScrollContainer
			scroller.set_anchors_preset(Control.PRESET_FULL_RECT)
			scroller.anchor_right = 1.0
			scroller.anchor_bottom = 1.0
			scroller.offset_left = 0.0
			scroller.offset_right = 0.0
			scroller.offset_top = 0.0
			scroller.offset_bottom = 0.0
	for item in hub_scroll_inners:
		if item is Control:
			var panel := item as Control
			panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			# Floor is the screen so the wash fills; SHRINK_BEGIN lets
			# shop / settings / career grow past that and actually scroll.
			panel.custom_minimum_size = Vector2(wide, tall)
	for page in premium.values():
		page.relayout(view, pad)
	if result_layer != null:
		result_layer.relayout(view, pad)
	_layout_live(view, pad)
	_layout_lobby(view, pad)
	_layout_setup(view, pad)
	_layout_invite(view, pad)
	_layout_identity(view, pad)
	_layout_photo_gallery(view, pad)
	_layout_photo_crop(view, pad)
	if _welcome_cover_on() and nav != null:
		nav.visible = false


func _place_splash_pair(mark: Control, dial: Control, load: Control, line: Control, view: Vector2, pad: Vector2) -> void:
	var wide := view.x
	var tall := view.y
	var mark_h := clampf(tall * 0.22, 200.0, 280.0)
	var dial_d := 112.0
	var gap := 56.0
	var mark_y := pad.x + clampf(tall * 0.08, 28.0, 80.0)
	var dial_y := mark_y + mark_h + gap
	if mark != null:
		mark.custom_minimum_size = Vector2(wide - 80.0, mark_h)
		mark.position = Vector2(40.0, mark_y)
		mark.size = Vector2(wide - 80.0, mark_h)
	if dial != null:
		dial.custom_minimum_size = Vector2(dial_d, dial_d)
		dial.position = Vector2((wide - dial_d) * 0.5, dial_y)
		dial.size = Vector2(dial_d, dial_d)
	var below := dial_y + dial_d + 16.0
	if load != null:
		load.position = Vector2(20.0, below)
		load.size = Vector2(wide - 40.0, 24.0)
	if line != null:
		line.position = Vector2(20.0, below + 28.0)
		line.size = Vector2(wide - 40.0, 36.0)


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
	var chrome_y := pad.x
	home_pill.position = Vector2(16.0, chrome_y)
	if chip_wins != null and chip_wins.get_parent() is Control:
		(chip_wins.get_parent() as Control).position = Vector2(wide - 148.0, chrome_y + 10.0)
	if chip_losses != null and chip_losses.get_parent() is Control:
		(chip_losses.get_parent() as Control).position = Vector2(wide - 104.0, chrome_y + 10.0)
	if home_gear != null:
		home_gear.position = Vector2(wide - 56.0, chrome_y + 8.0)
	var y := chrome_y + 58.0 + 8.0
	var floor := view.y - pad.y - 12.0
	if nav != null:
		floor = nav.position.y
	var extra := maxf(0.0, view.y - 960.0)
	var play_h := clampf(64.0 + extra * 0.04, 64.0, 72.0)
	var rec_h := 64.0
	var rec_gap := 6.0
	var logo_play := 11.0
	var play_cards := 12.0
	var card_gap := 10.0
	var cards_to_rec := 8.0
	var rec_y := floor - rec_gap - rec_h
	var logo_h := clampf(204.0 + extra * 0.14, 188.0, 244.0)
	var card_h := clampf(136.0 + extra * 0.36, 136.0, 220.0)
	var inner := rec_y - cards_to_rec - y - logo_play - play_h - play_cards - card_gap
	var slack := inner - logo_h - card_h * 2.0
	if slack > 0.0:
		card_h += slack * 0.5
	if logo_h + card_h * 2.0 > inner:
		logo_h = clampf(inner - card_h * 2.0, 156.0, logo_h)
	if logo_h + card_h * 2.0 > inner:
		card_h = maxf(118.0, (inner - logo_h) * 0.5)
	home_mark.position = Vector2(40.0, y)
	home_mark.size = Vector2(wide - 80.0, logo_h)
	y += logo_h + logo_play
	home_play.position = Vector2(28.0, y)
	home_play.size = Vector2(wide - 56.0, play_h)
	home_play.add_theme_font_size_override("font_size", int(round(clampf(22.0 + extra * 0.02, 22.0, 26.0))))
	y += play_h + play_cards
	var card_w := (wide - 28.0 - 16.0 - 12.0) * 0.5
	if home_cards.size() >= 4:
		_place_home_card(home_cards[0] as Button, Vector2(28.0, y), Vector2(card_w, card_h))
		_place_home_card(home_cards[1] as Button, Vector2(28.0 + card_w + 12.0, y), Vector2(card_w, card_h))
		_place_home_card(home_cards[2] as Button, Vector2(28.0, y + card_h + card_gap), Vector2(card_w, card_h))
		_place_home_card(home_cards[3] as Button, Vector2(28.0 + card_w + 12.0, y + card_h + card_gap), Vector2(card_w, card_h))
	if home_record_box != null:
		home_record_box.position = Vector2(48.0, rec_y)
		home_record_box.size = Vector2(wide - 96.0, rec_h)
		home_record_box.custom_minimum_size = Vector2(wide - 96.0, rec_h)
		home_record_box.add_theme_stylebox_override("panel", _chrome(Color(0.05, 0.10, 0.22, 0.92), GOLD, 2, int(round(rec_h * 0.5)), 0, 0.0, Color(0, 0, 0, 0)))
		var wrap := home_record_box.get_node_or_null("RecWrap") as CenterContainer
		if wrap != null:
			wrap.set_anchors_preset(Control.PRESET_FULL_RECT)
			wrap.offset_left = 12.0
			wrap.offset_right = -12.0
			wrap.offset_top = 4.0
			wrap.offset_bottom = -6.0
	if home_record != null:
		home_record.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		home_record.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		home_record.add_theme_constant_override("line_spacing", -6)
	if home_tally != null:
		home_tally.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		home_tally.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		home_tally.add_theme_constant_override("line_spacing", -4)


func _layout_live(view: Vector2, pad: Vector2) -> void:
	if live_layer == null or live_panel == null:
		return
	var wide := view.x
	var tall := view.y
	live_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	live_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	var top := pad.x + 10.0
	if ota_banner != null and ota_banner.visible:
		top = maxf(top, ota_banner.position.y + ota_banner.size.y + 8.0)
	var bottom := tall - pad.y - 14.0
	if toast != null and toast.visible:
		bottom = minf(bottom, toast.position.y - 10.0)
	var friend := live_mode == "host" or live_mode == "join"
	var btn_h := 54.0
	var btn_gap := 10.0
	var btn_x := 22.0
	var btn_w := wide - 44.0
	if live_cancel_button != null:
		live_cancel_button.position = Vector2(btn_x, bottom - btn_h)
		live_cancel_button.size = Vector2(btn_w, btn_h)
	var stack := bottom - btn_h
	if live_friend_button != null and live_friend_button.visible:
		stack -= btn_gap + btn_h
		live_friend_button.position = Vector2(btn_x, stack)
		live_friend_button.size = Vector2(btn_w, btn_h)
	if live_ai_button != null and live_ai_button.visible:
		stack -= btn_gap + btn_h
		live_ai_button.position = Vector2(btn_x, stack)
		live_ai_button.size = Vector2(btn_w, btn_h)
	if live_copy_button != null and live_copy_button.visible:
		stack -= btn_gap + btn_h
		live_copy_button.position = Vector2(btn_x, stack)
		live_copy_button.size = Vector2(btn_w, btn_h)
	var floor_y := stack - 12.0
	if live_title != null and not friend:
		live_title.position = Vector2(20.0, top)
		live_title.size = Vector2(wide - 40.0, 40.0)
		live_title.add_theme_font_size_override("font_size", 38 if tall > 1400.0 else 30)
		live_title.add_theme_color_override("font_color", GOLD)
	if live_body != null and not friend:
		live_body.position = Vector2(28.0, top + 36.0)
		live_body.size = Vector2(wide - 56.0, 52.0)
		live_body.clip_text = false
	var you_d := 52.0 if tall > 1200.0 else 44.0
	var plate_h := 78.0 if tall > 1200.0 else 68.0
	var you_y := top + 36.0 + 52.0 + 10.0
	var plate_x := 28.0
	var plate_w := wide - 56.0
	if live_you_plate != null:
		live_you_plate.visible = not friend
		if not friend:
			live_you_plate.position = Vector2(plate_x, you_y)
			live_you_plate.size = Vector2(plate_w, plate_h)
	if live_you_chip != null and not friend:
		live_you_chip.position = Vector2(plate_x + 14.0, you_y + (plate_h - you_d) * 0.5)
		live_you_chip.size = Vector2(you_d, you_d)
		live_you_chip.custom_minimum_size = Vector2(you_d, you_d)
		var fill: Color = GOLD
		if profile != null:
			fill = profile.face_color()
		live_you_chip.add_theme_stylebox_override("panel", _chrome(fill, GOLD, 2, int(you_d * 0.5), 0, 0.8, Color(0.96, 0.72, 0.12, 0.28)))
		if live_you_letter != null:
			live_you_letter.add_theme_font_size_override("font_size", 20 if you_d > 48.0 else 16)
	if live_you_tag != null and not friend:
		live_you_tag.visible = false
	if live_you_name != null and not friend:
		live_you_name.position = Vector2(plate_x + you_d + 28.0, you_y + 12.0)
		live_you_name.size = Vector2(plate_w - you_d - 44.0, 28.0)
		live_you_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		live_you_name.add_theme_font_size_override("font_size", 20)
		live_you_name.add_theme_color_override("font_color", CREAM)
	if live_you_rating != null and not friend:
		live_you_rating.text = _you_rating_line()
		live_you_rating.position = Vector2(plate_x + you_d + 28.0, you_y + 40.0)
		live_you_rating.size = Vector2(plate_w - you_d - 44.0, 24.0)
		live_you_rating.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		live_you_rating.add_theme_font_size_override("font_size", 15)
	var tag_h := 22.0
	var reel_top := you_y + plate_h + 16.0
	var reel_x := 16.0
	var reel_w := wide - 32.0
	if friend:
		if live_reel != null:
			live_reel.visible = false
		if live_focus != null:
			live_focus.visible = false
		if live_reel_frame != null:
			live_reel_frame.visible = false
		_show_live_sights(false)
		_dress_live_stage(true)
		_layout_friend_hold(wide, top, floor_y)
	else:
		_dress_live_stage(false)
		if live_you_rating != null:
			live_you_rating.visible = true
		if live_rival_tag != null:
			live_rival_tag.visible = true
			live_rival_tag.position = Vector2(24.0, floor_y - tag_h)
			live_rival_tag.size = Vector2(wide - 48.0, tag_h)
		if live_rival_name != null:
			live_rival_name.visible = false
		var reel_h := maxf(280.0, floor_y - tag_h - 8.0 - reel_top)
		if live_reel_frame != null:
			live_reel_frame.visible = true
			live_reel_frame.position = Vector2(reel_x, reel_top)
			live_reel_frame.size = Vector2(reel_w, reel_h)
		var old_reel_h := live_reel.size.y if live_reel != null else 0.0
		if live_reel != null:
			live_reel.visible = true
			live_reel.position = Vector2.ZERO
			live_reel.size = Vector2(reel_w, reel_h)
		var landed := live_spin_phase == "land" or live_spin_phase == "locked"
		if landed and live_built_step > 8.0:
			live_card_step = live_built_step
		else:
			live_card_step = clampf(reel_h / 2.12, 252.0, 348.0)
		var card_h := live_card_step - LIVE_CARD_GAP
		var focus_h := card_h + 8.0
		var focus_y := (reel_h - focus_h) * 0.5
		var card_w := maxf(120.0, reel_w - 32.0)
		var metrics := _live_medallion_metrics(card_w, card_h)
		live_crest_d = float(metrics["face_d"])
		live_crest_top = float(metrics["top"])
		if live_focus != null:
			live_focus.visible = true
			live_focus.position = Vector2(10.0, focus_y)
			live_focus.size = Vector2(reel_w - 20.0, focus_h)
			_place_live_lock_ticks(live_focus.size)
		_place_live_sights(reel_w, reel_h, focus_y, focus_h)
		_place_live_choice(live_gate, wide, reel_top, reel_h)
		_place_live_choice(live_offer, wide, reel_top, reel_h)
		var choosing := (live_gate != null and live_gate.visible) or (live_offer != null and live_offer.visible)
		if choosing and live_focus != null:
			live_focus.visible = false
		if choosing and live_sweep != null:
			live_sweep.visible = false
		if choosing and live_halo != null:
			live_halo.visible = false
		if choosing and live_orbit != null:
			live_orbit.visible = false
		if choosing and live_reel != null:
			live_reel.visible = false
		if choosing:
			_show_live_sights(false)
		_show_live_ticks(false)
		if live_mode == "open" and live_strip != null and live_spin_phase == "spin" and live_built_step > 8.0 and absf(live_built_step - live_card_step) > 1.0:
			_fill_live_reel()
		if (live_spin_phase == "land" or live_spin_phase == "locked") and old_reel_h > 8.0 and absf(reel_h - old_reel_h) > 1.0:
			var dy := (reel_h - old_reel_h) * 0.5
			live_land_to += dy
			live_land_from += dy
			live_land_peak += dy
			live_reel_y += dy
			if live_strip != null:
				live_strip.position.y += dy
		if live_hold != null:
			live_hold.visible = false
		if live_them_chip != null:
			live_them_chip.visible = false
		if live_them_name != null:
			live_them_name.visible = false
		if live_them_tag != null:
			live_them_tag.visible = false
		if live_hold_vs != null:
			live_hold_vs.visible = false
		if live_you_tag != null:
			live_you_tag.visible = false


func _layout_friend_hold(wide: float, top: float, floor_y: float) -> void:
	if live_hold != null:
		live_hold.visible = false
	var logo_w := minf(300.0, wide - 80.0)
	var logo_h := minf(118.0, logo_w * 0.42)
	if live_logo != null:
		live_logo.z_index = 4
		live_logo.position = Vector2((wide - logo_w) * 0.5, top - 2.0)
		live_logo.size = Vector2(logo_w, logo_h)
	var title_y := top - 2.0 + logo_h
	if live_title != null:
		live_title.z_index = 4
		live_title.position = Vector2(20.0, title_y)
		live_title.size = Vector2(wide - 40.0, 24.0)
		live_title.add_theme_font_size_override("font_size", 15)
		live_title.add_theme_color_override("font_color", MUTED)
	if live_rival_name != null:
		live_rival_name.visible = true
		live_rival_name.z_index = 4
		live_rival_name.position = Vector2(16.0, title_y + 22.0)
		live_rival_name.size = Vector2(wide - 32.0, 34.0)
		live_rival_name.add_theme_font_size_override("font_size", 24)
		live_rival_name.add_theme_color_override("font_color", GOLD)
	var art_y := title_y + 62.0
	var bowl := clampf(minf(176.0, (wide - 64.0) * 0.36), 118.0, 176.0)
	if floor_y - art_y < 390.0:
		bowl = clampf(bowl * 0.84, 108.0, 150.0)
	var col_w := (wide - 36.0) * 0.5
	var left_x := 18.0
	var right_x := wide * 0.5 + 0.0
	if live_you_bowl != null:
		live_you_bowl.z_index = 3
		live_you_bowl.position = Vector2(left_x + (col_w - bowl) * 0.5, art_y)
		live_you_bowl.size = Vector2(bowl, bowl)
	if live_them_bowl != null:
		live_them_bowl.z_index = 3
		live_them_bowl.position = Vector2(right_x + (col_w - bowl) * 0.5, art_y)
		live_them_bowl.size = Vector2(bowl, bowl)
	var face := 56.0
	var face_y := art_y + bowl - face * 0.38
	if live_you_chip != null:
		live_you_chip.z_index = 5
		live_you_chip.position = Vector2(left_x + (col_w - face) * 0.5, face_y)
		live_you_chip.size = Vector2(face, face)
		live_you_chip.custom_minimum_size = Vector2(face, face)
		var fill: Color = GOLD
		if profile != null:
			fill = profile.face_color()
		live_you_chip.add_theme_stylebox_override("panel", _chrome(fill, GOLD, 3, int(face * 0.5), 0, 1.4, Color(0.96, 0.72, 0.12, 0.42)))
		if live_you_letter != null:
			live_you_letter.add_theme_font_size_override("font_size", 20)
	if live_them_chip != null:
		live_them_chip.visible = true
		live_them_chip.z_index = 5
		live_them_chip.position = Vector2(right_x + (col_w - face) * 0.5, face_y)
		live_them_chip.size = Vector2(face, face)
		live_them_chip.custom_minimum_size = Vector2(face, face)
	if live_hold_vs != null:
		live_hold_vs.visible = true
		live_hold_vs.z_index = 4
		live_hold_vs.position = Vector2(wide * 0.5 - 34.0, art_y + bowl * 0.36)
		live_hold_vs.size = Vector2(68.0, 40.0)
		live_hold_vs.add_theme_font_size_override("font_size", 28)
	var name_y := art_y + bowl + 16.0
	if live_you_name != null:
		live_you_name.z_index = 4
		live_you_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		live_you_name.position = Vector2(left_x, name_y)
		live_you_name.size = Vector2(col_w, 52.0)
		live_you_name.add_theme_font_size_override("font_size", 42)
		live_you_name.add_theme_color_override("font_color", GOLD)
		live_you_name.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
		live_you_name.add_theme_constant_override("shadow_offset_y", 2)
		live_you_name.clip_text = true
	if live_them_name != null:
		live_them_name.visible = true
		live_them_name.z_index = 4
		live_them_name.position = Vector2(right_x, name_y)
		live_them_name.size = Vector2(col_w, 52.0)
		live_them_name.add_theme_font_size_override("font_size", 42)
		live_them_name.add_theme_color_override("font_color", CREAM)
		live_them_name.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
		live_them_name.add_theme_constant_override("shadow_offset_y", 2)
		live_them_name.clip_text = true
	if live_you_rating != null:
		live_you_rating.z_index = 4
		live_you_rating.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		live_you_rating.position = Vector2(left_x, name_y + 50.0)
		live_you_rating.size = Vector2(col_w, 22.0)
	if live_them_rating != null:
		live_them_rating.z_index = 4
		live_them_rating.position = Vector2(right_x, name_y + 50.0)
		live_them_rating.size = Vector2(col_w, 22.0)
	if live_you_tag != null:
		live_you_tag.visible = true
		live_you_tag.z_index = 4
		live_you_tag.position = Vector2(left_x, name_y + 72.0)
		live_you_tag.size = Vector2(col_w, 18.0)
		live_you_tag.add_theme_font_size_override("font_size", 13)
	if live_them_tag != null:
		live_them_tag.visible = true
		live_them_tag.z_index = 4
		live_them_tag.position = Vector2(right_x, name_y + 72.0)
		live_them_tag.size = Vector2(col_w, 18.0)
		live_them_tag.add_theme_font_size_override("font_size", 13)
	if live_body != null:
		live_body.z_index = 4
		live_body.position = Vector2(28.0, name_y + 96.0)
		live_body.size = Vector2(wide - 56.0, maxf(56.0, floor_y - name_y - 122.0))
		live_body.add_theme_font_size_override("font_size", 15)
		live_body.add_theme_color_override("font_color", CREAM)
		live_body.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.72))
		live_body.add_theme_constant_override("shadow_offset_y", 1)
		live_body.clip_text = false
	if live_rival_tag != null:
		live_rival_tag.visible = true
		live_rival_tag.z_index = 4
		live_rival_tag.position = Vector2(28.0, floor_y - 22.0)
		live_rival_tag.size = Vector2(wide - 56.0, 20.0)
		live_rival_tag.add_theme_font_size_override("font_size", 12)
		live_rival_tag.add_theme_color_override("font_color", GOLD)
	if live_vignette_top != null:
		live_vignette_top.position = Vector2.ZERO
		live_vignette_top.size = Vector2(wide, 150.0)
	if live_vignette_bot != null and live_layer != null:
		live_vignette_bot.position = Vector2(0.0, live_layer.size.y - 240.0)
		live_vignette_bot.size = Vector2(wide, 240.0)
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
	if live_you_tag != null:
		live_you_tag.text = "READY"
	if live_you_name != null and profile != null:
		live_you_name.text = str(profile.player_name).to_upper()
	if live_you_rating != null:
		live_you_rating.text = _you_rating_line()
	if live_them_name != null:
		live_them_name.text = who.to_upper()
	if live_them_rating != null:
		var rating := live_peer_rating if live_peer_rating > 0 else ClubRating.START
		live_them_rating.text = ClubRating.line(rating, live_peer_games)
	if live_them_tag != null:
		live_them_tag.text = "THEY'RE IN" if in_now else "THEIR MAT"
	if live_them_letter != null:
		live_them_letter.text = _initial_of(who) if in_now else "?"
		live_them_letter.visible = true
	if live_them_photo != null:
		live_them_photo.visible = false
	_paint_them_mat(in_now)
	if live_rival_name != null:
		live_rival_name.text = "THEY'RE IN" if in_now else "HOLDING THE RINK"
	if live_rival_tag != null:
		live_rival_tag.text = "OPENING THE GREEN" if in_now else "AAA LISTED MATCH"


func _paint_them_mat(in_now: bool) -> void:
	if live_them_chip == null:
		return
	var chip := live_them_chip.size.x if live_them_chip.size.x > 8.0 else 56.0
	if in_now:
		live_them_chip.add_theme_stylebox_override("panel", _chrome(GOLD, GOLD_GLOW, 3, int(chip * 0.5), 0, 1.8, Color(0.96, 0.72, 0.12, 0.55)))
		if live_them_letter != null:
			live_them_letter.add_theme_color_override("font_color", Color("#07101C"))
			live_them_letter.modulate.a = 1.0
		live_them_chip.modulate = Color.WHITE
		if live_them_bowl != null:
			live_them_bowl.modulate = Color.WHITE
	else:
		live_them_chip.add_theme_stylebox_override("panel", _chrome(Color(0.04, 0.10, 0.06, 0.55), GOLD, 2, int(chip * 0.5), 0, 0.6, Color(0.96, 0.72, 0.12, 0.18)))
		if live_them_letter != null:
			live_them_letter.add_theme_color_override("font_color", MUTED)
			live_them_letter.modulate.a = 0.7
		if live_them_bowl != null:
			live_them_bowl.modulate = Color(1, 1, 1, 0.42)


func _tick_friend_hold(delta: float) -> void:
	if live_them_bowl == null or not live_them_bowl.visible:
		return
	live_hold_pulse += delta
	if live_found_live:
		live_them_bowl.modulate = Color.WHITE
		if live_them_chip != null:
			live_them_chip.modulate = Color.WHITE
		return
	var glow := 0.42 + 0.58 * (0.5 + 0.5 * sin(live_hold_pulse * 3.1))
	live_them_bowl.modulate = Color(1, 1, 1, glow)
	if live_them_chip != null:
		live_them_chip.modulate = Color(1, 1, 1, 0.55 + 0.45 * glow)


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
		live_title.text = "PLAY A FRIEND"
	if live_body != null:
		live_body.text = _friend_hold_copy(who)
	if live_rival_name != null:
		live_rival_name.text = "HOLDING THE RINK"
	if live_rival_tag != null:
		live_rival_tag.text = "AAA LISTED MATCH"
	_paint_friend_hold()
	_paint_live_stage()


func _you_rating_line() -> String:
	if profile == null:
		return ClubRating.line(ClubRating.START, 0)
	return profile.live_text()


func _hold_rink_ident() -> String:
	if profile == null:
		return "club"
	return str(profile.purse().get("arena", "club"))


func _hold_rink_tex() -> Texture2D:
	var grass: Texture2D = preload("res://assets/grass/lawn_cut.jpg")
	if rink_poster == null:
		return grass
	var ident := _hold_rink_ident()
	rink_poster.request(ident)
	if not _hold_rink_hooked:
		_hold_rink_hooked = true
		rink_poster.frame_ready.connect(_on_hold_rink_ready)
	var ready: Texture2D = rink_poster.texture_of(ident) as Texture2D
	if ready != null:
		return ready
	return grass


func _on_hold_rink_ready(ident: String) -> void:
	if live_wash == null or rink_poster == null:
		return
	if live_mode != "host" and live_mode != "join":
		return
	if ident != _hold_rink_ident():
		return
	live_wash.texture = rink_poster.texture_of(ident)


func _dress_live_stage(friend: bool) -> void:
	if live_wash != null:
		if friend:
			live_wash.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			live_wash.texture = _hold_rink_tex()
		else:
			live_wash.stretch_mode = TextureRect.STRETCH_SCALE
			live_wash.texture = preload("res://assets/club_backdrop.png")
	if live_dim != null:
		live_dim.color = Color(0.01, 0.05, 0.02, 0.22) if friend else Color(0.01, 0.02, 0.05, 0.74)
	if live_vignette_top != null:
		live_vignette_top.visible = friend
	if live_vignette_bot != null:
		live_vignette_bot.visible = friend
	if live_logo != null:
		live_logo.visible = friend
	if live_you_bowl != null:
		live_you_bowl.visible = friend
	if live_them_bowl != null:
		live_them_bowl.visible = friend
	if live_you_rating != null:
		live_you_rating.visible = friend
	if live_them_rating != null:
		live_them_rating.visible = friend
	if live_you_plate != null:
		live_you_plate.visible = not friend
	if live_sweep != null and friend:
		live_sweep.visible = false
	var choosing_now := (live_gate != null and live_gate.visible) or (live_offer != null and live_offer.visible)
	if live_sweep != null and not friend and choosing_now:
		live_sweep.visible = false


func _place_home_card(card: Button, pos: Vector2, box: Vector2) -> void:
	card.position = pos
	card.size = box
	card.custom_minimum_size = box
	var s := clampf(box.y / 136.0, 1.0, 1.55)
	var inset := 14.0
	var title_h := clampf(32.0 * s, 30.0, 40.0)
	var detail_h := clampf(22.0 * s, 20.0, 28.0)
	var heading := card.get_node_or_null("Heading") as Label
	if heading != null:
		heading.position = Vector2(inset, 12.0)
		heading.size = Vector2(box.x - inset * 2.0, title_h)
		heading.add_theme_font_size_override("font_size", int(round(clampf(26.0 * s, 26.0, 34.0))))
		heading.add_theme_color_override("font_color", GOLD)
		heading.autowrap_mode = TextServer.AUTOWRAP_OFF
		heading.clip_text = true
		heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var detail := card.get_node_or_null("Detail") as Label
	if detail != null:
		detail.position = Vector2(inset, 10.0 + title_h)
		detail.size = Vector2(box.x - inset * 2.0, detail_h)
		detail.add_theme_font_size_override("font_size", int(round(clampf(15.0 * s, 15.0, 19.0))))
		detail.add_theme_color_override("font_color", CREAM)
		detail.autowrap_mode = TextServer.AUTOWRAP_OFF
		detail.clip_text = true
		detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var shine := card.get_node_or_null("Shine") as ColorRect
	if shine != null:
		shine.position = Vector2(16.0, 5.0)
		shine.size = Vector2(box.x - 32.0, 5.0)
	var shade := card.get_node_or_null("Shade") as ColorRect
	if shade != null:
		shade.position = Vector2(16.0, box.y - 10.0)
		shade.size = Vector2(box.x - 32.0, 5.0)
	var rim := card.get_node_or_null("Rim") as Panel
	if rim != null:
		rim.position = Vector2(5.0, 5.0)
		rim.size = Vector2(box.x - 10.0, box.y - 10.0)
	var well := card.get_node_or_null("Well") as Panel
	var copy_bottom := 12.0 + title_h + detail_h
	var well_h := maxf(58.0, box.y - copy_bottom - 14.0)
	if well != null:
		well.position = Vector2(12.0, copy_bottom)
		well.size = Vector2(box.x - 24.0, well_h)
	var art := card.get_node_or_null("Art") as TextureRect
	if art == null and well != null:
		art = well.get_node_or_null("Art") as TextureRect
	if art != null:
		if well != null and art.get_parent() == well:
			art.position = Vector2(6.0, 4.0)
			art.size = Vector2(well.size.x - 12.0, well.size.y - 8.0)
		else:
			art.position = Vector2(12.0, copy_bottom)
			art.size = Vector2(box.x - 24.0, well_h)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _process(delta: float) -> void:
	if screen == "lobby" and lobby_quick != null and lobby_quick.visible:
		_quick_glow += delta
		_paint_quick_glow()
	if live_layer != null and live_layer.visible and (live_mode == "host" or live_mode == "join"):
		_tick_friend_hold(delta)
	if live_mode == "open" and live_reel != null and live_reel.visible and live_strip != null:
		if live_spin_phase == "spin" or live_spin_phase == "land":
			_tick_live_reel(delta)


func _arm_splash() -> void:
	splash_token += 1
	var token := splash_token
	if splash_dial != null:
		splash_dial.spinning = false
		splash_dial.progress = 0.0
		var tween := create_tween()
		tween.tween_property(splash_dial, "progress", 1.0, 2.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	get_tree().create_timer(2.15).timeout.connect(func() -> void:
		if screen == "splash" and token == splash_token:
			_enter_hub()
	)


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
	splash_load = _label("LOADING", 13, GOLD, bold_font)
	splash_load.position = Vector2(30, 632)
	splash_load.size = Vector2(480, 22)
	splash_load.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(splash_load)
	splash_line = _label("Pick the table. Then bowl.", 22, CREAM, script_font)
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

	home_pill = Button.new()
	_place(page, home_pill, Vector2(16, 16), Vector2(250, 58))
	_paint_button(home_pill, PLUM, GOLD, CREAM, 28, 12)
	home_pill.pressed.connect(_show.bind("profile"))
	var avatar := Panel.new()
	avatar.position = Vector2(8, 10)
	avatar.size = Vector2(38, 38)
	avatar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	home_avatar = avatar
	avatar.add_theme_stylebox_override("panel", _flat(GOLD, GOLD, 0, 19, 0))
	home_pill.add_child(avatar)
	home_face = TextureRect.new()
	home_face.position = Vector2(8, 10)
	home_face.size = Vector2(38, 38)
	home_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	home_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	home_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	home_face.visible = false
	home_pill.add_child(home_face)
	home_letter = _label("B", 18, Color("#07101C"), bold_font)
	home_letter.position = Vector2(8, 16)
	home_letter.size = Vector2(38, 26)
	home_letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	home_pill.add_child(home_letter)
	home_name = _label("Flicker", 16, CREAM, bold_font)
	home_name.position = Vector2(54, 8)
	home_name.size = Vector2(180, 22)
	home_pill.add_child(home_name)
	home_level = _label("Level 1", 12, CREAM, bold_font)
	home_level.position = Vector2(54, 30)
	home_level.size = Vector2(180, 16)
	home_pill.add_child(home_level)
	var track := ColorRect.new()
	track.position = Vector2(54, 48)
	track.size = Vector2(150, 3)
	track.color = Color(1, 1, 1, 0.14)
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	home_pill.add_child(track)
	home_xp = ColorRect.new()
	home_xp.position = Vector2(54, 48)
	home_xp.size = Vector2(8, 3)
	home_xp.color = GOLD
	home_xp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	home_pill.add_child(home_xp)

	chip_wins = _chip(page, Vector2(392, 26))
	chip_losses = _chip(page, Vector2(436, 26))
	home_gear = _button("⚙", 18)
	_place(page, home_gear, Vector2(484, 24), Vector2(40, 40))
	_paint_button(home_gear, PLUM, GOLD, CREAM, 12, 0)
	home_gear.pressed.connect(_show.bind("settings"))

	home_mark = _mark_rect()
	_place(page, home_mark, Vector2(40, 82), Vector2(460, 220))

	var play := _button("▶  PLAY A MATCH", 22)
	_place(page, play, Vector2(28, 360), Vector2(484, 64))
	_paint_button(play, GOLD, Color("#FFE9A0"), Color("#1A1208"), 22, 0, 2)
	play.add_theme_stylebox_override("normal", _chrome(GOLD, GOLD_GLOW, 2, 22, 0, 2.1, Color(0.96, 0.72, 0.12, 0.55)))
	play.add_theme_stylebox_override("hover", _chrome(GOLD.lightened(0.08), GOLD_GLOW, 2, 22, 0, 2.1, Color(0.96, 0.72, 0.12, 0.62)))
	play.add_theme_stylebox_override("pressed", _chrome(GOLD.darkened(0.08), GOLD, 2, 22, 0, 1.2, Color(0.96, 0.72, 0.12, 0.35)))
	home_play = play
	play.pressed.connect(func() -> void:
		_tap()
		_open_setup("classic")
	)

	home_cards = [
		_home_card(page, Rect2(28, 444, 236, 136), "LIVE GAME", "First to 7 · lobby", _home_art.get("crazy") as Texture2D, "live", true),
		_home_card(page, Rect2(276, 444, 236, 136), "SOLO ENDS", "One bowl · the jack", _home_art.get("solo") as Texture2D, "solo", false),
		_home_card(page, Rect2(28, 584, 236, 136), "RANGE", "Five bowls · gold zones", _home_art.get("practice") as Texture2D, "range", true),
		_home_card(page, Rect2(276, 584, 236, 136), "CAREER", "League · cup · weather", _home_art.get("board") as Texture2D, "career", true),
	]

	home_record_box = Panel.new()
	_place(page, home_record_box, Vector2(48, 720), Vector2(444, 64))
	home_record_box.add_theme_stylebox_override("panel", _chrome(Color(0.05, 0.10, 0.22, 0.92), GOLD, 2, 32, 0, 0.0, Color(0, 0, 0, 0)))
	var rec_wrap := CenterContainer.new()
	rec_wrap.name = "RecWrap"
	rec_wrap.set_anchors_preset(Control.PRESET_FULL_RECT)
	rec_wrap.offset_left = 12.0
	rec_wrap.offset_right = -12.0
	rec_wrap.offset_top = 4.0
	rec_wrap.offset_bottom = -6.0
	rec_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	home_record_box.add_child(rec_wrap)
	var rec_col := VBoxContainer.new()
	rec_col.alignment = BoxContainer.ALIGNMENT_CENTER
	rec_col.add_theme_constant_override("separation", 0)
	rec_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rec_wrap.add_child(rec_col)
	home_record = _label("0W  ·  0L", 17, CREAM, bold_font)
	home_record.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	home_record.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	home_record.add_theme_constant_override("line_spacing", -6)
	rec_col.add_child(home_record)
	home_tally = _label("ENDS 0  ·  NO DRIVE YET", 12, MUTED, bold_font)
	home_tally.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	home_tally.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	home_tally.add_theme_constant_override("line_spacing", -4)
	rec_col.add_child(home_tally)


func _home_card(page: Control, rect: Rect2, title: String, body: String, art_tex: Texture2D, target: String, warm: bool) -> Button:
	var button := Button.new()
	button.text = ""
	button.clip_contents = false
	_place(page, button, rect.position, rect.size)
	var fill := Color(0.38, 0.07, 0.12, 0.97) if warm else Color(0.06, 0.14, 0.42, 0.97)
	var shade := Color(0.12, 0.04, 0.06, 0.62) if warm else Color(0.04, 0.08, 0.22, 0.62)
	button.add_theme_stylebox_override("normal", _chrome(fill, GOLD_GLOW, 4, 20, 8, 2.8, shade))
	button.add_theme_stylebox_override("hover", _chrome(fill.lightened(0.08), Color("#FFF3B0"), 4, 20, 8, 3.1, shade))
	button.add_theme_stylebox_override("pressed", _chrome(fill.darkened(0.10), GOLD, 4, 20, 8, 1.1, Color(0, 0, 0, 0.35)))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.add_theme_color_override("font_color", CREAM)
	var rim := Panel.new()
	rim.name = "Rim"
	rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rim.position = Vector2(5, 5)
	rim.size = Vector2(rect.size.x - 10, rect.size.y - 10)
	var rim_style := StyleBoxFlat.new()
	rim_style.bg_color = Color(0, 0, 0, 0)
	rim_style.border_color = GOLD_DEEP
	rim_style.set_border_width_all(1)
	rim_style.set_corner_radius_all(16)
	rim.add_theme_stylebox_override("panel", rim_style)
	button.add_child(rim)
	var shine := ColorRect.new()
	shine.name = "Shine"
	shine.color = Color(1, 0.94, 0.62, 0.42)
	shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shine.position = Vector2(16, 5)
	shine.size = Vector2(rect.size.x - 32, 5)
	button.add_child(shine)
	var shade_bar := ColorRect.new()
	shade_bar.name = "Shade"
	shade_bar.color = Color(0, 0, 0, 0.28)
	shade_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade_bar.position = Vector2(16, rect.size.y - 10)
	shade_bar.size = Vector2(rect.size.x - 32, 5)
	button.add_child(shade_bar)
	var heading := _label(title, 26, GOLD, title_font)
	heading.name = "Heading"
	heading.position = Vector2(14, 12)
	heading.size = Vector2(rect.size.x - 28, 32)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(heading)
	var detail := _label(body, 13, CREAM, body_font)
	detail.name = "Detail"
	detail.position = Vector2(10, 42)
	detail.size = Vector2(rect.size.x - 20, 22)
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail.clip_text = true
	detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(detail)
	var well := Panel.new()
	well.name = "Well"
	well.mouse_filter = Control.MOUSE_FILTER_IGNORE
	well.position = Vector2(12, 64)
	well.size = Vector2(rect.size.x - 24, rect.size.y - 78)
	var well_fill := Color(0.18, 0.04, 0.07, 0.42) if warm else Color(0.04, 0.08, 0.22, 0.42)
	well.add_theme_stylebox_override("panel", _chrome(well_fill, Color(1, 1, 1, 0.10), 1, 14, 0, 0.0, Color(0, 0, 0, 0)))
	button.add_child(well)
	var art := TextureRect.new()
	art.name = "Art"
	art.texture = art_tex
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.position = Vector2(6, 4)
	art.size = Vector2(well.size.x - 12, well.size.y - 8)
	well.add_child(art)
	button.pressed.connect(func() -> void:
		if target == "solo":
			_launch_solo()
		elif target == "live":
			_open_lobby()
		elif target == "range":
			_launch_range()
		elif target == "crazy" or target == "drive":
			_open_lobby()
		else:
			_tap()
			if target == "classic" or target == "duo":
				_open_setup(target)
			else:
				_show(target)
	)
	return button


func _build_setup() -> void:
	# One clean play sheet. Online lives on Friends, not here.
	var page := Control.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pages["setup"] = page
	root.add_child(page)
	setup_back = _back_on(page, "home")
	if setup_back != null:
		setup_back.z_index = 8
	setup_mark = page.get_node_or_null("PageMark") as TextureRect
	if setup_mark != null:
		setup_mark.z_index = 2

	title_label = _label("PLAY", 40, CREAM, title_font)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(page, title_label, Vector2(16, 128), Vector2(508, 44))
	sub_label = _label("Pick the table. Then bowl.", 16, CREAM, script_font)
	sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(page, sub_label, Vector2(16, 170), Vector2(508, 26))

	lawn_card = _rink_card("BOWLS", "The long green.", BOWLS_ART)
	crokin_card = _rink_card("CROCK & HOLE", "The round board.", CROCK_ART)
	range_card = null
	range_tag = null
	lawn_tag = lawn_card.get_node("Tag") as Label
	crokin_tag = crokin_card.get_node("Tag") as Label
	lawn_card.pressed.connect(func() -> void:
		rink = "lawn"
		_sync_setup()
	)
	crokin_card.pressed.connect(func() -> void:
		rink = "crokinole"
		_sync_setup()
	)
	_place(page, lawn_card, Vector2(20, 202), Vector2(244, 210))
	_place(page, crokin_card, Vector2(276, 202), Vector2(244, 210))

	hint_label = _label("", 13, MUTED, body_font)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.visible = false
	_place(page, hint_label, Vector2(20, 360), Vector2(500, 18))

	customize_button = _button("CUSTOMIZE", 11)
	customize_button.focus_mode = Control.FOCUS_NONE
	customize_button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	customize_button.position = Vector2(12, 164)
	customize_button.size = Vector2(220, 36)
	customize_button.custom_minimum_size = Vector2(220, 36)
	_paint_button(customize_button, BLUE_LIT, Color("#8EC4FF"), CREAM, 10, 8, 2)
	customize_button.pressed.connect(func() -> void:
		_tap()
		rink = "lawn"
		_open_kit(kind if kind != "" else "classic")
	)
	lawn_card.add_child(customize_button)

	rink_kicker = _kicker("RINK")
	_place(page, rink_kicker, Vector2(28, 418), Vector2(240, 16))
	rink_pick = OptionButton.new()
	rink_pick.fit_to_longest_item = false
	rink_pick.focus_mode = Control.FOCUS_NONE
	rink_pick.clip_text = true
	rink_pick.add_theme_font_override("font", bold_font)
	rink_pick.add_theme_font_size_override("font_size", 15)
	rink_pick.add_theme_color_override("font_color", CREAM)
	rink_pick.add_theme_color_override("font_hover_color", CREAM)
	rink_pick.add_theme_color_override("font_pressed_color", CREAM)
	rink_pick.item_selected.connect(_on_play_rink)
	_place(page, rink_pick, Vector2(20, 436), Vector2(500, 44))
	var pop := rink_pick.get_popup()
	pop.add_theme_font_override("font", bold_font)
	pop.add_theme_font_size_override("font_size", 15)
	pop.max_size = Vector2i(520, 460)
	_fill_rink_pick()

	wind_kicker = _kicker("WIND")
	_place(page, wind_kicker, Vector2(28, 488), Vector2(240, 16))
	wind_chips = _chip_row(page, Vector2(20, 506), PackedStringArray(["RANDOM", "NONE", "MED", "HIGH"]), func(i: int) -> void:
		play_wind = i
		_sync_setup()
	)
	rain_kicker = _kicker("RAIN")
	_place(page, rain_kicker, Vector2(28, 558), Vector2(240, 16))
	rain_chips = _chip_row(page, Vector2(20, 576), PackedStringArray(["RANDOM", "NONE", "FINE", "HEAVY"]), func(i: int) -> void:
		play_rain = i
		_sync_setup()
	)

	guide_kicker = _kicker("AIM GUIDE")
	_place(page, guide_kicker, Vector2(28, 426), Vector2(240, 16))
	guide_chips = _chip_row(page, Vector2(20, 446), PackedStringArray(["5 + 3", "5", "3", "NONE"]), func(i: int) -> void:
		guide = i
		_sync_setup()
	)
	ditch_kicker = _kicker("DITCH")
	_place(page, ditch_kicker, Vector2(28, 508), Vector2(200, 16))
	ditch_chips = _chip_row(page, Vector2(20, 528), PackedStringArray(["ON", "OFF"]), func(i: int) -> void:
		ditch_on = i == 0
		_sync_setup()
	)

	match_kicker = _kicker("MATCH")
	_place(page, match_kicker, Vector2(28, 590), Vector2(200, 16))
	match_chips = _chip_row(page, Vector2(20, 610), PackedStringArray(["1 END", "4 ENDS", "TO 10", "TO 21"]), func(i: int) -> void:
		race = i
		_sync_setup()
	)
	skill_kicker = _kicker("AI")
	_place(page, skill_kicker, Vector2(28, 672), Vector2(200, 16))
	skill_chips = _chip_row(page, Vector2(20, 692), PackedStringArray(["EASY", "MEDIUM", "HARD"]), func(i: int) -> void:
		difficulty = i
		_sync_setup()
	)
	player_kicker = _kicker("PLAYERS")
	_place(page, player_kicker, Vector2(28, 754), Vector2(240, 16))
	player_chips = _chip_row(page, Vector2(20, 774), PackedStringArray(["2", "4", "6", "8"]), func(i: int) -> void:
		player_count_index = i
		if _selected_players() < 4:
			coop_on = false
		_sync_setup()
	)
	coop_kicker = _kicker("YOUR RINK")
	_place(page, coop_kicker, Vector2(28, 836), Vector2(240, 16))
	coop_chips = _chip_row(page, Vector2(20, 856), PackedStringArray(["YOU", "CO-OP"]), func(i: int) -> void:
		coop_on = i == 1
		_sync_setup()
	)

	big_play = _primary("▶  PLAY VERSUS AI", func() -> void: _launch("ai"))
	_place(page, big_play, Vector2(20, 770), Vector2(500, 64))
	friend_button = _row_button("PLAY A FRIEND", _open_lobby)
	_place(page, friend_button, Vector2(20, 848), Vector2(500, 56))

	duo_note = _label("Both teams play on this device. Pass the phone each shot.", 13, MUTED, body_font)
	duo_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	duo_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	duo_note.visible = false
	_place(page, duo_note, Vector2(20, 752), Vector2(500, 40))

	difficulty_button = _choice_button()
	difficulty_button.visible = false
	_place(page, difficulty_button, Vector2(20, 900), Vector2(20, 20))
	race_button = _choice_button()
	race_button.visible = false
	_place(page, race_button, Vector2(48, 900), Vector2(20, 20))

	online_box = Control.new()
	online_box.visible = false
	online_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(page, online_box, Vector2(20, 900), Vector2(20, 20))
	join_edit = LineEdit.new()
	join_edit.visible = false
	_place(online_box, join_edit, Vector2(0, 0), Vector2(20, 20))
	_wrap_setup_scroll(page)


func _wrap_setup_scroll(page: Control) -> void:
	if page == null or setup_scroll != null:
		return
	setup_scroll = TouchScrollScript.new()
	setup_scroll.name = "SetupScroll"
	setup_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	setup_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	setup_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	setup_scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	setup_scroll.scroll_deadzone = 24
	setup_scroll.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	setup_body = Control.new()
	setup_body.name = "SetupBody"
	setup_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	setup_body.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	setup_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var kids: Array = page.get_children()
	for child in kids:
		if child == setup_back:
			continue
		page.remove_child(child)
		setup_body.add_child(child)
	page.add_child(setup_scroll)
	setup_scroll.add_child(setup_body)
	if setup_back != null:
		page.move_child(setup_back, page.get_child_count() - 1)
		setup_back.z_index = 8


func _build_lobby() -> void:
	var page := Control.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pages["lobby"] = page
	root.add_child(page)
	lobby_back = _back_on(page, "home", false)
	if lobby_back != null:
		lobby_back.z_index = 8
	lobby_mark = _mark_rect()
	_place(page, lobby_mark, Vector2(36, 56), Vector2(468, 220))
	lobby_quick = _button("", 18)
	lobby_quick.clip_contents = false
	_place(page, lobby_quick, Vector2(28, 292), Vector2(484, 124))
	lobby_quick.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	lobby_quick.pressed.connect(_quick_live)
	lobby_quick_art = _quick_bowl_view(QUICK_BOWL_RED)
	lobby_quick_art.name = "Art"
	lobby_quick.add_child(lobby_quick_art)
	lobby_quick_art_b = _quick_bowl_view(QUICK_BOWL_BLUE)
	lobby_quick_art_b.name = "ArtB"
	lobby_quick.add_child(lobby_quick_art_b)
	lobby_quick_wash = ColorRect.new()
	lobby_quick_wash.visible = false
	lobby_quick.add_child(lobby_quick_wash)
	lobby_quick_title = _label("QUICK GAME", 13, GOLD_DEEP, bold_font)
	lobby_quick_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lobby_quick_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lobby_quick.add_child(lobby_quick_title)
	lobby_quick_score = _label("FIRST TO 7", 30, Color("#142038"), title_font)
	lobby_quick_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lobby_quick_score.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lobby_quick.add_child(lobby_quick_score)
	lobby_quick_body = _label("Search a live player  ·  30s a shot", 13, Color("#4A5A78"), body_font)
	lobby_quick_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lobby_quick_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lobby_quick.add_child(lobby_quick_body)
	_paint_quick_glow()
	lobby_title = _label("LOBBY", 32, CREAM, title_font)
	lobby_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(page, lobby_title, Vector2(16, 460), Vector2(508, 36))
	lobby_sub = _label("Set a custom match. Then search, play, or invite.", 15, CREAM, script_font)
	lobby_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lobby_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lobby_sub.add_theme_constant_override("line_spacing", 5)
	_place(page, lobby_sub, Vector2(16, 496), Vector2(508, 32))
	lobby_note = _label("", 13, MUTED, body_font)
	lobby_note.visible = false
	_place(page, lobby_note, Vector2(20, 522), Vector2(500, 1))
	lobby_guide_kicker = _kicker("AIM GUIDE")
	_place(page, lobby_guide_kicker, Vector2(28, 548), Vector2(240, 16))
	lobby_guide_chips = _chip_row(page, Vector2(20, 568), PackedStringArray(["5 + 3", "5", "3", "NONE"]), func(i: int) -> void:
		lobby_guide = i
		_sync_lobby()
	)
	lobby_ditch_kicker = _kicker("DITCH")
	_place(page, lobby_ditch_kicker, Vector2(28, 632), Vector2(200, 16))
	lobby_ditch_chips = _chip_row(page, Vector2(20, 652), PackedStringArray(["ON", "OFF"]), func(i: int) -> void:
		lobby_ditch = i == 0
		_sync_lobby()
	)
	lobby_match_kicker = _kicker("MATCH")
	_place(page, lobby_match_kicker, Vector2(28, 716), Vector2(200, 16))
	lobby_match_chips = _chip_row(page, Vector2(20, 736), PackedStringArray(["1 END", "4 ENDS", "TO 7", "TO 10", "TO 21"]), func(i: int) -> void:
		lobby_race = i
		_sync_lobby()
	)
	lobby_player_kicker = _kicker("PLAYERS")
	_place(page, lobby_player_kicker, Vector2(28, 800), Vector2(200, 16))
	lobby_player_chips = _chip_row(page, Vector2(20, 820), PackedStringArray(["2", "4", "6", "8"]), func(i: int) -> void:
		player_count_index = i
		if _selected_players() < 4:
			coop_on = false
		_sync_lobby()
	)
	lobby_coop_kicker = _kicker("YOUR RINK")
	_place(page, lobby_coop_kicker, Vector2(28, 884), Vector2(200, 16))
	lobby_coop_chips = _chip_row(page, Vector2(20, 904), PackedStringArray(["YOU", "CO-OP"]), func(i: int) -> void:
		coop_on = i == 1
		_sync_lobby()
	)
	lobby_kit_btn = _row_button("CUSTOMIZE BOWLS", func() -> void:
		_open_kit("classic")
	)
	_place(page, lobby_kit_btn, Vector2(20, 800), Vector2(500, 52))
	lobby_search_btn = _primary("SEARCH AND PLAY", _lobby_search)
	_place(page, lobby_search_btn, Vector2(20, 860), Vector2(500, 58))
	lobby_play_btn = _row_button("PLAY A CLUB PLAYER", _lobby_play_now)
	_place(page, lobby_play_btn, Vector2(20, 926), Vector2(500, 52))
	lobby_invite_btn = _row_button("INVITE A FRIEND", _open_friends.bind("lobby"))
	_place(page, lobby_invite_btn, Vector2(20, 986), Vector2(500, 52))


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
	var built: Dictionary = _column_page(122, 28)
	var page := built["page"] as Control
	var box := built["box"] as VBoxContainer
	pages["chaos"] = page
	root.add_child(page)
	_back_on(page, "home")
	box.add_child(_title("CHAOS MODE"))
	var blurb := _label("Power-ups. No mercy.\nThe chaos table is the round board, first to 50. The discs, the pegs, and the count-up are live. Power-ups come in a later build.", 15, MUTED, body_font)
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(blurb)
	box.add_child(_wide_card("EXTRA DISC", "A ninth button is the first power-up on the list.", "NEXT"))
	box.add_child(_wide_card("HEAVY HOOK", "A shot that bends harder than a normal bias.", "NEXT"))
	box.add_child(_wide_card("OPEN HOLE", "The 20 is the shot everyone is hunting.", "NEXT"))
	box.add_child(_gap(8))
	box.add_child(_primary("PLAY THE ROUND BOARD", func() -> void:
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
	var built: Dictionary = _column_page(56, 36, false, true, 0)
	var page := built["page"] as Control
	var box := built["box"] as VBoxContainer
	pages["career"] = page
	root.add_child(page)
	_back_on(page, "home", false)
	var set_btn := _button("SET", 14)
	set_btn.position = Vector2(132, 16)
	set_btn.size = Vector2(72, 40)
	_paint_button(set_btn, Color(0.06, 0.12, 0.24, 0.72), BLUE, CREAM, 18, 10)
	set_btn.pressed.connect(_open_career_sheet)
	page.add_child(set_btn)
	var mark := _mark_rect()
	mark.name = "PageMark"
	mark.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	mark.anchor_left = 1.0
	mark.anchor_right = 1.0
	mark.offset_left = -132.0
	mark.offset_top = 10.0
	mark.offset_right = -8.0
	mark.offset_bottom = 54.0
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(mark)
	var inset := MarginContainer.new()
	inset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inset.add_theme_constant_override("margin_left", 16)
	inset.add_theme_constant_override("margin_right", 16)
	var inner := VBoxContainer.new()
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.add_theme_constant_override("separation", 10)
	inset.add_child(inner)
	box.add_child(inset)
	inner.add_child(_title("CAREER"))
	career_week_label = _label("YEAR 1  ·  LOCAL DIVISION 3  ·  WEEK 1 / 52", 14, GOLD, bold_font)
	career_week_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inner.add_child(career_week_label)
	career_kind_label = _label("LEAGUE", 12, CREAM, bold_font)
	career_kind_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inner.add_child(career_kind_label)
	inner.add_child(_wrapped("Three points for a win. Top three go up. Club cup is a knockout."))
	career_path_row = HBoxContainer.new()
	career_path_row.add_theme_constant_override("separation", 6)
	for title in ["DIV 3", "DIV 2", "DIV 1", "CUP", "SCOUT"]:
		var chip := _button(title, 10)
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.custom_minimum_size = Vector2(0, 36)
		chip.set_meta("career_path", title)
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		career_path_row.add_child(chip)
	inner.add_child(career_path_row)
	career_form = HBoxContainer.new()
	career_form.add_theme_constant_override("separation", 6)
	career_form.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in 5:
		var mark_dot := _label("·", 14, CREAM, bold_font)
		mark_dot.custom_minimum_size = Vector2(36, 36)
		mark_dot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mark_dot.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		career_form.add_child(mark_dot)
	inner.add_child(career_form)
	var fixture := PanelContainer.new()
	fixture.add_theme_stylebox_override("panel", _chrome(Color(0.10, 0.08, 0.16, 0.96), GOLD, 2, 18, 14, 1.4, Color(0.96, 0.72, 0.12, 0.28)))
	var fix_col := VBoxContainer.new()
	fix_col.add_theme_constant_override("separation", 6)
	fix_col.add_child(_kicker("THIS WEEK"))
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
	career_forecast = _label("CLEAR  ·  3 MPH", 14, GOLD, bold_font)
	career_forecast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fix_col.add_child(career_forecast)
	fixture.add_child(fix_col)
	inner.add_child(fixture)
	career_bulletin = _wrapped("The local leagues are drawn. You start in Division 3.")
	inner.add_child(career_bulletin)
	career_play_btn = _primary("PLAY THIS WEEK", _play_career_week)
	inner.add_child(career_play_btn)
	var green_card := _wide_card("YOUR GREEN", "Play at home and away. Mend and upgrade with gold.", "OPEN")
	green_card.pressed.connect(func() -> void:
		_tap()
		_show("career_green")
	)
	inner.add_child(green_card)
	inner.add_child(_kicker("THE TABLE"))
	career_peek_row = HBoxContainer.new()
	career_peek_row.add_theme_constant_override("separation", 6)
	for div in [3, 2, 1]:
		var peek := _button("DIV %d" % div, 11)
		peek.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		peek.custom_minimum_size = Vector2(0, 36)
		peek.set_meta("career_div", div)
		peek.pressed.connect(_peek_division.bind(div))
		career_peek_row.add_child(peek)
	inner.add_child(career_peek_row)
	career_zone_label = _label("Top 3 are promoted. This is the floor.", 13, MUTED, bold_font)
	career_zone_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inner.add_child(career_zone_label)
	career_table_scroll = ScrollContainer.new()
	career_table_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	career_table_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	career_table_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	career_table_scroll.custom_minimum_size = Vector2(0, 420)
	career_table_scroll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var table_bleed := MarginContainer.new()
	table_bleed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	table_bleed.add_theme_constant_override("margin_left", -16)
	table_bleed.add_theme_constant_override("margin_right", -16)
	table_bleed.add_child(career_table_scroll)
	box.add_child(table_bleed)
	career_table = VBoxContainer.new()
	career_table.add_theme_constant_override("separation", 2)
	career_table.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	career_table.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	career_table.custom_minimum_size = Vector2(540, 0)
	career_table_scroll.add_child(career_table)
	var foot := MarginContainer.new()
	foot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_theme_constant_override("margin_left", 16)
	foot.add_theme_constant_override("margin_right", 16)
	var foot_box := VBoxContainer.new()
	foot_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot_box.add_theme_constant_override("separation", 10)
	foot.add_child(foot_box)
	box.add_child(foot)
	career_record_label = _label("CAREER  0P  0W  0D  0L", 13, GOLD, bold_font)
	career_record_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot_box.add_child(career_record_label)
	foot_box.add_child(_gap(8))
	var practice_card := _wide_card("PRACTICE", "Open green, pegs, draw to the jack. Nothing on the table.", "OPEN")
	practice_card.pressed.connect(func() -> void:
		_tap()
		_show("practice")
	)
	foot_box.add_child(practice_card)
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
	panel.add_theme_stylebox_override("panel", _chrome(Color(0.07, 0.10, 0.18, 0.98), GOLD, 2, 18, 16, 1.2, Color(0.96, 0.72, 0.12, 0.22)))
	career_sheet.add_child(panel)
	var scroll: ScrollContainer = TouchScrollScript.new()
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
	col.add_child(_title("CAREER SET"))
	col.add_child(_wrapped("Match length and weather for games from here. Random is the year."))
	col.add_child(_kicker("MATCH"))
	career_race_row = HBoxContainer.new()
	career_race_row.add_theme_constant_override("separation", 6)
	for i in ClubCareer.RACES.size():
		var ident := str(ClubCareer.RACES[i])
		var chip := _button(str(ClubCareer.RACE_NAMES[i]), 11)
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.custom_minimum_size = Vector2(0, 40)
		chip.set_meta("career_race", ident)
		chip.pressed.connect(_set_career_race.bind(ident))
		career_race_row.add_child(chip)
	col.add_child(career_race_row)
	col.add_child(_kicker("CONDITIONS"))
	var mode_wrap := VBoxContainer.new()
	career_mode_row = mode_wrap
	mode_wrap.add_theme_constant_override("separation", 6)
	var row_a := HBoxContainer.new()
	row_a.add_theme_constant_override("separation", 6)
	var row_b := HBoxContainer.new()
	row_b.add_theme_constant_override("separation", 6)
	for i in ClubCareer.MODES.size():
		var ident := str(ClubCareer.MODES[i])
		var chip := _button(str(ClubCareer.MODE_NAMES[i]), 11)
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.custom_minimum_size = Vector2(0, 40)
		chip.pressed.connect(_set_career_mode.bind(ident))
		chip.set_meta("career_mode", ident)
		if i < 3:
			row_a.add_child(chip)
		else:
			row_b.add_child(chip)
	mode_wrap.add_child(row_a)
	mode_wrap.add_child(row_b)
	col.add_child(mode_wrap)
	var green := _row_button("YOUR GREEN", func() -> void:
		career_sheet.visible = false
		_show("career_green")
	)
	col.add_child(green)
	var restart := _row_button("RESTART CAREER", _confirm_restart_career)
	col.add_child(restart)
	var close := _primary("DONE", func() -> void:
		career_sheet.visible = false
	)
	col.add_child(close)


func _open_career_sheet() -> void:
	_tap()
	if career_sheet != null:
		career_sheet.visible = true
	_sync_career()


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
		_toast("New career. Division 3.")
		_sync_career()
	)


func _build_career_green() -> void:
	var built: Dictionary = _column_page(56, 36, false, true)
	var page := built["page"] as Control
	var box := built["box"] as VBoxContainer
	pages["career_green"] = page
	root.add_child(page)
	_back_on(page, "career", false)
	var mark := _mark_rect()
	mark.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	mark.anchor_left = 1.0
	mark.anchor_right = 1.0
	mark.offset_left = -132.0
	mark.offset_top = 10.0
	mark.offset_right = -8.0
	mark.offset_bottom = 54.0
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(mark)
	box.add_child(_title("YOUR GREEN"))
	career_gold_label = _label("GOLD  0", 16, GOLD, bold_font)
	career_gold_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(career_gold_label)
	career_green_label = _label("Club green", 22, CREAM, title_font)
	career_green_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(career_green_label)
	career_green_body = _wrapped("Home nights are on this rink. Away nights use theirs. Mend the grass with gold, or buy a new green.")
	box.add_child(career_green_body)
	var mend := _primary("MEND GREEN  ·  %d GOLD" % ClubCareer.MEND_GOLD, _mend_career_green)
	box.add_child(mend)
	box.add_child(_kicker("UPGRADE"))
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
		career_gold_label.text = "GOLD  %d" % profile.gold()
	if career_green_label != null:
		career_green_label.text = str(arena.get("name", "Club green"))
	if career_green_body != null:
		career_green_body.text = "%s  Condition: %s. Away nights are on their green." % [
			str(arena.get("blurb", "Your home rink.")),
			ClubCareer.wear_line(season),
		]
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
		var card := _wide_card(title, body, "HOME" if on else ("USE" if owned else "BUY"))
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
		_redraw_premium()


func _sync_career_labels() -> void:
	if profile == null:
		return
	var season: Dictionary = ClubCareer.skip_idle_weeks(profile.season())
	profile.career = season
	profile.save_profile()
	var fixture: Dictionary = ClubCareer.next_fixture(season)
	var week := int(season.get("week", 0))
	if career_week_label != null:
		career_week_label.text = "YEAR %d  ·  %s  ·  WEEK %d / 52" % [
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
			career_kind_label.text = "YEAR DONE"
		if career_fixture_title != null:
			career_fixture_title.text = "Season done"
		if career_fixture_body != null:
			career_fixture_body.text = "The table is final. A new year starts when you are ready."
		if career_forecast != null:
			career_forecast.text = "STILL"
		if career_play_btn != null:
			career_play_btn.text = "NEW YEAR"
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
				career_play_btn.text = "PLAY %s" % them.to_upper()
			else:
				career_play_btn.text = "CONTINUE WEEK"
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
				_paint_button(chip as Button, GOLD if on else PLUM, GOLD, Color("#1A1208") if on else CREAM, 11, 10, 1)
	if career_race_row != null:
		var race := ClubCareer.race_of(season)
		for chip in career_race_row.get_children():
			var ident := str(chip.get_meta("career_race", ""))
			var on := ident == race
			_paint_button(chip as Button, GOLD if on else PLUM, GOLD, Color("#1A1208") if on else CREAM, 11, 10, 1)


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
		var state := str(states[i]) if i < states.size() else "LOCK"
		var fill := PLUM
		var ink := CREAM
		if state == "WON" or state == "LIVE" or state == "OPEN":
			fill = GOLD
			ink = Color("#1A1208")
		elif state == "WAIT":
			fill = Color(0.12, 0.18, 0.32, 0.96)
		else:
			fill = Color(0.08, 0.10, 0.16, 0.9)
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
			var caption := "DIV %d" % ident
			if ident == yours:
				caption = "DIV %d · YOU" % ident
			(chip as Button).text = caption
			_paint_button(chip as Button, GOLD if on else PLUM, GOLD, Color("#1A1208") if on else CREAM, 10, 8, 1)
	var stale: Array = career_table.get_children()
	for child in stale:
		career_table.remove_child(child)
		child.free()
	var header := _career_table_row(["#", "", "PLAYER", "P", "W", "D", "L", "SF", "SA", "GD", "PTS"], NAVY, MUTED, true)
	career_table.add_child(header)
	for row in ClubCareer.table_rows(season, div):
		var you := bool(row.get("you", false))
		var zone := str(row.get("zone", "stay"))
		var fill := Color(0.07, 0.10, 0.16, 0.96)
		var ink := CREAM
		if you:
			fill = GOLD
			ink = Color("#1A1208")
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
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _flat(fill, fill, 0, 0, 0))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_child(row)
	var lead := Control.new()
	lead.custom_minimum_size = Vector2(14, 30)
	lead.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(lead)
	var widths := [22, 28, 96, 22, 22, 22, 22, 26, 26, 30, 36]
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
			label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		else:
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(label)
	var tail := Control.new()
	tail.custom_minimum_size = Vector2(20, 30)
	tail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(tail)
	return panel


func _build_practice() -> void:
	var built: Dictionary = _column_page(122, 28)
	var page := built["page"] as Control
	var box := built["box"] as VBoxContainer
	pages["practice"] = page
	root.add_child(page)
	_back_on(page, "career")
	box.add_child(_title("PRACTICE"))
	box.add_child(_wrapped("Nothing is on the line except the shot. Solo ends keep a tally. The range is five bowls on the long wide green. Live Game opens a lobby: set the match, then search, invite a friend, or just play."))
	box.add_child(_wide_card("BOWL RANGE", "Five bowls. Rings, half-score traps, water and sand. Gold for the landings.", "PLAY"))
	box.get_child(box.get_child_count() - 1).pressed.connect(_launch_range)
	box.add_child(_wide_card("SOLO ENDS", "Three bowls are already down. One bowl to be the shot.", "PLAY"))
	box.get_child(box.get_child_count() - 1).pressed.connect(_launch_solo)
	box.add_child(_wide_card("LIVE GAME", "Lobby. Search the club, invite a friend, or play.", "PLAY"))
	box.get_child(box.get_child_count() - 1).pressed.connect(_open_lobby)
	box.add_child(_wide_card("PLAY A FRIEND", "Search a username, add them, then invite.", "PLAY"))
	box.get_child(box.get_child_count() - 1).pressed.connect(_open_friends.bind("practice"))
	box.add_child(_wide_card("OPEN BOARD", "Crokinmode with a clear road to the hole.", "PLAY"))
	box.get_child(box.get_child_count() - 1).pressed.connect(_practice.bind("open"))
	box.add_child(_wide_card("PEG GUARD", "The far side is sitting on the pegs.", "PLAY"))
	box.get_child(box.get_child_count() - 1).pressed.connect(_practice.bind("guard"))
	box.add_child(_wide_card("DRAW TO THE JACK", "Long rink. Place the jack, then bowl.", "PLAY"))
	box.get_child(box.get_child_count() - 1).pressed.connect(_practice.bind("jack"))


func _build_challenges() -> void:
	var built: Dictionary = _column_page(122, 28)
	var page := built["page"] as Control
	var box := built["box"] as VBoxContainer
	pages["challenges"] = page
	root.add_child(page)
	_back_on(page, "home")
	box.add_child(_title("CHALLENGES"))
	box.add_child(_wrapped("Daily shots. Big rewards. Clear one and it stays on your profile."))
	_challenge_card(box, "hole", "HOLE SHOT", "Sink the 20 on the round board.", "+25 XP")
	_challenge_card(box, "fifteen", "RING FIFTEEN", "Land a disc in the 15 or better.", "+15 XP")
	_challenge_card(box, "draw", "DRAW THE JACK", "Finish a bowl within a metre of the jack.", "+20 XP")


func _challenge_card(box: VBoxContainer, ident: String, title: String, body: String, reward: String) -> void:
	var card := _wide_card(title, body, reward)
	challenge_trails[ident] = card.get_node("Trail")
	card.pressed.connect(_challenge.bind(ident))
	box.add_child(card)


func _build_friends() -> void:
	var built: Dictionary = _column_page(122, 28)
	var page := built["page"] as Control
	var box := built["box"] as VBoxContainer
	pages["friends"] = page
	root.add_child(page)
	_back_on(page, "home")
	box.add_child(_title("FRIENDS"))
	box.add_child(_wrapped("Search a unique username. Add them, then challenge them. You wait until they connect. Or join with a code."))
	box.add_child(_kicker("FIND A PLAYER"))
	box.add_child(_name_add_row("friend"))
	friend_search_box = VBoxContainer.new()
	friend_search_box.add_theme_constant_override("separation", 8)
	box.add_child(friend_search_box)
	box.add_child(_kicker("YOUR FRIENDS"))
	friend_list_box = VBoxContainer.new()
	friend_list_box.add_theme_constant_override("separation", 8)
	box.add_child(friend_list_box)
	box.add_child(_gap(8))
	box.add_child(_kicker("JOIN WITH A CODE"))
	friend_join_edit = LineEdit.new()
	friend_join_edit.placeholder_text = "Type their code"
	friend_join_edit.max_length = 8
	friend_join_edit.custom_minimum_size = Vector2(0, 52)
	_style_edit(friend_join_edit)
	box.add_child(friend_join_edit)
	box.add_child(_primary("JOIN TABLE", _join_friend_code))
	box.add_child(_row_button("Host a spare code", _host_friend_table))
	friend_code = _label(room_code, 22, MUTED, title_font)
	friend_code.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	friend_code_label = friend_code
	box.add_child(friend_code)


func _build_rankings() -> void:
	var built: Dictionary = _column_page(122, 28)
	var page := built["page"] as Control
	var box := built["box"] as VBoxContainer
	pages["rankings"] = page
	root.add_child(page)
	_back_on(page, "home")
	box.add_child(_title("THE BOARD"))
	box.add_child(_wrapped("Online season is the calendar month. Total wins this month are the monthly board. The rating starts at 1000 and does not reset."))
	board_season = _wrapped(ClubRating.note())
	box.add_child(board_season)
	box.add_child(_kicker("RATING"))
	board_rating_box = VBoxContainer.new()
	board_rating_box.add_theme_constant_override("separation", 8)
	box.add_child(board_rating_box)
	box.add_child(_kicker("THIS MONTH · TOTAL WINS"))
	board_month_box = VBoxContainer.new()
	board_month_box.add_theme_constant_override("separation", 8)
	box.add_child(board_month_box)
	box.add_child(_gap(8))
	box.add_child(_kicker("ON THIS DEVICE"))
	box.add_child(_wrapped("Matches won, solo ends cleared, the longest bowl, and the nearest you have been to the mark."))
	var row := _wide_card("PLAYER", "Most matches won", "0 WINS")
	rank_name = row.get_node("Heading") as Label
	rank_record = row.get_node("Trail") as Label
	row.disabled = true
	box.add_child(row)
	var solo_row := _wide_card("SOLO ENDS", "Ends you have won", "0 / 8")
	board_solo = solo_row.get_node("Trail") as Label
	solo_row.disabled = true
	box.add_child(solo_row)
	var drive_row := _wide_card("CLUB RATING", "Starts at 1000", "VICE  ·  1000  ·  BASE")
	board_drive = drive_row.get_node("Trail") as Label
	drive_row.disabled = true
	box.add_child(drive_row)
	board_elo_note = _wrapped(ClubRating.note())
	box.add_child(board_elo_note)
	var mark_row := _wide_card("NEAREST MARK", "How close on a match rink", "MARK NOT FOUND")
	board_mark = mark_row.get_node("Trail") as Label
	mark_row.disabled = true
	box.add_child(mark_row)
	var recent_row := _wide_card("LATEST", "The last thing this device recorded", "NO ROUNDS YET")
	board_recent = recent_row.get_node("Trail") as Label
	recent_row.disabled = true
	box.add_child(recent_row)


func _build_profile() -> void:
	var built: Dictionary = _column_page(24, 140, true)
	var page := built["page"] as Control
	var box := built["box"] as VBoxContainer
	pages["profile"] = page
	root.add_child(page)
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
	profile_letter = _label("B", 36, Color("#07101C"), bold_font)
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
	profile_bowl = TextureRect.new()
	profile_bowl.custom_minimum_size = Vector2(96, 96)
	profile_bowl.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	profile_bowl.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	profile_bowl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(profile_bowl)
	avatar_row.add_child(stack)
	box.add_child(avatar_row)
	profile_name = _label("Flicker", 32, CREAM, title_font)
	profile_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(profile_name)
	profile_level = _label("Level 1", 16, GOLD, bold_font)
	profile_level.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(profile_level)
	profile_title = _label("CLUB MATE", 14, CREAM, bold_font)
	profile_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(profile_title)
	profile_purse = _label("GOLD 180  ·  DIAMONDS 0", 13, GOLD, bold_font)
	profile_purse.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(profile_purse)
	profile_specials = _label("SPECIALS  2 EACH", 12, MUTED, body_font)
	profile_specials.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(profile_specials)
	box.add_child(_gap(8))
	var bar_row := CenterContainer.new()
	var track := ColorRect.new()
	track.custom_minimum_size = Vector2(220, 6)
	track.size = Vector2(220, 6)
	track.color = Color(1, 1, 1, 0.14)
	profile_xp = ColorRect.new()
	profile_xp.color = GOLD
	profile_xp.size = Vector2(8, 6)
	track.add_child(profile_xp)
	bar_row.add_child(track)
	box.add_child(bar_row)
	var stats := GridContainer.new()
	stats.columns = 2
	stats.add_theme_constant_override("h_separation", 10)
	stats.add_theme_constant_override("v_separation", 10)
	stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	profile_record = _stat_cell(stats, "MATCHES")
	profile_live = _stat_cell(stats, "CLUB")
	profile_rounds = _stat_cell(stats, "ROUNDS")
	profile_disc = _stat_cell(stats, "BOWL")
	box.add_child(stats)
	box.add_child(_gap(8))
	var look := HBoxContainer.new()
	look.add_theme_constant_override("separation", 10)
	look.add_child(_look_tile("PICTURE", _home_art.get("board") as Texture2D, _open_face_sheet))
	look.add_child(_look_tile("YOUR BOWLS", _tex("res://assets/bowls_card.png"), _show.bind("customise")))
	box.add_child(look)
	box.add_child(_gap(8))
	box.add_child(_kicker("YOUR NAME"))
	box.add_child(_wrapped("A unique nickname is how friends find you. You can change it here or in Gear."))
	box.add_child(_primary("CHANGE NAME", func() -> void: _open_identity_sheet(false)))
	box.add_child(_kicker("FRIENDS"))
	box.add_child(_wrapped("Search a unique username. Add them, then challenge them from this list. You both wait until the other connects."))
	box.add_child(_row_button("OPEN FRIENDS LIST", _open_friends.bind("profile")))
	box.add_child(_name_add_row("profile"))
	profile_search_box = VBoxContainer.new()
	profile_search_box.add_theme_constant_override("separation", 8)
	box.add_child(profile_search_box)
	profile_friend_box = VBoxContainer.new()
	profile_friend_box.add_theme_constant_override("separation", 8)
	box.add_child(profile_friend_box)
	box.add_child(_gap(12))
	box.add_child(_kicker("HONOURS"))
	box.add_child(_wrapped("This is the board. Cups for the wins. Medals for the green."))
	profile_honours = GridContainer.new()
	profile_honours.columns = 2
	profile_honours.add_theme_constant_override("h_separation", 10)
	profile_honours.add_theme_constant_override("v_separation", 10)
	profile_honours.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(profile_honours)
	box.add_child(_gap(20))


func _build_customise() -> void:
	var built: Dictionary = _column_page(24, 140, true)
	var page := built["page"] as Control
	var box := built["box"] as VBoxContainer
	pages["customise"] = page
	root.add_child(page)
	box.add_child(_title("YOUR BOWLS"))
	box.add_child(_wrapped("A theme wraps the whole bowl. Half and half opens the other face."))
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	box.add_child(tabs)
	kit_bowl_tab = _button("BOWLS", 14)
	kit_bowl_tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kit_bowl_tab.custom_minimum_size = Vector2(0, 44)
	kit_bowl_tab.pressed.connect(func() -> void:
		kit_tab = "bowl"
		_paint_kit()
	)
	tabs.add_child(kit_bowl_tab)
	kit_disc_tab = _button("DISCS", 14)
	kit_disc_tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kit_disc_tab.custom_minimum_size = Vector2(0, 44)
	kit_disc_tab.pressed.connect(func() -> void:
		kit_tab = "disc"
		_paint_kit()
	)
	tabs.add_child(kit_disc_tab)
	studio = StudioScript.new()
	studio.setup(profile)
	studio.kit_changed.connect(_on_studio_changed)
	box.add_child(studio)
	studio_box = studio
	disc_block = VBoxContainer.new()
	disc_block.add_theme_constant_override("separation", 12)
	disc_block.visible = false
	box.add_child(disc_block)
	var previews := HBoxContainer.new()
	previews.alignment = BoxContainer.ALIGNMENT_CENTER
	previews.add_theme_constant_override("separation", 28)
	disc_block.add_child(previews)
	kit_preview_bowl = TextureRect.new()
	kit_preview_bowl.custom_minimum_size = Vector2(132, 132)
	kit_preview_bowl.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	kit_preview_bowl.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	previews.add_child(kit_preview_bowl)
	kit_preview_disc = TextureRect.new()
	kit_preview_disc.custom_minimum_size = Vector2(132, 132)
	kit_preview_disc.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	kit_preview_disc.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	previews.add_child(kit_preview_disc)
	kit_caption = _wrapped("CLUB  ·  Match red")
	disc_block.add_child(kit_caption)
	disc_look_host = VBoxContainer.new()
	disc_look_host.add_theme_constant_override("separation", 8)
	disc_block.add_child(disc_look_host)
	look_panel = VBoxContainer.new()
	look_panel.add_theme_constant_override("separation", 8)
	theme_kicker = _kicker("THEMES")
	look_panel.add_child(theme_kicker)
	kit_skin_row = GridContainer.new()
	kit_skin_row.columns = 4
	kit_skin_row.add_theme_constant_override("h_separation", 8)
	kit_skin_row.add_theme_constant_override("v_separation", 10)
	kit_skin_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	look_panel.add_child(kit_skin_row)
	for item in Kit.SKINS:
		if Kit.is_photo_skin(str(item["id"])):
			continue
		if str(item["id"]) == "club" or str(item["id"]) == "split":
			continue
		kit_skin_row.add_child(_theme_orb(str(item["id"]), str(item["name"])))
	look_panel.add_child(_kicker("COLOUR"))
	var grid := GridContainer.new()
	grid.columns = 8
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for i in Kit.PALETTES.size():
		var swatch := Button.new()
		swatch.text = ""
		swatch.custom_minimum_size = Vector2(34, 34)
		swatch.pressed.connect(_pick_swatch.bind(i))
		swatch_buttons.append(swatch)
		grid.add_child(swatch)
	var center := CenterContainer.new()
	center.add_child(grid)
	look_panel.add_child(center)
	if studio != null and studio.look_box != null:
		studio.look_box.add_child(look_panel)
	else:
		box.add_child(look_panel)
	var play_kit := _button("USE THIS BOWL", 16)
	play_kit.custom_minimum_size = Vector2(0, 52)
	_paint_button(play_kit, GOLD, Color("#FFE9A0"), Color("#1A1208"), 16, 12, 2)
	play_kit.pressed.connect(func() -> void:
		_open_setup(kind if kind != "" else "classic")
	)
	box.add_child(play_kit)
	_paint_kit()


func _build_shop() -> void:
	var built: Dictionary = _column_page(24, 140, true)
	var page := built["page"] as Control
	var box := built["box"] as VBoxContainer
	pages["shop"] = page
	root.add_child(page)
	box.add_child(_title("SHOP"))
	box.add_child(_label("Specials, rinks, and looks. Gold or diamonds.", 14, MUTED, script_font))
	var coins := PanelContainer.new()
	coins.add_theme_stylebox_override("panel", _chrome(Color(0.07, 0.10, 0.20, 0.96), GOLD, 2, 18, 14, 1.4, Color(0.96, 0.72, 0.12, 0.28)))
	var coin_row := HBoxContainer.new()
	coin_row.add_theme_constant_override("separation", 12)
	coin_row.add_child(ShopArt.coin(40))
	var coin_copy := VBoxContainer.new()
	coin_copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coin_copy.add_child(_label("CLUB GOLD", 12, MUTED, bold_font))
	shop_gold = _label("180", 28, CREAM, title_font)
	coin_copy.add_child(shop_gold)
	coin_row.add_child(coin_copy)
	var dia_copy := VBoxContainer.new()
	var dia_head := HBoxContainer.new()
	dia_head.add_theme_constant_override("separation", 6)
	dia_head.add_child(ShopArt.gem(18))
	dia_head.add_child(_label("DIAMONDS", 12, MUTED, bold_font))
	dia_copy.add_child(dia_head)
	shop_dia = _label("0", 28, Color(0.72, 0.9, 1.0), title_font)
	dia_copy.add_child(shop_dia)
	coin_row.add_child(dia_copy)
	coins.add_child(coin_row)
	box.add_child(coins)
	# Gold from a match, or diamonds. Both buy the same rink, grass, carpet, or set of four bowls. Equip it on the card. A live rated game stays on the 12 m club green. Elo never reads this shop.
	var cats := HBoxContainer.new()
	cats.add_theme_constant_override("separation", 8)
	box.add_child(cats)
	shop_chips.clear()
	for i in ClubEconomy.CATS.size():
		var ident := str(ClubEconomy.CATS[i])
		var chip := _button(str(ClubEconomy.CAT_NAMES[i]), 12)
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.custom_minimum_size = Vector2(0, 44)
		chip.pressed.connect(_set_shop_cat.bind(ident))
		cats.add_child(chip)
		shop_chips.append({"id": ident, "chip": chip})
	shop_list = VBoxContainer.new()
	shop_list.add_theme_constant_override("separation", 14)
	box.add_child(shop_list)
	_paint_shop()


func _build_settings() -> void:
	var built: Dictionary = _column_page(24, 140, true)
	var page := built["page"] as Control
	var box := built["box"] as VBoxContainer
	pages["settings"] = page
	root.add_child(page)
	var hero := Panel.new()
	hero.custom_minimum_size = Vector2(0, 176)
	hero.clip_contents = true
	hero.add_theme_stylebox_override("panel", _chrome(Color(0.06, 0.10, 0.20, 0.96), GOLD, 2, 18, 0, 1.6, Color(0.96, 0.72, 0.12, 0.28)))
	var hero_art := TextureRect.new()
	hero_art.set_anchors_preset(Control.PRESET_FULL_RECT)
	hero_art.texture = _tex("res://assets/club_backdrop.png")
	hero_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hero_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	hero_art.modulate = Color(1, 1, 1, 0.55)
	hero_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero.add_child(hero_art)
	var hero_logo := TextureRect.new()
	hero_logo.position = Vector2(16, 10)
	hero_logo.size = Vector2(160, 52)
	hero_logo.texture = LOGO
	hero_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hero_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hero_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero.add_child(hero_logo)
	settings_hero_bowl = TextureRect.new()
	settings_hero_bowl.position = Vector2(372, 16)
	settings_hero_bowl.size = Vector2(92, 92)
	settings_hero_bowl.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	settings_hero_bowl.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	settings_hero_bowl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero.add_child(settings_hero_bowl)
	var face_chip := Panel.new()
	face_chip.position = Vector2(20, 78)
	face_chip.size = Vector2(64, 64)
	face_chip.clip_children = Control.CLIP_CHILDREN_AND_DRAW
	face_chip.add_theme_stylebox_override("panel", _flat(GOLD, GOLD, 2, 32, 0))
	hero.add_child(face_chip)
	settings_hero_letter = _label("B", 24, Color("#07101C"), bold_font)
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
	settings_hero_name.position = Vector2(96, 86)
	settings_hero_name.size = Vector2(260, 32)
	hero.add_child(settings_hero_name)
	var hero_sub := _label("Club profile and match feel", 13, GOLD, bold_font)
	hero_sub.position = Vector2(96, 118)
	hero_sub.size = Vector2(260, 20)
	hero.add_child(hero_sub)
	box.add_child(hero)
	box.add_child(_kicker("YOUR NAME"))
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
	box.add_child(_kicker("MATCH FEEL"))
	sound_button = _switch_row("Game sounds", _toggle_sound)
	box.add_child(sound_button)
	game_volume_slider = _volume_slider(profile.game_volume, _on_game_volume)
	box.add_child(_slider_card("GAME VOLUME", game_volume_slider))
	music_button = _switch_row("Background music", _toggle_music)
	box.add_child(music_button)
	music_volume_slider = _volume_slider(profile.music_volume, _on_music_volume)
	box.add_child(_slider_card("MUSIC VOLUME", music_volume_slider))
	haptic_button = _switch_row("Haptics", _toggle_haptics)
	notify_button = _switch_row("Notifications", _toggle_notifications)
	effects_button = _switch_row("Match effects", _toggle_effects)
	box.add_child(haptic_button)
	box.add_child(notify_button)
	box.add_child(effects_button)
	box.add_child(_kicker("GAME UPDATE"))
	update_button = _switch_row("Check for update", _run_update)
	box.add_child(update_button)
	update_label = _wrapped("This copy can take game updates over the air. No new APK unless the engine itself changes.")
	box.add_child(update_label)
	box.add_child(_kicker("LOOK"))
	var look_row := HBoxContainer.new()
	look_row.add_theme_constant_override("separation", 10)
	var bowls_card := _look_tile("YOUR BOWLS", _tex("res://assets/bowls_card.png"), _show.bind("customise"))
	var face_card := _look_tile("PICTURE", _home_art.get("board") as Texture2D, _open_face_sheet)
	look_row.add_child(bowls_card)
	look_row.add_child(face_card)
	box.add_child(look_row)
	var how := PanelContainer.new()
	how.add_theme_stylebox_override("panel", _chrome(Color(0.07, 0.10, 0.20, 0.96), GOLD, 2, 16, 14, 0.8, Color(0.96, 0.72, 0.12, 0.16)))
	var how_col := VBoxContainer.new()
	how_col.add_theme_constant_override("separation", 8)
	var how_art := TextureRect.new()
	how_art.custom_minimum_size = Vector2(0, 92)
	how_art.texture = _tex("res://assets/bowls_card.png")
	how_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	how_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	how_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	how_col.add_child(how_art)
	how_col.add_child(_kicker("HOW A ROUND WORKS"))
	how_col.add_child(_wrapped("Drag the bowl back. The cream line is your finger. The blocks are where it will run. Let go — it leaves your hand and takes its bias as it slows.\n\nA match is four bowls each. Career is a 52-week year. Live Game is the club. Honours live on the Me tab."))
	how.add_child(how_col)
	box.add_child(how)


func _build_nav() -> void:
	nav = NavBar.new()
	root.add_child(nav)
	nav.attach(_on_tab)


func _on_tab(ident: String) -> void:
	_tap()
	_show(ident)


## The pages drawn by scripts/premium. Each takes the place of the page that
## had its name, and the old one stays built only for the labels it feeds.
func _build_premium() -> void:
	ranked = RankedData.new()
	ranked.profile = profile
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


func _build_result_layer() -> void:
	result_layer = ResultLayer.new()
	result_layer.name = "ResultLayer"
	result_layer.visible = false
	root.add_child(result_layer)
	result_layer.attach(self)


func _redraw_premium() -> void:
	if premium.has(screen):
		premium[screen].rebuild()


func _open_play() -> void:
	_tap()
	_open_setup("classic")


## Ranked is a live game to seven, the same for everybody.
func _play_ranked() -> void:
	_quick_live()


func show_result(night: Dictionary, again: Callable) -> void:
	nav.visible = false
	result_layer.open(night, again)


## Games against the club that it has not counted yet.
func send_owed_club() -> void:
	if profile == null or live_net == null or profile.owed_club.is_empty() or not live_net.connected():
		return
	live_net.send_club_results(profile.owed_club)
	profile.owed_club = []
	profile.save_profile()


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
	panel.add_theme_stylebox_override("panel", _flat(PLUM, GOLD, 2, 18, 16))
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
	panel.add_theme_stylebox_override("panel", _flat(PLUM, GOLD, 2, 18, 16))
	online_layer.add_child(panel)
	online_title = _label("ONLINE CASUAL", 28, CREAM, title_font)
	online_title.position = Vector2(20, 18)
	online_title.size = Vector2(440, 40)
	panel.add_child(online_title)
	online_body = _label("", 15, MUTED, body_font)
	online_body.position = Vector2(20, 68)
	online_body.size = Vector2(440, 90)
	online_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(online_body)
	var play_here := _primary("PLAY ON THIS DEVICE", func() -> void:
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
	panel.add_theme_stylebox_override("panel", _flat(PLUM, GOLD, 2, 18, 16))
	invite_layer.add_child(panel)
	invite_title = _label("INVITE", 28, GOLD, title_font)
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
	var accept := _primary("ACCEPT", _accept_invite)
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
	live_layer.visible = false
	root.add_child(live_layer)
	var wash := TextureRect.new()
	wash.set_anchors_preset(Control.PRESET_FULL_RECT)
	wash.texture = preload("res://assets/club_backdrop.png")
	wash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	wash.stretch_mode = TextureRect.STRETCH_SCALE
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	live_layer.add_child(wash)
	live_wash = wash
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.04, 0.10, 0.55)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	live_layer.add_child(dim)
	live_dim = dim
	live_vignette_top = TextureRect.new()
	live_vignette_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	live_vignette_top.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	live_vignette_top.stretch_mode = TextureRect.STRETCH_SCALE
	live_vignette_top.texture = _v_fade_tex(Color(0.01, 0.03, 0.02, 0.38), Color(0.01, 0.03, 0.02, 0.0))
	live_vignette_top.visible = false
	live_layer.add_child(live_vignette_top)
	live_vignette_bot = TextureRect.new()
	live_vignette_bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	live_vignette_bot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	live_vignette_bot.stretch_mode = TextureRect.STRETCH_SCALE
	live_vignette_bot.texture = _v_fade_tex(Color(0.01, 0.03, 0.02, 0.0), Color(0.01, 0.03, 0.02, 0.48))
	live_vignette_bot.visible = false
	live_layer.add_child(live_vignette_bot)
	live_panel = Control.new()
	live_panel.name = "Stage"
	live_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	live_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	live_layer.add_child(live_panel)
	live_title = _label("LIVE GAME", 42, GOLD, title_font)
	live_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	live_panel.add_child(live_title)
	live_body = _label("Searching the club for a live player.\nFirst to 7  ·  30s a shot.", 16, CREAM, body_font)
	live_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	live_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	live_panel.add_child(live_body)
	live_you_plate = Panel.new()
	live_you_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	live_you_plate.add_theme_stylebox_override("panel", _chrome(Color(0.04, 0.07, 0.16, 0.82), Color(0.96, 0.78, 0.28, 0.45), 1, 22, 8, 0.8, Color(0.96, 0.72, 0.12, 0.16)))
	live_panel.add_child(live_you_plate)
	live_you_chip = _face_chip(Vector2(52, 52), GOLD, "F")
	live_panel.add_child(live_you_chip)
	live_you_letter = live_you_chip.get_node("Mark") as Label
	live_you_photo = live_you_chip.get_node("Photo") as TextureRect
	live_you_tag = _label("YOU", 11, GOLD, bold_font)
	live_you_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	live_you_tag.visible = false
	live_panel.add_child(live_you_tag)
	live_you_name = _label("FLICKER", 14, CREAM, title_font)
	live_you_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	live_panel.add_child(live_you_name)
	live_hold = Panel.new()
	live_hold.visible = false
	live_hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	live_hold.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	live_panel.add_child(live_hold)
	live_hold_vs = _label("VS", 22, GOLD, title_font)
	live_hold_vs.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	live_hold_vs.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	live_panel.add_child(live_hold_vs)
	live_them_chip = _face_chip(Vector2(96, 96), Color(0.07, 0.10, 0.18, 0.96), "?")
	live_panel.add_child(live_them_chip)
	live_them_letter = live_them_chip.get_node("Mark") as Label
	live_them_photo = live_them_chip.get_node("Photo") as TextureRect
	live_them_tag = _label("THEIR MAT", 11, MUTED, bold_font)
	live_them_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	live_panel.add_child(live_them_tag)
	live_them_name = _label("FRIEND", 16, CREAM, title_font)
	live_them_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	live_panel.add_child(live_them_name)
	live_reel_frame = Panel.new()
	live_reel_frame.clip_contents = true
	var well := StyleBoxFlat.new()
	well.bg_color = Color(0.012, 0.018, 0.042, 0.97)
	well.border_color = Color(0.96, 0.80, 0.36, 0.46)
	well.set_border_width_all(1)
	well.set_corner_radius_all(36)
	well.shadow_color = Color(0.0, 0.0, 0.0, 0.62)
	well.shadow_size = 26
	well.shadow_offset = Vector2(0, 12)
	live_reel_frame.add_theme_stylebox_override("panel", well)
	live_panel.add_child(live_reel_frame)
	live_focus = Panel.new()
	live_focus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	live_focus.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	live_focus.z_index = 0
	live_reel_frame.add_child(live_focus)
	live_halo = TextureRect.new()
	live_halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	live_halo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	live_halo.stretch_mode = TextureRect.STRETCH_SCALE
	live_halo.texture = _halo_tex()
	live_halo.z_index = 1
	live_reel_frame.add_child(live_halo)
	live_orbit = TextureRect.new()
	live_orbit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	live_orbit.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	live_orbit.stretch_mode = TextureRect.STRETCH_SCALE
	live_orbit.texture = _orbit_tex(false)
	live_orbit.z_index = 5
	live_reel_frame.add_child(live_orbit)
	live_reel = Control.new()
	live_reel.clip_contents = true
	live_reel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	live_reel.z_index = 2
	live_reel_frame.add_child(live_reel)
	live_strip = Control.new()
	live_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	live_strip.set_anchors_preset(Control.PRESET_TOP_LEFT)
	live_reel.add_child(live_strip)
	live_fade_top = TextureRect.new()
	live_fade_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	live_fade_top.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	live_fade_top.stretch_mode = TextureRect.STRETCH_SCALE
	live_fade_top.z_index = 3
	live_fade_top.texture = _v_fade_tex(Color(0.012, 0.022, 0.055, 0.88), Color(0.012, 0.022, 0.055, 0.0))
	live_reel_frame.add_child(live_fade_top)
	live_fade_bot = TextureRect.new()
	live_fade_bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	live_fade_bot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	live_fade_bot.stretch_mode = TextureRect.STRETCH_SCALE
	live_fade_bot.z_index = 3
	live_fade_bot.texture = _v_fade_tex(Color(0.012, 0.022, 0.055, 0.0), Color(0.012, 0.022, 0.055, 0.90))
	live_reel_frame.add_child(live_fade_bot)
	live_sweep = TextureRect.new()
	live_sweep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	live_sweep.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	live_sweep.stretch_mode = TextureRect.STRETCH_SCALE
	live_sweep.z_index = 1
	live_sweep.texture = _sweep_tex()
	live_reel_frame.add_child(live_sweep)
	for tick_name in ["TickTL", "TickTR", "TickBL", "TickBR", "TickTLH", "TickTRH", "TickBLH", "TickBRH"]:
		var tick := ColorRect.new()
		tick.name = tick_name
		tick.color = Color(0.98, 0.84, 0.40, 0.95)
		tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tick.z_index = 5
		live_reel_frame.add_child(tick)
	live_sight_top = ColorRect.new()
	live_sight_top.color = Color(0.99, 0.86, 0.48, 0.0)
	live_sight_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	live_sight_top.z_index = 1
	live_reel_frame.add_child(live_sight_top)
	live_sight_bot = ColorRect.new()
	live_sight_bot.color = Color(0.99, 0.86, 0.48, 0.0)
	live_sight_bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	live_sight_bot.z_index = 1
	live_reel_frame.add_child(live_sight_bot)
	live_sight_top.z_index = 1
	live_streak_l = TextureRect.new()
	live_streak_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	live_streak_l.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	live_streak_l.stretch_mode = TextureRect.STRETCH_SCALE
	live_streak_l.z_index = 4
	live_streak_l.texture = _streak_tex()
	live_reel_frame.add_child(live_streak_l)
	live_streak_r = TextureRect.new()
	live_streak_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	live_streak_r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	live_streak_r.stretch_mode = TextureRect.STRETCH_SCALE
	live_streak_r.z_index = 4
	live_streak_r.texture = _streak_tex()
	live_reel_frame.add_child(live_streak_r)
	live_rival_name = _label("SEARCHING", 28, CREAM, title_font)
	live_rival_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	live_rival_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	live_panel.add_child(live_rival_name)
	live_rival_tag = _label("WAITING FOR A LIVE PLAYER", 13, MUTED, bold_font)
	live_rival_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	live_panel.add_child(live_rival_tag)
	live_copy_button = _button("Copy table code", 16)
	_paint_button(live_copy_button, PLUM, GOLD, CREAM, 16, 12, 2)
	live_copy_button.pressed.connect(_copy_live_code)
	live_copy_button.visible = false
	live_panel.add_child(live_copy_button)
	live_friend_button = _button("Play a friend instead", 16)
	_paint_button(live_friend_button, GOLD, Color("#FFE9A0"), Color("#1A1208"), 16, 12, 2)
	live_friend_button.add_theme_color_override("font_hover_color", Color("#1A1208"))
	live_friend_button.add_theme_color_override("font_pressed_color", Color("#1A1208"))
	live_friend_button.pressed.connect(_open_friends.bind("lobby"))
	live_panel.add_child(live_friend_button)
	live_ai_button = _button("Play a club player", 16)
	_paint_button(live_ai_button, GOLD, Color("#FFE9A0"), Color("#1A1208"), 16, 12, 2)
	live_ai_button.add_theme_color_override("font_hover_color", Color("#1A1208"))
	live_ai_button.add_theme_color_override("font_pressed_color", Color("#1A1208"))
	live_ai_button.pressed.connect(_play_club_ai)
	live_ai_button.visible = false
	live_panel.add_child(live_ai_button)
	live_cancel_button = _button("Cancel search", 16)
	_paint_button(live_cancel_button, Color(0.06, 0.12, 0.24, 0.88), GOLD, CREAM, 16, 12, 2)
	live_cancel_button.pressed.connect(_cancel_live_search)
	live_panel.add_child(live_cancel_button)
	live_logo = _mark_rect()
	live_logo.visible = false
	live_logo.z_index = 4
	live_panel.add_child(live_logo)
	live_you_bowl = _quick_bowl_view(preload("res://assets/quick_bowl_red.png"))
	live_you_bowl.visible = false
	live_you_bowl.z_index = 3
	live_panel.add_child(live_you_bowl)
	live_them_bowl = _quick_bowl_view(preload("res://assets/quick_bowl_blue.png"))
	live_them_bowl.visible = false
	live_them_bowl.z_index = 3
	live_panel.add_child(live_them_bowl)
	live_you_rating = _label("", 15, GOLD, bold_font)
	live_you_rating.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	live_you_rating.visible = false
	live_panel.add_child(live_you_rating)
	live_them_rating = _label("", 15, GOLD, bold_font)
	live_them_rating.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	live_them_rating.visible = false
	live_panel.add_child(live_them_rating)
	live_gate = _live_choice_panel(
		"WHO ARE YOU PLAYING?",
		"Play a live player in the club now, or play a club player straight away. New players start at 1000.",
		true
	)
	live_panel.add_child(live_gate)
	live_offer = _live_choice_panel(
		"PLAY A CLUB PLAYER",
		"Still looking for a live player. A club player can start this match now.",
		false
	)
	live_panel.add_child(live_offer)


func _build_toast() -> void:
	toast = Panel.new()
	toast.position = Vector2(40, 800)
	toast.size = Vector2(460, 48)
	toast.visible = false
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast.add_theme_stylebox_override("panel", _flat(Color("#0B1528"), GOLD, 1, 14, 12))
	root.add_child(toast)
	toast_label = _label("", 14, CREAM, bold_font)
	toast_label.position = Vector2(12, 8)
	toast_label.size = Vector2(436, 32)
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
	ota_banner.add_theme_stylebox_override("panel", _chrome(GOLD, GOLD_GLOW, 2, 18, 10, 1.6, Color(0.96, 0.72, 0.12, 0.45)))
	root.add_child(ota_banner)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	ota_banner.add_child(row)
	ota_banner_label = _label("Game update", 14, Color("#1A1208"), bold_font)
	ota_banner_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ota_banner_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(ota_banner_label)
	ota_banner_button = _button("Restart", 14)
	ota_banner_button.custom_minimum_size = Vector2(108, 40)
	_paint_button(ota_banner_button, Color("#1A1208"), GOLD, GOLD, 14, 10, 1)
	ota_banner_button.pressed.connect(_run_update)
	row.add_child(ota_banner_button)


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


func _layout_ota_banner() -> void:
	if ota_banner == null or not ota_banner.visible:
		return
	var view := _view_size()
	var pad := _safe_pad()
	ota_banner.set_anchors_preset(Control.PRESET_TOP_LEFT)
	ota_banner.position = Vector2(18.0, pad.x + 6.0)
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


func _arena_open(ident: String) -> bool:
	if ident == "" or ident == "club":
		return true
	if profile == null:
		return false
	return bool(profile.owns_item("arena_%s" % ident))


func _play_indoor() -> bool:
	return bool(ClubEconomy.arena_of(play_arena).get("indoor", false))


func _play_wind_id() -> String:
	return ["random", "none", "medium", "high"][clampi(play_wind, 0, 3)]


func _play_rain_id() -> String:
	return ["random", "none", "fine", "heavy"][clampi(play_rain, 0, 3)]


func _play_weather_pack() -> Dictionary:
	if _play_indoor():
		return WeatherScript.compose("none", "none").to_dict()
	return WeatherScript.compose(_play_wind_id(), _play_rain_id()).to_dict()


func _fill_rink_pick() -> void:
	if rink_pick == null:
		return
	rink_pick.set_block_signals(true)
	rink_pick.clear()
	var pick := 0
	for i in ClubEconomy.ARENAS.size():
		var row: Dictionary = ClubEconomy.ARENAS[i]
		var ident := str(row.get("id", "club"))
		var title := str(row.get("name", ident))
		var open := _arena_open(ident)
		if not open:
			title = "%s  ·  LOCKED" % title
		rink_pick.add_item(title)
		rink_pick.set_item_metadata(i, ident)
		rink_pick.set_item_disabled(i, not open)
		if ident == play_arena:
			pick = i
	rink_pick.select(pick)
	rink_pick.set_block_signals(false)
	_paint_button(rink_pick, Color(0.07, 0.14, 0.30, 0.96), Color("#8EC4FF"), CREAM, 14, 8, 2)


func _on_play_rink(index: int) -> void:
	if rink_pick == null:
		return
	var ident := str(rink_pick.get_item_metadata(index))
	if not _arena_open(ident):
		_toast("Unlock this rink in the shop.")
		_fill_rink_pick()
		return
	play_arena = ident
	_sync_setup()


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
	if lobby_note != null:
		lobby_note.visible = false
	_paint_chips(lobby_guide_chips, lobby_guide)
	_paint_chips(lobby_ditch_chips, 0 if lobby_ditch else 1)
	_paint_chips(lobby_match_chips, lobby_race)
	_paint_chips(lobby_player_chips, player_count_index)
	var show_coop := _selected_players() >= 4
	if lobby_coop_kicker != null:
		lobby_coop_kicker.visible = show_coop
	for chip in lobby_coop_chips:
		chip.visible = show_coop
	_paint_chips(lobby_coop_chips, 1 if coop_on else 0)
	_layout_lobby(_view_size(), _safe_pad())


func _quick_live() -> void:
	live_options = {
		"guide": 0,
		"ditch": true,
		"race": 2,
		"points": 7,
		"ends": 0,
	}
	_launch_live()


func _lobby_used(logo_h: float, after_logo: float, quick_h: float, after_quick: float, title_h: float, after_title: float, sub_h: float, after_sub: float, note_h: float, after_note: float, kicker: float, chip_h: float, chip_gap: float, kit_gap: float, btn_h: float, search_h: float, btn_gap: float) -> float:
	var used := logo_h + after_logo + quick_h + after_quick
	used += title_h + after_title + sub_h + after_sub + note_h + after_note
	var rows := 4.0
	if _selected_players() >= 4:
		rows += 1.0
	used += rows * (kicker + chip_h) + (rows - 1.0) * chip_gap + kit_gap
	used += btn_h + btn_gap + search_h + btn_gap + btn_h + btn_gap + btn_h
	return used


func _layout_lobby(view: Vector2, pad: Vector2) -> void:
	var page := pages.get("lobby") as Control
	if page == null or lobby_title == null:
		return
	var wide := view.x
	var x := 24.0
	var w := wide - 48.0
	if lobby_back != null:
		lobby_back.position = Vector2(16.0, pad.x)
		lobby_back.size = Vector2(110.0, 40.0)
	var top := pad.x + 48.0
	var floor := view.y - pad.y - 18.0
	var logo_h := 172.0
	var quick_h := 124.0
	var after_logo := 28.0
	var after_quick := 22.0
	var title_h := 36.0
	var after_title := 8.0
	var sub_h := 32.0
	var after_sub := 12.0
	var note_h := 0.0
	var after_note := 0.0
	var kicker := 18.0
	var kicker_pad := 6.0
	var tight_pad := 2.0
	var chip_h := 48.0
	var chip_gap := 12.0
	var kit_gap := 18.0
	var btn_h := 60.0
	var search_h := 68.0
	var btn_gap := 12.0
	var kicker_span := kicker + (kicker_pad + tight_pad + tight_pad) / 3.0
	var used := _lobby_used(logo_h, after_logo, quick_h, after_quick, title_h, after_title, sub_h, after_sub, note_h, after_note, kicker_span, chip_h, chip_gap, kit_gap, btn_h, search_h, btn_gap)
	var slack := floor - top - used
	if slack > 0.0:
		logo_h += slack * 0.10
		quick_h = minf(quick_h + slack * 0.06, 136.0)
		after_logo += slack * 0.04
		after_quick += slack * 0.02
		after_title += slack * 0.04
		after_sub += slack * 0.06
		chip_gap += slack * 0.14
		kit_gap += slack * 0.18
		btn_gap += slack * 0.20
		used = _lobby_used(logo_h, after_logo, quick_h, after_quick, title_h, after_title, sub_h, after_sub, note_h, after_note, kicker_span, chip_h, chip_gap, kit_gap, btn_h, search_h, btn_gap)
		var leftover := maxf(0.0, floor - top - used)
		kit_gap += leftover * 0.34
		btn_gap += leftover * 0.40
		chip_gap += leftover * 0.26
	else:
		while used > floor - top:
			if logo_h > 140.0:
				logo_h -= 4.0
			elif quick_h > 110.0:
				quick_h -= 2.0
			elif kit_gap > 12.0:
				kit_gap -= 2.0
			elif btn_gap > 8.0:
				btn_gap -= 1.0
			else:
				break
			used = _lobby_used(logo_h, after_logo, quick_h, after_quick, title_h, after_title, sub_h, after_sub, note_h, after_note, kicker_span, chip_h, chip_gap, kit_gap, btn_h, search_h, btn_gap)
	if lobby_mark != null:
		lobby_mark.clip_contents = true
		_set_box(lobby_mark, Vector2(28.0, top), Vector2(wide - 56.0, logo_h))
	var quick_y := top + logo_h + after_logo
	if lobby_quick != null:
		lobby_quick.clip_contents = false
		_set_box(lobby_quick, Vector2(x, quick_y), Vector2(w, quick_h))
		_paint_quick_glow()
		var chip := minf(92.0, quick_h - 16.0)
		var art_y := (quick_h - chip) * 0.5
		if lobby_quick_art != null:
			lobby_quick_art.set_anchors_preset(Control.PRESET_TOP_LEFT)
			lobby_quick_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			_set_box(lobby_quick_art, Vector2(10.0, art_y), Vector2(chip, chip))
		if lobby_quick_art_b != null:
			lobby_quick_art_b.set_anchors_preset(Control.PRESET_TOP_LEFT)
			lobby_quick_art_b.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			_set_box(lobby_quick_art_b, Vector2(w - 10.0 - chip, art_y), Vector2(chip, chip))
		var mid_x := 10.0 + chip + 6.0
		var mid_w := maxf(120.0, w - mid_x * 2.0)
		if lobby_quick_title != null:
			lobby_quick_title.position = Vector2(mid_x, 10.0)
			lobby_quick_title.size = Vector2(mid_w, 18.0)
		if lobby_quick_score != null:
			lobby_quick_score.position = Vector2(mid_x, 28.0)
			lobby_quick_score.size = Vector2(mid_w, clampf(quick_h - 58.0, 36.0, 52.0))
			lobby_quick_score.add_theme_font_size_override("font_size", 30)
			lobby_quick_score.add_theme_color_override("font_color", Color("#142038"))
		if lobby_quick_body != null:
			lobby_quick_body.position = Vector2(mid_x, quick_h - 26.0)
			lobby_quick_body.size = Vector2(mid_w, 18.0)
	var y := quick_y + quick_h + after_quick
	_set_box(lobby_title, Vector2(16.0, y), Vector2(wide - 32.0, title_h))
	y += title_h + after_title
	_set_box(lobby_sub, Vector2(16.0, y), Vector2(wide - 32.0, sub_h))
	y += sub_h + after_sub
	if lobby_guide_kicker != null:
		lobby_guide_kicker.add_theme_font_size_override("font_size", 13)
		_set_box(lobby_guide_kicker, Vector2(x + 8.0, y), Vector2(240.0, kicker))
	_layout_chips(lobby_guide_chips, PackedStringArray(["5 + 3", "5", "3", "NONE"]), Vector2(x, y + kicker + kicker_pad), w)
	y += kicker + kicker_pad + chip_h + chip_gap
	if lobby_ditch_kicker != null:
		lobby_ditch_kicker.add_theme_font_size_override("font_size", 13)
		_set_box(lobby_ditch_kicker, Vector2(x + 8.0, y), Vector2(200.0, kicker))
	_layout_chips(lobby_ditch_chips, PackedStringArray(["ON", "OFF"]), Vector2(x, y + kicker + tight_pad), w)
	y += kicker + tight_pad + chip_h + chip_gap
	if lobby_match_kicker != null:
		lobby_match_kicker.add_theme_font_size_override("font_size", 13)
		_set_box(lobby_match_kicker, Vector2(x + 8.0, y), Vector2(200.0, kicker))
	_layout_chips(lobby_match_chips, PackedStringArray(["1 END", "4 ENDS", "TO 7", "TO 10", "TO 21"]), Vector2(x, y + kicker + tight_pad), w)
	y += kicker + tight_pad + chip_h + chip_gap
	if lobby_player_kicker != null:
		lobby_player_kicker.add_theme_font_size_override("font_size", 13)
		_set_box(lobby_player_kicker, Vector2(x + 8.0, y), Vector2(200.0, kicker))
	_layout_chips(lobby_player_chips, PackedStringArray(["2", "4", "6", "8"]), Vector2(x, y + kicker + tight_pad), w)
	y += kicker + tight_pad + chip_h + chip_gap
	var show_coop := _selected_players() >= 4
	if lobby_coop_kicker != null:
		lobby_coop_kicker.visible = show_coop
		lobby_coop_kicker.add_theme_font_size_override("font_size", 13)
		_set_box(lobby_coop_kicker, Vector2(x + 8.0, y), Vector2(200.0, kicker))
	for chip in lobby_coop_chips:
		chip.visible = show_coop
	if show_coop:
		_layout_chips(lobby_coop_chips, PackedStringArray(["YOU", "CO-OP"]), Vector2(x, y + kicker + tight_pad), w)
		y += kicker + tight_pad + chip_h + kit_gap
	else:
		y += kit_gap
	_set_box(lobby_kit_btn, Vector2(x, y), Vector2(w, btn_h))
	y += btn_h + btn_gap
	_set_box(lobby_search_btn, Vector2(x, y), Vector2(w, search_h))
	y += search_h + btn_gap
	_set_box(lobby_play_btn, Vector2(x, y), Vector2(w, btn_h))
	y += btn_h + btn_gap
	_set_box(lobby_invite_btn, Vector2(x, y), Vector2(w, btn_h))
	_pin_last(lobby_invite_btn, lobby_play_btn, floor)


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
	title_label.text = "PLAY" if classic else "2 v 2"
	var players := _selected_players()
	if not classic:
		sub_label.text = "Two teams. Pass the phone each shot."
		big_play.text = "▶  PLAY LOCAL"
	elif coop_on and players >= 4:
		if players == 8:
			sub_label.text = "You and three partners. Pass the phone. Two bowls each."
		elif players == 6:
			sub_label.text = "You and two partners. Pass the phone. Three bowls each."
		else:
			sub_label.text = "You and a partner. Pass the phone. Two club players against you."
		big_play.text = "▶  PLAY CO-OP"
	elif players == 4:
		sub_label.text = "Pairs. Four bowls each. You plus a club mate versus two."
		big_play.text = "▶  PLAY PAIRS"
	elif players == 6:
		sub_label.text = "Triples. Live bowls rules. Three bowls each."
		big_play.text = "▶  PLAY TRIPLES"
	elif players == 8:
		sub_label.text = "Fours. Two bowls each. A full rink of eight."
		big_play.text = "▶  PLAY FOURS"
	else:
		sub_label.text = "Pick the table. Then bowl."
		big_play.text = "▶  PLAY VERSUS AI"
	online_box.visible = false
	duo_note.visible = not classic
	if friend_button != null:
		friend_button.visible = classic
	if hint_label != null:
		hint_label.visible = false
	if difficulty_button != null:
		difficulty_button.text = _difficulty_options()[difficulty]
	var match_captions := PackedStringArray(["1 END", "4 ENDS", "TO 10", "TO 21"])
	if rink == "crokinole":
		match_captions = PackedStringArray(["4 ROUNDS"])
		race = 0
	if race >= match_captions.size():
		race = mini(1, match_captions.size() - 1)
	if race_button != null:
		race_button.text = _race_options()[race]
	var lawn := rink == "lawn"
	if customize_button != null:
		customize_button.visible = lawn
		customize_button.text = "CUSTOMIZE"
		_paint_button(customize_button, BLUE_LIT, Color("#8EC4FF"), CREAM, 10, 8, 2)
	_show_play_weather(lawn)
	_layout_setup_rows(lawn, classic, match_captions)
	_paint_rinks()
	if code_label != null:
		code_label.text = room_code
	if join_edit != null and join_edit.text == "":
		join_edit.text = room_code


func _show_play_weather(lawn: bool) -> void:
	var show := lawn
	if rink_kicker != null:
		rink_kicker.visible = show
	if rink_pick != null:
		rink_pick.visible = show
	if wind_kicker != null:
		wind_kicker.visible = show
	if rain_kicker != null:
		rain_kicker.visible = show
	for chip in wind_chips:
		chip.visible = show
	for chip in rain_chips:
		chip.visible = show
	if not show:
		return
	var indoor := _play_indoor()
	var wind := 1 if indoor else play_wind
	var rain := 1 if indoor else play_rain
	_paint_chips(wind_chips, wind)
	_paint_chips(rain_chips, rain)
	for chip in wind_chips:
		chip.disabled = indoor
		chip.modulate = Color(1, 1, 1, 0.45) if indoor else Color.WHITE
	for chip in rain_chips:
		chip.disabled = indoor
		chip.modulate = Color(1, 1, 1, 0.45) if indoor else Color.WHITE
	if indoor and wind_kicker != null:
		wind_kicker.text = "WIND  ·  STILL INDOORS"
	elif wind_kicker != null:
		wind_kicker.text = "WIND"
	if indoor and rain_kicker != null:
		rain_kicker.text = "RAIN  ·  STILL INDOORS"
	elif rain_kicker != null:
		rain_kicker.text = "RAIN"


func _layout_setup_rows(lawn: bool, classic: bool, match_captions: PackedStringArray) -> void:
	if guide_kicker != null:
		guide_kicker.visible = lawn
	if ditch_kicker != null:
		ditch_kicker.visible = lawn
	if not lawn:
		for chip in guide_chips:
			chip.visible = false
		for chip in ditch_chips:
			chip.visible = false
	if match_kicker != null:
		match_kicker.visible = true
		match_kicker.text = "GAME" if not lawn else "MATCH"
	if skill_kicker != null:
		skill_kicker.visible = classic
	if not classic:
		for chip in skill_chips:
			chip.visible = false
	_layout_setup(_view_size(), _safe_pad())
	var row_h := 48.0
	if lawn and guide_chips.size() > 0:
		row_h = guide_chips[0].size.y
	elif match_chips.size() > 0:
		row_h = match_chips[0].size.y
	if lawn:
		_layout_chips(guide_chips, PackedStringArray(["5 + 3", "5", "3", "NONE"]), guide_chips[0].position if guide_chips.size() > 0 else Vector2(20, 446), _view_size().x - 40.0, row_h)
		_paint_chips(guide_chips, guide)
		_layout_chips(ditch_chips, PackedStringArray(["ON", "OFF"]), ditch_chips[0].position if ditch_chips.size() > 0 else Vector2(20, 528), _view_size().x - 40.0, row_h)
		_paint_chips(ditch_chips, 0 if ditch_on else 1)
		_paint_chips(wind_chips, 1 if _play_indoor() else play_wind)
		_paint_chips(rain_chips, 1 if _play_indoor() else play_rain)
	_layout_chips(match_chips, match_captions, match_chips[0].position if match_chips.size() > 0 else Vector2(20, 610), _view_size().x - 40.0, row_h)
	_paint_chips(match_chips, race)
	if classic:
		_layout_chips(skill_chips, PackedStringArray(["EASY", "MEDIUM", "HARD"]), skill_chips[0].position if skill_chips.size() > 0 else Vector2(20, 692), _view_size().x - 40.0, row_h)
		_paint_chips(skill_chips, difficulty)
	if lawn:
		_paint_chips(player_chips, player_count_index)
		_paint_chips(coop_chips, 1 if coop_on else 0)


func _setup_used(logo_h: float, gap_logo: float, title_h: float, gap_title: float, sub_h: float, gap_sub: float, card_h: float, gap_card: float, rows: int, kicker: float, chip_h: float, chip_gap: float, gap_play: float, play_h: float, btn_gap: float, tail_h: float, extra_h: float = 0.0) -> float:
	var used := logo_h + gap_logo + title_h + gap_title + sub_h + gap_sub + card_h + gap_card
	used += extra_h
	used += float(rows) * (kicker + chip_h) + float(maxi(rows - 1, 0)) * chip_gap
	used += gap_play + play_h + btn_gap + tail_h
	return used


func _layout_setup(view: Vector2, pad: Vector2) -> void:
	if title_label == null or lawn_card == null:
		return
	var wide := view.x
	var x := 20.0
	var w := wide - 40.0
	var floor := view.y - pad.y - 6.0
	if setup_back != null:
		setup_back.position = Vector2(16.0, pad.x)
		setup_back.size = Vector2(110.0, 40.0)
		setup_back.z_index = 8
	var lawn := rink == "lawn"
	var classic := kind == "classic"
	var kicker := 16.0 if lawn else 18.0
	var kicker_pad := 4.0 if lawn else 6.0
	var chip_h := 42.0 if lawn else 48.0
	var play_h := 60.0 if lawn else 68.0
	var friend_h := 52.0 if lawn else 60.0
	var title_h := 40.0 if lawn else 48.0
	var sub_h := 22.0 if lawn else 28.0
	var logo_h := 120.0 if lawn else 168.0
	var card_h := 156.0 if lawn else 210.0
	var rink_h := 40.0
	var extra_h := (kicker + kicker_pad + rink_h + 8.0) if lawn else 0.0
	var gap_logo := 10.0 if lawn else 14.0
	var gap_title := 8.0 if lawn else 12.0
	var gap_sub := 10.0 if lawn else 16.0
	var gap_card := 10.0 if lawn else 16.0
	var chip_gap := 8.0 if lawn else 14.0
	var gap_play := 12.0 if lawn else 18.0
	var btn_gap := 10.0 if lawn else 14.0
	var rows := 1
	if lawn:
		rows += 5
		if _selected_players() >= 4:
			rows += 1
	if classic:
		rows += 1
	var tail_h := friend_h if classic else 40.0
	var top := pad.x + 48.0
	var used := _setup_used(logo_h, gap_logo, title_h, gap_title, sub_h, gap_sub, card_h, gap_card, rows, kicker + kicker_pad, chip_h, chip_gap, gap_play, play_h, btn_gap, tail_h, extra_h)
	var slack := floor - top - used
	if slack > 0.0:
		logo_h += slack * 0.16
		card_h += slack * 0.14
		gap_logo += slack * 0.06
		gap_title += slack * 0.04
		gap_sub += slack * 0.08
		gap_card += slack * 0.10
		chip_gap += slack * 0.14
		gap_play += slack * 0.16
		btn_gap += slack * 0.12
		tail_h = friend_h if classic else 40.0
		used = _setup_used(logo_h, gap_logo, title_h, gap_title, sub_h, gap_sub, card_h, gap_card, rows, kicker + kicker_pad, chip_h, chip_gap, gap_play, play_h, btn_gap, tail_h, extra_h)
		var leftover := maxf(0.0, floor - top - used)
		chip_gap += leftover * 0.28
		gap_play += leftover * 0.28
		btn_gap += leftover * 0.22
		gap_card += leftover * 0.12
		gap_sub += leftover * 0.10
	# Too much for the screen: keep comfortable sizes and let setup_scroll
	# carry the rest. Shrinking used to hide Play a Friend under the fold.
	if setup_mark != null:
		setup_mark.clip_contents = true
		_set_box(setup_mark, Vector2(56.0, top), Vector2(wide - 112.0, logo_h))
	var y := top + logo_h + gap_logo
	title_label.clip_contents = true
	title_label.clip_text = true
	_set_box(title_label, Vector2(16.0, y), Vector2(wide - 32.0, title_h))
	y += title_h + gap_title
	_set_box(sub_label, Vector2(16.0, y), Vector2(wide - 32.0, sub_h))
	y += sub_h + gap_sub
	var gap := 12.0
	var card_w := (w - gap) * 0.5
	_set_box(lawn_card, Vector2(x, y), Vector2(card_w, card_h))
	if crokin_card != null:
		_set_box(crokin_card, Vector2(x + card_w + gap, y), Vector2(card_w, card_h))
	_fit_rink_card(lawn_card, card_w, card_h, 48.0 if lawn else 10.0)
	_fit_rink_card(crokin_card, card_w, card_h, 10.0)
	if customize_button != null:
		customize_button.position = Vector2(12.0, card_h - 44.0)
		customize_button.size = Vector2(card_w - 24.0, 36.0)
		customize_button.custom_minimum_size = Vector2(card_w - 24.0, 36.0)
	y += card_h + gap_card
	if lawn:
		if rink_kicker != null:
			rink_kicker.add_theme_font_size_override("font_size", 13)
			_set_box(rink_kicker, Vector2(x + 8.0, y), Vector2(240.0, kicker))
		if rink_pick != null:
			_paint_button(rink_pick, Color(0.07, 0.14, 0.30, 0.96), Color("#8EC4FF"), CREAM, 14, 8, 2)
			_set_box(rink_pick, Vector2(x, y + kicker + kicker_pad), Vector2(w, rink_h))
		y += kicker + kicker_pad + rink_h + chip_gap
		if wind_kicker != null:
			wind_kicker.add_theme_font_size_override("font_size", 13)
			_set_box(wind_kicker, Vector2(x + 8.0, y), Vector2(320.0, kicker))
		_layout_chips(wind_chips, PackedStringArray(["RANDOM", "NONE", "MED", "HIGH"]), Vector2(x, y + kicker + kicker_pad), w, chip_h)
		y += kicker + kicker_pad + chip_h + chip_gap
		if rain_kicker != null:
			rain_kicker.add_theme_font_size_override("font_size", 13)
			_set_box(rain_kicker, Vector2(x + 8.0, y), Vector2(320.0, kicker))
		_layout_chips(rain_chips, PackedStringArray(["RANDOM", "NONE", "FINE", "HEAVY"]), Vector2(x, y + kicker + kicker_pad), w, chip_h)
		y += kicker + kicker_pad + chip_h + chip_gap
		if guide_kicker != null:
			guide_kicker.add_theme_font_size_override("font_size", 13)
			_set_box(guide_kicker, Vector2(x + 8.0, y), Vector2(240.0, kicker))
		_layout_chips(guide_chips, PackedStringArray(["5 + 3", "5", "3", "NONE"]), Vector2(x, y + kicker + kicker_pad), w, chip_h)
		y += kicker + kicker_pad + chip_h + chip_gap
		if ditch_kicker != null:
			ditch_kicker.add_theme_font_size_override("font_size", 13)
			_set_box(ditch_kicker, Vector2(x + 8.0, y), Vector2(200.0, kicker))
		_layout_chips(ditch_chips, PackedStringArray(["ON", "OFF"]), Vector2(x, y + kicker + kicker_pad), w, chip_h)
		y += kicker + kicker_pad + chip_h + chip_gap
	var match_captions := PackedStringArray(["1 END", "4 ENDS", "TO 10", "TO 21"])
	if not lawn:
		match_captions = PackedStringArray(["4 ROUNDS"])
	if match_kicker != null:
		match_kicker.add_theme_font_size_override("font_size", 13)
		_set_box(match_kicker, Vector2(x + 8.0, y), Vector2(200.0, kicker))
	_layout_chips(match_chips, match_captions, Vector2(x, y + kicker + kicker_pad), w, chip_h)
	y += kicker + kicker_pad + chip_h + chip_gap
	if lawn:
		if player_kicker != null:
			player_kicker.visible = true
			player_kicker.add_theme_font_size_override("font_size", 13)
			_set_box(player_kicker, Vector2(x + 8.0, y), Vector2(240.0, kicker))
		for chip in player_chips:
			chip.visible = true
		_layout_chips(player_chips, PackedStringArray(["2", "4", "6", "8"]), Vector2(x, y + kicker + kicker_pad), w, chip_h)
		y += kicker + kicker_pad + chip_h + chip_gap
		var show_coop := classic and _selected_players() >= 4
		if coop_kicker != null:
			coop_kicker.visible = show_coop
			coop_kicker.add_theme_font_size_override("font_size", 13)
			_set_box(coop_kicker, Vector2(x + 8.0, y), Vector2(240.0, kicker))
		for chip in coop_chips:
			chip.visible = show_coop
		if show_coop:
			_layout_chips(coop_chips, PackedStringArray(["YOU", "CO-OP"]), Vector2(x, y + kicker + kicker_pad), w, chip_h)
			y += kicker + kicker_pad + chip_h + chip_gap
	else:
		if player_kicker != null:
			player_kicker.visible = false
		if coop_kicker != null:
			coop_kicker.visible = false
		for chip in player_chips:
			chip.visible = false
		for chip in coop_chips:
			chip.visible = false
	if classic:
		if skill_kicker != null:
			skill_kicker.add_theme_font_size_override("font_size", 13)
			_set_box(skill_kicker, Vector2(x + 8.0, y), Vector2(200.0, kicker))
		_layout_chips(skill_chips, PackedStringArray(["EASY", "MEDIUM", "HARD"]), Vector2(x, y + kicker + kicker_pad), w, chip_h)
		y += kicker + kicker_pad + chip_h
	y += gap_play
	_set_box(big_play, Vector2(x, y), Vector2(w, play_h))
	y += play_h + btn_gap
	if friend_button != null:
		_set_box(friend_button, Vector2(x, y), Vector2(w, friend_h))
		y += friend_h
	if duo_note != null:
		_set_box(duo_note, Vector2(x, y), Vector2(w, 40.0))
	if setup_body != null:
		var end_y := y + 36.0
		setup_body.custom_minimum_size = Vector2(wide, end_y)
		setup_body.size = Vector2(wide, end_y)


func _fit_rink_card(card: Button, card_w: float, card_h: float, art_bottom: float) -> void:
	if card == null:
		return
	card.custom_minimum_size = Vector2(card_w, card_h)
	var tag := card.get_node_or_null("Tag") as Control
	if tag != null:
		tag.position = Vector2(14.0, 8.0)
		tag.size = Vector2(card_w - 28.0, 16.0)
	var heading := card.get_node_or_null("Heading") as Control
	if heading != null:
		heading.position = Vector2(14.0, 26.0)
		heading.size = Vector2(card_w - 28.0, 28.0)
	var detail := card.get_node_or_null("Detail") as Control
	if detail != null:
		detail.position = Vector2(14.0, 52.0)
		detail.size = Vector2(card_w - 28.0, 22.0)
	var art := card.get_node_or_null("Art") as Control
	if art != null:
		art.position = Vector2(8.0, 76.0)
		art.size = Vector2(card_w - 16.0, maxf(64.0, card_h - 76.0 - art_bottom))


func _paint_rinks() -> void:
	_paint_choice_card(crokin_card, crokin_tag, rink == "crokinole")
	_paint_choice_card(lawn_card, lawn_tag, rink == "lawn")


func _paint_choice_card(card: Button, tag: Label, selected: bool) -> void:
	var border := GOLD if selected else Color(0.28, 0.48, 0.88, 0.55)
	var width := 3 if selected else 1
	_paint_button(card, CARD, border, CREAM, 16, 12, width)
	tag.visible = selected
	if tag != null:
		tag.add_theme_color_override("font_color", GOLD)


func _difficulty_options() -> PackedStringArray:
	if rink == "lawn":
		return PackedStringArray(["Easy — can sit wide of the head", "Medium — around the head", "Hard — in the rings"])
	return PackedStringArray(["Easy — leaves a gap", "Medium — takes the obvious shot", "Hard — guards the hole"])


func _race_options() -> PackedStringArray:
	if rink == "lawn":
		return PackedStringArray(["1 end", "4 ends", "First to 10", "First to 21"])
	return PackedStringArray(["Four rounds make a game"])


func _set_difficulty(index: int) -> void:
	difficulty = index
	_sync_setup()


func _set_race(index: int) -> void:
	race = index
	_sync_setup()


func _open_choices(options: PackedStringArray, current: int, pick: Callable) -> void:
	choice_pick = pick
	for child in choice_box.get_children():
		child.queue_free()
	for i in options.size():
		var option := _row_button(options[i], _pick_choice.bind(i))
		if i == current:
			_paint_button(option, BLUE_LIT, Color("#8EC4FF"), CREAM, 12, 12)
		choice_box.add_child(option)
	choice_layer.visible = true


func _pick_choice(index: int) -> void:
	choice_layer.visible = false
	if choice_pick.is_valid():
		choice_pick.call(index)


func _show_online(channel: String) -> void:
	online_channel = channel
	if channel == "ranked":
		online_title.text = "ONLINE RANKED"
		online_body.text = "Ranked rooms need a club server. Play this setup on this device and a win still lands on your record."
	else:
		online_title.text = "ONLINE CASUAL"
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


func _launch_range() -> void:
	_tap()
	_emit_play({
		"rink": "range",
		"back": "home",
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
	_launch_live()


func _launch_live() -> void:
	if profile != null and profile.needs_username():
		_open_identity_sheet(true)
		_toast("Pick your unique nickname first.")
		return
	_tap()
	_open_live_board("Play a live player, or a club player.", false)
	_show_play_gate(true)


func _choose_live_search() -> void:
	if live_found_live:
		return
	if live_spin_phase == "land" or live_spin_phase == "locked":
		return
	_tap()
	_show_play_gate(false)
	live_searching = true
	live_spin_phase = "spin"
	live_spin_hold = 0.38
	live_spin_speed = 0.0
	if live_title != null:
		live_title.text = "SEARCHING"
	if live_body != null:
		live_body.text = "Searching the club for a live player.\n%s" % _live_rules_line()
	if live_rival_tag != null:
		live_rival_tag.text = "FINDING YOUR MATCH"
	_paint_live_stage()
	var token := live_token
	_ensure_live_net()
	var me: String = str(profile.player_name) if profile != null else "Flicker"
	var device: String = str(profile.device_id()) if profile != null else ""
	live_net.start_search(me, room_code, device)
	_wait_for_live(token)


func _open_live_board(line: String, hunt: bool) -> int:
	live_mode = "open"
	live_table_code = room_code
	live_token += 1
	live_found_live = false
	live_found_name = ""
	live_hosting = true
	live_searching = hunt
	_reset_live_spin()
	live_spin_phase = "spin"
	_paint_player_face()
	if live_layer != null:
		live_layer.visible = true
	if live_title != null:
		live_title.text = "LIVE GAME"
	if live_body != null:
		live_body.text = "%s\n%s" % [line, _live_rules_line()]
	if live_rival_name != null:
		live_rival_name.text = "SEARCHING"
		live_rival_name.modulate.a = 1.0
	if live_rival_tag != null:
		live_rival_tag.text = "CHOOSE YOUR MATCH"
	if live_ai_button != null:
		live_ai_button.visible = false
	_show_play_gate(false)
	_show_club_offer(false)
	_paint_live_stage()
	_ask_for_notifications()
	return live_token


func _wait_for_live(token: int) -> void:
	await get_tree().create_timer(LIVE_SEARCH_WAIT).timeout
	if token != live_token:
		return
	if live_found_live:
		return
	if live_mode != "open":
		return
	_show_club_offer(true)


func _play_club_ai() -> void:
	if live_mode != "open" or live_found_live:
		return
	if live_spin_phase == "land" or live_spin_phase == "locked":
		return
	_tap()
	_show_play_gate(false)
	_show_club_offer(false)
	var rival: Dictionary = LiveFaces.random_rival()
	_lock_live_rival(false, str(rival["name"]), rival, true)


func _live_choice_panel(title: String, body: String, both: bool) -> Panel:
	var panel := Panel.new()
	panel.visible = false
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.z_index = 8
	panel.add_theme_stylebox_override("panel", _chrome(Color(0.05, 0.09, 0.18, 0.96), GOLD, 3, 28, 16, 2.2, Color(0.96, 0.72, 0.12, 0.45)))
	var heading := _label(title, 26, GOLD, title_font)
	heading.name = "Title"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(heading)
	var copy := _label(body, 16, CREAM, body_font)
	copy.name = "Body"
	copy.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	copy.add_theme_constant_override("line_spacing", 2)
	panel.add_child(copy)
	if both:
		var live := _button("PLAY A LIVE PLAYER", 20)
		live.name = "Live"
		_paint_button(live, GOLD, Color("#FFE9A0"), Color("#1A1208"), 20, 14, 2)
		live.add_theme_color_override("font_hover_color", Color("#1A1208"))
		live.add_theme_color_override("font_pressed_color", Color("#1A1208"))
		live.pressed.connect(_choose_live_search)
		panel.add_child(live)
	var club := _button("PLAY A CLUB PLAYER", 20)
	club.name = "Club"
	_paint_button(club, Color(0.08, 0.16, 0.34, 0.98), GOLD, CREAM, 20, 14, 2)
	club.pressed.connect(_play_club_ai)
	panel.add_child(club)
	return panel


func _show_play_gate(on: bool) -> void:
	if live_gate != null:
		live_gate.visible = on
	if on:
		_show_club_offer(false)
	if live_layer != null:
		_layout_live(_view_size(), _safe_pad())


func _show_club_offer(on: bool) -> void:
	if live_gate != null and live_gate.visible and on:
		return
	if live_offer != null:
		live_offer.visible = on
	if live_ai_button != null:
		live_ai_button.visible = false
	if on and live_body != null:
		live_body.text = "Still looking. Play a club player, or keep waiting.\n%s" % _live_rules_line()
	if live_layer != null:
		_layout_live(_view_size(), _safe_pad())


func _place_live_choice(panel: Control, wide: float, reel_top: float, reel_h: float) -> void:
	if panel == null:
		return
	if not panel.visible:
		return
	var card_w := minf(wide - 32.0, 560.0)
	var both := panel.get_node_or_null("Live") != null
	var card_h := minf(340.0 if both else 280.0, maxf(240.0, reel_h * 0.72))
	var y := reel_top + maxf(8.0, (reel_h - card_h) * 0.42)
	panel.position = Vector2((wide - card_w) * 0.5, y)
	panel.size = Vector2(card_w, card_h)
	panel.z_index = 8
	var pad := 18.0
	var cursor := 18.0
	var title := panel.get_node_or_null("Title") as Control
	var body := panel.get_node_or_null("Body") as Control
	var live := panel.get_node_or_null("Live") as Control
	var club := panel.get_node_or_null("Club") as Control
	if title != null:
		title.position = Vector2(pad, cursor)
		title.size = Vector2(card_w - pad * 2.0, 64.0)
		cursor += 68.0
	if body != null:
		body.position = Vector2(pad, cursor)
		body.size = Vector2(card_w - pad * 2.0, 78.0)
	var btn_h := 68.0
	var btn_w := card_w - pad * 2.0
	if club != null:
		club.position = Vector2(pad, card_h - 16.0 - btn_h)
		club.size = Vector2(btn_w, btn_h)
	if live != null:
		live.position = Vector2(pad, card_h - 16.0 - btn_h - 12.0 - btn_h)
		live.size = Vector2(btn_w, btn_h)


func _on_live_pulse(_code: String) -> void:
	if not live_searching or live_body == null or live_layer == null or not live_layer.visible:
		return
	if live_spin_phase == "land" or live_spin_phase == "locked":
		return
	if live_mode == "host" or live_mode == "join":
		return
	if live_offer != null and live_offer.visible:
		live_body.text = "Still looking. Play a club player, or keep waiting.\n%s" % _live_rules_line()
	else:
		live_body.text = "Searching the club for a live player.\n%s" % _live_rules_line()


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
	_lock_live_rival(true, shown, {}, true)


func _lock_live_rival(is_live: bool, rival_name: String, rival: Dictionary, start_match: bool = true) -> void:
	live_token += 1
	var token := live_token
	live_searching = false
	_show_play_gate(false)
	_show_club_offer(false)
	if not is_live:
		var skill_now := int(rival.get("skill", 1))
		live_peer_rating = ClubRating.ai_rating(skill_now)
		live_peer_games = 1
	elif live_net != null:
		live_peer_rating = live_net.peer_rating if live_net.peer_rating > 0 else ClubRating.START
		live_peer_games = live_net.peer_games
	elif live_peer_rating <= 0:
		live_peer_rating = ClubRating.START
	live_found_live = is_live
	live_found_name = rival_name
	if live_net != null:
		if is_live:
			live_net.stop_search()
		else:
			live_net.close_table()
	var friend_hold := live_mode == "host" or live_mode == "join"
	if live_rival_name != null and not friend_hold:
		live_rival_name.text = rival_name.to_upper()
		live_rival_name.modulate.a = 1.0
	var skill: int = int(rival.get("skill", 1))
	var fill := GOLD
	var mark := _initial_of(rival_name)
	var tag := "LIVE PLAYER"
	if not is_live:
		fill = LiveFaces.color_at(int(rival.get("color", 0)))
		mark = str(rival.get("mark", mark))
		tag = "CLUB AI  ·  %s" % ["EASY", "MEDIUM", "HARD"][clampi(skill, 0, 2)]
		live_lock_body = "No live player in the club.\n%s will play you now." % rival_name
		if live_body != null:
			live_body.text = "No live player yet.\nLocking a club opponent."
	else:
		if friend_hold:
			if live_body != null:
				live_body.text = "%s stepped up. Opening the green.\n%s" % [rival_name, _live_rules_line()]
			_paint_friend_hold()
		else:
			live_lock_body = "Matched with %s.\n%s" % [rival_name, _live_rules_line()]
			if live_body != null:
				live_body.text = "A live player stepped up.\n%s" % _live_rules_line()
	live_lock_tag = tag
	if live_rival_tag != null and not friend_hold:
		live_rival_tag.text = "LOCKING ON"
	if live_friend_button != null:
		live_friend_button.visible = live_mode == "open"
		live_friend_button.modulate.a = 1.0
		live_friend_button.disabled = live_spin_phase == "land" or live_spin_phase == "locked"
	if live_ai_button != null:
		live_ai_button.visible = false
	if live_cancel_button != null:
		live_cancel_button.visible = true
	if live_layer != null:
		live_layer.visible = true
	_layout_live(_view_size(), _safe_pad())
	var can_spin := live_mode == "open" and live_reel != null and live_reel.visible and live_strip != null
	if can_spin:
		_begin_live_land(is_live, rival_name, fill, mark, tag, skill, not start_match)
		if not start_match:
			return
		while live_spin_phase == "land":
			await get_tree().process_frame
			if token != live_token:
				return
		await get_tree().create_timer(LIVE_HOLD_SECS).timeout
		if token != live_token:
			return
		_start_live_table(is_live, rival_name, skill)
		return
	_show_locked_face(fill, mark)
	if not start_match:
		return
	await get_tree().create_timer(0.9).timeout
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
	_show_play_gate(false)
	_show_club_offer(false)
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
	chip.add_theme_stylebox_override("panel", _chrome(fill, Color("#FFE9A0"), 3, int(size.x * 0.5), 0, 1.4, Color(0.96, 0.72, 0.12, 0.28)))
	var photo := TextureRect.new()
	photo.name = "Photo"
	photo.set_anchors_preset(Control.PRESET_FULL_RECT)
	photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	photo.visible = false
	chip.add_child(photo)
	var letter := _label(mark, 28 if size.x > 90.0 else 18, LiveFaces.ink_for(fill), title_font)
	letter.name = "Mark"
	letter.set_anchors_preset(Control.PRESET_FULL_RECT)
	letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	chip.add_child(letter)
	return chip


func _paint_live_stage() -> void:
	if live_copy_button != null:
		live_copy_button.visible = live_mode == "host"
		if live_copy_button.visible:
			live_copy_button.text = "Share table code"
	if live_friend_button != null:
		live_friend_button.visible = live_mode == "open"
		var locking := live_spin_phase == "land" or live_spin_phase == "locked"
		live_friend_button.modulate.a = 0.38 if locking else 1.0
		live_friend_button.disabled = locking
	if live_ai_button != null and live_mode != "open":
		live_ai_button.visible = false
	if live_cancel_button != null:
		live_cancel_button.text = "Cancel search" if live_mode == "open" else "Leave the rink"
	if live_reel_frame != null:
		live_reel_frame.visible = true
	if live_title != null:
		live_title.modulate.a = 1.0
	_layout_live(_view_size(), _safe_pad())
	if live_mode == "open":
		_fill_live_reel()


func _reset_live_spin() -> void:
	live_spin_phase = "idle"
	live_spin_speed = 0.0
	live_spin_hold = 0.0
	live_reel_y = 0.0
	live_land_t = 0.0
	live_land_settle = false
	live_win_card = null
	live_reel_rows.clear()
	if live_sweep != null:
		live_sweep.visible = false
	if live_streak_l != null:
		live_streak_l.visible = false
	if live_streak_r != null:
		live_streak_r.visible = false
	if live_orbit != null:
		live_orbit.visible = false
		live_orbit.rotation = 0.0
	if live_halo != null:
		live_halo.visible = false
	live_orbit_spin = 0.0
	live_orbit_at = Vector2.ZERO
	live_lock_body = ""
	live_lock_tag = ""
	if live_focus != null:
		live_focus.modulate = Color.WHITE
	if live_friend_button != null:
		live_friend_button.modulate.a = 1.0
		live_friend_button.disabled = false


func _tick_live_reel(delta: float) -> void:
	if live_spin_phase == "spin":
		var cruise := live_card_step * LIVE_SPIN_CARDS
		if live_spin_hold > 0.0:
			live_spin_hold = maxf(0.0, live_spin_hold - delta)
			live_spin_speed = 0.0
		else:
			live_spin_speed = move_toward(live_spin_speed, cruise, live_card_step * LIVE_SPIN_ACCEL * delta)
			live_reel_y += live_spin_speed * delta
		_apply_live_spin_wrap()
		_light_live_cards()
		_paint_live_motion(delta, live_spin_speed / maxf(cruise, 1.0))
	elif live_spin_phase == "land":
		live_land_t += delta
		var speed_frac := 1.0
		if not live_land_settle:
			var u := clampf(live_land_t / maxf(live_land_secs, 0.05), 0.0, 1.0)
			var eased := 1.0 - pow(1.0 - u, 3.0)
			live_reel_y = lerpf(live_land_from, live_land_peak, eased)
			speed_frac = pow(1.0 - u, 2.0)
			live_spin_speed = absf(live_land_peak - live_land_from) * 3.0 / maxf(live_land_secs, 0.05) * speed_frac
			if u >= 1.0:
				live_land_settle = true
				live_land_t = 0.0
				live_reel_y = live_land_peak
		else:
			var settle_u := clampf(live_land_t / 0.34, 0.0, 1.0)
			var settle := 1.0 - pow(1.0 - settle_u, 2.0)
			live_reel_y = lerpf(live_land_peak, live_land_to, settle)
			speed_frac = 0.18 * (1.0 - settle_u)
			live_spin_speed = 0.0
			if settle_u >= 1.0:
				live_reel_y = live_land_to
				live_spin_phase = "locked"
				if live_title != null and live_mode == "open":
					_set_live_title("MATCHED")
				_reveal_live_match()
				if live_strip != null:
					live_strip.position = Vector2(0.0, live_reel_y)
				_light_live_cards()
				_paint_live_motion(0.0, 0.0)
				_pulse_live_winner()
				return
		if live_strip != null:
			live_strip.position = Vector2(0.0, live_reel_y)
		_light_live_cards()
		_paint_live_motion(delta, speed_frac)


func _paint_live_motion(delta: float, speed_frac: float) -> void:
	var frac := clampf(speed_frac, 0.0, 1.0)
	var choosing := (live_gate != null and live_gate.visible) or (live_offer != null and live_offer.visible)
	if live_sweep != null and live_reel_frame != null and live_spin_phase != "locked":
		live_sweep.visible = false
	_place_live_streaks(frac, choosing)
	_place_live_orbit(delta, frac, choosing)
	if live_focus != null and live_focus.visible:
		_show_live_ticks(false)
		_place_live_rails(frac)


func _apply_live_spin_wrap() -> void:
	if live_strip == null:
		return
	var span := float(LiveFaces.RIVALS.size()) * live_card_step
	if span < 8.0:
		return
	var off := fmod(live_reel_y, span)
	if off < 0.0:
		off += span
	live_strip.position = Vector2(0.0, off - span)


func _live_reel_pool() -> Array:
	var pool: Array = LiveFaces.RIVALS.duplicate()
	pool.shuffle()
	if pool.size() > 2 and str(pool[0].get("name", "")) == str(pool[pool.size() - 1].get("name", "")):
		var swap: Variant = pool[1]
		pool[1] = pool[0]
		pool[0] = swap
	return pool


func _fill_live_reel() -> void:
	if live_strip == null or live_reel == null:
		return
	var pool := _live_reel_pool()
	var rows: Array = []
	for _loop in 8:
		for rival in pool:
			rows.append(rival)
	live_reel_rows = rows
	_rebuild_live_strip(rows)
	_center_live_reel()
	_light_live_cards()
	_paint_live_motion(0.0, 0.2)


func _center_live_reel() -> void:
	if live_strip == null or live_reel == null or live_strip.get_child_count() == 0:
		_apply_live_spin_wrap()
		return
	_apply_live_spin_wrap()
	var center := live_reel.size.y * 0.5
	var best: Control = null
	var best_d := 99999.0
	for child in live_strip.get_children():
		if child is Control:
			var row := child as Control
			var mid := row.position.y + row.size.y * 0.5 + live_strip.position.y
			var dist := absf(mid - center)
			if dist < best_d:
				best_d = dist
				best = row
	if best == null:
		return
	var mid := best.position.y + best.size.y * 0.5 + live_strip.position.y
	live_strip.position.y += center - mid
	var span := float(LiveFaces.RIVALS.size()) * live_card_step
	if span > 8.0:
		while live_strip.position.y > 0.0:
			live_strip.position.y -= span
		while live_strip.position.y <= -span:
			live_strip.position.y += span
		live_reel_y = live_strip.position.y + span
	else:
		live_reel_y = live_strip.position.y


func _begin_live_land(is_live: bool, who: String, fill: Color, mark: String, tag: String, skill: int, snap: bool) -> void:
	if live_strip == null or live_reel == null:
		return
	if live_friend_button != null:
		live_friend_button.disabled = true
	if live_ai_button != null:
		live_ai_button.visible = false
	_layout_live(_view_size(), _safe_pad())
	var step := live_card_step
	var visual_y := live_strip.position.y
	var rows: Array = live_reel_rows.duplicate(true)
	if rows.is_empty():
		var pool_fill := _live_reel_pool()
		for _loop in 8:
			for rival in pool_fill:
				rows.append(rival)
	var center := live_reel.size.y * 0.5
	var center_idx := 0
	if step > 1.0 and not rows.is_empty():
		center_idx = int(round((center - visual_y - step * 0.5) / step))
		center_idx = clampi(center_idx, 0, rows.size() - 1)
	# The strip climbs, so the card that reaches the lane next is the one above.
	var win_idx := center_idx - LIVE_LAND_LEAD
	if win_idx < 2:
		var pad := 2 - win_idx
		var prefix: Array = []
		var pad_pool: Array = LiveFaces.RIVALS.duplicate()
		pad_pool.shuffle()
		for pad_i in pad:
			var planted: Dictionary = pad_pool[pad_i % pad_pool.size()]
			if str(planted.get("name", "")) == who:
				planted = pad_pool[(pad_i + 1) % pad_pool.size()]
			prefix.append(planted)
		rows = prefix + rows
		win_idx += pad
		center_idx += pad
		visual_y -= float(pad) * step
	var pool: Array = LiveFaces.RIVALS.duplicate()
	pool.shuffle()
	var fill_i := 0
	while rows.size() <= win_idx + 4:
		var extra: Dictionary = pool[fill_i % pool.size()]
		if str(extra.get("name", "")) == who:
			extra = pool[(fill_i + 1) % pool.size()]
		rows.append(extra)
		fill_i += 1
	var shown_rating := live_peer_rating if is_live else ClubRating.ai_rating(skill)
	if shown_rating <= 0:
		shown_rating = ClubRating.START
	rows[win_idx] = {
		"name": who,
		"mark": mark,
		"skill": skill,
		"fill": fill,
		"live": is_live,
		"tag": tag,
		"rating": shown_rating,
	}
	for near in [win_idx - 1, win_idx + 1]:
		if near < 0 or near >= rows.size():
			continue
		if str(rows[near].get("name", "")) == who:
			var swap: Dictionary = pool[near % pool.size()]
			if str(swap.get("name", "")) == who:
				swap = pool[(near + 2) % pool.size()]
			rows[near] = swap
	live_reel_rows = rows
	_rebuild_live_strip(rows)
	if win_idx >= 0 and win_idx < live_strip.get_child_count():
		live_win_card = live_strip.get_child(win_idx) as Control
	var card_mid := float(win_idx) * step + step * 0.5
	live_land_from = visual_y
	live_land_to = center - card_mid
	var travel := live_land_to - live_land_from
	if absf(travel) < step * 2.0:
		live_land_from = live_land_to - float(LIVE_LAND_LEAD) * step
		travel = live_land_to - live_land_from
		live_strip.position = Vector2(0.0, live_land_from)
	var dir := 1.0 if travel >= 0.0 else -1.0
	live_land_peak = live_land_to + dir * minf(7.0, step * 0.028)
	var cruise := maxf(live_spin_speed, step * LIVE_SPIN_CARDS * 0.72)
	live_land_secs = clampf(3.0 * absf(live_land_peak - live_land_from) / maxf(cruise, 1.0), 1.15, 2.35)
	live_land_t = 0.0
	live_land_settle = false
	if live_title != null and live_mode == "open":
		_set_live_title("LOCKING ON")
	live_reel_y = live_land_from
	live_strip.position = Vector2(0.0, live_land_from)
	_fade_live_friend(true)
	if snap:
		live_reel_y = live_land_to
		live_strip.position.y = live_land_to
		live_spin_phase = "locked"
		live_spin_speed = 0.0
		live_land_settle = false
		if live_title != null and live_mode == "open":
			_set_live_title("MATCHED")
		_reveal_live_match()
		_light_live_cards()
		_paint_live_motion(0.0, 0.0)
		_pulse_live_winner()
	else:
		live_spin_phase = "land"
		_light_live_cards()
		_paint_live_motion(0.0, 1.0)


func _rebuild_live_strip(rows: Array) -> void:
	if live_strip == null or live_reel == null:
		return
	for child in live_strip.get_children():
		live_strip.remove_child(child)
		child.queue_free()
	live_win_card = null
	var wide := maxf(160.0, live_reel.size.x)
	var step := live_card_step
	var pad_x := 16.0
	var card_w := maxf(120.0, wide - pad_x * 2.0)
	var y := 0.0
	for row in rows:
		var item: Dictionary = row
		var skill: int = int(item.get("skill", 1))
		var fill: Color = item.get("fill", LiveFaces.color_at(int(item.get("color", 0))))
		var shown_rating := int(item.get("rating", ClubRating.ai_rating(skill)))
		if shown_rating <= 0:
			shown_rating = ClubRating.ai_rating(skill)
		var tag := str(item.get("tag", ["EASY", "MEDIUM", "HARD"][clampi(skill, 0, 2)]))
		var card := _live_rival_card(
			card_w,
			step - LIVE_CARD_GAP,
			fill,
			str(item.get("mark", _initial_of(str(item.get("name", "?"))))),
			str(item.get("name", "Club")),
			tag,
			skill,
			bool(item.get("live", false)),
			shown_rating
		)
		card.position = Vector2(pad_x, y + LIVE_CARD_GAP * 0.5)
		live_strip.add_child(card)
		if live_spin_phase != "land" and live_found_name != "" and str(item.get("name", "")) == live_found_name:
			live_win_card = card
		y += step
	live_strip.size = Vector2(wide, y)
	live_built_step = step


func _pulse_live_winner() -> void:
	_light_live_cards()
	var card := live_win_card
	if card == null and live_strip != null:
		var center := live_reel.size.y * 0.5 if live_reel != null else 0.0
		var best: Control = null
		var best_d := 9999.0
		for child in live_strip.get_children():
			if child is Control:
				var row := child as Control
				var mid := row.position.y + row.size.y * 0.5 + live_strip.position.y
				var dist := absf(mid - center)
				if dist < best_d:
					best_d = dist
					best = row
		card = best
	if card == null or not is_instance_valid(card):
		return
	card.pivot_offset = card.size * 0.5
	if card is Panel:
		(card as Panel).add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	card.scale = Vector2(0.96, 0.96)
	var tween := create_tween()
	tween.tween_property(card, "scale", Vector2(1.045, 1.045), 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(card, "scale", Vector2.ONE, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if live_orbit != null:
		live_orbit.texture = _orbit_tex(true)
		live_orbit.rotation = 0.0
		live_orbit.modulate = Color(1.25, 1.12, 0.82, 1.0)
		var ring := create_tween()
		ring.tween_property(live_orbit, "modulate", Color(1.0, 0.96, 0.86, 1.0), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if live_halo != null:
		live_halo.modulate = Color(1.2, 1.05, 0.72, 1.0)
		var glow := create_tween()
		glow.tween_property(live_halo, "modulate", Color(1.0, 0.94, 0.78, 0.92), 0.62).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_place_live_rails(0.0)
	_sweep_live_lock()


func _show_locked_face(fill: Color, mark: String) -> void:
	if live_strip == null or live_reel == null:
		return
	for child in live_strip.get_children():
		live_strip.remove_child(child)
		child.queue_free()
	var wide := maxf(160.0, live_reel.size.x)
	var pad_x := 16.0
	var card_w := maxf(120.0, wide - pad_x * 2.0)
	var tall := maxf(live_card_step - LIVE_CARD_GAP, 156.0)
	var who := live_found_name if live_found_name != "" else "Club player"
	var card := _live_rival_card(card_w, tall, fill, mark, who, live_rival_tag.text if live_rival_tag != null else "", 1)
	card.position = Vector2(pad_x, maxf(0.0, (live_reel.size.y - tall) * 0.5))
	live_strip.position = Vector2.ZERO
	live_strip.add_child(card)
	live_strip.size = Vector2(wide, live_reel.size.y)
	card.modulate = Color.WHITE
	card.scale = Vector2.ONE
	card.pivot_offset = card.size * 0.5


func _light_live_cards() -> void:
	if live_strip == null or live_reel == null:
		return
	var center := live_reel.size.y * 0.5
	var locked := live_spin_phase == "locked"
	for child in live_strip.get_children():
		if child is Control:
			var row := child as Control
			var mid := row.position.y + row.size.y * 0.5 + live_strip.position.y
			var dist := absf(mid - center)
			var reach := maxf(live_card_step * 1.55, row.size.y * 1.35)
			var t := clampf(1.0 - dist / reach, 0.0, 1.0)
			t = t * t * (3.0 - 2.0 * t)
			row.pivot_offset = row.size * 0.5
			var shade := 0.42 + 0.58 * t
			var s := 0.78 + 0.22 * t
			var alpha := 0.22 + 0.78 * t
			if live_spin_phase == "spin":
				shade = 0.55 + 0.45 * t
				s = 0.74 + 0.26 * t
				alpha = 0.18 + 0.82 * t
			if locked:
				shade = 0.38 + 0.62 * t
				s = 0.80 + 0.20 * t
				alpha = 0.16 + 0.84 * t
			row.modulate = Color(shade, shade, shade * 1.02, alpha)
			if locked and row == live_win_card:
				row.modulate = Color.WHITE
				row.scale = Vector2.ONE
			else:
				row.scale = Vector2(s, s)


func _live_medallion_metrics(wide: float, tall: float) -> Dictionary:
	var face_d := clampf(minf(tall * 0.50, wide * 0.40), 112.0, 188.0)
	var name_px := int(clampf(tall * 0.105, 26.0, 38.0))
	var meta_h := 22.0
	var block_h := face_d + 16.0 + float(name_px) + 6.0 + meta_h
	var top := maxf(6.0, (tall - block_h) * 0.46)
	return {"face_d": face_d, "name_px": name_px, "meta_h": meta_h, "top": top, "block_h": block_h}


func _live_rival_card(wide: float, tall: float, fill: Color, mark: String, who: String, tag: String, skill: int = 1, is_live: bool = false, rating: int = -1) -> Panel:
	var card := Panel.new()
	card.size = Vector2(wide, tall)
	card.custom_minimum_size = Vector2(wide, tall)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var metrics := _live_medallion_metrics(wide, tall)
	var face_d := float(metrics["face_d"])
	var name_px := int(metrics["name_px"])
	var stack_y := float(metrics["top"])
	var ring_d := face_d + 10.0
	var ring := Panel.new()
	ring.position = Vector2((wide - ring_d) * 0.5, stack_y)
	ring.size = Vector2(ring_d, ring_d)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ring_line := Color("#9CC8FF") if is_live else GOLD
	ring.add_theme_stylebox_override("panel", _chrome(Color(0.012, 0.02, 0.05, 1.0), ring_line, 2, int(ring_d * 0.5), 0, 1.4, Color(0.96, 0.72, 0.12, 0.28)))
	card.add_child(ring)
	var portrait := TextureRect.new()
	portrait.texture = _bowl_crest(fill)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait.position = Vector2((wide - face_d) * 0.5, stack_y + 5.0)
	portrait.size = Vector2(face_d, face_d)
	card.add_child(portrait)
	var monogram := _label(mark, int(clampf(face_d * 0.30, 28.0, 50.0)), LiveFaces.ink_for(fill), title_font)
	monogram.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	monogram.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	monogram.position = portrait.position
	monogram.size = portrait.size
	monogram.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(monogram)
	var name_y := stack_y + ring_d + 12.0
	var name_lab := _label(who.to_upper(), name_px, GOLD if not is_live else Color("#E7F1FF"), title_font)
	name_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_lab.clip_text = true
	name_lab.position = Vector2(20.0, name_y)
	name_lab.size = Vector2(wide - 40.0, float(name_px) + 6.0)
	name_lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(name_lab)
	var shown_rating := rating if rating > 0 else ClubRating.ai_rating(skill)
	var rank: String = "LIVE" if is_live else str(["EASY", "MEDIUM", "HARD"][clampi(skill, 0, 2)])
	var meta := "%s    ·    %s    ·    %s" % [rank, str(shown_rating), ClubRating.division_name(shown_rating).to_upper()]
	var meta_lab := _label(meta, 14, Color("#D6E8FF") if is_live else CREAM, bold_font)
	meta_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	meta_lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	meta_lab.position = Vector2(16.0, name_y + float(name_px) + 8.0)
	meta_lab.size = Vector2(wide - 32.0, 22.0)
	meta_lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(meta_lab)
	return card


func _skill_stars(skill: int) -> int:
	# Easy 2, medium 3, hard 5 — out of five.
	return [2, 3, 5][clampi(skill, 0, 2)]


func _place_live_sights(reel_w: float, reel_h: float, focus_y: float, focus_h: float) -> void:
	_show_live_sights(true)
	var fade_h := clampf(reel_h * 0.16, 48.0, 92.0)
	if live_fade_top != null:
		live_fade_top.visible = true
		live_fade_top.position = Vector2(0.0, 0.0)
		live_fade_top.size = Vector2(reel_w, fade_h)
		live_fade_top.texture = _v_fade_tex(Color(0.012, 0.018, 0.042, 0.92), Color(0.012, 0.018, 0.042, 0.0))
	if live_fade_bot != null:
		live_fade_bot.visible = true
		live_fade_bot.position = Vector2(0.0, reel_h - fade_h)
		live_fade_bot.size = Vector2(reel_w, fade_h)
		live_fade_bot.texture = _v_fade_tex(Color(0.012, 0.018, 0.042, 0.0), Color(0.012, 0.018, 0.042, 0.94))
	_place_live_rails(0.0 if live_spin_phase == "locked" else 1.0)
	_place_live_orbit(0.0, 0.0 if live_spin_phase == "locked" else 0.35, false)
	if live_sweep != null:
		live_sweep.position = Vector2(0.0, -86.0)
		live_sweep.size = Vector2(reel_w, 86.0)


func _place_live_rails(speed_frac: float) -> void:
	if live_reel_frame == null or live_focus == null:
		return
	var frac := clampf(speed_frac, 0.0, 1.0)
	var spread := 0.0
	var alpha := 0.92
	if live_spin_phase == "spin":
		spread = 8.0
		alpha = 0.78
	elif live_spin_phase == "land":
		spread = 2.0 + 6.0 * frac
		alpha = 0.80 + 0.16 * (1.0 - frac)
	elif live_spin_phase == "locked":
		spread = 1.0
		alpha = 0.96
	var inset := 28.0
	var rail_w := maxf(40.0, live_reel_frame.size.x - inset * 2.0)
	var top_y := live_focus.position.y - 6.0 - spread
	var bot_y := live_focus.position.y + live_focus.size.y + 4.0 + spread
	if live_sight_top != null:
		live_sight_top.visible = false
	if live_sight_bot != null:
		live_sight_bot.visible = false


func _place_live_streaks(speed_frac: float, choosing: bool) -> void:
	if live_reel_frame == null:
		return
	var spinning := (live_spin_phase == "spin" or live_spin_phase == "land") and not choosing
	var frac := clampf(speed_frac, 0.0, 1.0)
	var alpha := 0.0
	if spinning:
		alpha = 0.04 + 0.18 * frac
	for streak in [live_streak_l, live_streak_r]:
		if streak == null:
			continue
		streak.visible = spinning and alpha > 0.02
		if not streak.visible:
			continue
		streak.modulate = Color(1, 1, 1, alpha)
	if not spinning:
		return
	var travel := live_reel_frame.size.y + 80.0
	var y := fmod(live_sweep_t * 1.35, 1.0) * travel - 80.0
	var h := 96.0 + 70.0 * frac
	if live_streak_l != null:
		live_streak_l.position = Vector2(10.0, y)
		live_streak_l.size = Vector2(5.0, h)
	if live_streak_r != null:
		live_streak_r.position = Vector2(live_reel_frame.size.x - 15.0, y - 28.0)
		live_streak_r.size = Vector2(5.0, h)


func _reveal_live_match() -> void:
	if live_body != null and live_lock_body != "":
		live_body.text = live_lock_body
	if live_rival_tag != null and live_lock_tag != "":
		live_rival_tag.text = live_lock_tag


func _sweep_live_lock() -> void:
	if live_sweep == null or live_focus == null or live_reel_frame == null:
		return
	live_sweep.z_index = 4
	live_sweep.visible = true
	live_sweep.modulate = Color(1, 1, 1, 0.0)
	var band := 36.0
	live_sweep.size = Vector2(maxf(40.0, live_reel_frame.size.x - 28.0), band)
	live_sweep.position = Vector2(14.0, live_focus.position.y - band)
	var tween := create_tween()
	tween.tween_property(live_sweep, "modulate:a", 0.55, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(live_sweep, "position:y", live_focus.position.y + live_focus.size.y, 0.48).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(live_sweep, "modulate:a", 0.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		if live_sweep != null:
			live_sweep.visible = false
			live_sweep.z_index = 1
	)


func _show_live_sights(on: bool) -> void:
	if live_fade_top != null:
		live_fade_top.visible = on
	if live_fade_bot != null:
		live_fade_bot.visible = on
	if live_sight_top != null:
		live_sight_top.visible = on
	if live_sight_bot != null:
		live_sight_bot.visible = on
	if live_streak_l != null:
		live_streak_l.visible = on and live_streak_l.visible
	if live_streak_r != null:
		live_streak_r.visible = on and live_streak_r.visible
	if live_focus != null:
		live_focus.visible = on
	if live_halo != null:
		live_halo.visible = on
	if live_orbit != null:
		live_orbit.visible = on
	_show_live_ticks(false)
	if live_sweep != null and not on:
		live_sweep.visible = false
	if not on:
		if live_streak_l != null:
			live_streak_l.visible = false
		if live_streak_r != null:
			live_streak_r.visible = false
		if live_halo != null:
			live_halo.visible = false
		if live_orbit != null:
			live_orbit.visible = false


func _place_live_lock_ticks(box: Vector2) -> void:
	if live_focus == null or live_reel_frame == null:
		return
	var arm := 34.0
	var thick := 2.0
	var spread := 2.0
	if live_spin_phase == "spin":
		spread = 10.0
	elif live_spin_phase == "land":
		spread = 2.0 + 8.0 * clampf(live_spin_speed / maxf(live_card_step * LIVE_SPIN_CARDS, 1.0), 0.0, 1.0)
	var origin := live_focus.position + Vector2(-spread, -spread)
	var span := box + Vector2(spread * 2.0, spread * 2.0)
	var spots := {
		"TickTL": [origin, Vector2(thick, arm)],
		"TickTLH": [origin, Vector2(arm, thick)],
		"TickTR": [origin + Vector2(span.x - thick, 0.0), Vector2(thick, arm)],
		"TickTRH": [origin + Vector2(span.x - arm, 0.0), Vector2(arm, thick)],
		"TickBL": [origin + Vector2(0.0, span.y - arm), Vector2(thick, arm)],
		"TickBLH": [origin + Vector2(0.0, span.y - thick), Vector2(arm, thick)],
		"TickBR": [origin + Vector2(span.x - thick, span.y - arm), Vector2(thick, arm)],
		"TickBRH": [origin + Vector2(span.x - arm, span.y - thick), Vector2(arm, thick)],
	}
	for tick_name in spots.keys():
		var tick := live_reel_frame.get_node_or_null(str(tick_name)) as ColorRect
		if tick == null:
			continue
		var spec: Array = spots[tick_name]
		tick.position = spec[0]
		tick.size = spec[1]


func _show_live_ticks(on: bool) -> void:
	if live_reel_frame == null:
		return
	for tick_name in ["TickTL", "TickTR", "TickBL", "TickBR", "TickTLH", "TickTRH", "TickBLH", "TickBRH"]:
		var tick := live_reel_frame.get_node_or_null(tick_name) as ColorRect
		if tick != null:
			tick.visible = false


func _tint_live_ticks(alpha: float) -> void:
	if live_reel_frame == null:
		return
	var ink := Color(0.98, 0.84, 0.40, clampf(alpha, 0.0, 1.0))
	for tick_name in ["TickTL", "TickTR", "TickBL", "TickBR", "TickTLH", "TickTRH", "TickBLH", "TickBRH"]:
		var tick := live_reel_frame.get_node_or_null(tick_name) as ColorRect
		if tick != null:
			tick.color = ink


func _fade_live_friend(hide_it: bool) -> void:
	if live_friend_button == null:
		return
	live_friend_button.disabled = hide_it
	var target := 0.38 if hide_it else 1.0
	if not live_friend_button.visible:
		live_friend_button.modulate.a = target
		return
	var tween := create_tween()
	tween.tween_property(live_friend_button, "modulate:a", target, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _set_live_title(text: String) -> void:
	if live_title == null or live_title.text == text:
		return
	live_title.text = text
	live_title.modulate.a = 0.15
	var tween := create_tween()
	tween.tween_property(live_title, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _place_live_orbit(delta: float, speed_frac: float, choosing: bool) -> void:
	if live_reel_frame == null or live_reel == null:
		return
	var on := live_mode == "open" and not choosing and live_reel.visible
	if live_halo != null:
		live_halo.visible = on
	if live_orbit != null:
		live_orbit.visible = on
	if not on:
		return
	var crest_c := _live_focus_crest()
	if live_orbit_at == Vector2.ZERO or delta <= 0.0 or live_spin_phase == "locked" or live_orbit_at.distance_to(crest_c) > live_card_step * 0.42:
		live_orbit_at = crest_c
	else:
		live_orbit_at = live_orbit_at.lerp(crest_c, 1.0 - exp(-delta * 36.0))
	crest_c = live_orbit_at
	var halo_d := live_crest_d * 2.15
	if live_halo != null:
		live_halo.size = Vector2(halo_d, halo_d)
		live_halo.position = crest_c - live_halo.size * 0.5
		var halo_a := 0.42
		if live_spin_phase == "spin":
			halo_a = 0.34 + 0.16 * (1.0 - clampf(speed_frac, 0.0, 1.0))
		elif live_spin_phase == "land":
			halo_a = 0.48 + 0.22 * (1.0 - clampf(speed_frac, 0.0, 1.0))
		elif live_spin_phase == "locked":
			halo_a = 0.88
		live_halo.modulate = Color(1.0, 0.92, 0.70, halo_a)
	if live_orbit == null:
		return
	var orbit_d := live_crest_d + 46.0
	live_orbit.size = Vector2(orbit_d, orbit_d)
	live_orbit.pivot_offset = live_orbit.size * 0.5
	live_orbit.position = crest_c - live_orbit.size * 0.5
	var locked := live_spin_phase == "locked"
	live_orbit.texture = _orbit_tex(locked)
	if locked:
		live_orbit.rotation = 0.0
		live_orbit.modulate = Color(1.0, 0.96, 0.86, 1.0)
	else:
		var spin_rate := 0.55 + 2.4 * clampf(speed_frac, 0.0, 1.0)
		if live_spin_phase == "land":
			spin_rate = 0.35 + 1.6 * clampf(speed_frac, 0.0, 1.0)
		live_orbit_spin += delta * spin_rate
		live_orbit.rotation = live_orbit_spin
		var orbit_a := 0.72 + 0.22 * clampf(speed_frac, 0.0, 1.0)
		live_orbit.modulate = Color(1.0, 0.94, 0.78, orbit_a)


func _live_focus_crest() -> Vector2:
	var card_h := maxf(80.0, live_card_step - LIVE_CARD_GAP)
	var fallback := Vector2(
		live_reel_frame.size.x * 0.5,
		(live_reel.size.y - card_h) * 0.5 + live_crest_top + live_crest_d * 0.5 + 5.0
	)
	if live_strip == null or live_reel == null:
		return fallback
	var center := live_reel.size.y * 0.5
	var best: Control = null
	var best_d := 99999.0
	for child in live_strip.get_children():
		if child is Control:
			var row := child as Control
			var mid := row.position.y + row.size.y * 0.5 + live_strip.position.y
			var dist := absf(mid - center)
			if dist < best_d:
				best_d = dist
				best = row
	if best == null:
		return fallback
	var pivot := best.pivot_offset
	if pivot == Vector2.ZERO:
		pivot = best.size * 0.5
	var local := Vector2(best.size.x * 0.5, live_crest_top + live_crest_d * 0.5 + 5.0)
	var scaled := pivot + (local - pivot) * best.scale
	return best.position + live_strip.position + live_reel.position + scaled


func _halo_tex() -> Texture2D:
	var size := 128
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var mid := float(size - 1) * 0.5
	for y in size:
		for x in size:
			var nx := (float(x) - mid) / mid
			var ny := (float(y) - mid) / mid
			var r := sqrt(nx * nx + ny * ny)
			var a := pow(clampf(1.0 - r, 0.0, 1.0), 1.7) * 0.72
			img.set_pixel(x, y, Color(1.0, 0.86, 0.42, a))
	return ImageTexture.create_from_image(img)


func _orbit_tex(locked: bool) -> Texture2D:
	var key := "lock" if locked else "scan"
	if _crest_cache.has("orbit_" + key):
		return _crest_cache["orbit_" + key]
	var size := 256
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var mid := float(size - 1) * 0.5
	for y in size:
		for x in size:
			var nx := (float(x) - mid) / mid
			var ny := (float(y) - mid) / mid
			var r := sqrt(nx * nx + ny * ny)
			var ang := atan2(ny, nx)
			var outer := 1.0 - smoothstep(0.90, 0.98, r)
			var inner := smoothstep(0.78, 0.84, r)
			var ring := outer * inner
			var hair_outer := 1.0 - smoothstep(0.70, 0.74, r)
			var hair_inner := smoothstep(0.66, 0.69, r)
			var hair := hair_outer * hair_inner * 0.45
			var a := maxf(ring, hair)
			if a <= 0.01:
				continue
			var bright := 0.55
			if locked:
				bright = 0.92
			else:
				var sweep := absf(wrapf(ang + 0.4, -PI, PI))
				bright = 0.38 + 0.62 * pow(clampf(1.0 - sweep / 1.15, 0.0, 1.0), 1.6)
			var col := Color(1.0, 0.86, 0.42, a * bright)
			if locked:
				col = Color(1.0, 0.90, 0.55, a * bright)
			img.set_pixel(x, y, col)
	var tex := ImageTexture.create_from_image(img)
	_crest_cache["orbit_" + key] = tex
	return tex


func _streak_tex() -> Texture2D:
	var img := Image.create(8, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		var t := absf(float(y) / 63.0 - 0.5) * 2.0
		var a := pow(1.0 - t, 1.8)
		for x in 8:
			var edge := absf(float(x) / 7.0 - 0.5) * 2.0
			img.set_pixel(x, y, Color(1.0, 0.90, 0.55, a * (1.0 - edge * 0.55)))
	return ImageTexture.create_from_image(img)


func _sweep_tex() -> Texture2D:
	var img := Image.create(8, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		var t := absf(float(y) / 63.0 - 0.5) * 2.0
		var a := pow(1.0 - t, 2.4) * 0.7
		for x in 8:
			img.set_pixel(x, y, Color(1.0, 0.88, 0.48, a))
	return ImageTexture.create_from_image(img)


func _v_fade_tex(top: Color, bot: Color) -> Texture2D:
	var img := Image.create(4, 48, false, Image.FORMAT_RGBA8)
	for y in 48:
		var t := float(y) / 47.0
		var c := top.lerp(bot, t)
		for x in 4:
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


func _bowl_crest(fill: Color) -> Texture2D:
	var key := fill.to_html(false)
	if _crest_cache.has(key):
		return _crest_cache[key]
	var size := 160
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var light := Vector3(-0.38, 0.72, 0.58).normalized()
	var spec_dir := Vector3(-0.16, 0.48, 0.86).normalized()
	var albedo := fill.lightened(0.08)
	var shade := fill.darkened(0.22)
	for y in size:
		for x in size:
			var nx := (float(x) + 0.5) / float(size) * 2.0 - 1.0
			var ny := (float(y) + 0.5) / float(size) * 2.0 - 1.0
			var r2 := nx * nx + ny * ny
			if r2 > 1.0:
				continue
			var nz := sqrt(maxf(0.0, 1.0 - r2))
			var n := Vector3(nx, -ny, nz).normalized()
			var wrap := 0.22 + 0.78 * clampf(n.dot(light), 0.0, 1.0)
			var spec := pow(clampf(n.dot(spec_dir), 0.0, 1.0), 28.0)
			var col := shade.lerp(albedo, wrap)
			var band := absf(fmod((ny * 0.5 + 0.5) * 6.2, 1.0) - 0.5)
			if band < 0.07 and absf(ny) < 0.62:
				col = col.lerp(Color(0.95, 0.93, 0.88), 0.22)
			col = col.lerp(Color(1.0, 0.98, 0.90), spec * 0.72)
			var rim := pow(1.0 - nz, 2.4)
			col = col.lerp(GOLD.lightened(0.15), rim * 0.18)
			col.a = clampf((1.0 - r2) / 0.06, 0.0, 1.0)
			img.set_pixel(x, y, col)
	var tex := ImageTexture.create_from_image(img)
	_crest_cache[key] = tex
	return tex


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
	var heading := _label("CHANGE PICTURE", 28, GOLD, title_font)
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
	var photo_btn := _primary("USE A PHOTO", _pick_face_photo)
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
	var bowl_l := _quick_bowl_view(QUICK_BOWL_RED)
	bowl_l.name = "BowlL"
	identity_layer.add_child(bowl_l)
	var bowl_r := _quick_bowl_view(QUICK_BOWL_BLUE)
	bowl_r.name = "BowlR"
	identity_layer.add_child(bowl_r)
	identity_heading = _label("WELCOME TO THE CLUB", 38, GOLD, title_font)
	identity_heading.name = "Heading"
	identity_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	identity_layer.add_child(identity_heading)
	identity_note = _label("This is it. Your name on the green.", 22, CREAM, script_font)
	identity_note.name = "Note"
	identity_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	identity_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	identity_layer.add_child(identity_note)
	var avatar := Panel.new()
	avatar.name = "Avatar"
	avatar.clip_children = Control.CLIP_CHILDREN_AND_DRAW
	avatar.add_theme_stylebox_override("panel", _chrome(GOLD, Color("#FFE9A0"), 3, 84, 0, 2.0, Color(0.96, 0.72, 0.12, 0.55)))
	identity_letter = _label("?", 56, Color("#07101C"), title_font)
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
	var photo_btn := _button("ADD A PHOTO", 18)
	photo_btn.name = "Photo"
	_paint_button(photo_btn, Color(0.08, 0.12, 0.28, 0.86), GOLD, CREAM, 18, 12, 2)
	photo_btn.pressed.connect(_pick_face_photo)
	identity_layer.add_child(photo_btn)
	var save_btn := _button("ENTER THE CLUB", 22)
	save_btn.name = "Save"
	_paint_button(save_btn, GOLD, Color("#FFE9A0"), Color("#1A1208"), 22, 0, 2)
	save_btn.add_theme_stylebox_override("normal", _chrome(GOLD, GOLD_GLOW, 2, 22, 0, 2.1, Color(0.96, 0.72, 0.12, 0.55)))
	save_btn.add_theme_stylebox_override("hover", _chrome(GOLD.lightened(0.08), GOLD_GLOW, 2, 22, 0, 2.1, Color(0.96, 0.72, 0.12, 0.62)))
	save_btn.add_theme_stylebox_override("pressed", _chrome(GOLD.darkened(0.08), GOLD, 2, 22, 0, 1.2, Color(0.96, 0.72, 0.12, 0.35)))
	save_btn.add_theme_color_override("font_hover_color", Color("#1A1208"))
	save_btn.add_theme_color_override("font_pressed_color", Color("#1A1208"))
	save_btn.pressed.connect(_submit_identity_name)
	identity_layer.add_child(save_btn)
	var later := _button("Not now", 16)
	later.name = "Later"
	_paint_button(later, Color(0, 0, 0, 0), Color(0, 0, 0, 0), MUTED, 16, 0)
	later.pressed.connect(_skip_identity)
	identity_layer.add_child(later)
	var kicker := _label("Pick the table. Then bowl.", 18, MUTED, script_font)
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
		identity_heading.text = "WELCOME TO THE CLUB" if first_time else "YOUR NAME ON THE GREEN"
	if identity_note != null:
		if first_time:
			identity_note.text = "This is it. Your name on the green. Friends search this."
		else:
			identity_note.text = "Change the unique nickname friends search."
	var save := identity_layer.get_node_or_null("Save") as Button
	if save != null:
		save.text = "ENTER THE CLUB" if first_time else "SAVE NAME"
	var later := identity_layer.get_node_or_null("Later") as Control
	if later != null:
		later.visible = not first_time
	_paint_identity_face()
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
	var fill: Color = profile.face_color()
	var ink: Color = LiveFaces.ink_for(fill)
	var photo: Texture2D = null
	if profile.face_photo:
		photo = LiveFaces.load_photo()
	if home_avatar != null:
		home_avatar.add_theme_stylebox_override("panel", _flat(fill, GOLD, 2, 19, 0))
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
			var rad := int(maxf(chip.size.x, 88.0) * 0.5)
			chip.add_theme_stylebox_override("panel", _flat(fill, GOLD, 2, rad, 0))
		live_you_letter.text = _initial()
		live_you_letter.add_theme_color_override("font_color", ink)
		live_you_letter.visible = photo == null
	if live_you_photo != null:
		live_you_photo.texture = photo
		live_you_photo.visible = photo != null
	if live_you_name != null:
		live_you_name.text = profile.player_name.to_upper()


func _tap() -> void:
	if feel != null:
		feel.tap()


func _emit_play(setup: Dictionary) -> void:
	# Paint the acknowledgement before the rink is built, so the press
	# does not look like it missed while the green loads.
	if starting != null:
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
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color("#07101C")
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	starting.add_child(dim)
	var mark := _mark_rect()
	mark.name = "StartingMark"
	_place(starting, mark, Vector2(80, 220), Vector2(380, 280))
	starting_dial = SplashDial.new()
	starting_dial.spinning = true
	_place(starting, starting_dial, Vector2(214, 520), Vector2(112, 112))
	var brand := _label("BOWL & ROLL", 28, CREAM, title_font)
	brand.name = "StartingBrand"
	brand.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(starting, brand, Vector2(20, 628), Vector2(500, 40))
	var label := _label("LOADING", 16, GOLD, bold_font)
	label.name = "StartingLoad"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_place(starting, label, Vector2(20, 668), Vector2(500, 32))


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
			setup["weather_mode"] = "still" if _play_indoor() else "random"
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
		"back": "challenges",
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
	var add_btn := _button("SEARCH", 13)
	add_btn.custom_minimum_size = Vector2(108, 48)
	_paint_button(add_btn, GOLD, Color("#FFE9A0"), Color("#1A1208"), 12, 8)
	add_btn.add_theme_color_override("font_hover_color", Color("#1A1208"))
	add_btn.add_theme_color_override("font_pressed_color", Color("#1A1208"))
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
	name_lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_stack.add_child(name_lab)
	var rate_text := "RATING PENDING"
	if rating > 0 or games > 0:
		rate_text = "%s  ·  %dW" % [ClubRating.line(rating, games), won]
	var rate_lab := _label(rate_text, 12, GOLD, bold_font)
	name_stack.add_child(rate_lab)
	bar.add_child(name_stack)
	var tag := _label("ONLINE" if online else "OFFLINE", 11, GOLD if online else MUTED, bold_font)
	tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bar.add_child(tag)
	var already := false
	if profile != null:
		for existing in profile.friends:
			if str(existing).to_upper() == who.to_upper():
				already = true
				break
	if already:
		var invite := _button("PLAY", 13)
		invite.custom_minimum_size = Vector2(96, 44)
		_paint_button(invite, GOLD, Color("#FFE9A0"), Color("#1A1208"), 12, 8)
		invite.add_theme_color_override("font_hover_color", Color("#1A1208"))
		invite.add_theme_color_override("font_pressed_color", Color("#1A1208"))
		invite.pressed.connect(_challenge_friend.bind(who))
		bar.add_child(invite)
	else:
		var add := _button("ADD", 13)
		add.custom_minimum_size = Vector2(88, 44)
		_paint_button(add, GOLD, Color("#FFE9A0"), Color("#1A1208"), 12, 8)
		add.add_theme_color_override("font_hover_color", Color("#1A1208"))
		add.add_theme_color_override("font_pressed_color", Color("#1A1208"))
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
		invite_title.text = "INVITE"
	if invite_body != null:
		invite_body.text = "%s wants to bowl.\n%s" % [from_name, _live_rules_line()]
	if invite_layer != null:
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
		live_title.text = "PLAY A FRIEND"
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
	name_lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_stack.add_child(name_lab)
	var rate_lab := _label(_standing_line(who), 12, GOLD, bold_font)
	name_stack.add_child(rate_lab)
	bar.add_child(name_stack)
	var play := _button("PLAY", 13)
	play.custom_minimum_size = Vector2(96, 44)
	_paint_button(play, GOLD, Color("#FFE9A0"), Color("#1A1208"), 12, 8)
	play.add_theme_color_override("font_hover_color", Color("#1A1208"))
	play.add_theme_color_override("font_pressed_color", Color("#1A1208"))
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


func post_rating() -> void:
	if profile == null:
		return
	_ensure_live_net()
	if live_net != null:
		live_net.post_card(profile.rating_card())


func _request_rating_board() -> void:
	_ensure_live_net()
	if live_net != null:
		live_net.request_board(Array(profile.friends) if profile != null else [])


func _on_standing(card: Dictionary) -> void:
	if profile == null:
		return
	ranked.take_standing(card)
	profile.apply_server_card(card)
	_take_league_prize(card)
	send_owed_club()
	_sync_identity()
	_redraw_premium()
	if screen == "rankings":
		var payload := last_board if not last_board.is_empty() else _local_board_payload()
		_paint_rating_board(payload)


func _take_league_prize(card: Dictionary) -> void:
	var prize: Variant = card.get("prize", null)
	if typeof(prize) != TYPE_DICTIONARY:
		return
	var gold: int = profile.take_prize(prize)
	if gold > 0:
		_toast("You finished %s last week. %d gold" % [ClubCareer._ordinal(int(prize.get("place", 1))), gold])
	# Tell the club either way, so a prize already taken is not offered again.
	live_net.claim_prize(str(prize.get("week", "")))


## The club has settled a match both phones agreed on.
func _on_rated(change: Dictionary) -> void:
	if result_layer != null:
		result_layer.correct(int(change.get("after", 0)), int(change.get("delta", 0)))
	_request_rating_board()


func _on_board(msg: Dictionary) -> void:
	last_board = msg
	ranked.take_board(msg)
	_redraw_premium()
	_index_standings(msg)
	_paint_rating_board(msg)
	_paint_friends()


func _you_board_row() -> Dictionary:
	var card := {}
	if profile != null:
		card = profile.rating_card()
	else:
		card = {"rating": ClubRating.START, "games": 0, "wins": 0, "losses": 0, "month_wins": 0, "month_losses": 0, "month_games": 0}
	card["name"] = str(profile.player_name) if profile != null else "You"
	return card


func _local_board_payload() -> Dictionary:
	var you := _you_board_row()
	return {
		"month": str(you.get("month", ClubRating.month_key())),
		"month_title": ClubRating.month_title(str(you.get("month", ""))),
		"rating": [you],
		"month_wins": [you],
	}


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


func _standing_line(who: String) -> String:
	var key := who.strip_edges().to_lower()
	if not club_standings.has(key):
		return ClubRating.line(ClubRating.START, 0)
	var row: Dictionary = club_standings[key]
	return "%s  ·  %dW" % [ClubRating.line(int(row.get("rating", ClubRating.START)), int(row.get("games", 0))), int(row.get("wins", 0))]


func _with_you(rows: Array) -> Array:
	var you := _you_board_row()
	var ident := str(you.get("name", "")).strip_edges().to_lower()
	for item in rows:
		if typeof(item) == TYPE_DICTIONARY and str(item.get("name", "")).strip_edges().to_lower() == ident:
			return rows
	var copy := rows.duplicate()
	copy.append(you)
	return copy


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
		var heading := "%d  %s" % [place, str(row.get("name", "Player")).to_upper()]
		var trail := ""
		if monthly:
			trail = "%d WINS  ·  %d GAMES" % [int(row.get("month_wins", 0)), int(row.get("month_games", games))]
		else:
			trail = "%s  ·  %dW-%dL  ·  %d GAMES" % [ClubRating.line(rating, games), wins, losses, games]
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


func _sync_identity() -> void:
	if profile == null or home_name == null:
		return
	var initial := _initial()
	home_name.text = profile.player_name
	home_level.text = "Level %d" % profile.level()
	home_letter.text = initial
	home_record.text = profile.record_text()
	if home_tally != null:
		home_tally.text = "ENDS %d / 8   ·   %s" % [profile.solo_cleared, profile.live_text()]
	chip_wins.text = str(profile.wins)
	chip_losses.text = str(profile.losses)
	home_xp.size.x = 150.0 * profile.xp_ratio()
	if profile_name != null:
		profile_name.text = profile.player_name
		profile_level.text = "Level %d" % profile.level()
		profile_letter.text = initial
		profile_record.text = profile.record_text()
		if profile_live != null:
			profile_live.text = "CLUB  %s" % profile.rating_line()
		profile_rounds.text = "%d rounds" % profile.rounds
		profile_disc.text = profile.disc_name()
		profile_xp.size.x = 220.0 * profile.xp_ratio()
		if profile_title != null:
			profile_title.text = str(ClubEconomy.title_of(str(profile.purse().get("title", "clubmate"))).get("name", "Club mate")).to_upper()
		if profile_purse != null:
			var bag: Dictionary = profile.purse()
			var venue := str(ClubEconomy.arena_of(str(bag.get("arena", "club"))).get("name", "Club green"))
			if bool(ClubEconomy.arena_of(str(bag.get("arena", "club"))).get("indoor", false)):
				venue = "%s / %s" % [venue, str(ClubEconomy.carpet_of(str(bag.get("carpet", "carpet_blue"))).get("name", "carpet"))]
			profile_purse.text = "GOLD %d  ·  DIAMONDS %d  ·  %s" % [profile.gold(), profile.diamonds(), venue.to_upper()]
		if profile_specials != null:
			var bits: PackedStringArray = PackedStringArray()
			for row in ClubEconomy.SPECIALS:
				bits.append("%s %d" % [row["name"], profile.special_count(str(row["id"]))])
			profile_specials.text = "  ·  ".join(bits)
	if profile_bowl != null:
		profile_bowl.texture = Kit.preview(profile.kit(), false)
	if rank_name != null:
		rank_name.text = profile.player_name.to_upper()
		rank_record.text = "%d WINS" % profile.wins
	if board_solo != null:
		board_solo.text = "%d / 8" % profile.solo_cleared
	if board_drive != null:
		board_drive.text = profile.rating_line()
	if board_elo_note != null:
		board_elo_note.text = profile.rating_detail()
	if board_mark != null:
		board_mark.text = profile.mark_text()
	if board_recent != null:
		board_recent.text = profile.results[0] if profile.results.size() > 0 else "NO ROUNDS YET"
	if friend_code != null:
		friend_code.text = room_code
	_paint_friends()
	_paint_player_face()
	_paint_honours()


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
	_set_switch(sound_button, profile.sound, "ON", "OFF")
	_set_switch(music_button, profile.music, "ON", "OFF")
	if game_volume_slider != null and absf(game_volume_slider.value - profile.game_volume) > 0.01:
		game_volume_slider.value = profile.game_volume
	if music_volume_slider != null and absf(music_volume_slider.value - profile.music_volume) > 0.01:
		music_volume_slider.value = profile.music_volume
	_set_switch(haptic_button, profile.haptics, "ON", "OFF")
	_set_switch(notify_button, profile.notifications, "ON", "OFF")
	_set_switch(effects_button, not bool(profile.purse().get("effects_off", false)), "ON", "OFF")
	if update_button != null:
		var state := update_button.get_node_or_null("Pill/State") as Label
		if state != null:
			state.text = "OTA"
	if name_edit != null and not name_edit.has_focus():
		name_edit.text = profile.player_name
	if settings_hero_name != null:
		settings_hero_name.text = profile.player_name
	if settings_hero_bowl != null:
		settings_hero_bowl.texture = Kit.preview(profile.kit(), false)
	_paint_ota()


func _set_switch(button: Button, on: bool, on_text: String, off_text: String) -> void:
	if button == null:
		return
	var state := button.get_node_or_null("Pill/State") as Label
	var pill := button.get_node_or_null("Pill") as Panel
	if state != null:
		state.text = on_text if on else off_text
		state.add_theme_color_override("font_color", Color("#1A1208") if on else CREAM)
	if pill != null:
		pill.add_theme_stylebox_override("panel", _flat(GOLD if on else Color(0.16, 0.20, 0.30, 0.96), GOLD, 1 if on else 1, 12, 0))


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
	return slider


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
	if table == "":
		if summary != "":
			_toast(summary)
		return
	if live_net != null and live_net.matched and str(live_net.code) == table:
		_toast("It's your bowl.")
		return
	_begin_friend_wait("join", table, from_name)


func _pick_swatch(index: int) -> void:
	if kit_tab == "bowl":
		profile.bowl_color = index
		profile.set_slot(profile.bowl_slot, profile.bowl_skin, index)
	else:
		profile.disc_index = index
	profile.save_profile()
	if studio != null and kit_tab == "bowl":
		studio.refresh()
	_paint_kit()
	_sync_identity()


func _pick_skin(skin_id: String) -> void:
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
	_paint_kit()
	_sync_identity()
	_toast("Photo framed.")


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
	var panel := Panel.new()
	panel.name = "Panel"
	panel.add_theme_stylebox_override("panel", _chrome(Color(0.05, 0.09, 0.22, 0.78), GOLD, 2, 28, 16, 1.8, Color(0.08, 0.16, 0.55, 0.42)))
	photo_gallery.add_child(panel)
	var heading := _label("CHOOSE A PHOTO", 34, GOLD, title_font)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.position = Vector2(16, 16)
	heading.size = Vector2(460, 42)
	panel.add_child(heading)
	var note := _label("Tap a photo, then drag to frame it in the circle.", 18, CREAM, script_font)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.position = Vector2(20, 54)
	note.size = Vector2(452, 40)
	panel.add_child(note)
	var scroller: ScrollContainer = TouchScrollScript.new()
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
	var browse := _primary("BROWSE FILES", _browse_photo_files)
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
	var heading := _label("FRAME YOUR PHOTO", 34, GOLD, title_font)
	heading.name = "Heading"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	photo_crop.add_child(heading)
	var note := _label("Drag to place. Use + and − to zoom, then accept.", 18, CREAM, script_font)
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
	var accept := _button("USE PHOTO", 22)
	accept.name = "Accept"
	_paint_button(accept, GOLD, Color("#FFE9A0"), Color("#1A1208"), 22, 0, 2)
	accept.add_theme_stylebox_override("normal", _chrome(GOLD, GOLD_GLOW, 2, 22, 0, 2.1, Color(0.96, 0.72, 0.12, 0.55)))
	accept.add_theme_stylebox_override("hover", _chrome(GOLD.lightened(0.08), GOLD_GLOW, 2, 22, 0, 2.1, Color(0.96, 0.72, 0.12, 0.62)))
	accept.add_theme_stylebox_override("pressed", _chrome(GOLD.darkened(0.08), GOLD, 2, 22, 0, 1.2, Color(0.96, 0.72, 0.12, 0.35)))
	accept.add_theme_color_override("font_hover_color", Color("#1A1208"))
	accept.add_theme_color_override("font_pressed_color", Color("#1A1208"))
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
	if profile == null:
		return
	var kit: Dictionary = profile.kit()
	if kit_preview_bowl != null:
		kit_preview_bowl.texture = Kit.preview(kit, false)
	if kit_preview_disc != null:
		kit_preview_disc.texture = Kit.preview(kit, true)
	if profile_bowl != null:
		profile_bowl.texture = Kit.preview(kit, false)
	var color_index: int = profile.bowl_color if kit_tab == "bowl" else profile.disc_index
	var pal: Dictionary = Kit.palette(color_index)
	var skin_id: String = profile.bowl_skin if kit_tab == "bowl" else profile.disc_skin
	var look: Dictionary = Kit.skin(skin_id)
	if kit_caption != null:
		kit_caption.text = "%s  ·  %s" % [look["name"], pal["name"]]
	if kit_bowl_tab != null:
		_paint_button(kit_bowl_tab, GOLD if kit_tab == "bowl" else PLUM, Color("#FFE9A0") if kit_tab == "bowl" else Color(1, 1, 1, 0.18), Color("#1A1208") if kit_tab == "bowl" else CREAM, 14, 8, 2 if kit_tab == "bowl" else 1)
	if kit_disc_tab != null:
		_paint_button(kit_disc_tab, GOLD if kit_tab == "disc" else PLUM, Color("#FFE9A0") if kit_tab == "disc" else Color(1, 1, 1, 0.18), Color("#1A1208") if kit_tab == "disc" else CREAM, 14, 8, 2 if kit_tab == "disc" else 1)
	if kit_skin_row != null:
		for i in kit_skin_row.get_child_count():
			var chip := kit_skin_row.get_child(i) as Button
			if chip == null:
				continue
			var id := str(chip.get_meta("skin_id")) if chip.has_meta("skin_id") else ""
			var mark := skin_id
			if studio != null and str(studio.picked_theme) != "" and Kit.is_photo_skin(skin_id):
				mark = str(studio.picked_theme)
			var on: bool = id == mark
			_paint_button(chip, GOLD if on else Color(0.07, 0.14, 0.30, 0.96), Color("#FFE9A0") if on else Color(1, 1, 1, 0.16), Color("#1A1208") if on else MUTED, 14, 6, 2 if on else 1)
			var orb := chip.find_child("Orb", true, false)
			if orb is TextureRect:
				var orb_kit := {
					"bowl_skin": id,
					"bowl_color": color_index,
					"disc_skin": id,
					"disc_color": color_index,
				}
				(orb as TextureRect).texture = Kit.preview(orb_kit, kit_tab != "bowl")
	var bowls := kit_tab == "bowl"
	if studio != null:
		studio.visible = bowls
	if disc_block != null:
		disc_block.visible = not bowls
	if look_panel != null:
		var host: Node = null
		if bowls and studio != null:
			host = studio.look_box
		elif disc_look_host != null:
			host = disc_look_host
		if host != null and look_panel.get_parent() != host:
			var old := look_panel.get_parent()
			if old != null:
				old.remove_child(look_panel)
			host.add_child(look_panel)
	if photo_kicker != null:
		photo_kicker.visible = false
	if photo_blurb != null:
		photo_blurb.visible = false
	if photo_a_button != null:
		photo_a_button.visible = false
	if photo_b_button != null:
		photo_b_button.visible = false
	if photo_place_row != null:
		photo_place_row.visible = false
	var selected: int = color_index
	for i in swatch_buttons.size():
		var swatch := swatch_buttons[i] as Button
		var border := Color("#FFE9A0") if i == selected else Color(1, 1, 1, 0.18)
		var swatch_pal: Dictionary = Kit.palette(i)
		var swatch_color: Color = swatch_pal["a"]
		_paint_button(swatch, swatch_color, border, CREAM, 22, 0, 3 if i == selected else 1)


func _paint_challenges() -> void:
	if profile == null:
		return
	var rewards := {"hole": "+25 XP", "fifteen": "+15 XP", "draw": "+20 XP"}
	for ident in challenge_trails.keys():
		var trail := challenge_trails[ident] as Label
		if profile.is_cleared(str(ident)):
			trail.text = "CLEARED"
			trail.add_theme_color_override("font_color", Color("#ffe27a"))
		else:
			trail.text = str(rewards[str(ident)])
			trail.add_theme_color_override("font_color", GOLD)


func _paint_nav(current: String) -> void:
	if nav != null and ranked != null:
		nav.paint(current, RankedData.tier(ranked.rating()), profile.bowl_ident(), _safe_pad().y)


func _initial() -> String:
	var trimmed: String = str(profile.player_name).strip_edges()
	if trimmed == "":
		return "F"
	return trimmed.substr(0, 1).to_upper()


func _column_page(top: float, bottom: float, hub: bool = false, fill_width: bool = false, side: int = 16) -> Dictionary:
	var page := Control.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var scroll: ScrollContainer = TouchScrollScript.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	scroll.scroll_deadzone = 24
	scroll.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	page.add_child(scroll)
	var inner := PanelContainer.new()
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	inner.custom_minimum_size = Vector2(540 if fill_width else 508, 720)
	if hub:
		var wash := StyleBoxTexture.new()
		wash.texture = preload("res://assets/club_backdrop.png")
		inner.add_theme_stylebox_override("panel", wash)
	else:
		inner.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	scroll.add_child(inner)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	margin.add_theme_constant_override("margin_left", side)
	margin.add_theme_constant_override("margin_right", side)
	margin.add_theme_constant_override("margin_top", int(top))
	margin.add_theme_constant_override("margin_bottom", int(bottom))
	inner.add_child(margin)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	box.custom_minimum_size = Vector2(540 if fill_width else 508, 0)
	box.add_theme_constant_override("separation", 10)
	margin.add_child(box)
	if hub:
		hub_page_margins.append(margin)
		hub_scrolls.append(scroll)
		hub_scroll_inners.append(inner)
		scroll.offset_bottom = 0.0
	return {"page": page, "box": box}


func _back_on(page: Control, target: String, with_mark: bool = true) -> Button:
	var button := _button("‹  Back", 14)
	button.position = Vector2(16, 16)
	button.size = Vector2(110, 40)
	_paint_button(button, Color(0.06, 0.12, 0.24, 0.72), BLUE, CREAM, 18, 10)
	button.pressed.connect(_go_back.bind(page, target))
	page.add_child(button)
	if not with_mark:
		return button
	var mark := _mark_rect()
	mark.name = "PageMark"
	mark.position = Vector2(80, 2)
	mark.size = Vector2(380, 118)
	page.add_child(mark)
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
	var copy := _button("COPY", 14)
	copy.custom_minimum_size = Vector2(96, 44)
	_paint_button(copy, BLUE_LIT, Color("#8EC4FF"), CREAM, 12, 8)
	copy.pressed.connect(_copy_code)
	row.add_child(copy)
	panel.add_child(row)
	return panel


func _rink_card(title: String, body: String, art_tex: Texture2D) -> Button:
	var button := Button.new()
	button.text = ""
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.clip_contents = true
	button.custom_minimum_size = Vector2(150, 210)
	var tag := _label("SELECTED", 11, GOLD, bold_font)
	tag.name = "Tag"
	tag.position = Vector2(14, 8)
	tag.size = Vector2(216, 16)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(tag)
	var heading := _label(title, 20, CREAM, title_font)
	heading.name = "Heading"
	heading.position = Vector2(14, 26)
	heading.size = Vector2(216, 28)
	heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(heading)
	var detail := _label(body, 13, MUTED, body_font)
	detail.name = "Detail"
	detail.position = Vector2(14, 52)
	detail.size = Vector2(216, 22)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(detail)
	var art := TextureRect.new()
	art.name = "Art"
	art.texture = art_tex
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.position = Vector2(8, 76)
	art.size = Vector2(228, 122)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	button.add_child(art)
	return button


func _wide_card(title: String, body: String, trailing: String) -> Button:
	var button := Button.new()
	button.text = ""
	button.custom_minimum_size = Vector2(0, 86)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_paint_button(button, CARD, GOLD, CREAM, 16, 14)
	var heading := _label(title, 16, GOLD, bold_font)
	heading.name = "Heading"
	heading.position = Vector2(14, 12)
	heading.size = Vector2(320, 24)
	button.add_child(heading)
	var detail := _label(body, 13, MUTED, body_font)
	detail.position = Vector2(14, 40)
	detail.size = Vector2(330, 36)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.add_child(detail)
	var trail := _label(trailing, 13, GOLD, bold_font)
	trail.name = "Trail"
	trail.anchor_left = 1.0
	trail.anchor_right = 1.0
	trail.offset_left = -150.0
	trail.offset_right = -12.0
	trail.offset_top = 14.0
	trail.offset_bottom = 36.0
	trail.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	button.add_child(trail)
	return button


func _set_shop_cat(ident: String) -> void:
	shop_cat = ident
	_paint_shop()


func _paint_shop() -> void:
	if shop_gold != null and profile != null:
		shop_gold.text = str(profile.gold())
	if shop_dia != null and profile != null:
		shop_dia.text = str(profile.diamonds())
	for item in shop_chips:
		var chip: Button = item["chip"]
		var on: bool = str(item["id"]) == shop_cat
		_paint_button(chip, GOLD if on else CARD, GOLD, Color("#07101C") if on else CREAM, 12, 8, 1)
	if shop_list == null:
		return
	for child in shop_list.get_children():
		child.queue_free()
	for product in ClubEconomy.products():
		if str(product.get("cat", "")) != shop_cat:
			continue
		shop_list.add_child(_product_card(product))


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
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var equipped := _product_equipped(product)
	card.add_theme_stylebox_override("panel", _chrome(CARD, GOLD if equipped else Color(0.55, 0.62, 0.78, 0.35), 1 if not equipped else 2, 18, 12, 1.2, Color(0, 0, 0, 0.35)))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	var art := _product_art(product)
	if art != null:
		col.add_child(art)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.add_child(_label(str(product["name"]), 16, GOLD, bold_font))
	var blurb := str(product.get("blurb", ""))
	if qty > 0:
		blurb = "%s  ·  ×%d" % [blurb, qty]
	if equipped:
		blurb = "Equipped.  %s" % blurb
	var detail := _label(blurb, 12, MUTED, body_font)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	copy.add_child(detail)
	row.add_child(copy)
	var pay := VBoxContainer.new()
	pay.add_theme_constant_override("separation", 6)
	if owned and kind not in ["pack", "pack3", "exchange"]:
		var use := _button("EQUIPPED" if equipped else "EQUIP", 11)
		use.custom_minimum_size = Vector2(108, 36)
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
			var note := _button("INFO", 10)
			note.custom_minimum_size = Vector2(108, 32)
			note.pressed.connect(_buy_product.bind(ident, "gold"))
			pay.add_child(note)
	row.add_child(pay)
	col.add_child(row)
	card.add_child(col)
	return card


func _bowl_frame(ident: String) -> Control:
	var frame := TextureRect.new()
	frame.custom_minimum_size = Vector2(0, 176)
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if bowl_poster == null:
		return null
	var ready: Texture2D = bowl_poster.texture_of(ident) as Texture2D
	if ready != null:
		frame.texture = ready
		return frame
	bowl_poster.request(ident)
	bowl_poster.frame_ready.connect(func(done: String) -> void:
		if done != ident or not is_instance_valid(frame) or bowl_poster == null:
			return
		frame.texture = bowl_poster.texture_of(ident) as Texture2D
	)
	return frame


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
			return str(bag.get("grass", "championship")) == payload
		"carpet":
			return str(bag.get("carpet", "carpet_blue")) == payload
		"light":
			return str(bag.get("light", "day")) == payload
		"frame":
			return str(bag.get("frame", "none")) == payload
		"title":
			return str(bag.get("title", "clubmate")) == payload
		"kit_skin":
			return str(profile.bowl_skin) == payload
		"kit_pal":
			return payload.is_valid_int() and int(profile.bowl_color) == int(payload)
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
		return ShopArt.swatch(frame.get("color", GOLD), NAVY, 36.0)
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
	var button := Button.new()
	button.text = ""
	button.custom_minimum_size = Vector2(0, 78)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_NONE
	button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	button.set_meta("skin_id", skin_id)
	button.pressed.connect(_pick_skin.bind(skin_id))
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 4)
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 4
	col.offset_right = -4
	col.offset_top = 6
	col.offset_bottom = -6
	var orb := TextureRect.new()
	orb.name = "Orb"
	orb.custom_minimum_size = Vector2(46, 46)
	orb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	orb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	orb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	orb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(orb)
	var label := _label(caption, 10, MUTED, bold_font)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(label)
	button.add_child(col)
	return button


func _title(text: String) -> Label:
	var label := _label(text, 40, GOLD, title_font)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


func _kicker(text: String) -> Label:
	return _label(text, 13, CREAM, bold_font)


func _glyph(text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if emoji_font != null:
		label.add_theme_font_override("font", emoji_font)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", CREAM)
	return label


func _chip_row(page: Control, pos: Vector2, captions: PackedStringArray, pick: Callable) -> Array:
	var chips: Array = []
	var gap := 12.0
	var wide := (500.0 - gap * float(captions.size() - 1)) / float(captions.size())
	for i in captions.size():
		var button := _button(captions[i], 13)
		_place(page, button, Vector2(pos.x + float(i) * (wide + gap), pos.y), Vector2(wide, 48))
		var idx := i
		button.pressed.connect(func() -> void:
			_tap()
			pick.call(idx)
		)
		chips.append(button)
	return chips


func _paint_chips(chips: Array, current: int) -> void:
	for i in chips.size():
		if not chips[i].visible:
			continue
		var on := i == current
		var fill := BLUE_LIT if on else Color(0.07, 0.14, 0.30, 0.96)
		var border := Color("#8EC4FF") if on else Color(0.28, 0.48, 0.88, 0.45)
		_paint_button(chips[i], fill, border, CREAM, 14, 4, 2 if on else 1)


func _layout_chips(chips: Array, captions: PackedStringArray, pos: Vector2, total_w: float = 500.0, row_h: float = 48.0) -> void:
	var gap := 12.0
	var count := captions.size()
	if count <= 0:
		return
	var wide := (total_w - gap * float(count - 1)) / float(count)
	for i in chips.size():
		var chip: Button = chips[i]
		if i < count:
			chip.visible = true
			chip.text = captions[i]
			chip.clip_text = true
			chip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			# Min size first: a leftover 500px min from "4 ROUNDS" would
			# clamp size and stack 1 END under 4 ENDS.
			chip.custom_minimum_size = Vector2(wide, row_h)
			chip.size = Vector2(wide, row_h)
			chip.position = Vector2(pos.x + float(i) * (wide + gap), pos.y)
		else:
			chip.visible = false
			chip.custom_minimum_size = Vector2(0, row_h)
			chip.size = Vector2(0, row_h)


func _wrapped(text: String) -> Label:
	var label := _label(text, 15, MUTED, body_font)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _choice_button() -> Button:
	var button := _row_button("", Callable())
	return button


func _switch_row(title: String, on_press: Callable) -> Button:
	var button := Button.new()
	button.text = ""
	button.custom_minimum_size = Vector2(0, 64)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_paint_button(button, Color(0.07, 0.10, 0.18, 0.94), GOLD, CREAM, 16, 16, 2)
	var heading := _label(title, 16, CREAM, bold_font)
	heading.position = Vector2(16, 18)
	heading.size = Vector2(280, 28)
	heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(heading)
	var pill := Panel.new()
	pill.name = "Pill"
	pill.anchor_left = 1.0
	pill.anchor_right = 1.0
	pill.offset_left = -86.0
	pill.offset_right = -14.0
	pill.offset_top = 16.0
	pill.offset_bottom = 48.0
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_theme_stylebox_override("panel", _flat(GOLD, GOLD, 0, 12, 0))
	button.add_child(pill)
	var state := _label("ON", 12, Color("#1A1208"), bold_font)
	state.name = "State"
	state.set_anchors_preset(Control.PRESET_FULL_RECT)
	state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	state.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	state.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(state)
	button.pressed.connect(_tap)
	if on_press.is_valid():
		button.pressed.connect(on_press)
	return button


func _stat_cell(grid: GridContainer, caption: String) -> Label:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _chrome(Color(0.07, 0.10, 0.20, 0.96), GOLD, 2, 14, 10, 0.6, Color(0.96, 0.72, 0.12, 0.16)))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	var kicker := _label(caption, 11, GOLD, bold_font)
	kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(kicker)
	var value := _label("—", 16, CREAM, bold_font)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(value)
	card.add_child(col)
	grid.add_child(card)
	return value


func _look_tile(title: String, art_tex: Texture2D, on_press: Callable) -> Button:
	var button := Button.new()
	button.text = ""
	button.custom_minimum_size = Vector2(0, 120)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.clip_contents = true
	_paint_button(button, Color(0.07, 0.10, 0.18, 0.96), GOLD, CREAM, 14, 14, 2)
	var art := TextureRect.new()
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	art.texture = art_tex
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.modulate = Color(1, 1, 1, 0.72)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(art)
	var caption := _label(title, 14, CREAM, bold_font)
	caption.anchor_top = 1.0
	caption.anchor_bottom = 1.0
	caption.anchor_right = 1.0
	caption.offset_left = 10.0
	caption.offset_right = -10.0
	caption.offset_top = -32.0
	caption.offset_bottom = -8.0
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(caption)
	button.pressed.connect(_tap)
	if on_press.is_valid():
		button.pressed.connect(on_press)
	return button


func _row_button(text: String, on_press: Callable) -> Button:
	var button := _button(text, 16)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size = Vector2(0, 60)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_paint_button(button, PLUM, GOLD, CREAM, 16, 18, 2)
	button.pressed.connect(_tap)
	_chevron(button)
	if on_press.is_valid():
		button.pressed.connect(on_press)
	return button


func _primary(text: String, on_press: Callable) -> Button:
	var button := _button(text, 18)
	button.custom_minimum_size = Vector2(0, 68)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_paint_button(button, GOLD, Color("#FFE9A0"), Color("#1A1208"), 18, 12, 2)
	button.add_theme_color_override("font_hover_color", Color("#1A1208"))
	button.add_theme_color_override("font_pressed_color", Color("#1A1208"))
	button.pressed.connect(_tap)
	button.pressed.connect(on_press)
	return button


func _chevron(button: Button) -> void:
	var mark := _label("›", 22, GOLD, bold_font)
	mark.anchor_left = 1.0
	mark.anchor_right = 1.0
	mark.offset_left = -36.0
	mark.offset_right = -8.0
	mark.offset_top = 0.0
	mark.offset_bottom = 0.0
	mark.anchor_bottom = 1.0
	mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	button.add_child(mark)


func _price_button(amount: int, kind: String) -> Button:
	var button := _button("", 14)
	button.custom_minimum_size = Vector2(124, 42)
	button.clip_contents = true
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 8.0
	row.offset_right = -8.0
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if kind == "gem":
		_paint_button(button, Color(0.12, 0.28, 0.52), Color(0.55, 0.82, 1.0), CREAM, 14, 8, 2)
		row.add_child(ShopArt.gem(22))
		row.add_child(_label("%d ◆" % amount, 14, CREAM, bold_font))
	else:
		_paint_button(button, GOLD, Color("#FFE9A0"), Color("#1A1208"), 14, 8, 2)
		row.add_child(ShopArt.coin(22))
		row.add_child(_label(str(amount), 15, Color("#1A1208"), bold_font))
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


func _chip(page: Control, pos: Vector2) -> Label:
	var panel := Panel.new()
	_place(page, panel, pos, Vector2(38, 38))
	panel.add_theme_stylebox_override("panel", _flat(PLUM, GOLD, 1, 10, 0))
	var label := _label("0", 16, CREAM, bold_font)
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.add_child(label)
	return label


func _mark_rect() -> TextureRect:
	var mark := TextureRect.new()
	mark.texture = logo_tex
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return mark


func _bowl_portrait() -> Texture2D:
	if bowl_tex != null:
		return bowl_tex
	var src: Image = null
	var packed: Texture2D = load("res://assets/bowls/textures/bowl_color_1.jpg")
	if packed != null:
		src = packed.get_image()
		if src != null and src.is_compressed():
			src.decompress()
	var size := 256
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var light := Vector3(-0.32, 0.78, 0.54).normalized()
	var spec_dir := Vector3(-0.12, 0.62, 0.78).normalized()
	for y in size:
		for x in size:
			var nx := (float(x) + 0.5) / float(size) * 2.0 - 1.0
			var ny := (float(y) + 0.5) / float(size) * 2.0 - 1.0
			var sy := ny * 1.06
			var r2 := nx * nx + sy * sy
			if r2 > 1.0:
				continue
			var nz := sqrt(maxf(0.0, 1.0 - r2))
			var n := Vector3(nx, -sy, nz).normalized()
			var wrap := 0.16 + 0.84 * clampf(n.dot(light), 0.0, 1.0)
			var spec := pow(clampf(n.dot(spec_dir), 0.0, 1.0), 32.0)
			var u := 0.5 + atan2(n.x, n.z) / TAU
			var v := 0.5 - asin(clampf(n.y, -1.0, 1.0)) / PI
			var col := Color("#1A3A88")
			if src != null and not src.is_empty():
				var px := Vector2i(
					posmod(int(u * float(src.get_width())), src.get_width()),
					posmod(int(v * float(src.get_height())), src.get_height())
				)
				col = src.get_pixelv(px)
			col = Color(col.r * wrap, col.g * wrap, col.b * wrap, 1.0)
			col = col.lerp(Color(0.95, 0.97, 1.0), spec * 0.58)
			var ring := absf(fmod(v * 7.0, 1.0) - 0.5)
			if ring < 0.055 and absf(n.y) < 0.62:
				col = col.lerp(Color(0.92, 0.94, 0.98), 0.28)
			var a := clampf((1.0 - r2) / 0.07, 0.0, 1.0)
			col.a = a
			img.set_pixel(x, y, col)
	bowl_tex = ImageTexture.create_from_image(img)
	return bowl_tex


func _set_box(node: Control, pos: Vector2, box: Vector2) -> void:
	if node == null:
		return
	node.custom_minimum_size = box
	node.position = pos
	node.size = box


func _pin_last(last: Control, above: Control, floor_y: float) -> void:
	if last == null:
		return
	var bottom := last.position.y + last.size.y
	if bottom <= floor_y:
		return
	var lift := bottom - floor_y
	last.position.y -= lift
	if above != null:
		var gap := last.position.y - (above.position.y + above.size.y)
		if gap < 8.0:
			above.position.y -= 8.0 - gap


func _place(parent: Control, node: Control, pos: Vector2, box: Vector2) -> void:
	_set_box(node, pos, box)
	parent.add_child(node)


func _paint_button(button: Button, fill: Color, border: Color, font_color: Color, radius: int, side: int, width: int = 1) -> void:
	button.add_theme_stylebox_override("normal", _flat(fill, border, width, radius, side))
	button.add_theme_stylebox_override("hover", _flat(fill.lightened(0.12), border, width, radius, side))
	button.add_theme_stylebox_override("pressed", _flat(fill.darkened(0.08), GOLD, width, radius, side))
	button.add_theme_stylebox_override("disabled", _flat(fill, border, width, radius, side))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.add_theme_color_override("font_color", font_color)
	button.add_theme_color_override("font_hover_color", font_color)
	button.add_theme_color_override("font_pressed_color", font_color)
	button.add_theme_color_override("font_disabled_color", font_color)


func _flat(fill: Color, border: Color, width: int, radius: int, side: int) -> StyleBoxFlat:
	return _chrome(fill, border, width, radius, side, 1.7, Color(0, 0, 0, 0.48))


func _quick_bowl_view(tex: Texture2D) -> TextureRect:
	var art := TextureRect.new()
	art.texture = tex
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return art


func _paint_quick_glow() -> void:
	if lobby_quick == null:
		return
	var pulse := 0.5 + 0.5 * sin(_quick_glow * 2.6)
	var glow := GOLD.lerp(GOLD_GLOW, 0.35 + pulse * 0.65)
	var lift := 2.0 + pulse * 1.8
	var shade := Color(0.98, 0.78, 0.18, 0.32 + pulse * 0.48)
	var fill := Color(0.99, 0.98, 0.95, 1.0)
	var width := 3 if pulse > 0.35 else 2
	lobby_quick.add_theme_stylebox_override("normal", _quick_chrome(fill, glow, lift, shade, width))
	lobby_quick.add_theme_stylebox_override("hover", _quick_chrome(fill.lightened(0.02), GOLD_GLOW, lift + 0.3, shade, width))
	lobby_quick.add_theme_stylebox_override("pressed", _quick_chrome(Color(0.94, 0.92, 0.88, 1.0), GOLD, 1.4, Color(0.96, 0.72, 0.12, 0.28), 2))


func _quick_chrome(fill: Color, border: Color, lift: float, shade: Color, width: int = 3) -> StyleBoxFlat:
	var style := _chrome(fill, border, width, 22, 0, lift, shade)
	style.content_margin_left = 0
	style.content_margin_right = 0
	style.content_margin_top = 0
	style.content_margin_bottom = 0
	style.shadow_color = shade
	style.shadow_size = int(round(10.0 * lift))
	style.shadow_offset = Vector2.ZERO
	return style


func _chrome(fill: Color, border: Color, width: int, radius: int, side: int, lift: float, shade: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(radius)
	style.content_margin_left = side
	style.content_margin_right = side
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	style.anti_aliasing = true
	if fill.a > 0.4 and lift > 0.0:
		style.shadow_color = shade
		style.shadow_size = int(round(8.0 * lift))
		style.shadow_offset = Vector2(0, 3.0 * lift)
	return style


func _style_edit(edit: LineEdit) -> void:
	edit.add_theme_font_override("font", bold_font)
	edit.add_theme_font_size_override("font_size", 18)
	edit.add_theme_color_override("font_color", CREAM)
	edit.add_theme_color_override("font_placeholder_color", Color("#8d7d88"))
	edit.add_theme_color_override("caret_color", GOLD)
	var box := _flat(PLUM, GOLD, 1, 14, 14)
	edit.add_theme_stylebox_override("normal", box)
	edit.add_theme_stylebox_override("focus", _flat(PLUM, GOLD, 2, 14, 14))


class Stamp extends Control:
	var kind := "home"
	var lit := false

	func set_lit(value: bool) -> void:
		lit = value
		queue_redraw()

	func _draw() -> void:
		var box := size
		if box.x < 2.0:
			box = Vector2(52, 52)
		var mid := box * 0.5
		var r := minf(mid.x, mid.y) - 1.0
		var accent := Color("#F5C84B")
		var cream := Color("#F4F7FF")
		var grass := Color("#2E9A4A")
		var gold := Color("#F5C84B")
		var ink := Color("#07101C")
		var navy := Color("#163A88")
		draw_circle(mid, r, Color(navy.r, navy.g, navy.b, 0.95 if lit else 0.55))
		draw_circle(mid, r * 0.86, Color(0.04, 0.10, 0.22, 0.92 if lit else 0.72))
		draw_circle(mid + Vector2(-r * 0.22, -r * 0.28), r * 0.38, Color(1, 1, 1, 0.08))
		if lit:
			var ring := clampf(r * 0.07, 2.2, 3.4)
			draw_arc(mid, r - ring * 0.45, 0.0, TAU, 64, gold, ring, true)
		match kind:
			"home":
				_house(mid, r * 0.62, cream)
			"profile":
				_face(mid, r * 0.58, cream, accent)
			"customise":
				_bowl(mid, r * 0.58, cream, accent, ink)
			"shop":
				_bag(mid, r * 0.58, cream, gold)
			"settings":
				_gear(mid, r * 0.52, cream)
				draw_circle(mid, r * 0.18, ink)
				draw_circle(mid, r * 0.08, gold)
			"green", "lawn":
				_rink(mid, r * 0.7, grass, cream, Color("#E12A32"))
			"crazy":
				_crazy_stamp(mid, r * 0.7, grass, cream, gold)
			"solo":
				_target(mid, r * 0.62, cream, navy, gold)
			"practice":
				_jack(mid, r * 0.42, cream, gold)
			"board":
				_cup(mid, r * 0.62, gold, cream)
			"crokin":
				_board(mid, r * 0.68, cream, navy, gold)
			_:
				draw_circle(mid, r * 0.28, cream)

	func _house(mid: Vector2, span: float, color: Color) -> void:
		draw_colored_polygon(PackedVector2Array([
			Vector2(mid.x, mid.y - span),
			Vector2(mid.x + span, mid.y - span * 0.18),
			Vector2(mid.x - span, mid.y - span * 0.18),
		]), color)
		draw_rect(Rect2(mid.x - span * 0.62, mid.y - span * 0.18, span * 1.24, span * 0.92), color, true)
		draw_rect(Rect2(mid.x - span * 0.14, mid.y + span * 0.08, span * 0.28, span * 0.66), Color("#1A0610"), true)

	func _face(mid: Vector2, span: float, color: Color, pink: Color) -> void:
		draw_circle(Vector2(mid.x, mid.y - span * 0.38), span * 0.42, color)
		draw_colored_polygon(PackedVector2Array([
			Vector2(mid.x, mid.y - span * 0.05),
			Vector2(mid.x + span * 0.82, mid.y + span * 0.92),
			Vector2(mid.x - span * 0.82, mid.y + span * 0.92),
		]), color)
		draw_circle(Vector2(mid.x, mid.y + span * 0.55), span * 0.16, pink)

	func _bowl(mid: Vector2, span: float, cream: Color, pink: Color, ink: Color) -> void:
		draw_circle(mid, span, cream)
		draw_circle(mid, span * 0.72, ink)
		draw_circle(mid, span * 0.28, pink)
		draw_arc(mid, span * 0.88, -0.7, 1.1, 12, Color(1, 1, 1, 0.55), 2.4, true)

	func _bag(mid: Vector2, span: float, cream: Color, gold: Color) -> void:
		draw_colored_polygon(PackedVector2Array([
			Vector2(mid.x - span * 0.72, mid.y - span * 0.12),
			Vector2(mid.x + span * 0.72, mid.y - span * 0.12),
			Vector2(mid.x + span * 0.58, mid.y + span * 0.92),
			Vector2(mid.x - span * 0.58, mid.y + span * 0.92),
		]), cream)
		draw_arc(Vector2(mid.x, mid.y - span * 0.12), span * 0.42, PI, TAU, 14, cream, 3.0, true)
		draw_circle(mid + Vector2(0, span * 0.28), span * 0.16, gold)

	func _crazy_stamp(mid: Vector2, span: float, grass: Color, cream: Color, gold: Color) -> void:
		draw_rect(Rect2(mid.x - span * 0.82, mid.y - span * 0.92, span * 1.64, span * 1.84), Color("#163C22"), true)
		draw_rect(Rect2(mid.x - span * 0.58, mid.y - span * 0.86, span * 1.16, span * 1.68), grass, true)
		draw_circle(Vector2(mid.x + span * 0.12, mid.y - span * 0.28), span * 0.22, Color("#0A1208"))
		draw_circle(Vector2(mid.x + span * 0.12, mid.y - span * 0.28), span * 0.1, Color("#07101C"))
		draw_line(Vector2(mid.x + span * 0.12, mid.y - span * 0.48), Vector2(mid.x + span * 0.12, mid.y - span * 0.92), gold, 2.0, true)
		draw_colored_polygon(PackedVector2Array([
			Vector2(mid.x + span * 0.12, mid.y - span * 0.92),
			Vector2(mid.x + span * 0.58, mid.y - span * 0.78),
			Vector2(mid.x + span * 0.12, mid.y - span * 0.64),
		]), Color("#E12A32"))
		draw_circle(Vector2(mid.x - span * 0.22, mid.y + span * 0.42), span * 0.2, cream)

	func _rink(mid: Vector2, span: float, grass: Color, cream: Color, pink: Color) -> void:
		draw_rect(Rect2(mid.x - span * 0.72, mid.y - span * 0.92, span * 1.44, span * 1.84), Color("#163C22"), true)
		draw_rect(Rect2(mid.x - span * 0.28, mid.y - span * 0.88, span * 0.56, span * 1.72), grass, true)
		draw_rect(Rect2(mid.x - span * 0.22, mid.y - span * 0.78, span * 0.44, span * 1.52), Color("#1F6B34"), true)
		draw_circle(Vector2(mid.x, mid.y - span * 0.48), span * 0.14, cream)
		draw_circle(Vector2(mid.x - span * 0.08, mid.y + span * 0.18), span * 0.24, pink)
		draw_circle(Vector2(mid.x + span * 0.16, mid.y + span * 0.42), span * 0.22, Color("#2A6AD4"))
		draw_arc(Vector2(mid.x - span * 0.08, mid.y + span * 0.18), span * 0.24, -0.6, 1.2, 10, Color(1, 1, 1, 0.45), 1.8, true)

	func _target(mid: Vector2, span: float, cream: Color, pink: Color, gold: Color) -> void:
		draw_circle(mid, span, cream)
		draw_circle(mid, span * 0.72, pink)
		draw_circle(mid, span * 0.46, cream)
		draw_circle(mid, span * 0.22, gold)

	func _jack(mid: Vector2, span: float, cream: Color, gold: Color) -> void:
		draw_circle(mid, span, cream)
		draw_circle(mid, span * 0.62, gold)
		draw_arc(mid + Vector2(-span * 0.15, -span * 0.55), span * 1.15, -0.2, 1.4, 10, Color("#FF8A3A"), 3.2, true)
		draw_arc(mid + Vector2(span * 0.2, -span * 0.7), span * 1.05, 1.8, 3.2, 10, Color("#FF5C2A"), 2.6, true)

	func _cup(mid: Vector2, span: float, gold: Color, cream: Color) -> void:
		draw_colored_polygon(PackedVector2Array([
			Vector2(mid.x - span * 0.55, mid.y - span * 0.55),
			Vector2(mid.x + span * 0.55, mid.y - span * 0.55),
			Vector2(mid.x + span * 0.28, mid.y + span * 0.22),
			Vector2(mid.x - span * 0.28, mid.y + span * 0.22),
		]), gold)
		draw_rect(Rect2(mid.x - span * 0.12, mid.y + span * 0.18, span * 0.24, span * 0.38), gold, true)
		draw_rect(Rect2(mid.x - span * 0.38, mid.y + span * 0.52, span * 0.76, span * 0.16), cream, true)
		draw_arc(Vector2(mid.x - span * 0.55, mid.y - span * 0.22), span * 0.32, PI * 0.45, PI * 1.45, 10, gold, 2.6, true)
		draw_arc(Vector2(mid.x + span * 0.55, mid.y - span * 0.22), span * 0.32, -PI * 0.45, PI * 0.55, 10, gold, 2.6, true)

	func _board(mid: Vector2, span: float, cream: Color, pink: Color, gold: Color) -> void:
		draw_circle(mid, span, Color("#7A3A18"))
		draw_circle(mid, span * 0.78, Color("#C4783A"))
		draw_circle(mid, span * 0.52, cream)
		draw_circle(mid, span * 0.28, pink)
		draw_circle(mid, span * 0.12, gold)

	func _gear(mid: Vector2, radius: float, color: Color) -> void:
		var pts := PackedVector2Array()
		for i in 16:
			var ang := float(i) * TAU / 16.0 - PI * 0.5
			var r := radius if i % 2 == 0 else radius * 0.62
			pts.append(mid + Vector2(cos(ang), sin(ang)) * r)
		draw_colored_polygon(pts, color)
