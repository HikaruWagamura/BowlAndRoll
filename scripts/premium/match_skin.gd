extends Node

## Dresses the lawn HUD in the premium plates and puts it where your thumb is
## not. ui_manager still owns every node and all the words.

const Kit := preload("res://scripts/premium/premium_kit.gd")
const TubeScript := preload("res://scripts/premium/power_tube.gd")
const AWAY := Vector2(-2000.0, -2000.0)

var ui
var _card: Control
var _say: Label
var _more: Label
var _mph: Label
var _seen := ""
var _counted := false


static func _bare(button: Control) -> void:
	var none := StyleBoxEmpty.new()
	for state in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed", "panel"]:
		button.add_theme_stylebox_override(state, none)


func _back(node: Control, plate: String) -> Control:
	_bare(node)
	var made := Kit.plate(node, plate, 0, 0, 10, 10)
	made.show_behind_parent = true
	made.set_anchors_preset(Control.PRESET_FULL_RECT)
	made.set_offsets_preset(Control.PRESET_FULL_RECT)
	node.move_child(made, 0)
	return made


func wear(owner_ui) -> void:
	ui = owner_ui
	for button in [ui.menu_button, ui.reset_button, ui.sound_button, ui.camera_button, ui.overview_button]:
		_back(button, "key")
		button.add_theme_font_override("font", Kit.EXTRA)
		button.add_theme_color_override("font_color", Kit.WHITE)
	_back(ui.next_button, "gold")
	ui.next_button.add_theme_font_override("font", Kit.BLACK)
	ui.next_button.add_theme_font_size_override("font_size", 24)
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		ui.next_button.add_theme_color_override(state, Kit.GOLD_INK)
	_back(ui.board, "hero")
	_back(ui.summary, "goldcard")
	for label in [ui.board_you, ui.board_them]:
		label.add_theme_font_override("font", Kit.EXTRA)
		label.add_theme_color_override("font_color", Kit.WHITE)
		label.add_theme_constant_override("outline_size", 0)
	ui.board_race.add_theme_font_override("font", Kit.EXTRA)
	ui.board_race.add_theme_color_override("font_color", Kit.SOFT)
	ui.board_race.add_theme_constant_override("outline_size", 0)
	ui.board_score.add_theme_constant_override("outline_size", 0)
	for label in [ui.summary_title, ui.summary_shots, ui.summary_detail]:
		label.add_theme_font_override("font", Kit.BLACK if label != ui.summary_detail else Kit.EXTRA)
	ui.summary_shots.add_theme_constant_override("outline_size", 0)
	ui.callout_title.add_theme_font_override("font", Kit.BLACK)
	ui.callout_detail.add_theme_font_override("font", Kit.EXTRA)
	for child in ui.callout.get_children():
		if child is Panel:
			_back(child, "goldcard")
			break
	var tube := TubeScript.new()
	tube.wear(ui)
	var glass := _back(ui.weather_box, "key")
	glass.name = "Glass"
	_mph = Kit.text(ui.weather_box, "", 0, 38, 50, 18, 12, Kit.WHITE, "extra", HORIZONTAL_ALIGNMENT_CENTER)
	_card = Kit.area(ui, 14, 700, 236, 62)
	Kit.plate(_card, "hero", 0, 0, 236, 62)
	_say = Kit.text(_card, "", 14, 9, 210, 25, 17)
	_more = Kit.text(_card, "", 14, 33, 210, 20, 13.5, Kit.SOFT, "bold")
	_card.visible = false
	for old in [ui.status_label, ui.score_label]:
		old.modulate.a = 0.0
	_pause_mark()
	_head_mark()


## The view from overhead.
func _head_mark() -> void:
	var lens := TextureRect.new()
	lens.texture = Kit.tex("ui/i_lens.webp")
	lens.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lens.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	lens.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	lens.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.overview_button.add_child(lens)
	lens.set_anchors_preset(Control.PRESET_FULL_RECT)
	lens.offset_left = 8.0
	lens.offset_right = -8.0
	lens.offset_top = 5.0
	lens.offset_bottom = -9.0


