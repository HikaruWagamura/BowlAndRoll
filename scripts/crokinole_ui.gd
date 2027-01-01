extends CanvasLayer

signal reset_requested
signal next_level_requested
signal bias_cycle_requested
signal stop_requested
signal mode_requested(mode_name: String)
signal leave_requested
signal board_view(on: bool)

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
var _power_home := Vector2(486.0, 128.0)
var _power_paint := -1.0
var _power_cap_box: StyleBoxFlat
var _power_ratio := 0.0
var current_bias := 0.0
var overview: Control
var overview_panel: ColorRect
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

const PremiumKit := preload("res://scripts/premium/premium_kit.gd")
const HudScript := preload("res://scripts/premium/board_hud.gd")
const PauseSheet := preload("res://scripts/premium/pause_sheet.gd")
var hud


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hud = HudScript.new()
	hud.name = "BoardHud"
	add_child(hud)
	hud.pause_wanted.connect(_open_pause)
	hud.rules_wanted.connect(_toggle_rules)
	hud.carry_on.connect(func() -> void: next_level_requested.emit())
	hud.play_again.connect(func() -> void: reset_requested.emit())
	hud.board_wanted.connect(func(on: bool) -> void: board_view.emit(on))

	var menu_button := _make_button("MENU", Vector2(16.0, 10.0), Vector2(104.0, 32.0))
	menu_button.add_theme_stylebox_override("normal", _button_style(Color("#F5C84B"), Color("#FFE9A0")))
	menu_button.add_theme_color_override("font_color", Color("#1A1208"))
	menu_button.pressed.connect(_open_pause)
	level_label = _make_label(Vector2(300.0, 10.0), Vector2(216.0, 22.0), 16, Color("#f7fbff"), "ROUND 01")
	level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	throws_label = _make_label(Vector2(300.0, 34.0), Vector2(216.0, 18.0), 12, Color("#8fd7ea"), "YOU 8   THEM 8")
	throws_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	status_label = _make_label(Vector2(22.0, 58.0), Vector2(496.0, 22.0), 13, Color("#FFF6FF"), "")
	score_label = _make_label(Vector2(22.0, 80.0), Vector2(496.0, 20.0), 11, Color("#F7D4EA"), "")

	reset_button = _make_button("RESET", Vector2(128.0, 10.0), Vector2(96.0, 32.0))
	reset_button.pressed.connect(func() -> void: reset_requested.emit())

	next_button = _make_button("NEXT END", Vector2(150.0, 852.0), Vector2(240.0, 48.0))
	next_button.pressed.connect(func() -> void: next_level_requested.emit())
	next_button.visible = false

	stop_button = _make_button("STOP", Vector2(144.0, 852.0), Vector2(250.0, 40.0))
	stop_button.add_theme_font_size_override("font_size", 20)
	stop_button.add_theme_stylebox_override("normal", _button_style(Color("#E12A32"), Color("#FF8A90")))
	stop_button.add_theme_stylebox_override("hover", _button_style(Color("#F03A42"), Color("#FFB0B4")))
	stop_button.add_theme_stylebox_override("pressed", _button_style(Color("#B41C24"), Color("#FF8A90")))
	stop_button.add_theme_color_override("font_color", Color("#fff7fb"))
	stop_button.add_theme_color_override("font_hover_color", Color("#fff7fb"))
	stop_button.add_theme_color_override("font_pressed_color", Color("#fff7fb"))
	stop_button.pressed.connect(func() -> void: stop_requested.emit())
	stop_button.visible = false
	next_button.text = "NEXT ROUND"
	_build_overview()
	_build_pause()
	_build_power()
	_build_callout()
	_build_rules()
	rules_button = _make_button("?", Vector2(232.0, 10.0), Vector2(36.0, 32.0))
	rules_button.add_theme_font_size_override("font_size", 20)
	rules_button.z_index = 50
	rules_button.pressed.connect(_toggle_rules)
	# The new board on top says all of this.
	for old in [menu_button, level_label, throws_label, status_label, score_label, rules_button, power_track]:
		old.modulate.a = 0.0
		old.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_button.visible = false
	rules_button.visible = false
	reset_button.modulate.a = 0.0
	reset_button.mouse_filter = Control.MOUSE_FILTER_IGNORE


