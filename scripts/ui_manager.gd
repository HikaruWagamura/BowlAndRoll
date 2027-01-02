class_name UIManager
extends CanvasLayer

const BowlScript := preload("res://scripts/bowl.gd")
const BiasChipScript := preload("res://scripts/bias_chip.gd")
const SpecialChipScript := preload("res://scripts/special_chip.gd")
const HandSwitchScript := preload("res://scripts/hand_switch.gd")
const ClubEconomy := preload("res://scripts/economy.gd")
const SpecialBowls := preload("res://scripts/specials.gd")
const HUD_FONT := preload("res://assets/fonts/Inter-Bold.ttf")
const SHOUT_FONT := preload("res://assets/fonts/Anton-Regular.ttf")
const WeatherCompassScript := preload("res://scripts/weather_compass.gd")

signal reset_requested
signal next_level_requested
signal bias_cycle_requested
signal ditch_option_requested
signal match_cycle_requested
signal hand_selected(forehand: bool)
signal bias_selected(index: int)
signal dial_pull(pull: Vector2)
signal dial_released(pull: Vector2)
signal mode_requested(mode_name: String)
signal leave_requested
signal camera_requested
signal cue_cycle_requested
signal overview_requested
## While the end is being counted the board waits for the shots to land on it.
var held_score := Vector2i(-1, -1)
signal special_picked(ident: String)
signal emoji_sent(ident: String)

var status_label: Label
var score_label: Label
var level_label: Label
var throws_label: Label
var reset_button: Button
var overview_button: Button
var next_button: Button
var ditch_button: Button
var aim_dial: Control
var power_track: Panel
var power_cap: Panel
var power_label: Label
var match_button: Button
var camera_button: Button
var camera_chase := true
var hand_bar: Panel
var hand_label: Label
var fore_button: Button
var back_button: Button
var turn_mark: Control
var bias_buttons: Array = []
var bias_rail: Control
var hand_switch: Control
var bias_team := 0
var summary: Panel
var summary_title: Label
var summary_shots: Label
var summary_detail: Label
var power_fill: TextureRect
var power_max: Label
var current_bias := 0.0
var menu_button: Button
var sound_button: Button
var sound_layer: Control
var game_sound_button: Button
var music_sound_button: Button
var game_volume_slider: HSlider
var music_volume_slider: HSlider
var cue_button: Button
var pause_layer: Control
var board: Panel
var board_you: Label
var board_score: Label
var board_them: Label
var board_race: Label
var _emoji_font: Font
var callout: Control
var callout_title: Label
var callout_detail: Label
var callout_stars: Array = []
var _star_homes: Array = []
var _callout_tween: Tween
var _power_home := Vector2(502.0, 108.0)
var _power_paint := -1.0
var _power_cap_box: StyleBoxFlat
var weather_box: Panel
var weather_compass: Control
var weather_arrow: Control
var weather_mph: Label
var weather_rain: Label
var _range_hud := false
var special_box: Control
var special_buttons: Array = []
var special_slot: Control
var special_tray: Control
var special_open := false
var emoji_box: Control
var reactions: Control


class WindArrow extends Control:
	var live := false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		pivot_offset = size * 0.5

	func set_wind(degrees: float, blowing: bool) -> void:
		live = blowing
		pivot_offset = size * 0.5
		rotation = deg_to_rad(degrees) if blowing else 0.0
		queue_redraw()

	func _draw() -> void:
		var centre := size * 0.5
		var color := Color("#F5C84B") if live else Color("#9AA4B2")
		if not live:
			draw_arc(centre, 7.0, 0.0, TAU, 24, color, 1.8, true)
			return
		# Drawn pointing up. Node rotation is the wind shove, so a
		# left push aims left — not a play-button triangle.
		draw_line(centre + Vector2(0.0, 10.0), centre + Vector2(0.0, -5.0), color, 2.8, true)
		draw_colored_polygon(PackedVector2Array([
			centre + Vector2(-7.0, -1.0),
			centre + Vector2(0.0, -12.0),
			centre + Vector2(7.0, -1.0),
		]), color)

const POWER_WIDTH := 250.0
const SkinScript := preload("res://scripts/premium/match_skin.gd")
const PauseSheet := preload("res://scripts/premium/pause_sheet.gd")
var skin
# Four bias bowls plus the fifth Special, under the power bar.
const BOWL_RAIL_Y := 410.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var scrim := ColorRect.new()
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scrim.color = Color(1, 1, 1, 1)
	var scrim_mat := ShaderMaterial.new()
	scrim_mat.shader = load("res://shaders/hud_scrim.gdshader")
	scrim.material = scrim_mat
	add_child(scrim)

	menu_button = _make_button("MENU", Vector2(8.0, 24.0), Vector2(58.0, 34.0))
	menu_button.add_theme_font_size_override("font_size", 12)
	_paint_sync(menu_button, true)
	menu_button.pressed.connect(_open_pause)

	level_label = _make_label(Vector2(16.0, 88.0), Vector2(200.0, 20.0), 12, Color(0.96, 0.99, 0.97))
	level_label.visible = false
	throws_label = _make_label(Vector2(16.0, 88.0), Vector2(200.0, 20.0), 12, Color(0.55, 0.86, 0.9))
	throws_label.visible = false

	ditch_button = _make_button("REBOUND", Vector2(280.0, 72.0), Vector2(148.0, 40.0))
	ditch_button.add_theme_font_size_override("font_size", 13)
	_paint_sync(ditch_button, false)
	ditch_button.pressed.connect(func() -> void: ditch_option_requested.emit())
	ditch_button.visible = false

	match_button = _make_button("TO 7", Vector2(12.0, 72.0), Vector2(78.0, 30.0))
	match_button.add_theme_font_size_override("font_size", 12)
	match_button.visible = false
	_paint_sync(match_button, false)
	match_button.pressed.connect(func() -> void: match_cycle_requested.emit())

	camera_button = _make_button("OVERVIEW", Vector2(348.0, 4.0), Vector2(92.0, 34.0))
	camera_button.add_theme_font_size_override("font_size", 11)
	camera_button.visible = false
	camera_button.pressed.connect(func() -> void: camera_requested.emit())
	show_camera_mode(true)
	_build_board()
	_build_weather_dial()
	_build_specials()
	_build_emojis()
	_build_summary()
	_build_callout()
	sound_button = _make_button("SOUND", Vector2(474.0, 4.0), Vector2(58.0, 34.0))
	sound_button.add_theme_font_size_override("font_size", 12)
	sound_button.z_index = 24
	_paint_sync(sound_button, true)
	sound_button.pressed.connect(_toggle_sound_sheet)

	status_label = _make_label(Vector2(16.0, 78.0), Vector2(470.0, 20.0), 13, Color(0.95, 0.99, 0.96))
	score_label = _make_label(Vector2(16.0, 98.0), Vector2(470.0, 18.0), 12, Color(0.78, 0.92, 0.86))

	_build_aim_dial()
	_build_power_meter()
	_build_bias_row()
	_build_hand_bar()
	_build_pause()
	_build_sound_sheet()

	reset_button = _make_button("RESET", Vector2(70.0, 24.0), Vector2(58.0, 34.0))
	reset_button.add_theme_font_size_override("font_size", 12)
	_paint_sync(reset_button, false)
	reset_button.pressed.connect(func() -> void: reset_requested.emit())

	overview_button = _make_button("", Vector2(132.0, 4.0), Vector2(36.0, 34.0))
	overview_button.add_theme_font_override("font", _camera_font())
	overview_button.add_theme_font_size_override("font_size", 18)
	_paint_sync(overview_button, false)
	overview_button.pressed.connect(func() -> void: overview_requested.emit())

	cue_button = _make_button("5+3", Vector2(228.0, 24.0), Vector2(100.0, 40.0))
	cue_button.add_theme_font_size_override("font_size", 13)
	_paint_sync(cue_button, false)
	cue_button.pressed.connect(func() -> void: cue_cycle_requested.emit())
	cue_button.visible = false
	show_cue_kind(0)

	next_button = _make_button("NEXT END", Vector2(150.0, 888.0), Vector2(240.0, 48.0))
	next_button.pressed.connect(func() -> void: next_level_requested.emit())
	next_button.visible = false
	skin = SkinScript.new()
	skin.name = "Skin"
	add_child(skin)
	skin.wear(self)
	_layout_hud()
	get_viewport().size_changed.connect(_layout_hud)


