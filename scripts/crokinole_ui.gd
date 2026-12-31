extends CanvasLayer

signal reset_requested
signal next_level_requested
signal bias_cycle_requested
signal stop_requested
signal mode_requested(mode_name: String)
signal leave_requested
signal board_view(on: bool)

const Ui := preload("res://scripts/menu_ui.gd")
const INTER := preload("res://assets/fonts/Inter-Regular.ttf")
const BOLD := preload("res://assets/fonts/Inter-Bold.ttf")

var you_score: Label
var them_score: Label
var _pips := {}
var status_label: Label
var score_label: Label
var level_label: Label
var throws_label: Label
var reset_button: Button
var next_button: Button
var bias_button: Button
var stop_button: Button
var power_fill: TextureRect
var power_track: Panel
var power_cap: Panel
var power_max: Label
var _power_home := Vector2(490.0, 560.0)
var _power_paint := -1.0
var _power_cap_box: StyleBoxFlat
var _power_ratio := 0.0
var _power_word: Label
var current_bias := 0.0
var overview: Control
var overview_panel: Panel
var overview_title: Label
var overview_rules: Label
var overview_body: RichTextLabel
var _count_token := 0
var pause_layer: Control
var _callout_root: Control
var _callout_card: Panel
var _callout_word: Label
var _callout_tag: Label
var _callout_used: Dictionary = {}
var _callout_tween: Tween
var you_left := 8
var them_left := 8
var rules_layer: Control
var rules_button: Button

var _page: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_page = Control.new()
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.z_index = 30
	add_child(_page)
	# Clear of the notch.
	var safe := DisplayServer.get_display_safe_area()
	var win := DisplayServer.window_get_size()
	if win.x > 0:
		offset.y = clampf(float(safe.position.y) * 540.0 / float(win.x), 0.0, 48.0)
	var bar := Panel.new()
	bar.position = Vector2(12.0, 10.0)
	bar.size = Vector2(516.0, 96.0)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("panel", Ui.glass(24))
	add_child(bar)
	var menu_button := _make_button("", Vector2(22.0, 32.0), Vector2(52.0, 52.0))
	Ui.paint(menu_button, Ui.GLASS_LIFT, Ui.HAIR, Ui.CREAM, 26, 0)
	var back := Ui.Icon.new("settings", Ui.CREAM)
	back.position = Vector2(14.0, 14.0)
	back.size = Vector2(24.0, 24.0)
	menu_button.add_child(back)
	menu_button.pressed.connect(_open_pause)
	you_score = _side_board(84.0, "YOU", _your_colour(), HORIZONTAL_ALIGNMENT_LEFT)
	them_score = _side_board(346.0, "THEM", Color("#7A4522"), HORIZONTAL_ALIGNMENT_RIGHT)
	level_label = _make_label(Vector2(196.0, 22.0), Vector2(148.0, 18.0), 13, Ui.MUTED, "ROUND 1")
	level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_label = _make_label(Vector2(196.0, 38.0), Vector2(148.0, 36.0), 28, Ui.GOLD, "0 – 0")
	score_label.add_theme_font_override("font", Ui.display())
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	throws_label = _make_label(Vector2(196.0, 78.0), Vector2(148.0, 16.0), 11, Ui.MUTED, "GAME POINTS")
	throws_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var pill := Panel.new()
	pill.position = Vector2(70.0, 114.0)
	pill.size = Vector2(400.0, 34.0)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_theme_stylebox_override("panel", Ui.box(Color(0.03, 0.05, 0.11, 0.88), Ui.HAIR, 1, 17, 0))
	add_child(pill)
	status_label = _make_label(Vector2(70.0, 114.0), Vector2(400.0, 34.0), 13, Ui.CREAM, "")
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	reset_button = _make_button("RESET", Vector2(150.0, 852.0), Vector2(96.0, 32.0))
	reset_button.pressed.connect(func() -> void: reset_requested.emit())
	reset_button.modulate.a = 0.0
	reset_button.mouse_filter = Control.MOUSE_FILTER_IGNORE

	next_button = _big_button(_page, "NEXT END", Rect2(110.0, 852.0, 320.0, 64.0), true, func() -> void: next_level_requested.emit())
	next_button.z_index = 30
	next_button.visible = false

	stop_button = _make_button("STOP", Vector2(144.0, 852.0), Vector2(250.0, 40.0))
	stop_button.add_theme_font_size_override("font_size", 20)
	stop_button.pressed.connect(func() -> void: stop_requested.emit())
	stop_button.visible = false
	next_button.text = "NEXT ROUND"
	var peek := _make_button("WHOLE BOARD", Vector2(14.0, 156.0), Vector2(136.0, 44.0))
	peek.add_theme_font_size_override("font_size", 13)
	peek.toggle_mode = true
	peek.toggled.connect(func(on: bool) -> void:
		peek.text = "ZOOM IN" if on else "WHOLE BOARD"
		board_view.emit(on)
	)
	_build_overview()
	_build_pause()
	_build_power()
	_build_callout()
	_build_rules()
	rules_button = _make_button("?", Vector2(466.0, 32.0), Vector2(52.0, 52.0))
	Ui.paint(rules_button, Ui.GLASS_LIFT, Ui.HAIR, Ui.CREAM, 26, 0)
	rules_button.add_theme_font_size_override("font_size", 22)
	rules_button.z_index = 50
	rules_button.pressed.connect(_toggle_rules)