## A disc in the hole.
func shout_twenty(yours: bool) -> void:
	hud.shout("20", "Straight in the hole" if yours else "They found the hole")

func show_touch(level_number: int, discs_left: int, you_board: int = 0, far_board: int = 0, match_you: int = 0, match_them: int = 0, them_remaining: int = -1, rule: String = "") -> void:
	hide_overview()
	status_label.text = rule if rule != "" else "PULL BACK  •  LET GO TO SHOOT"
	hud.low_card(true)
	if rule.begins_with("THEIR"):
		hud.say("Hit one of theirs", "Miss them all and yours comes off")
	else:
		hud.say("Reach the 15 or the hole", "Pull back, then let go")
	show_match_status(level_number, discs_left, you_board, far_board, match_you, match_them, them_remaining)
	reset_button.text = "RESET"
	reset_button.visible = true
	next_button.visible = false
	_show_stop(false)
	show_power(0.0)

func show_sliding() -> void:
	status_label.text = "SLIDE ON YOUR LINE  •  THEN PULL"


func show_aim_ready() -> void:
	status_label.text = "PULL THE DISC"

func show_take() -> void:
	status_label.text = "PULL BACK  •  LET GO TO SHOOT"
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
	status_label.text = "ROUND %02d  •  %s  •  PULL YOUR DISC" % [level_number, layout]
	show_match_status(level_number, discs_left, you_board, far_board, match_you, match_them)
	reset_button.text = "RESET"
	reset_button.visible = true
	next_button.visible = false

func show_match_status(level_number: int, discs_left: int, you_board: int = 0, far_board: int = 0, match_you: int = 0, match_them: int = 0, them_remaining: int = -1) -> void:
	you_left = discs_left
	if them_remaining >= 0:
		them_left = them_remaining
	level_label.text = "ROUND %02d" % level_number
	hud.board(you_board, far_board, level_number, discs_left, match_you, match_them)
	if discs_left <= 0 and them_left <= 0:
		throws_label.text = "ROUND"
	else:
		throws_label.text = "YOU %d   THEM %d" % [discs_left, them_left]
	score_label.text = "BOARD %d–%d    GAME %d–%d" % [you_board, far_board, match_you, match_them]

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
	hud.pulling(ratio > 0.02)
	if power_fill == null or power_track == null:
		return
	var amount := clampf(ratio, 0.0, 1.0)
	_power_ratio = amount
	hud.power(amount)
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
	hud.say("Sliding", "")
	status_label.text = "IN FLIGHT  •  PEGS AND DISCS ARE LIVE"

func show_landed(shot_points: int, sunk: bool, ditched: bool, foul: String = "") -> void:
	if foul == "no_hit":
		hud.say("No hit", "That shot comes off, with all it moved")
	elif foul == "not_inner":
		hud.say("Short of the 15", "That shot comes off")
	elif sunk:
		hud.say("Twenty", "Straight in the hole")
	elif shot_points > 0:
		hud.say("Worth %d" % shot_points, "")
	elif ditched:
		hud.say("In the gutter", "Nothing for that one")
	else:
		hud.say("Off the board", "It touched the outer line")
	if foul == "no_hit":
		status_label.text = "NO HIT  •  SHOT AND EVERYTHING STRUCK COME OFF"
	elif foul == "not_inner":
		status_label.text = "NOT IN 15  •  SHOT COMES OFF"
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
		status_label.text = "ON THE LINE  •  LOWER RING"
	next_button.visible = false

func hide_overview() -> void:
	_count_token += 1
	if overview != null:
		overview.visible = false
	hud.clear_tally()
	show_rules(false)