func set_power_ratio(power_ratio: float) -> void:
	if power_fill == null:
		return
	var ratio := clampf(power_ratio, 0.0, 1.0)
	var inset := 5.0
	var inner := 260.0
	var fill_w := 18.0
	if power_track != null:
		inner = maxf(power_track.size.y - inset * 2.0, 8.0)
		fill_w = maxf(power_track.size.x - inset * 2.0, 8.0)
	var tall := maxf(inner * ratio, 6.0)
	power_fill.size = Vector2(fill_w, tall)
	power_fill.position = Vector2(inset, inset + inner - tall)
	if absf(ratio - _power_paint) > 0.006 or ratio >= 0.90:
		_paint_power_fill(ratio)
		_power_paint = ratio
	if power_cap != null:
		power_cap.visible = true
		var heat := Color(0.36, 1.0, 0.95).lerp(Color(1.0, 0.12, 0.18), smoothstep(0.35, 1.0, ratio))
		if _power_cap_box == null:
			_power_cap_box = StyleBoxFlat.new()
			_power_cap_box.set_border_width_all(2)
			_power_cap_box.set_corner_radius_all(11)
			_power_cap_box.shadow_size = 6
			power_cap.add_theme_stylebox_override("panel", _power_cap_box)
		_power_cap_box.bg_color = heat.lerp(Color(1.0, 0.96, 0.94), 0.35)
		_power_cap_box.border_color = heat
		_power_cap_box.shadow_color = Color(heat.r, heat.g, heat.b, 0.28 if ratio > 0.12 else 0.0)
		_power_cap_box.shadow_size = 4 if ratio > 0.12 else 0
		var cap_w := minf(fill_w + 2.0, power_track.size.x - 4.0) if power_track != null else fill_w
		var cap_h := 14.0
		power_cap.size = Vector2(cap_w, cap_h)
		var cap_x := (power_track.size.x - cap_w) * 0.5 if power_track != null else 4.0
		var floor_y := (power_track.size.y - cap_h - 8.0) if power_track != null else (inner - 10.0)
		power_cap.position = Vector2(cap_x, clampf(power_fill.position.y - 4.0, 2.0, maxf(floor_y, 2.0)))
	if power_max != null:
		power_max.visible = ratio >= 0.94
		if power_max.visible:
			var pulse := 0.72 + 0.28 * sin(Time.get_ticks_msec() * 0.012)
			power_max.self_modulate = Color(1.0, 0.22, 0.28, pulse)
	if power_track != null:
		var shake := Vector2.ZERO
		if ratio >= 0.94:
			var amp := ((ratio - 0.94) / 0.06) * 1.6
			var wave := Time.get_ticks_msec() * 0.001
			shake = Vector2(sin(wave * 54.0) * amp, cos(wave * 61.0) * amp)
		power_track.position = _power_home + shake


func show_jack_prompt(end_number: int, match_label: String, score_line: String) -> void:
	show_range_camera(false)
	status_label.text = "DRAG THE JACK BACK  •  LET GO TO BOWL"
	score_label.text = "END %d  •  %s" % [end_number, match_label]
	reset_button.visible = true
	next_button.visible = false
	show_bowl_controls(false)
	hide_summary()
	set_power_ratio(0.0)


func show_match(match_label: String) -> void:
	if match_button != null:
		match_button.text = match_label
	if board_race != null:
		board_race.text = match_label


func show_live_ai(rival: String, score_line: String) -> void:
	status_label.text = "%s  •  AI TO BOWL" % rival
	score_label.text = ""
	reset_button.visible = true
	next_button.visible = false
	show_bowl_controls(false)


func show_live_wait(rival: String, score_line: String) -> void:
	status_label.text = "%s  •  TO BOWL" % rival
	score_label.text = ""
	reset_button.visible = true
	next_button.visible = false
	show_bowl_controls(false)


func show_live_clock(seconds: float, side_name: String, score_line: String, jack: bool) -> void:
	var secs := int(ceil(seconds))
	if jack:
		status_label.text = "JACK  •  %ds  •  TAKE YOUR SHOT" % secs
	else:
		status_label.text = "%s TO BOWL  •  %ds" % [side_name, secs]
	if secs <= 8:
		status_label.add_theme_color_override("font_color", Color(1.0, 0.32, 0.28))
	else:
		status_label.add_theme_color_override("font_color", Color(0.95, 0.99, 0.96))
	score_label.text = ""
	reset_button.visible = true
	next_button.visible = false


func show_ditch_mode(enabled: bool) -> void:
	ditch_button.text = "DITCH ON" if enabled else "REBOUND"


func show_cue_kind(kind: int) -> void:
	if cue_button == null:
		return
	if kind == 1:
		cue_button.text = "ARROW"
		_paint_selected(cue_button)
	else:
		cue_button.text = "5+3"
		_paint_sync(cue_button, false)


func show_overview_mode(on: bool) -> void:
	if overview_button == null:
		return
	overview_button.add_theme_font_override("font", _camera_font())
	if on:
		_paint_selected(overview_button)
	else:
		_paint_sync(overview_button, false)


func show_camera_mode(chase: bool) -> void:
	camera_chase = chase
	if camera_button == null:
		return
	camera_button.text = "FOLLOW" if chase else "OVERVIEW"
	if chase:
		_paint_selected(camera_button)
	else:
		_paint_sync(camera_button, false)


func show_range_camera(on: bool) -> void:
	_range_hud = on
	if camera_button != null:
		camera_button.visible = on
		show_camera_mode(camera_chase)
	if overview_button != null:
		overview_button.visible = not on
	if emoji_box != null and on:
		emoji_box.visible = false
	_layout_hud()


func show_place_line(jack: bool) -> void:
	if _range_hud:
		status_label.text = "DRAG BACK  •  STOP ON A COLOUR TO SCORE"
		return
	if jack:
		status_label.text = "DRAG THE JACK BACK  •  LET GO TO BOWL"
	else:
		status_label.text = "DRAG THE BOWL BACK  •  LET GO TO BOWL"


func show_your_turn(who: String, left: int) -> void:
	status_label.text = "%s  •  %d LEFT  •  DRAG BACK" % [who, left]


func show_sliding(jack: bool) -> void:
	show_place_line(jack)


func show_aiming_line(jack: bool) -> void:
	show_place_line(jack)


func show_drag(metres: float, long_green: bool) -> void:
	var reach := int(round(metres))
	if long_green:
		status_label.text = "DRAG BACK  •  ABOUT %d m" % reach
	else:
		status_label.text = "THE LINE IS YOUR DRAG  •  ABOUT %d m" % reach


func show_aim_ready(jack: bool) -> void:
	if _range_hud:
		status_label.text = "DRAG BACK  •  STOP ON A COLOUR TO SCORE"
		return
	if jack:
		status_label.text = "DRAG THE JACK BACK  •  LET GO TO BOWL"
	else:
		status_label.text = "DRAG THE BOWL BACK  •  LET GO TO BOWL"


func show_take_shot(_jack: bool = false) -> void:
	if _range_hud:
		status_label.text = "DRAG BACK  •  STOP ON A COLOUR TO SCORE"
		return
	status_label.text = "DRAG THE BOWL BACK  •  LET GO TO BOWL"


func show_jack_aim(_power_ratio: float) -> void:
	status_label.text = "LET GO TO BOWL"


func show_jack_running() -> void:
	status_label.text = "JACK RUNNING"
	score_label.text = "FOLLOWING THE JACK" if camera_chase else "DOWN THE LINE"


func show_jack_illegal(reason: String, travelled: float, detail: String) -> void:
	throws_label.text = "JACK"
	status_label.text = reason
	score_label.text = "%.1f m  •  %s" % [travelled, detail]


func show_jack_set(travelled: float, bowl_name: String, side_name: String, note: String = "") -> void:
	if note != "":
		status_label.text = note
	else:
		status_label.text = "JACK AT %.1f m" % travelled
	score_label.text = "%s TO BOWL  •  %s" % [side_name, bowl_name]
	show_bowl_controls(true)
	set_power_ratio(0.0)


func show_aiming(_power_ratio: float) -> void:
	status_label.text = "LET GO TO BOWL"


func show_drive_prompt(left: int, longest: float, best_miss: float) -> void:
	show_board_title("LONG GREEN")
	status_label.text = "DRAG BACK  •  FIND THE MARK"
	var far := "NO DRIVE YET" if longest < 1.0 else "LONGEST  %d m" % int(round(longest))
	var near := "MARK IS OUT THERE" if best_miss > 500.0 else "BEST MARK  %.1f m" % best_miss
	score_label.text = "%s  •  %s" % [far, near]
	hide_summary()
	next_button.visible = false
	show_bowl_controls(true)


func show_drive_result(travelled: float, miss: float, left: int, in_ditch: bool) -> void:
	throws_label.text = "%d LEFT" % left
	if in_ditch:
		status_label.text = "IN THE DITCH  •  %d m" % int(round(travelled))
	else:
		status_label.text = "%d m  •  %.1f m FROM THE MARK" % [int(round(travelled)), miss]
	score_label.text = "THE MARK STAYS FOR THIS ROUND"