func show_touch(level_number: int, discs_left: int, you_board: int = 0, far_board: int = 0, match_you: int = 0, match_them: int = 0, them_remaining: int = -1, rule: String = "") -> void:
	hide_overview()
	status_label.text = rule if rule != "" else "PULL BACK  ·  LET GO TO SHOOT"
	show_match_status(level_number, discs_left, you_board, far_board, match_you, match_them, them_remaining)
	reset_button.text = "RESET"
	reset_button.visible = true
	next_button.visible = false
	_show_stop(false)
	show_power(0.0)

func show_sliding() -> void:
	status_label.text = "SLIDE ON YOUR LINE  ·  THEN PULL"


func show_aim_ready() -> void:
	status_label.text = "PULL THE DISC"

func show_take() -> void:
	status_label.text = "PULL BACK  ·  LET GO TO SHOOT"
	_show_stop(false)

func show_lane(level_number: int, discs_left: int, difficulty: String = "", you_board: int = 0, far_board: int = 0, match_you: int = 0, match_them: int = 0) -> void:
	show_touch(level_number, discs_left, you_board, far_board, match_you, match_them)

func show_stopped() -> void:
	show_take()

func _show_stop(_rolling: bool) -> void:
	if stop_button != null:
		stop_button.visible = false

func show_ready(level_number: int, discs_left: int, difficulty: String = "", you_board: int = 0, far_board: int = 0, match_you: int = 0, match_them: int = 0) -> void:
	hide_overview()
	var layout := difficulty.to_upper() if difficulty != "" else "CROCK & HOLE"
	status_label.text = "ROUND %02d  ·  %s  ·  PULL YOUR DISC" % [level_number, layout]
	show_match_status(level_number, discs_left, you_board, far_board, match_you, match_them)
	reset_button.text = "RESET"
	reset_button.visible = true
	next_button.visible = false

func show_match_status(level_number: int, discs_left: int, you_board: int = 0, far_board: int = 0, match_you: int = 0, match_them: int = 0, them_remaining: int = -1) -> void:
	you_left = discs_left
	if them_remaining >= 0:
		them_left = them_remaining
	level_label.text = "ROUND %d" % level_number if level_number <= 4 else "EXTRA ROUND"
	score_label.text = "%d – %d" % [match_you, match_them]
	_count_to(you_score, you_board)
	_count_to(them_score, far_board)
	_paint_pips("YOU", you_left)
	_paint_pips("THEM", them_left)

func _your_colour() -> Color:
	var kit := preload("res://scripts/kit.gd")
	return kit.palette(int(kit.from_meta(get_tree()).get("disc_color", 0)))["a"]