func show_end_overview(end_number: int, layout_name: String, you_items: Array, them_items: Array, award_you: int, award_them: int, match_you: int, match_them: int, match_target: int, has_next: bool) -> void:
	_count_token += 1
	var token := _count_token
	_show_stop(false)
	show_rules(false)
	hud.tally(end_number, you_items, them_items, [award_you, award_them], [match_you, match_them], match_target, has_next)
	next_button.visible = false
	status_label.text = "ROUND %d" % end_number


func show_bias(value: float) -> void:
	current_bias = value

func show_opponent() -> void:
	hud.say("Their shot", "")
	status_label.text = "OPPONENT TO PLAY"

func _point_color(points: int) -> String:
	if points >= 20:
		return "#ffe27a"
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

	overview_panel = ColorRect.new()
	overview_panel.size = overview.size
	overview_panel.color = Color(0.06, 0.11, 0.28, 0.96)
	overview_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overview.add_child(overview_panel)

	var accent := ColorRect.new()
	accent.position = Vector2(0.0, 0.0)
	accent.size = Vector2(492.0, 4.0)
	accent.color = Color("#F5C84B")
	accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overview.add_child(accent)

	overview_title = _owned_label(overview, Vector2(20.0, 16.0), Vector2(452.0, 36.0), 28, Color("#f7fbff"))
	overview_rules = _owned_label(overview, Vector2(20.0, 56.0), Vector2(452.0, 78.0), 12, Color("#9fd8cc"))
	overview_rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	overview_body = RichTextLabel.new()
	overview_body.position = Vector2(20.0, 142.0)
	overview_body.size = Vector2(452.0, 520.0)
	overview_body.bbcode_enabled = true
	overview_body.scroll_active = false
	overview_body.fit_content = true
	overview_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	PauseSheet.fill(pause_layer, [
		["Carry on", "gold", _resume_game],
		["How to play", "navy", func() -> void:
			_resume_game()
			show_rules(true)],
		["Replay the round", "navy", func() -> void:
			_resume_game()
			reset_requested.emit()],
		["Leave the table", "navy", _leave_to_hub],
	])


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
	var hold := CenterContainer.new()
	hold.set_anchors_preset(Control.PRESET_FULL_RECT)
	hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rules_layer.add_child(hold)
	var card := Control.new()
	card.custom_minimum_size = Vector2(362, 600) * PremiumKit.S
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	hold.add_child(card)
	PremiumKit.plate(card, "card", 0, 0, 362, 600)
	PremiumKit.text(card, "How to play", 0, 18, 362, 40, 28, Color.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
	var y := 68.0
	for part in [
		["Shoot", "Eight discs each, and the first shot swaps every round. Touch your line to move the disc, then pull back and let go.", 66],
		["One of theirs is on", "You must hit one, straight or off another disc. Miss, and your shot and every disc it struck comes off, even a 20.", 66],
		["None of theirs on", "Your shot, or a disc it struck, has to finish in the 15 or the hole. If not, those discs come off.", 66],
		["Score", "The hole is 20, then 15, 10 and 5. On a line scores the lower ring. Touching the outer line is out.", 66],
		["The round", "Twenties go on the rail and count at the end. The best score takes 2, level is 1 each. Four rounds, and one more if the game is level.", 66],
	]:
		PremiumKit.text(card, part[0], 22, y, 318, 24, 17, PremiumKit.GOLD)
		var words := PremiumKit.wrap(PremiumKit.text(card, part[1], 22, y + 24.0, 318, part[2], 14, PremiumKit.SOFT, "bold"))
		words.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		y += 90.0
	PremiumKit.big_button(card, "Got it", 22, 526, 318, 56, func() -> void: show_rules(false), "gold", 20)


func _make_scrim(rect: Rect2, color: Color) -> void:
	var panel := ColorRect.new()
	panel.position = rect.position
	panel.size = rect.size
	panel.color = color
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)