func show_drive_done(longest: float, best_miss: float) -> void:
	_open_summary()
	summary_title.text = "THE LONG GREEN"
	summary_shots.text = "%d m" % int(round(longest))
	summary_detail.text = "LONGEST BOWL\nNEAREST MARK  %.1f m" % best_miss
	status_label.text = "ROUND COMPLETE"
	score_label.text = "TRY ANOTHER THREE"
	next_button.text = "NEW ROUND"
	next_button.visible = true
	reset_button.visible = true
	show_bowl_controls(false)


func show_crazy_prompt(hole: Dictionary, to_par: int, strokes: int) -> void:
	show_board_title("HOLE %d" % int(hole["number"]))
	status_label.text = str(hole["name"]).to_upper()
	score_label.text = "STROKE %d  •  %s" % [maxi(strokes, 1), _crazy_par_line(to_par)]
	hide_summary()
	next_button.visible = false
	show_bowl_controls(true)


func show_crazy_rest(hole: Dictionary, strokes: int, to_par: int, miss: float) -> void:
	throws_label.text = "PAR %d" % int(hole["par"])
	status_label.text = "AT REST  •  %.1f m FROM THE CUP" % miss
	score_label.text = "STROKE %d  •  %s" % [strokes, _crazy_par_line(to_par)]
	hide_summary()
	next_button.visible = false
	show_bowl_controls(true)


func show_crazy_water(hole: Dictionary, strokes: int, to_par: int) -> void:
	throws_label.text = "PAR %d" % int(hole["par"])
	status_label.text = "IN THE WATER  •  ONE STROKE PENALTY"
	score_label.text = "STROKE %d  •  %s" % [strokes, _crazy_par_line(to_par)]
	hide_summary()
	next_button.visible = false
	show_bowl_controls(true)


func show_crazy_holed(hole: Dictionary, strokes: int, to_par: int) -> void:
	_open_summary()
	summary_title.text = "HOLE %d" % int(hole["number"])
	summary_shots.text = _crazy_hole_word(strokes, int(hole["par"]))
	summary_detail.text = "%s\n%d STROKES  •  PAR %d" % [str(hole["name"]).to_upper(), strokes, int(hole["par"])]
	status_label.text = "IN THE CUP"
	score_label.text = _crazy_par_line(to_par)
	next_button.text = "NEXT HOLE" if int(hole["number"]) < 18 else "SCORECARD"
	next_button.visible = true
	reset_button.visible = true
	show_bowl_controls(false)


func show_range_prompt(left: int, gold_total: int) -> void:
	show_board_title("BOWL RANGE")
	status_label.text = "DRAG BACK  •  STOP ON A COLOUR TO SCORE"
	score_label.text = "%d POINTS  •  %d BOWLS LEFT" % [gold_total, left]
	if throws_label != null:
		throws_label.visible = true
		throws_label.text = "%d LEFT" % left
	show_range_camera(true)
	hide_summary()
	next_button.visible = false
	show_bowl_controls(true)


func show_range_result(scored: Dictionary, left: int, gold_total: int, travelled: float) -> void:
	var gold := int(scored.get("gold", 0))
	var label := str(scored.get("label", "MISS"))
	var kind := str(scored.get("kind", "miss"))
	if throws_label != null:
		throws_label.visible = true
		throws_label.text = "%d LEFT" % left
	if kind == "water":
		status_label.text = "IN THE WATER  •  0 POINTS"
	elif kind == "sand":
		status_label.text = "IN THE BUNKER  •  0 POINTS"
	elif kind == "dead":
		status_label.text = "DEAD RING  •  0 POINTS"
	elif kind == "minus":
		status_label.text = "%s  •  %d POINTS" % [label, gold]
	elif kind == "half":
		status_label.text = "%s  •  %d POINTS" % [label, gold]
	elif kind == "super":
		status_label.text = "SUPER HOLE  •  %d POINTS" % gold
	elif gold > 0:
		status_label.text = "%s  •  %d POINTS" % [label, gold]
	else:
		status_label.text = "MISS  •  %d m" % int(round(travelled))
	score_label.text = "%d POINTS  •  %d BOWLS LEFT" % [gold_total, left]


func show_range_done(gold_total: int, card: Array) -> void:
	_open_summary()
	summary_title.text = "BOWL RANGE"
	summary_shots.text = "%d POINTS" % gold_total
	var keeper = get_tree().root.get_meta("flickdisc_profile", null)
	var paid: int = int(keeper.round_gold) if keeper != null else 0
	var won := "%d GOLD WON" % paid if paid > 0 else "NO GOLD THIS TIME"
	summary_detail.text = "FIVE BOWLS ON THE LONG GREEN\n%s\n%s" % [won, _range_card_line(card)]
	status_label.text = "ROUND COMPLETE"
	score_label.text = "LAND THE ZONES  •  FIND THE SUPER HOLES"
	next_button.text = "NEW ROUND"
	next_button.visible = true
	reset_button.visible = true
	show_bowl_controls(false)


func _range_card_line(card: Array) -> String:
	var bits: PackedStringArray = PackedStringArray()
	for row in card:
		if typeof(row) == TYPE_DICTIONARY:
			bits.append("%s %d" % [str(row.get("label", "MISS")), int(row.get("gold", 0))])
		else:
			bits.append(str(row))
	return "  ·  ".join(bits)


func show_crazy_done(strokes: int, par: int, card: Array) -> void:
	_open_summary()
	summary_title.text = "CRAZY BOWLS"
	var vs := strokes - par
	summary_shots.text = _crazy_par_line(vs)
	summary_detail.text = "%d STROKES  •  PAR %d\n%s" % [strokes, par, _crazy_card_line(card)]
	status_label.text = "ROUND COMPLETE"
	score_label.text = "EIGHTEEN HOLES ON THE WIDE GREEN"
	next_button.text = "NEW ROUND"
	next_button.visible = true
	reset_button.visible = true
	show_bowl_controls(false)


func _crazy_par_line(to_par: int) -> String:
	if to_par == 0:
		return "EVEN PAR"
	if to_par > 0:
		return "+%d" % to_par
	return "%d" % to_par


func _crazy_hole_word(strokes: int, par: int) -> String:
	var d := strokes - par
	if strokes == 1:
		return "HOLE IN ONE"
	if d <= -2:
		return "EAGLE"
	if d == -1:
		return "BIRDIE"
	if d == 0:
		return "PAR"
	if d == 1:
		return "BOGEY"
	return "+%d" % d


func _crazy_card_line(card: Array) -> String:
	var bits: PackedStringArray = PackedStringArray()
	for n in mini(card.size(), 18):
		bits.append(str(int(card[n])))
	return "  ".join(bits)


func show_solo_prompt(end_number: int, end_count: int, end_name: String, blurb: String) -> void:
	show_board_title("END %d / %d" % [end_number, end_count])
	status_label.text = end_name
	score_label.text = blurb
	hide_summary()
	next_button.visible = false
	show_bowl_controls(true)


func show_solo_result(won: bool, end_name: String, miss: float, in_ditch: bool) -> void:
	_open_summary()
	summary_title.text = end_name
	if in_ditch:
		summary_shots.text = "DITCH"
		summary_detail.text = "That bowl is dead.\nDrag again."
	elif won:
		summary_shots.text = "SHOT"
		summary_detail.text = "Your bowl is closest.\n%.2f m from the jack." % miss
	else:
		summary_shots.text = "SHORT"
		summary_detail.text = "Theirs is closer.\nYou finished %.2f m off." % miss
	status_label.text = "END WON" if won else "HAVE ANOTHER GO"
	score_label.text = "ONE BOWL  •  BE THE SHOT"
	next_button.text = "Next end" if won else "Try again"
	next_button.visible = true
	reset_button.visible = true
	show_bowl_controls(false)


func show_in_motion(side_name: String, bowl_name: String, forehand: bool, score_line: String) -> void:
	status_label.text = "%s  •  %s  •  %s" % [side_name, bowl_name, "FOREHAND" if forehand else "BACKHAND"]
	score_label.text = ""
	show_bowl_controls(false)


func show_computer(side_name: String, left: int) -> void:
	status_label.text = "COMPUTER  •  %s  •  %d LEFT" % [side_name, left]
	score_label.text = ""
	show_bowl_controls(false)


func show_contact(hit_jack: bool) -> void:
	status_label.text = "JACK STRUCK" if hit_jack else "BOWLS MEET"