func _pause_mark() -> void:
	ui.menu_button.text = ""
	var mark := Control.new()
	mark.name = "Mark"
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.set_anchors_preset(Control.PRESET_FULL_RECT)
	mark.draw.connect(func() -> void:
		var c := mark.size * 0.5 - Vector2(0, 1)
		var h := minf(mark.size.y * 0.36, 25.0)
		for x in [-9.0, 3.0]:
			mark.draw_rect(Rect2(c + Vector2(x * h / 25.0, -h * 0.5), Vector2(7.0 * h / 25.0, h)), Color.WHITE)
	)
	mark.resized.connect(mark.queue_redraw)
	ui.menu_button.add_child(mark)


var _pin: Control
var _pin_text: Label


## How far it is to the jack, floating over it while you line up.
func over_jack(at: Vector2, metres: float, on: bool) -> void:
	if _pin == null:
		_pin = Kit.area(ui, 0, 0, 72, 36)
		ui.move_child(_pin, 1)
		_pin.draw.connect(func() -> void:
			var w := _pin.size.x
			var box := StyleBoxFlat.new()
			box.bg_color = Color(0.03, 0.07, 0.20, 0.88)
			box.border_color = Color(1.0, 0.86, 0.42, 0.9)
			box.set_border_width_all(2)
			box.set_corner_radius_all(14)
			_pin.draw_style_box(box, Rect2(0, 0, w, 36))
			_pin.draw_colored_polygon(PackedVector2Array([Vector2(w * 0.5 - 8, 35), Vector2(w * 0.5 + 8, 35), Vector2(w * 0.5, 46)]), Color(1.0, 0.86, 0.42, 0.95))
		)
		_pin_text = Kit.text(_pin, "", 0, 0, 72, 25, 14, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
	_pin.visible = on and metres > 3.0 and not ui._range_hud
	if not _pin.visible:
		return
	_pin_text.text = "%.1f m" % metres
	_pin.position = (at - Vector2(_pin.size.x * 0.5, 48)).round()


signal bowl_wanted(slot: int)

const GameKit := preload("res://scripts/kit.gd")
const BowlScript := preload("res://scripts/bowl.gd")
var pulling := false
var _shelf_button: Control
var _shelf_face: TextureRect
var _shelf: Control
var _keeper
const PhotoScript := preload("res://scripts/premium/bowl_photo.gd")
var _studio
var _fresh := false
var _shelf_art: Array = []


## Your own bowls, one tap away in the match.
func stock_shelf(profile) -> void:
	_keeper = profile
	if profile == null or ui._range_hud:
		return
	if _shelf_button == null:
		_shelf_button = Kit.button(ui, "key", 12, 140, 48, 62, _toggle_shelf, "Change your bowl")
		_shelf_face = Kit.art(_shelf_button.face, null, 6, 4, 36, 36)
		Kit.text(_shelf_button.face, "Bowls", 0, 39, 48, 18, 11.5, Kit.WHITE, "extra", HORIZONTAL_ALIGNMENT_CENTER)
	_shelf_face.texture = _face_of(int(profile.bowl_slot))
	_place_shelf()
	ui.show_bias(ui._bias_shown)


func _face_of(slot: int) -> Texture2D:
	return _camera().of({"team": BowlScript.my_side, "skin": str(_keeper.slot_skin(slot)), "color": int(_keeper.slot_color(slot)), "slot": slot})


## The studio every button's picture comes from.
func _camera():
	if _studio == null:
		_studio = PhotoScript.new()
		_studio.name = "BowlPhotos"
		add_child(_studio)
		_studio.taken.connect(func(_key: String) -> void: _fresh = true)
	return _studio


## The bowl that is really in that side's hand.
func photo_of(team: int, bias: int) -> Texture2D:
	var kit := GameKit.from_meta(get_tree())
	if team % 2 == BowlScript.my_side and GameKit.uses_custom_bowl(kit):
		return _camera().of({"team": team, "skin": str(kit["bowl_skin"]), "color": int(kit["bowl_color"]), "slot": int(kit["bowl_slot"])})
	return _camera().of({"team": team, "bias": bias})


func photo_special(ident: String) -> Texture2D:
	return _camera().of({"special": ident})


func _hang_photos() -> void:
	_fresh = false
	ui.show_bias(ui._bias_shown)
	for chip in ui.special_buttons:
		if chip.visible:
			chip.wear(photo_special(str(chip.get_meta("special", ""))))
	if _keeper != null and _shelf_face != null:
		_shelf_face.texture = _face_of(int(_keeper.bowl_slot))
	for tile in _shelf_art:
		if is_instance_valid(tile[0]):
			tile[0].texture = _face_of(tile[1])


func _name_of(slot: int) -> String:
	var skin_id := str(_keeper.slot_skin(slot))
	if skin_id == "club" or skin_id == "standard":
		return "Club"
	return str(GameKit.skin(skin_id)["name"]).to_lower().capitalize()


func _place_shelf() -> void:
	if _shelf_button != null:
		_shelf_button.position = Vector2(ui.overview_button.position.x, ui.overview_button.position.y + 52.0 * Kit.S)


func _toggle_shelf() -> void:
	if _shelf != null:
		close_shelf()
		return
	if pulling:
		return
	_shelf_art.clear()
	_shelf = Kit.area(ui, 0, 0, 304, 142)
	_shelf.position = _shelf_button.position + Vector2(56.0 * Kit.S, -14.0 * Kit.S)
	_shelf.mouse_filter = Control.MOUSE_FILTER_STOP
	Kit.plate(_shelf, "card", 0, 0, 304, 142)
	Kit.text(_shelf, "Your bowls", 16, 9, 200, 26, 18)
	for slot in GameKit.SLOT_COUNT:
		var mine: bool = slot == int(_keeper.bowl_slot)
		var tile := Kit.button(_shelf, "gold" if mine else "navy", 12.0 + float(slot) * 71.0, 40, 67, 88, func() -> void:
			close_shelf()
			bowl_wanted.emit(slot), _name_of(slot))
		_shelf_art.append([Kit.art(tile.face, _face_of(slot), 8.5, 8, 50, 50), slot])
		var label := Kit.text(tile.face, _name_of(slot), 2, 59, 63, 22, 11, Kit.GOLD_INK if mine else Kit.WHITE, "extra", HORIZONTAL_ALIGNMENT_CENTER)
		label.clip_text = true


func close_shelf() -> void:
	if _shelf != null:
		_shelf.queue_free()
		_shelf = null


func covers(screen: Vector2) -> bool:
	for node in [_shelf_button, _shelf]:
		if node != null and is_instance_valid(node) and node.visible and node.get_global_rect().grow(6.0).has_point(screen):
			return true
	return false


## Match layout only. The range keeps its own row of five.
func lay(top: float, bottom: float, tall: float) -> void:
	var s := Kit.S
	var y := top + 2.0
	ui.menu_button.position = Vector2(12 * s, y + 5.0 * s)
	ui.menu_button.size = Vector2(48, 48) * s
	ui.reset_button.position = AWAY
	ui.sound_button.position = AWAY
	ui.overview_button.position = Vector2(12 * s, y + 66.0 * s)
	ui.overview_button.size = Vector2(48, 44) * s
	ui.board.position = Vector2(69 * s, y)
	ui.board.size = Vector2(246, 60) * s
	ui.board_you.position = Vector2(8, 16) * s
	ui.board_you.size = Vector2(66, 26) * s
	ui.board_them.position = Vector2(172, 16) * s
	ui.board_them.size = Vector2(66, 26) * s
	for label in [ui.board_you, ui.board_them]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 19)
	ui.board_race.position = Vector2(60, 38) * s
	ui.board_race.size = Vector2(126, 17) * s
	ui.board_race.add_theme_font_size_override("font_size", 16)
	score()
	ui.weather_box.position = Vector2(326 * s, y)
	ui.weather_box.size = Vector2(52, 60) * s
	ui.weather_compass.position = Vector2(9, 5) * s
	ui.weather_compass.size = Vector2(34, 34) * s
	ui._power_home = Vector2(16 * s, minf(tall * 0.40, 470.0))
	ui.power_track.position = ui._power_home
	_card.position = Vector2(14 * s, tall - bottom - 66.0 * s)
	_place_shelf()
	ui.next_button.offset_left = -181.0 * s
	ui.next_button.offset_right = 181.0 * s
	ui.next_button.offset_top = -62.0 * s - bottom
	ui.next_button.offset_bottom = -4.0 * s - bottom