## Board points, a name, and the discs still in hand.
func _side_board(x: float, title: String, tint: Color, align: HorizontalAlignment) -> Label:
	var right := align == HORIZONTAL_ALIGNMENT_RIGHT
	var name_lab := _make_label(Vector2(x, 20.0), Vector2(110.0, 18.0), 13, Ui.MUTED, title)
	name_lab.horizontal_alignment = align
	var out := _make_label(Vector2(x, 34.0), Vector2(110.0, 44.0), 34, Ui.CREAM, "0")
	out.add_theme_font_override("font", Ui.display())
	out.horizontal_alignment = align
	out.set_meta("value", 0)
	var pips: Array = []
	for i in 8:
		var pip := Panel.new()
		pip.size = Vector2(10.0, 10.0)
		pip.position = Vector2(x + (100.0 - float(i) * 13.0 if right else float(i) * 13.0), 84.0)
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pip.add_theme_stylebox_override("panel", Ui.box(tint, Color(1, 1, 1, 0.55), 1, 5, 0))
		add_child(pip)
		pips.append(pip)
	_pips[title] = pips
	return out

func _paint_pips(title: String, left: int) -> void:
	for i in _pips[title].size():
		_pips[title][i].modulate.a = 1.0 if i < left else 0.18

func _count_to(label: Label, value: int) -> void:
	var from: int = label.get_meta("value")
	if from == value:
		return
	label.set_meta("value", value)
	label.pivot_offset = label.size * 0.5
	var tween := create_tween().set_parallel(true)
	tween.tween_method(func(v: float) -> void: label.text = str(int(round(v))), float(from), float(value), 0.35)
	label.scale = Vector2(1.25, 1.25)
	tween.tween_property(label, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func show_aiming(_power_ratio: float) -> void:
	status_label.text = "LET GO TO SHOOT"

func _process(_delta: float) -> void:
	if power_track == null:
		return
	var shake := Vector2.ZERO
	if _power_ratio >= 0.90:
		var amp := ((_power_ratio - 0.90) / 0.10) * 1.6
		var wave := Time.get_ticks_msec() * 0.001
		shake = Vector2(sin(wave * 54.0) * amp, cos(wave * 61.0) * amp)
	power_track.position = _power_home + shake
	if power_max != null:
		power_max.visible = _power_ratio >= 0.94
		if power_max.visible:
			var pulse := 0.72 + 0.28 * sin(Time.get_ticks_msec() * 0.012)
			power_max.self_modulate = Color(1.0, 0.22, 0.28, pulse)


func show_power(ratio: float) -> void:
	if power_fill == null or power_track == null:
		return
	var amount := clampf(ratio, 0.0, 1.0)
	_power_ratio = amount
	# Out of the way until there is a pull to show.
	power_track.visible = amount > 0.02
	if _power_word != null:
		_power_word.visible = power_track.visible
	var inset := 5.0
	var inner := maxf(power_track.size.y - inset * 2.0, 8.0)
	var fill_w := maxf(power_track.size.x - inset * 2.0, 8.0)
	var tall := maxf(inner * amount, 6.0 if amount > 0.0 else 6.0)
	power_fill.size = Vector2(fill_w, tall)
	power_fill.position = Vector2(inset, inset + inner - tall)
	if absf(amount - _power_paint) > 0.006 or amount >= 0.90:
		_paint_power_fill(amount)
		_power_paint = amount
	if power_cap != null:
		power_cap.visible = amount > 0.03
		var heat := Color(0.75, 0.95, 1.0).lerp(Color(1.0, 0.12, 0.18), smoothstep(0.35, 1.0, amount))
		if _power_cap_box == null:
			_power_cap_box = StyleBoxFlat.new()
			_power_cap_box.set_border_width_all(2)
			_power_cap_box.set_corner_radius_all(11)
			_power_cap_box.shadow_size = 6
			power_cap.add_theme_stylebox_override("panel", _power_cap_box)
		_power_cap_box.bg_color = heat.lerp(Color(1.0, 0.96, 0.94), 0.35)
		_power_cap_box.border_color = heat
		_power_cap_box.shadow_color = Color(heat.r, heat.g, heat.b, 0.45)
		var cap_w := minf(fill_w + 2.0, power_track.size.x - 4.0)
		power_cap.size = Vector2(cap_w, 18.0)
		power_cap.position = Vector2((power_track.size.x - cap_w) * 0.5, power_fill.position.y - 5.0)
		power_cap.position.y = clampf(power_cap.position.y, 2.0, maxf(inner - 8.0, 2.0))
	if power_max != null:
		power_max.visible = amount >= 0.94


func _paint_power_fill(amount: float) -> void:
	var gradient := Gradient.new()
	var ice := Color(0.75, 0.95, 1.0)
	var blue := Color(0.18, 0.42, 1.0)
	var gold := Color(0.96, 0.78, 0.29)
	var red := Color(0.85, 0.08, 0.18)
	gradient.set_color(0, ice)
	if amount < 0.5:
		gradient.set_color(gradient.get_point_count() - 1, ice.lerp(blue, clampf(amount / 0.5, 0.0, 1.0)))
	elif amount < 0.82:
		gradient.add_point(0.45, blue)
		gradient.set_color(gradient.get_point_count() - 1, blue.lerp(gold, clampf((amount - 0.5) / 0.32, 0.0, 1.0)))
	else:
		gradient.add_point(0.42, blue)
		gradient.add_point(0.78, gold)
		gradient.set_color(gradient.get_point_count() - 1, gold.lerp(red, clampf((amount - 0.82) / 0.18, 0.0, 1.0)))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 24
	texture.height = 256
	texture.fill_from = Vector2(0.5, 1.0)
	texture.fill_to = Vector2(0.5, 0.0)
	power_fill.texture = texture

func show_in_motion() -> void:
	_show_stop(false)
	status_label.text = "IN PLAY"

func show_landed(shot_points: int, sunk: bool, ditched: bool, foul: String = "") -> void:
	if foul == "no_hit":
		status_label.text = "NO HIT  ·  SHOT AND EVERYTHING STRUCK COME OFF"
	elif foul == "not_inner":
		status_label.text = "NOT IN 15  ·  SHOT COMES OFF"
	elif sunk:
		status_label.text = "20 IN THE HOLE"
	elif shot_points >= 15:
		status_label.text = "IN 15"
	elif shot_points == 10:
		status_label.text = "10"
	elif shot_points == 5:
		status_label.text = "5"
	elif shot_points > 0:
		status_label.text = "LANDED FOR %d" % shot_points
	elif ditched:
		status_label.text = "IN THE DITCH"
	else:
		status_label.text = "OFF THE BOARD"
	next_button.visible = false

func hide_overview() -> void:
	_count_token += 1
	if overview != null:
		overview.visible = false
	show_rules(false)

func show_end_overview(end_number: int, layout_name: String, you_items: Array, them_items: Array, award_you: int, award_them: int, match_you: int, match_them: int, match_target: int, has_next: bool) -> void:
	_count_token += 1
	var token := _count_token
	_show_stop(false)
	show_rules(false)
	overview.visible = true
	overview_title.text = "ROUND %d" % end_number
	overview_rules.text = "Board plus 20s. Higher total takes 2, level is 1 each."
	overview_body.text = ""
	_set_overview_height(230.0)
	status_label.text = "ROUND %d  ·  COUNTING THE BOARD" % end_number
	reset_button.text = "REPLAY"
	reset_button.visible = true
	next_button.visible = false
	_play_end_count(token, end_number, you_items, them_items, award_you, award_them, match_you, match_them, match_target, has_next)

func show_bias(value: float) -> void:
	current_bias = value

func show_opponent() -> void:
	status_label.text = "THEIR SHOT"

func _play_end_count(token: int, end_number: int, you_items: Array, them_items: Array, award_you: int, award_them: int, match_you: int, match_them: int, match_target: int, has_next: bool) -> void:
	var built := ""
	built = await _count_side(token, built, "YOUR DISCS", you_items)
	if token != _count_token:
		return
	built = await _count_side(token, built, "THEIR DISCS", them_items)
	if token != _count_token:
		return
	await get_tree().create_timer(0.4).timeout
	if token != _count_token:
		return
	var verdict := "ROUND IS LEVEL    +1 EACH"
	if award_you == 2:
		verdict = "YOU TAKE THE ROUND    +2"
	elif award_them == 2:
		verdict = "THEY TAKE THE ROUND    +2"
	var match_line := "[color=#FFC63D]%s[/color]\n\n[color=#B9C5DB]GAME[/color]\n[color=#F7F4EC]YOU %d   ·   THEM %d[/color]" % [verdict, match_you, match_them]
	if end_number >= match_target and has_next:
		match_line += "\n[color=#FFC63D]LEVEL. ONE MORE ROUND.[/color]"
	elif end_number >= match_target:
		if match_you > match_them:
			match_line += "\n[color=#FFC63D]YOU WIN THE GAME[/color]"
		else:
			match_line += "\n[color=#FFC63D]THEY WIN THE GAME[/color]"
	overview_body.text = built + match_line
	await _fit_overview()
	if token != _count_token:
		return
	status_label.text = "ROUND %d  ·  %s" % [end_number, verdict]
	next_button.visible = true
	next_button.text = "NEXT ROUND" if has_next else "PLAY AGAIN"

func _count_side(token: int, built: String, title: String, items: Array) -> String:
	var block := "[color=#B9C5DB]%s[/color]\n" % title
	if items.is_empty():
		block += "[color=#d7e7df]NONE ON THE BOARD[/color]\n[color=#f7fbff]= 0[/color]"
		overview_body.text = built + block
		await get_tree().create_timer(0.4).timeout
		await _fit_overview()
		return built + block + "\n\n"
	var chips := ""
	var total := 0
	for value in items:
		if token != _count_token:
			return built
		await get_tree().create_timer(0.4).timeout
		if token != _count_token:
			return built
		var points := int(value)
		total += points
		if chips != "":
			chips += "   +   "
		chips += "[color=%s]%d[/color]" % [_point_color(points), points]
		overview_body.text = built + block + chips + "\n[color=#f7fbff]= %d[/color]" % total
		await _fit_overview()
	return built + block + chips + "\n[color=#f7fbff]= %d[/color]\n\n" % total

func _point_color(points: int) -> String:
	if points >= 20:
		return "#FFC63D"
	if points >= 15:
		return "#ff8ec4"
	if points >= 10:
		return "#8fd7ea"
	return "#d7e7df"

func _build_overview() -> void:
	overview = Control.new()
	overview.position = Vector2(24.0, 124.0)
	overview.size = Vector2(492.0, 700.0)
	overview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overview.clip_contents = true
	overview.visible = false
	add_child(overview)

	overview_panel = Panel.new()
	overview_panel.size = overview.size
	overview_panel.add_theme_stylebox_override("panel", Ui.box(Color(0.04, 0.07, 0.15, 0.97), Ui.HAIR, 1, 26, 0))
	overview_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overview.add_child(overview_panel)

	overview_title = _owned_label(overview, Vector2(20.0, 16.0), Vector2(452.0, 40.0), 32, Ui.CREAM)
	overview_title.add_theme_font_override("font", Ui.display())
	overview_rules = _owned_label(overview, Vector2(20.0, 56.0), Vector2(452.0, 78.0), 14, Ui.MUTED)
	overview_rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	overview_body = RichTextLabel.new()
	overview_body.position = Vector2(20.0, 100.0)
	overview_body.size = Vector2(452.0, 520.0)
	overview_body.bbcode_enabled = true
	overview_body.scroll_active = false
	overview_body.fit_content = true
	overview_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overview_body.add_theme_font_override("normal_font", BOLD)
	overview_body.add_theme_font_size_override("normal_font_size", 20)
	overview_body.add_theme_color_override("default_color", Color("#f7fbff"))
	overview.add_child(overview_body)

func _fit_overview() -> void:
	await get_tree().process_frame
	if overview == null or overview_body == null:
		return
	var height := overview_body.position.y + overview_body.get_content_height() + 28.0
	_set_overview_height(clampf(height, 240.0, 700.0))

func _set_overview_height(height: float) -> void:
	overview.size.y = height
	if overview_panel != null:
		overview_panel.size.y = height

func _owned_label(parent: Control, label_position: Vector2, label_size: Vector2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.position = label_position
	label.size = label_size
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", BOLD)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label

func _bias_name() -> String:
	if current_bias < -0.5:
		return "LEFT"
	if current_bias > 0.5:
		return "RIGHT"
	return "CENTER"

func _build_pause() -> void:
	pause_layer = Control.new()
	pause_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_layer.visible = false
	pause_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	pause_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	pause_layer.z_index = 40
	add_child(pause_layer)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.04, 0.02, 0.08, 0.82)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	pause_layer.add_child(dim)
	var title := _owned_label(pause_layer, Vector2(40.0, 300.0), Vector2(460.0, 56.0), 40, Ui.CREAM)
	title.text = "PAUSED"
	title.add_theme_font_override("font", Ui.display())
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_big_button(pause_layer, "RESUME", Rect2(70.0, 380.0, 400.0, 66.0), true, _resume_game)
	_big_button(pause_layer, "RULES", Rect2(70.0, 460.0, 400.0, 60.0), false, func() -> void: show_rules(true))
	_big_button(pause_layer, "RESTART ROUND", Rect2(70.0, 532.0, 400.0, 60.0), false, func() -> void:
		_resume_game()
		reset_requested.emit()
	)
	_big_button(pause_layer, "LEAVE GAME", Rect2(70.0, 604.0, 400.0, 60.0), false, _leave_to_hub)


func _open_pause() -> void:
	if pause_layer != null and pause_layer.visible:
		_resume_game()
		return
	show_rules(false)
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


func _toggle_rules() -> void:
	show_rules(rules_layer == null or not rules_layer.visible)


func show_rules(open: bool) -> void:
	if rules_layer == null:
		return
	rules_layer.visible = open
	if open:
		if pause_layer != null:
			pause_layer.visible = false
		get_tree().paused = true
	elif pause_layer == null or not pause_layer.visible:
		get_tree().paused = false


func _build_rules() -> void:
	rules_layer = Control.new()
	rules_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	rules_layer.visible = false
	rules_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	rules_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	rules_layer.z_index = 45
	add_child(rules_layer)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.04, 0.02, 0.08, 0.86)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			show_rules(false)
	)
	rules_layer.add_child(dim)
	var card := Panel.new()
	card.position = Vector2(22.0, 72.0)
	card.size = Vector2(496.0, 780.0)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	var sheet := Ui.box(Color(0.05, 0.08, 0.16, 0.99), Ui.HAIR, 1, 26, 0)
	card.add_theme_stylebox_override("panel", sheet)
	rules_layer.add_child(card)
	var title := Label.new()
	title.text = "CROCK & HOLE"
	title.position = Vector2(24.0, 18.0)
	title.size = Vector2(448.0, 36.0)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", Ui.display())
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Ui.CREAM)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(title)
	var tag := Label.new()
	tag.text = "HOW TO PLAY"
	tag.position = Vector2(24.0, 52.0)
	tag.size = Vector2(448.0, 20.0)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.add_theme_font_size_override("font_size", 13)
	tag.add_theme_color_override("font_color", Ui.MUTED)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(tag)
	var body := RichTextLabel.new()
	body.bbcode_enabled = true
	body.fit_content = true
	body.scroll_active = false
	body.position = Vector2(22.0, 80.0)
	body.size = Vector2(452.0, 590.0)
	body.add_theme_font_override("normal_font", INTER)
	body.add_theme_font_size_override("normal_font_size", 15)
	body.add_theme_color_override("default_color", Ui.CREAM)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var parts := [
		["", "Tournament crokinole. Eight discs each, four rounds. The first shot swaps sides every round."],
		["YOUR SHOT", "Touch your outer line to move the disc along it. Then pull back and let go."],
		["THEIR DISC IS ON", "You must hit one of theirs, straight or off another of yours. Miss, and your disc and everything it struck come off, even a 20."],
		["BOARD CLEAR OF THEM", "Your disc, or one it struck, must finish on or inside the 15 line. If not, those discs come off."],
		["SCORE", "20 in the hole, then 15, 10 and 5. A disc on a line scores the lower ring. A disc on the outer line is out."],
		["20s", "Lifted off after the shot and kept for the count."],
		["THE ROUND", "Higher total takes 2 points. Level is 1 each. Level after four rounds plays one more."],
	]
	body.text = ""
	for part in parts:
		if part[0] != "":
			body.text += "[color=#FFC63D]%s[/color]\n" % part[0]
		body.text += "%s\n\n" % part[1]
	card.add_child(body)
	_big_button(card, "GOT IT", Rect2(24.0, 696.0, 448.0, 62.0), true, func() -> void: show_rules(false))