func show_shout(title: String, detail: String = "", tint: Color = Color(1.0, 0.86, 0.32)) -> void:
	if callout == null or callout_title == null:
		return
	callout.visible = true
	callout.modulate = Color(1, 1, 1, 1)
	callout.scale = Vector2(0.72, 0.72)
	callout_title.text = title
	callout_title.add_theme_color_override("font_color", tint)
	callout_title.add_theme_color_override("font_outline_color", Color(0.10, 0.04, 0.02, 0.92))
	if callout_detail != null:
		callout_detail.text = detail
		callout_detail.visible = detail != ""
	for i in callout_stars.size():
		var star = callout_stars[i]
		if star is Label:
			star.modulate = Color(tint.r, tint.g, tint.b, 1.0)
			star.scale = Vector2(0.35, 0.35)
			star.position = Vector2(228.0, 64.0)
	if _callout_tween != null:
		_callout_tween.kill()
	_callout_tween = create_tween()
	_callout_tween.set_parallel(true)
	_callout_tween.tween_property(callout, "scale", Vector2(1.08, 1.08), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in callout_stars.size():
		var star = callout_stars[i]
		if star is Control and i < _star_homes.size():
			var home: Vector2 = _star_homes[i]
			_callout_tween.tween_property(star, "position", home, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_callout_tween.tween_property(star, "scale", Vector2.ONE, 0.22)
	_callout_tween.set_parallel(false)
	_callout_tween.tween_property(callout, "scale", Vector2.ONE, 0.10)
	_callout_tween.tween_interval(1.15)
	_callout_tween.tween_property(callout, "modulate:a", 0.0, 0.32)
	_callout_tween.tween_callback(func() -> void: callout.visible = false)


func hide_shout() -> void:
	if _callout_tween != null:
		_callout_tween.kill()
		_callout_tween = null
	if callout != null:
		callout.visible = false
		callout.modulate = Color(1, 1, 1, 1)
		callout.scale = Vector2.ONE


func show_throw_result(disc_distance: float, closest: float, next_side: String, jack_moved: bool, in_ditch: bool, respotted: bool, spares: int, score_line: String) -> void:
	if in_ditch:
		status_label.text = "IN THE DITCH"
	else:
		status_label.text = "AT REST  •  THIS BOWL %.2f m" % disc_distance
	var note := ""
	if respotted:
		note = "  •  JACK RE-SPOTTED ON THE T  •  SPARES %d" % spares
	elif jack_moved:
		note = "  •  JACK MOVED"
	if closest < 0.0:
		score_label.text = "%s TO BOWL  •  NO BOWL ON THE GREEN%s" % [next_side, note]
	else:
		# Three facts do not fit the card. A jack that moved matters more than
		# whose turn it is, which the next card says anyway.
		if respotted:
			score_label.text = "JACK BACK ON THE T  •  CLOSEST %.2f m" % closest
		elif jack_moved:
			score_label.text = "JACK MOVED  •  CLOSEST %.2f m" % closest
		else:
			score_label.text = "%s TO BOWL  •  CLOSEST %.2f m" % [next_side, closest]


func show_end_summary(end_number: int, side_name: String, shots: int, closest: float, score_line: String, match_over: bool) -> void:
	_open_summary()
	if match_over:
		summary_title.text = "MATCH"
	else:
		summary_title.text = "END %d" % end_number
	if shots <= 0:
		summary_shots.text = "TIED END"
	elif shots == 1:
		summary_shots.text = "%s   1" % side_name
	else:
		summary_shots.text = "%s   %d" % [side_name, shots]
	var nearest := "NO BOWL ON THE GREEN"
	if closest >= 0.0:
		nearest = "CLOSEST  %.2f m" % closest
	summary_detail.text = "%s\nDRAG TO LOOK AROUND" % nearest
	throws_label.text = score_line
	next_button.text = "New match" if match_over else "Next end"
	next_button.visible = true
	reset_button.visible = true
	show_bowl_controls(false)


## The match stopped before its last end.
func show_live_over(title: String, line: String, score_line: String) -> void:
	show_overview_mode(false)
	_open_summary()
	summary_title.text = "MATCH OVER"
	summary_shots.text = title
	summary_detail.text = line
	throws_label.text = score_line
	next_button.text = "Back to the club"
	next_button.visible = true
	reset_button.visible = false
	show_bowl_controls(false)


func hide_summary() -> void:
	if summary != null:
		summary.visible = false
	_show_hud_lines(true)
	hide_shout()


func _open_summary() -> void:
	if summary != null:
		summary.visible = true
	_show_hud_lines(false)


func _show_hud_lines(on: bool) -> void:
	if status_label != null:
		status_label.visible = on
	if score_label != null:
		score_label.visible = on


func show_hand(forehand: bool, bowl_name: String) -> void:
	current_bias = -1.0 if forehand else 1.0
	if hand_switch != null and hand_switch.has_method("set_forehand"):
		hand_switch.set_forehand(forehand)
	if score_label != null and "TO BOWL" in score_label.text:
		var side := score_label.text.split(" TO BOWL")[0]
		score_label.text = "%s TO BOWL  •  %s" % [side, bowl_name]


var _bias_shown := 0


func show_bias(index: int, team: int = -1) -> void:
	if team >= 0:
		bias_team = team % 2
	for i in bias_buttons.size():
		var chip = bias_buttons[i]
		if chip.has_method("set_chip"):
			chip.set_chip(i, bias_team, skin.photo_of(bias_team, i) if skin != null else null, i == index)
	_bias_shown = index
	if hand_switch != null and skin != null:
		hand_switch.wear(skin.photo_of(bias_team, index))


func blocks_shot_at(screen: Vector2) -> bool:
	if skin != null and skin.covers(screen):
		return true
	if reactions != null and reactions.covers(screen):
		return true
	if _rect_hits(hand_switch, screen, 10.0):
		return true
	if bias_rail != null and bias_rail.visible:
		for chip in bias_buttons:
			if _rect_hits(chip, screen, 6.0):
				return true
	if special_slot != null and special_slot.visible and _rect_hits(special_slot, screen, 6.0):
		return true
	if special_tray != null and special_tray.visible:
		for chip in special_buttons:
			if _rect_hits(chip, screen, 4.0):
				return true
	if emoji_box != null and emoji_box.visible and _rect_hits(emoji_box, screen, 4.0):
		return true
	for node in [menu_button, reset_button, overview_button, ditch_button, match_button, camera_button, cue_button, next_button, sound_button]:
		if _rect_hits(node, screen, 4.0):
			return true
	if pause_layer != null and pause_layer.visible:
		return true
	if sound_layer != null and sound_layer.visible:
		return true
	if summary != null and summary.visible and _rect_hits(summary, screen, 0.0):
		return true
	return false


func _rect_hits(node: Control, screen: Vector2, grow: float) -> bool:
	return node != null and node.visible and node.get_global_rect().grow(grow).has_point(screen)


func show_bowl_controls(enabled: bool) -> void:
	if bias_rail != null:
		bias_rail.visible = enabled
	if not enabled:
		special_open = false
		if special_slot != null:
			special_slot.visible = false
		if special_tray != null:
			special_tray.visible = false
		if special_box != null:
			special_box.visible = false
	if emoji_box != null:
		# Mid-game quips stay off. They sat on the green in AI
		# matches and covered the running bowl.
		emoji_box.visible = false
	if hand_switch != null:
		hand_switch.visible = enabled
	if fore_button != null:
		fore_button.visible = false
	for chip in bias_buttons:
		chip.visible = enabled
	if not enabled:
		lock_shot_hud(false)


func lock_shot_hud(locked: bool) -> void:
	if skin != null:
		skin.pulling = locked
	var filt := Control.MOUSE_FILTER_IGNORE if locked else Control.MOUSE_FILTER_STOP
	for chip in bias_buttons:
		if chip is Control:
			chip.mouse_filter = filt
	if hand_switch is Control:
		hand_switch.mouse_filter = filt
		for child in hand_switch.get_children():
			if child is BaseButton:
				child.mouse_filter = filt


func _hand_name() -> String:
	return "FOREHAND" if current_bias < 0.0 else "BACKHAND"


func _build_power_meter() -> void:
	power_track = Panel.new()
	power_track.position = Vector2(502.0, 108.0)
	power_track.size = Vector2(28.0, 280.0)
	power_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	power_track.clip_contents = true
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.07, 0.10, 0.20, 0.92)
	track.border_color = Color("#5CFFF2")
	track.set_border_width_all(2)
	track.set_corner_radius_all(14)
	track.shadow_color = Color(0.36, 1.0, 0.95, 0.22)
	track.shadow_size = 6
	power_track.add_theme_stylebox_override("panel", track)
	add_child(power_track)
	power_fill = TextureRect.new()
	power_fill.position = Vector2(5.0, 5.0)
	power_fill.size = Vector2(18.0, 6.0)
	power_fill.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	power_fill.stretch_mode = TextureRect.STRETCH_SCALE
	power_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	power_track.add_child(power_fill)
	_paint_power_fill(0.0)
	for tick in 5:
		var mark := ColorRect.new()
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.color = Color(1.0, 1.0, 1.0, 0.16)
		mark.size = Vector2(10.0, 2.0)
		mark.position = Vector2(9.0, 18.0 + float(tick) * 50.0)
		power_track.add_child(mark)
	power_cap = Panel.new()
	power_cap.size = Vector2(20.0, 18.0)
	power_cap.position = Vector2(4.0, 248.0)
	power_cap.visible = true
	power_cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cap := StyleBoxFlat.new()
	cap.bg_color = Color(0.85, 1.0, 1.0)
	cap.border_color = Color(0.36, 1.0, 0.95)
	cap.set_border_width_all(2)
	cap.set_corner_radius_all(11)
	power_cap.add_theme_stylebox_override("panel", cap)
	power_track.add_child(power_cap)
	power_label = Label.new()
	power_label.text = ""
	power_label.visible = false
	power_label.position = Vector2(478.0, 392.0)
	power_label.size = Vector2(56.0, 16.0)
	power_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	power_label.add_theme_font_override("font", HUD_FONT)
	power_label.add_theme_font_size_override("font_size", 10)
	power_label.add_theme_color_override("font_color", Color(0.55, 0.86, 0.9))
	power_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(power_label)
	power_max = Label.new()
	power_max.text = "MAX"
	power_max.position = Vector2(-2.0, 4.0)
	power_max.size = Vector2(32.0, 16.0)
	power_max.visible = false
	power_max.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	power_max.add_theme_font_override("font", HUD_FONT)
	power_max.add_theme_font_size_override("font_size", 11)
	power_max.add_theme_color_override("font_color", Color(1.0, 0.22, 0.32))
	power_max.add_theme_color_override("font_outline_color", Color(0.18, 0.02, 0.06, 0.85))
	power_max.add_theme_constant_override("outline_size", 4)
	power_max.mouse_filter = Control.MOUSE_FILTER_IGNORE
	power_track.add_child(power_max)


func _paint_power_fill(ratio: float) -> void:
	if power_fill == null:
		return
	var gradient := Gradient.new()
	var cyan := Color("#2CB6F5")
	var violet := Color("#5BE08C").lerp(Color("#FFE27A"), smoothstep(0.45, 0.85, ratio))
	var red := Color(1.0, 0.32, 0.26)
	gradient.set_color(0, cyan)
	if ratio < 0.45:
		gradient.set_color(gradient.get_point_count() - 1, cyan.lerp(violet, clampf(ratio / 0.45, 0.0, 1.0)))
	else:
		gradient.add_point(0.42, violet)
		gradient.set_color(gradient.get_point_count() - 1, violet.lerp(red, clampf((ratio - 0.45) / 0.55, 0.0, 1.0)))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 16
	texture.height = 256
	texture.fill_from = Vector2(0.5, 1.0)
	texture.fill_to = Vector2(0.5, 0.0)
	power_fill.texture = texture


func _safe_pad() -> Vector2:
	# Use the phone. Keep about 15px at the rim unless a system bar is actually showing.
	var min_top := 15.0
	var min_bottom := 15.0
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
	return Vector2(top, bottom)


func _layout_hud() -> void:
	var pad := _safe_pad()
	var top := pad.x
	var bottom := pad.y
	_layout_top_bar(top)
	if cue_button != null:
		cue_button.visible = false
		cue_button.position = Vector2(228.0, 4.0 + top)
	if level_label != null:
		level_label.visible = false
	if throws_label != null:
		throws_label.visible = false
	if match_button != null:
		match_button.visible = false
		match_button.position = Vector2(12.0, 54.0 + top)
	if ditch_button != null:
		ditch_button.visible = false
		ditch_button.position = Vector2(172.0, 46.0 + top)
	if status_label != null:
		status_label.position = Vector2(16.0, 78.0 + top)
		status_label.size = Vector2(470.0, 20.0)
	if score_label != null:
		score_label.position = Vector2(16.0, 98.0 + top)
		score_label.size = Vector2(470.0, 18.0)
	if power_track != null:
		_power_home = Vector2(502.0, 88.0 + top)
		power_track.position = _power_home
	if bias_rail != null:
		bias_rail.position = Vector2(468.0, BOWL_RAIL_Y + top)
		bias_rail.size = Vector2(68.0, 292.0)
	_place_specials(top)
	if emoji_box != null:
		emoji_box.position = Vector2(12.0, 786.0 + top)
	var tall := 960.0
	if is_inside_tree():
		tall = get_viewport().get_visible_rect().size.y
	if hand_switch != null:
		hand_switch.position = Vector2(446.0, tall - 108.0 - bottom)
		hand_switch.size = Vector2(86.0, 92.0)
	if next_button != null:
		next_button.set_anchor(SIDE_LEFT, 0.5)
		next_button.set_anchor(SIDE_RIGHT, 0.5)
		next_button.set_anchor(SIDE_TOP, 1.0)
		next_button.set_anchor(SIDE_BOTTOM, 1.0)
		next_button.offset_left = -120.0
		next_button.offset_right = 120.0
		next_button.offset_top = -72.0 - bottom
		next_button.offset_bottom = -24.0 - bottom
	if callout != null:
		callout.position = Vector2(28.0, 188.0 + top)
		callout.size = Vector2(484.0, 168.0)
		callout.pivot_offset = Vector2(242.0, 84.0)
	if summary != null:
		summary.position = Vector2(32.0, 92.0 + top)
		summary.size = Vector2(476.0, 198.0)
		if summary_title != null:
			summary_title.position = Vector2(18.0, 12.0)
			summary_title.size = Vector2(440.0, 28.0)
		if summary_shots != null:
			summary_shots.position = Vector2(18.0, 42.0)
			summary_shots.size = Vector2(440.0, 72.0)
		if summary_detail != null:
			summary_detail.position = Vector2(18.0, 122.0)
			summary_detail.size = Vector2(440.0, 62.0)
	if skin != null and not _range_hud:
		skin.lay(top, bottom, tall)


func _build_aim_dial() -> void:
	var dial := preload("res://scripts/aim_dial.gd").new()
	dial.name = "AimDial"
	dial.position = Vector2(412.0, 600.0)
	dial.size = Vector2(118.0, 118.0)
	add_child(dial)
	aim_dial = dial
	dial.visible = false
	dial.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _build_bias_row() -> void:
	bias_rail = Control.new()
	bias_rail.position = Vector2(468.0, 360.0)
	bias_rail.size = Vector2(68.0, 364.0)
	bias_rail.visible = false
	bias_rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bias_rail)
	for i in 4:
		var chip := BiasChipScript.new()
		chip.position = Vector2(2.0, float(i) * 72.0)
		chip.size = Vector2(64.0, 70.0)
		chip.visible = false
		chip.picked.connect(_emit_bias)
		bias_rail.add_child(chip)
		bias_buttons.append(chip)
	show_bias(0, 0)