func _make_label(label_position: Vector2, label_size: Vector2, font_size: int, color: Color, text: String) -> Label:
	var label := Label.new()
	label.position = label_position
	label.size = label_size
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	track.bg_color = Color(0.07, 0.02, 0.10, 0.94)
	track.border_color = Color(1.0, 0.32, 0.62, 0.95)
	track.set_border_width_all(2)
	track.set_corner_radius_all(14)
	track.shadow_color = Color(1.0, 0.18, 0.55, 0.28)
	track.shadow_size = 8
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
	label.text = "POWER"
	label.position = Vector2(472.0, 454.0)
	label.size = Vector2(64.0, 16.0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_color", Color(1.0, 0.72, 0.88, 0.95))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	label.visible = false
	show_power(0.0)


func _make_button(button_text: String, button_position: Vector2, button_size: Vector2) -> Button:
	var button := Button.new()
	button.text = button_text
	button.position = button_position
	button.size = button_size
	button.add_theme_font_size_override("font_size", 12)
	button.add_theme_color_override("font_color", Color("#e9fbff"))
	button.add_theme_color_override("font_hover_color", Color("#07131e"))
	button.add_theme_color_override("font_pressed_color", Color("#07131e"))
	button.add_theme_stylebox_override("normal", _button_style(Color("#123849"), Color("#397d88")))
	button.add_theme_stylebox_override("hover", _button_style(Color("#6bd9e6"), Color("#baf7f2")))
	button.add_theme_stylebox_override("pressed", _button_style(Color("#f3bd56"), Color("#ffe9a4")))
	add_child(button)
	return button

func _button_style(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	return style


func reset_callouts() -> void:
	_callout_used.clear()


func slap(kind: String, speed: float = 0.0) -> void:
	if kind == "hole" or _callout_used.get(kind, false):
		return
	_callout_used[kind] = true
	if _callout_root == null:
		return
	var line := _callout_line(kind, speed)
	_callout_word.text = str(line[0]).capitalize()
	_callout_tag.text = str(line[1]).substr(0, 1) + str(line[1]).substr(1).to_lower()
	_callout_root.visible = true
	_callout_root.modulate = Color(1, 1, 1, 1)
	_callout_root.scale = Vector2(0.42, 0.42)
	_callout_root.rotation_degrees = randf_range(-8.0, 8.0)
	_callout_root.pivot_offset = _callout_root.size * 0.5
	if _callout_tween != null:
		_callout_tween.kill()
	_callout_tween = create_tween()
	_callout_tween.tween_property(_callout_root, "scale", Vector2(1.12, 1.12), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_callout_tween.tween_property(_callout_root, "scale", Vector2.ONE, 0.08)
	_callout_tween.tween_interval(1.12)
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
	_callout_root.position = Vector2(86.0, 168.0)
	_callout_root.size = Vector2(368.0, 132.0)
	_callout_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_callout_root.z_index = 28
	_callout_root.visible = false
	add_child(_callout_root)
	_callout_card = Panel.new()
	_callout_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	_callout_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_callout_card.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	PremiumKit.plate(_callout_card, "goldcard", 0, 0, 368.0 / PremiumKit.S, 104.0 / PremiumKit.S)
	_callout_root.add_child(_callout_card)
	_callout_word = Label.new()
	_callout_word.position = Vector2(18.0, 6.0)
	_callout_word.size = Vector2(332.0, 60.0)
	_callout_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_callout_word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_callout_word.add_theme_font_override("font", PremiumKit.BLACK)
	_callout_word.add_theme_font_size_override("font_size", 44)
	PremiumKit.foil(_callout_word)
	_callout_word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_callout_root.add_child(_callout_word)
	_callout_tag = Label.new()
	_callout_tag.position = Vector2(18.0, 62.0)
	_callout_tag.size = Vector2(332.0, 32.0)
	_callout_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_callout_tag.add_theme_font_override("font", PremiumKit.EXTRA)
	_callout_tag.add_theme_font_size_override("font_size", 20)
	_callout_tag.add_theme_color_override("font_color", Color.WHITE)
	_callout_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_callout_root.add_child(_callout_tag)