func _make_label(label_position: Vector2, label_size: Vector2, font_size: int, color: Color, text: String) -> Label:
	var label := Label.new()
	label.position = label_position
	label.size = label_size
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", BOLD)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	add_child(label)
	return label

func _build_power() -> void:
	power_track = Panel.new()
	power_track.position = _power_home
	power_track.size = Vector2(36.0, 320.0)
	power_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	power_track.clip_contents = true
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.03, 0.05, 0.11, 0.88)
	track.border_color = Color(1, 1, 1, 0.22)
	track.set_border_width_all(1)
	track.set_corner_radius_all(14)
	power_track.add_theme_stylebox_override("panel", track)
	add_child(power_track)
	power_fill = TextureRect.new()
	power_fill.position = Vector2(5.0, 5.0)
	power_fill.size = Vector2(26.0, 6.0)
	power_fill.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	power_fill.stretch_mode = TextureRect.STRETCH_SCALE
	power_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	power_track.add_child(power_fill)
	for tick in 5:
		var mark := ColorRect.new()
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.color = Color(1.0, 1.0, 1.0, 0.16)
		mark.size = Vector2(14.0, 2.0)
		mark.position = Vector2(11.0, 18.0 + float(tick) * 58.0)
		power_track.add_child(mark)
	power_cap = Panel.new()
	power_cap.size = Vector2(26.0, 18.0)
	power_cap.position = Vector2(5.0, 286.0)
	power_cap.visible = false
	power_cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	power_track.add_child(power_cap)
	power_max = Label.new()
	power_max.text = "MAX"
	power_max.position = Vector2(2.0, 4.0)
	power_max.size = Vector2(32.0, 16.0)
	power_max.visible = false
	power_max.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	power_max.add_theme_font_size_override("font_size", 11)
	power_max.add_theme_color_override("font_color", Color(1.0, 0.22, 0.32))
	power_max.add_theme_color_override("font_outline_color", Color(0.18, 0.02, 0.06, 0.85))
	power_max.add_theme_constant_override("outline_size", 4)
	power_max.mouse_filter = Control.MOUSE_FILTER_IGNORE
	power_track.add_child(power_max)
	var label := Label.new()
	_power_word = label
	label.text = "POWER"
	label.position = Vector2(476.0, 884.0)
	label.size = Vector2(64.0, 16.0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_color", Ui.MUTED)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	show_power(0.0)


func _make_button(button_text: String, button_position: Vector2, button_size: Vector2) -> Button:
	var button := Button.new()
	button.text = button_text
	button.position = button_position
	button.size = button_size
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_override("font", BOLD)
	button.add_theme_font_size_override("font_size", 16)
	Ui.paint(button, Ui.GLASS_LIFT, Ui.HAIR, Ui.CREAM, 16, 8)
	Ui.springy(button)
	add_child(button)
	return button


func _big_button(parent: Control, text: String, box: Rect2, gold: bool, on_press: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.position = box.position
	button.size = box.size
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_override("font", Ui.display() if gold else BOLD)
	button.add_theme_font_size_override("font_size", 24 if gold else 17)
	if gold:
		button.set_meta("cta", true)
	Ui.paint(button, Ui.GOLD if gold else Ui.GLASS_LIFT, Ui.HAIR, Ui.CREAM, 20, 0)
	Ui.springy(button)
	button.pressed.connect(on_press)
	parent.add_child(button)
	return button


func reset_callouts() -> void:
	_callout_used.clear()


func slap(kind: String, speed: float = 0.0) -> void:
	if _callout_used.get(kind, false):
		return
	_callout_used[kind] = true
	if _callout_root == null:
		return
	var line := _callout_line(kind, speed)
	_callout_word.text = str(line[0])
	_callout_tag.text = str(line[1])
	_callout_root.visible = true
	_callout_root.modulate = Color(1, 1, 1, 1)
	_callout_root.scale = Vector2(0.42, 0.42)
	_callout_root.rotation_degrees = randf_range(-5.0, 5.0)
	_callout_root.pivot_offset = _callout_root.size * 0.5
	if _callout_tween != null:
		_callout_tween.kill()
	_callout_tween = create_tween()
	_callout_tween.tween_property(_callout_root, "scale", Vector2(1.12, 1.12), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_callout_tween.tween_property(_callout_root, "scale", Vector2.ONE, 0.08)
	_callout_tween.tween_interval(0.75)
	_callout_tween.tween_property(_callout_root, "modulate:a", 0.0, 0.28)
	_callout_tween.tween_callback(func() -> void:
		_callout_root.visible = false
	)


func _callout_line(kind: String, speed: float) -> PackedStringArray:
	if kind == "disc" and speed >= 1.35:
		return PackedStringArray(["BIG HIT", "SEND IT"])
	var bank := {
		"disc": [["CRACK", "DISC"], ["CLEAN", "CONTACT"], ["POP", "BUTTON"], ["BANG", "ON THEM"]],
		"peg": [["PEG", "RATTLE"], ["CLACK", "PEG"], ["PIN", "KISS"]],
		"out": [["DITCH", "GONE"], ["OUT", "NO SCORE"], ["RIM", "OFF"]],
		"hole": [["TWENTY", "IN THE HOLE"], ["DOWN", "TWENTY"], ["CUP", "YES"]],
		"foul": [["NO HIT", "COMES OFF"], ["WHIFF", "OFF THE BOARD"], ["FOUL", "TAKE IT OFF"]],
	}
	var lines: Array = bank.get(kind, [["NICE", "SHOT"]])
	var pick: Array = lines[randi() % lines.size()]
	return PackedStringArray([str(pick[0]), str(pick[1])])


func _build_callout() -> void:
	_callout_root = Control.new()
	_callout_root.position = Vector2(86.0, 156.0)
	_callout_root.size = Vector2(368.0, 132.0)
	_callout_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_callout_root.z_index = 28
	_callout_root.visible = false
	add_child(_callout_root)
	_callout_card = Panel.new()
	_callout_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	_callout_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_callout_card.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_callout_root.add_child(_callout_card)
	_callout_word = Label.new()
	_callout_word.position = Vector2(18.0, 14.0)
	_callout_word.size = Vector2(332.0, 64.0)
	_callout_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_callout_word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_callout_word.add_theme_font_override("font", Ui.display())
	_callout_word.add_theme_font_size_override("font_size", 64)
	_callout_word.add_theme_color_override("font_color", Ui.GOLD)
	_callout_word.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.10))
	_callout_word.add_theme_constant_override("outline_size", 14)
	_callout_word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_callout_root.add_child(_callout_word)
	_callout_tag = Label.new()
	_callout_tag.position = Vector2(18.0, 82.0)
	_callout_tag.size = Vector2(332.0, 32.0)
	_callout_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_callout_tag.add_theme_font_override("font", BOLD)
	_callout_tag.add_theme_font_size_override("font_size", 17)
	_callout_tag.add_theme_color_override("font_color", Ui.CREAM)
	_callout_tag.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.10))
	_callout_tag.add_theme_constant_override("outline_size", 8)
	_callout_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_callout_root.add_child(_callout_tag)