func _build_specials() -> void:
	special_box = Control.new()
	special_box.visible = false
	special_box.z_index = 18
	special_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(special_box)
	special_slot = SpecialChipScript.new()
	special_slot.position = Vector2(0.0, 0.0)
	special_slot.size = Vector2(64.0, 70.0)
	special_slot.picked.connect(_on_special_slot)
	special_box.add_child(special_slot)
	special_tray = Control.new()
	special_tray.visible = false
	special_tray.mouse_filter = Control.MOUSE_FILTER_IGNORE
	special_box.add_child(special_tray)
	for ident in SpecialBowls.ids():
		var chip := SpecialChipScript.new()
		chip.size = Vector2(56.0, 62.0)
		chip.set_meta("special", ident)
		chip.picked.connect(_on_tray_special)
		special_tray.add_child(chip)
		special_buttons.append(chip)
	_place_specials(0.0)


func _place_specials(top: float) -> void:
	if special_box == null:
		return
	var rail_x := 468.0
	var rail_y := BOWL_RAIL_Y + top
	# Fifth bowl sits under STD / WIDE / EXTRA / MAX.
	special_box.position = Vector2(rail_x, rail_y + 288.0)
	special_box.size = Vector2(68.0, 210.0)
	if special_slot != null:
		special_slot.position = Vector2(2.0, 0.0)
		special_slot.size = Vector2(64.0, 70.0)
	if special_tray == null:
		return
	# Graphic picker tucks under the fifth bowl, still on the right.
	special_tray.position = Vector2(-116.0, 72.0)
	special_tray.size = Vector2(184.0, 132.0)
	var col := 0
	var row := 0
	for chip in special_buttons:
		if chip == null or not chip.visible:
			continue
		chip.position = Vector2(float(col) * 60.0, float(row) * 64.0)
		chip.size = Vector2(56.0, 62.0)
		col += 1
		if col >= 3:
			col = 0
			row += 1


func _on_special_slot(_ident: String) -> void:
	if special_slot == null or not special_slot.visible:
		return
	if int(special_slot.get("count")) <= 0:
		special_open = false
		if special_tray != null:
			special_tray.visible = false
		return
	special_open = not special_open
	if special_tray != null:
		special_tray.visible = special_open
	_place_specials(_hud_top())