func score() -> void:
	if ui.board_score.text.contains("–"):
		ui.board_score.position = Vector2(70, 4) * Kit.S
		ui.board_score.size = Vector2(106, 34) * Kit.S
		ui.board_score.add_theme_font_override("font", Kit.BLACK)
		ui.board_score.add_theme_font_size_override("font_size", 37)
		Kit.foil(ui.board_score)
	else:
		ui.board_score.material = null
		ui.board_score.add_theme_font_override("font", Kit.EXTRA)


## "SABLE TO BOWL  •  29s" reads better as a sentence.
static func plain(line: String) -> String:
	var parts := PackedStringArray()
	for bit in line.split("•"):
		var words := PackedStringArray()
		for word in bit.strip_edges().split(" ", false):
			var shouted: bool = word.length() > 1 and word == word.to_upper() and word != word.to_lower() and word != "AI"
			words.append(word.to_lower() if shouted else word)
		if words.size() > 0:
			parts.append(" ".join(words))
	var out := ", ".join(parts)
	return out.substr(0, 1).to_upper() + out.substr(1)


func _process(delta: float) -> void:
	if ui == null or _card == null:
		return
	if _fresh:
		_hang_photos()
	# The pull bar has nothing to say while an end is being counted.
	var counting: bool = ui.summary.visible and not ui._range_hud
	if counting or _counted:
		ui.power_track.modulate.a = move_toward(ui.power_track.modulate.a, 0.0 if counting else 1.0, delta * 5.0)
		_counted = counting or ui.power_track.modulate.a < 1.0
	# Clear the ground under your thumb while you draw the bowl back.
	_card.modulate.a = move_toward(_card.modulate.a, 0.0 if pulling else 1.0, delta * 7.0)
	if _shelf_button != null:
		_shelf_button.modulate.a = _card.modulate.a
		_shelf_button.visible = ui.overview_button.visible and _card.modulate.a > 0.02
	if pulling and _shelf != null:
		close_shelf()
	var race := str(ui.board_race.text)
	if race.begins_with("TO "):
		ui.board_race.text = "First to " + race.substr(3)
	elif race.ends_with("ENDS") or race.ends_with("END"):
		ui.board_race.text = race.to_lower()
	var key := "%s|%s|%s|%s" % [ui.status_label.text, ui.score_label.text, ui.status_label.visible, ui.weather_mph.text]
	if key == _seen:
		return
	_seen = key
	_mph.visible = not ui._range_hud
	_mph.text = "Still" if ui.weather_mph.text == "STILL" else "%s mph" % ui.weather_mph.text
	var line := str(ui.status_label.text)
	var under := str(ui.score_label.text)
	_card.visible = ui.status_label.visible and line.strip_edges() != ""
	if under.strip_edges() == "" and line.contains("•"):
		var cut := line.find("•")
		under = line.substr(cut + 1)
		line = line.substr(0, cut)
	_say.text = plain(line)
	_more.text = plain(under)
	var hurry: bool = ui.status_label.get_theme_color("font_color").r > 0.98
	_say.add_theme_color_override("font_color", Kit.DOWN if hurry else Kit.WHITE)
	# Long lines shrink before they are cut.
	for pair in [[_say, 17.0], [_more, 13.5]]:
		var size: float = pair[1]
		while size > 11.0 and Kit.width_of(pair[0].text, size, "black") > 208.0:
			size -= 0.5
		pair[0].add_theme_font_size_override("font_size", int(round(size * Kit.S)))