func _on_tray_special(ident: String) -> void:
	special_open = false
	if special_tray != null:
		special_tray.visible = false
	special_picked.emit(ident)


func _hud_top() -> float:
	return _safe_pad().x


func show_specials(counts: Dictionary, selected: String, used: bool, enabled: bool) -> void:
	if special_box == null or special_slot == null:
		return
	var owned: Array = []
	var held := 0
	for ident in SpecialBowls.ids():
		var n := int(counts.get(ident, 0))
		held += n
		if n > 0:
			owned.append(ident)
	special_box.visible = enabled
	special_slot.visible = enabled
	if not enabled:
		special_open = false
		if special_tray != null:
			special_tray.visible = false
		return
	if used or held <= 0:
		special_open = false
	# Fifth slot is always Special. Grey until you own one.
	special_slot.set_special("special", held, selected != "" and not used and held > 0)
	special_slot.modulate = Color(1, 1, 1, 0.42) if used or held <= 0 else Color.WHITE
	if special_tray != null:
		special_tray.visible = special_open and not used and held > 0
	for chip in special_buttons:
		var ident := str(chip.get_meta("special", ""))
		var n := int(counts.get(ident, 0))
		chip.visible = n > 0
		if n > 0:
			chip.set_special(ident, n, ident == selected and not used)
			chip.modulate = Color(1, 1, 1, 0.42) if used else Color.WHITE
			if skin != null:
				chip.wear(skin.photo_special(ident))
	_place_specials(_hud_top())


func _build_emojis() -> void:
	emoji_box = HBoxContainer.new()
	emoji_box.position = Vector2(12.0, 786.0)
	emoji_box.size = Vector2(360.0, 36.0)
	emoji_box.add_theme_constant_override("separation", 6)
	emoji_box.visible = false
	emoji_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	emoji_box.z_index = 16
	add_child(emoji_box)


func show_emojis(_on: bool) -> void:
	if emoji_box != null:
		emoji_box.visible = false


func _layout_top_bar(top: float) -> void:
	var y := 4.0 + top
	if _range_hud:
		var edge := 10.0
		var gap := 8.0
		var slot := (540.0 - edge * 2.0 - gap * 4.0) / 5.0
		var h := 34.0
		_place_top_chip(menu_button, edge, y, slot, h, 11)
		_place_top_chip(reset_button, edge + slot + gap, y, slot, h, 11)
		if board != null:
			board.position = Vector2(edge + (slot + gap) * 2.0, y)
			board.size = Vector2(slot, h)
			if board_you != null:
				board_you.visible = false
			if board_them != null:
				board_them.visible = false
			if board_race != null:
				board_race.visible = false
			if board_score != null:
				board_score.visible = true
				board_score.position = Vector2(4.0, 0.0)
				board_score.size = Vector2(slot - 8.0, h)
				board_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				board_score.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				board_score.add_theme_font_override("font", HUD_FONT)
				board_score.add_theme_font_size_override("font_size", 11)
		_place_top_chip(camera_button, edge + (slot + gap) * 3.0, y, slot, h, 10)
		if camera_button != null:
			camera_button.visible = true
		_place_top_chip(sound_button, edge + (slot + gap) * 4.0, y, slot, h, 11)
		if overview_button != null:
			overview_button.visible = false
		if weather_box != null:
			weather_box.visible = false
		return
	# Match HUD: MENU / RESET / camera on the left, compass / SOUND on the
	# right, Hikaru vs Marlow in the leftover centre of the 540-wide bar.
	var hud_w := 540.0
	var match_edge := 8.0
	var match_gap := 4.0
	var chip_w := 58.0
	var chip_h := 34.0
	var cam_w := 36.0
	var compass_w := 48.0
	if menu_button != null:
		menu_button.position = Vector2(match_edge, y)
		menu_button.size = Vector2(chip_w, chip_h)
		menu_button.add_theme_font_size_override("font_size", 12)
	if reset_button != null:
		reset_button.position = Vector2(match_edge + chip_w + match_gap, y)
		reset_button.size = Vector2(chip_w, chip_h)
		reset_button.add_theme_font_size_override("font_size", 12)
	if overview_button != null:
		overview_button.visible = true
		overview_button.position = Vector2(match_edge + (chip_w + match_gap) * 2.0, y)
		overview_button.size = Vector2(cam_w, chip_h)
	if camera_button != null:
		camera_button.visible = false
	if board != null:
		var board_w := 200.0
		var board_x := (hud_w - board_w) * 0.5
		board.position = Vector2(board_x, 2.0 + top)
		board.size = Vector2(board_w, 48.0)
		if board_you != null:
			board_you.visible = true
		if board_them != null:
			board_them.visible = true
		if board_race != null:
			board_race.visible = true
		if board_you != null:
			board_you.position = Vector2(6.0, 2.0)
			board_you.size = Vector2(56.0, 28.0)
		if board_them != null:
			board_them.position = Vector2(138.0, 2.0)
			board_them.size = Vector2(56.0, 28.0)
		if board_race != null:
			board_race.position = Vector2(6.0, 30.0)
			board_race.size = Vector2(188.0, 16.0)
		if board_score != null:
			board_score.visible = true
			board_score.position = Vector2(62.0, 0.0)
			board_score.size = Vector2(76.0, 32.0)
	if sound_button != null:
		sound_button.position = Vector2(hud_w - match_edge - chip_w, y)
		sound_button.size = Vector2(chip_w, chip_h)
		sound_button.add_theme_font_size_override("font_size", 12)
	if weather_box != null:
		weather_box.visible = true
		var board_right := 370.0
		if board != null:
			board_right = board.position.x + board.size.x
		var sound_left := hud_w - match_edge - chip_w
		var compass_x := board_right + (sound_left - board_right - compass_w) * 0.5
		weather_box.position = Vector2(compass_x, 2.0 + top)
		weather_box.size = Vector2(compass_w, compass_w)
		if weather_compass != null:
			weather_compass.position = Vector2.ZERO
			weather_compass.size = Vector2(compass_w, compass_w)


func _place_top_chip(button: Button, x: float, y: float, w: float, h: float, font_size: int) -> void:
	if button == null:
		return
	button.position = Vector2(x, y)
	button.size = Vector2(w, h)
	button.add_theme_font_size_override("font_size", font_size)


func _emit_bias(index: int) -> void:
	bias_selected.emit(index)


func _build_hand_bar() -> void:
	hand_switch = HandSwitchScript.new()
	hand_switch.position = Vector2(446.0, 852.0)
	hand_switch.size = Vector2(86.0, 92.0)
	hand_switch.visible = false
	hand_switch.z_index = 12
	hand_switch.chosen.connect(func(fore: bool) -> void: hand_selected.emit(fore))
	add_child(hand_switch)
	fore_button = _make_button("FORE", Vector2(448.0, 900.0), Vector2(76.0, 40.0))
	fore_button.visible = false
	fore_button.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _style_arrow(button: Button, selected: bool) -> void:
	if button == null:
		return
	var fill := Color("#f3bd56") if selected else Color("#123849")
	var border := Color("#ffe9a4") if selected else Color("#397d88")
	var font := Color("#1a1408") if selected else Color("#e9fbff")
	button.add_theme_stylebox_override("normal", _button_style(fill, border))
	button.add_theme_color_override("font_color", font)


func _build_pause() -> void:
	pause_layer = Control.new()
	pause_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_layer.visible = false
	pause_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	pause_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	pause_layer.z_index = 40
	add_child(pause_layer)
	PauseSheet.fill(pause_layer, [
		["Carry on", "gold", _resume_game],
		["Start again", "navy", func() -> void:
			_resume_game()
			reset_requested.emit()],
		["Sound", "navy", func() -> void:
			_resume_game()
			_toggle_sound_sheet()],
		["Leave the match", "navy", _leave_to_hub],
	])


func _open_pause() -> void:
	if pause_layer != null and pause_layer.visible:
		_resume_game()
		return
	if pause_layer != null:
		pause_layer.visible = true
	get_tree().paused = true


func _resume_game() -> void:
	if pause_layer != null:
		pause_layer.visible = false
	get_tree().paused = false


func _leave_to_hub() -> void:
	_resume_game()
	leave_requested.emit()


func _camera_font() -> Font:
	if _emoji_font != null:
		return _emoji_font
	var emoji := SystemFont.new()
	emoji.font_names = PackedStringArray([
		"Noto Color Emoji",
		"Apple Color Emoji",
		"Segoe UI Emoji",
		"Noto Sans Symbols2",
		"DejaVu Sans",
	])
	_emoji_font = emoji
	return _emoji_font


func _build_board() -> void:
	board = Panel.new()
	board.position = Vector2(170.0, 2.0)
	board.size = Vector2(200.0, 48.0)
	board.mouse_filter = Control.MOUSE_FILTER_STOP
	board.z_index = 22
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.07, 0.10, 0.20, 0.94)
	box.border_color = Color("#F5C84B")
	box.set_border_width_all(2)
	box.set_corner_radius_all(16)
	box.shadow_color = Color(0.96, 0.74, 0.22, 0.42)
	box.shadow_size = 10
	board.add_theme_stylebox_override("panel", box)
	board.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			match_cycle_requested.emit()
	)
	add_child(board)
	board_you = _board_label(Vector2(6.0, 2.0), Vector2(56.0, 28.0), 13, Color("#F5C84B"))
	board_you.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	board_you.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	board_score = _board_label(Vector2(62.0, 0.0), Vector2(76.0, 32.0), 22, Color("#FFF6E8"))
	board_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	board_score.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	board_score.add_theme_font_override("font", SHOUT_FONT)
	board_score.add_theme_color_override("font_outline_color", Color(0.10, 0.04, 0.02, 0.88))
	board_score.add_theme_constant_override("outline_size", 4)
	board_them = _board_label(Vector2(138.0, 2.0), Vector2(56.0, 28.0), 13, Color("#9BE7FF"))
	board_them.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	board_them.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	board_race = _board_label(Vector2(6.0, 30.0), Vector2(188.0, 16.0), 9, Color("#F5C84B"))
	board_race.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	board_race.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	board_race.text = "4 ENDS"
	show_board("You", 0, "AI", 0)


func _board_label(pos: Vector2, box: Vector2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.position = pos
	label.size = box
	label.add_theme_font_override("font", HUD_FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.08, 0.04, 0.12, 0.8))
	label.add_theme_constant_override("outline_size", 3)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.clip_text = true
	board.add_child(label)
	return label


func _build_weather_dial() -> void:
	weather_box = Panel.new()
	weather_box.position = Vector2(398.0, 2.0)
	weather_box.size = Vector2(48.0, 48.0)
	weather_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	weather_box.z_index = 22
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0, 0, 0, 0)
	box.border_color = Color(0, 0, 0, 0)
	box.set_border_width_all(0)
	weather_box.add_theme_stylebox_override("panel", box)
	add_child(weather_box)
	weather_compass = WeatherCompassScript.new()
	weather_compass.position = Vector2(0.0, 0.0)
	weather_compass.size = Vector2(48.0, 48.0)
	weather_compass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	weather_box.add_child(weather_compass)
	weather_arrow = weather_compass
	weather_mph = Label.new()
	weather_mph.text = "STILL"
	weather_mph.visible = false
	weather_mph.position = Vector2(0.0, 0.0)
	weather_mph.size = Vector2(48.0, 16.0)
	weather_mph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	weather_mph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	weather_mph.add_theme_font_override("font", HUD_FONT)
	weather_mph.add_theme_font_size_override("font_size", 9)
	weather_mph.add_theme_color_override("font_color", Color("#FFF6E8"))
	weather_mph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	weather_box.add_child(weather_mph)
	weather_rain = Label.new()
	weather_rain.text = "CLEAR"
	weather_rain.visible = false
	weather_rain.position = Vector2(100.0, 0.0)
	weather_rain.size = Vector2(140.0, 30.0)
	weather_rain.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	weather_rain.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	weather_rain.add_theme_font_override("font", HUD_FONT)
	weather_rain.add_theme_font_size_override("font_size", 11)
	weather_rain.add_theme_color_override("font_color", Color("#9BE7FF"))
	weather_rain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	weather_box.add_child(weather_rain)


func show_weather(weather) -> void:
	if weather_box == null:
		return
	if weather == null:
		weather_box.visible = false
		return
	weather_box.visible = true
	var mph := float(weather.live_mph())
	var heading := float(weather.compass())
	var rain := int(weather.rain)
	weather_mph.text = "STILL" if mph < 0.4 else ("%d" % int(round(mph)))
	weather_rain.text = str(weather.hud_right()) if weather.has_method("hud_right") else str(weather.rain_name())
	if weather_compass != null and weather_compass.has_method("set_weather"):
		weather_compass.set_weather({"wind": mph, "compass": heading, "rain": rain})


func show_board(you_name: String, you_score: int, them_name: String, them_score: int) -> void:
	if board == null:
		return
	board.visible = true
	if board_you != null:
		board_you.text = _clip_name(you_name)
	if board_them != null:
		board_them.text = _clip_name(them_name)
	if board_score != null:
		if held_score.x >= 0:
			you_score = held_score.x
			them_score = held_score.y
		board_score.text = "%d – %d" % [you_score, them_score]
		if skin != null:
			skin.score()
	if board_race != null:
		board_race.visible = true


func show_board_title(title: String) -> void:
	if board == null:
		return
	board.visible = true
	if board_you != null:
		board_you.text = ""
	if board_them != null:
		board_them.text = ""
	if board_score != null:
		board_score.position = Vector2(8.0, 4.0)
		board_score.size = Vector2(200.0, 40.0)
		board_score.text = title
		board_score.add_theme_font_override("font", HUD_FONT)
		board_score.add_theme_font_size_override("font_size", 19)
		board_score.material = null
		if not _range_hud:
			board_score.position = Vector2(10.0, 0.0)
			board_score.size = Vector2(board.size.x - 20.0, board.size.y)
	if board_race != null:
		board_race.text = ""
		board_race.visible = false


func _clip_name(value: String) -> String:
	var name := value.strip_edges()
	if name == "":
		return "You"
	if name.length() <= 8:
		return name
	return name.substr(0, 8)


func _build_sound_sheet() -> void:
	sound_layer = Control.new()
	sound_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	sound_layer.visible = false
	sound_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	sound_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	sound_layer.z_index = 42
	add_child(sound_layer)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.04, 0.06, 0.10, 0.72)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			_close_sound_sheet()
	)
	sound_layer.add_child(dim)
	var card := Panel.new()
	card.position = Vector2(36.0, 210.0)
	card.size = Vector2(468.0, 420.0)
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.08, 0.12, 0.22, 0.97)
	box.border_color = Color("#F5C84B")
	box.set_border_width_all(2)
	box.set_corner_radius_all(22)
	box.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	box.shadow_size = 18
	card.add_theme_stylebox_override("panel", box)
	sound_layer.add_child(card)
	var title := Label.new()
	title.text = "SOUND"
	title.position = Vector2(24.0, 18.0)
	title.size = Vector2(420.0, 36.0)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", HUD_FONT)
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color("#F4F7FF"))
	card.add_child(title)
	game_sound_button = _pause_button("GAME SOUNDS ON", Vector2(28.0, 68.0), Vector2(412.0, 52.0), true)
	game_sound_button.pressed.connect(_toggle_game_sound)
	card.add_child(game_sound_button)
	game_volume_slider = _mix_slider(Vector2(28.0, 132.0), Vector2(412.0, 28.0), _on_game_volume)
	card.add_child(game_volume_slider)
	music_sound_button = _pause_button("MUSIC ON", Vector2(28.0, 180.0), Vector2(412.0, 52.0), false)
	music_sound_button.pressed.connect(_toggle_music_sound)
	card.add_child(music_sound_button)
	music_volume_slider = _mix_slider(Vector2(28.0, 244.0), Vector2(412.0, 28.0), _on_music_volume)
	card.add_child(music_volume_slider)
	var done := _pause_button("DONE", Vector2(28.0, 300.0), Vector2(412.0, 56.0), true)
	done.pressed.connect(_close_sound_sheet)
	card.add_child(done)
	_sync_sound_sheet()


func _mix_slider(pos: Vector2, box: Vector2, on_change: Callable) -> HSlider:
	var slider := HSlider.new()
	slider.position = pos
	slider.size = box
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.01
	slider.value_changed.connect(on_change)
	return slider


func _toggle_sound_sheet() -> void:
	if sound_layer == null:
		return
	if sound_layer.visible:
		_close_sound_sheet()
		return
	_sync_sound_sheet()
	sound_layer.visible = true


func _close_sound_sheet() -> void:
	if sound_layer != null:
		sound_layer.visible = false


func _profile():
	if not is_inside_tree():
		return null
	var tree_root := get_tree().root
	if tree_root.has_meta("flickdisc_profile"):
		return tree_root.get_meta("flickdisc_profile")
	return null


func _sync_sound_sheet() -> void:
	var profile = _profile()
	var game_on := true
	var music_on := true
	var game_vol := 1.0
	var music_vol := 0.22
	if profile != null:
		game_on = bool(profile.get("sound"))
		music_on = bool(profile.get("music"))
		game_vol = float(profile.get("game_volume"))
		music_vol = float(profile.get("music_volume"))
	if game_sound_button != null:
		game_sound_button.text = "GAME SOUNDS ON" if game_on else "GAME SOUNDS OFF"
		_paint_sync(game_sound_button, game_on)
	if music_sound_button != null:
		music_sound_button.text = "MUSIC ON" if music_on else "MUSIC OFF"
		_paint_sync(music_sound_button, music_on)
	if game_volume_slider != null:
		game_volume_slider.value = game_vol
	if music_volume_slider != null:
		music_volume_slider.value = music_vol


func _toggle_game_sound() -> void:
	var profile = _profile()
	if profile == null:
		return
	profile.set("sound", not bool(profile.get("sound")))
	profile.save_profile()
	Feel.push_mix(get_tree(), profile)
	_sync_sound_sheet()


func _toggle_music_sound() -> void:
	var profile = _profile()
	if profile == null:
		return
	profile.set("music", not bool(profile.get("music")))
	profile.save_profile()
	Feel.push_mix(get_tree(), profile)
	_sync_sound_sheet()


func _on_game_volume(value: float) -> void:
	var profile = _profile()
	if profile == null:
		return
	profile.set("game_volume", clampf(value, 0.0, 1.0))
	profile.save_profile()
	Feel.push_mix(get_tree(), profile)


func _on_music_volume(value: float) -> void:
	var profile = _profile()
	if profile == null:
		return
	profile.set("music_volume", clampf(value, 0.0, 1.0))
	profile.save_profile()
	Feel.push_mix(get_tree(), profile)


func _pause_button(caption: String, pos: Vector2, box: Vector2, hot: bool) -> Button:
	var button := Button.new()
	button.text = caption
	button.position = pos
	button.size = box
	button.add_theme_font_override("font", HUD_FONT)
	button.add_theme_font_size_override("font_size", 20)
	button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	_paint_sync(button, hot)
	return button


func _build_callout() -> void:
	callout = Control.new()
	callout.position = Vector2(28.0, 188.0)
	callout.size = Vector2(484.0, 168.0)
	callout.pivot_offset = Vector2(242.0, 84.0)
	callout.visible = false
	callout.z_index = 28
	callout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(callout)
	var glow := Panel.new()
	glow.position = Vector2(42.0, 28.0)
	glow.size = Vector2(400.0, 112.0)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var glow_style := StyleBoxFlat.new()
	glow_style.bg_color = Color(0.10, 0.08, 0.03, 0.9)
	glow_style.border_color = Color(1.0, 0.9, 0.42, 1.0)
	glow_style.set_border_width_all(3)
	glow_style.set_corner_radius_all(22)
	glow_style.shadow_color = Color(1.0, 0.78, 0.2, 0.62)
	glow_style.shadow_size = 20
	glow.add_theme_stylebox_override("panel", glow_style)
	callout.add_child(glow)
	callout_title = Label.new()
	callout_title.position = Vector2(24.0, 34.0)
	callout_title.size = Vector2(436.0, 64.0)
	callout_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	callout_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	callout_title.add_theme_font_override("font", SHOUT_FONT)
	callout_title.add_theme_font_size_override("font_size", 40)
	callout_title.add_theme_color_override("font_color", Color(1.0, 0.9, 0.38))
	callout_title.add_theme_color_override("font_outline_color", Color(0.12, 0.05, 0.02, 0.92))
	callout_title.add_theme_constant_override("outline_size", 10)
	callout_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	callout.add_child(callout_title)
	callout_detail = Label.new()
	callout_detail.position = Vector2(24.0, 96.0)
	callout_detail.size = Vector2(436.0, 28.0)
	callout_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	callout_detail.add_theme_font_override("font", HUD_FONT)
	callout_detail.add_theme_font_size_override("font_size", 15)
	callout_detail.add_theme_color_override("font_color", Color(1.0, 0.96, 0.82, 0.95))
	callout_detail.add_theme_color_override("font_outline_color", Color(0.08, 0.04, 0.02, 0.8))
	callout_detail.add_theme_constant_override("outline_size", 4)
	callout_detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	callout.add_child(callout_detail)
	var spots := [
		Vector2(36.0, 18.0), Vector2(448.0, 22.0), Vector2(58.0, 132.0),
		Vector2(430.0, 128.0), Vector2(242.0, 8.0), Vector2(16.0, 78.0), Vector2(468.0, 76.0)
	]
	for at in spots:
		var star := Label.new()
		star.text = "✦"
		star.position = at
		star.size = Vector2(28.0, 28.0)
		star.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		star.add_theme_font_override("font", HUD_FONT)
		star.add_theme_font_size_override("font_size", 18)
		star.add_theme_color_override("font_color", Color(1.0, 0.88, 0.38))
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		callout.add_child(star)
		callout_stars.append(star)
		_star_homes.append(at)


func _build_summary() -> void:
	summary = Panel.new()
	summary.position = Vector2(32.0, 108.0)
	summary.size = Vector2(476.0, 198.0)
	summary.visible = false
	summary.z_index = 24
	summary.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.09, 0.14, 0.98)
	style.border_color = Color(1.0, 0.88, 0.38)
	style.set_border_width_all(3)
	style.set_corner_radius_all(18)
	style.shadow_color = Color(1.0, 0.78, 0.18, 0.42)
	style.shadow_size = 14
	style.content_margin_left = 18.0
	style.content_margin_right = 18.0
	summary.add_theme_stylebox_override("panel", style)
	add_child(summary)
	summary_title = _panel_label(Vector2(18.0, 12.0), Vector2(440.0, 28.0), 16, Color(1.0, 0.94, 0.72))
	summary_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	summary_shots = _panel_label(Vector2(18.0, 42.0), Vector2(440.0, 72.0), 48, Color(1.0, 0.93, 0.46))
	summary_shots.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	summary_shots.add_theme_color_override("font_outline_color", Color(0.12, 0.06, 0.02, 0.9))
	summary_shots.add_theme_constant_override("outline_size", 8)
	summary_detail = _panel_label(Vector2(18.0, 122.0), Vector2(440.0, 62.0), 15, Color(0.96, 0.98, 0.9))
	summary_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	summary_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _panel_label(label_position: Vector2, label_size: Vector2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.position = label_position
	label.size = label_size
	label.add_theme_font_override("font", HUD_FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	summary.add_child(label)
	return label


func _make_label(label_position: Vector2, label_size: Vector2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.position = label_position
	label.size = label_size
	label.add_theme_font_override("font", HUD_FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.18, 0.02, 0.16, 0.85))
	label.add_theme_constant_override("outline_size", 4)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label


func _make_button(button_text: String, button_position: Vector2, button_size: Vector2) -> Button:
	var button := Button.new()
	button.text = button_text
	button.position = button_position
	button.size = button_size
	button.add_theme_font_override("font", HUD_FONT)
	button.add_theme_font_size_override("font_size", 13)
	button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	button.add_theme_color_override("font_color", Color("#FFF6FF"))
	button.add_theme_color_override("font_hover_color", Color("#07131e"))
	button.add_theme_color_override("font_pressed_color", Color("#07131e"))
	button.add_theme_stylebox_override("normal", _button_style(Color("#123849"), Color("#397d88")))
	button.add_theme_stylebox_override("hover", _button_style(Color("#6bd9e6"), Color("#baf7f2")))
	button.add_theme_stylebox_override("pressed", _button_style(Color("#f3bd56"), Color("#ffe9a4")))
	add_child(button)
	return button


func _paint_sync(button: Button, hot: bool) -> void:
	var fill := Color("#2A7BFF") if hot else Color(0.08, 0.16, 0.34, 0.94)
	var border := Color("#F5C84B") if hot else Color("#5CFFF2")
	button.add_theme_stylebox_override("normal", _pill(fill, border))
	button.add_theme_stylebox_override("hover", _pill(fill.lightened(0.12), border))
	button.add_theme_stylebox_override("pressed", _pill(Color("#E0A21A"), Color("#FFFFFF")))
	button.add_theme_color_override("font_color", Color("#FFF6FF"))
	button.add_theme_color_override("font_hover_color", Color("#FFF6FF"))
	button.add_theme_color_override("font_pressed_color", Color("#1A0610"))


func _paint_selected(button: Button) -> void:
	_paint_sync(button, true)

func _premium_style(fill: Color, border: Color) -> StyleBoxFlat:
	var style := _button_style(fill, border)
	style.set_border_width_all(2)
	style.set_corner_radius_all(16)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	style.shadow_size = 5
	return style


func _pill(fill: Color, border: Color) -> StyleBoxFlat:
	var style := _button_style(fill, border)
	style.set_border_width_all(2)
	style.set_corner_radius_all(20)
	style.shadow_color = Color(0.36, 1.0, 0.95, 0.22)
	style.shadow_size = 6
	return style


func _button_style(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(20)
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	return style
