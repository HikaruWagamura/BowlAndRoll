extends Control

## Everything written on the glass in Crazy Bowls: the hole you are on, how
## many you have taken, the words when it drops, and the scorecard.

signal onward
signal again
signal home

const Kit := preload("res://scripts/premium/premium_kit.gd")
const GoButton := preload("res://scripts/premium/go_button.gd")

var ui
var pulling := false
var one_hole := false
var counts := false
var reach := 0.0
var _card: Control
var _name: Label
var _under: Label
var _count: Label
var _pop: Control
var _sheet: Control
var _reach_tag: Label
var _far := 24.0


func wear(owner_ui) -> void:
	ui = owner_ui
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)
	ui.add_child(self)
	# Just over the dark band at the top, and under everything else.
	ui.move_child(self, 1)
	_card = Kit.area(self, 69, 0, 252, 60)
	Kit.plate(_card, "card", 0, 0, 252, 60)
	_name = Kit.text(_card, "", 16, 9, 172, 24, 17)
	_under = Kit.text(_card, "", 16, 32, 172, 18, 13, Kit.SOFT, "bold")
	_count = Kit.text(_card, "0", 184, 2, 56, 40, 30, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
	Kit.foil(_count)
	Kit.text(_card, "bowls", 184, 37, 56, 16, 11.5, Kit.SOFT, "bold", HORIZONTAL_ALIGNMENT_CENTER)
	_reach_tag = Kit.text(self, "", 0, 0, 90, 26, 18)
	_reach_tag.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.16, 0.9))
	_reach_tag.add_theme_constant_override("outline_size", 9)
	_reach_tag.visible = false


func hole(row: Dictionary, strokes: int, holes: int) -> void:
	_far = float(row["reach"])
	_name.text = str(row["name"])
	_under.text = ("Hole %d of %d, par %d" % [int(row.get("place", 1)), holes, int(row["par"])]) if holes > 1 else "Par %d" % int(row["par"])
	_count.text = str(strokes)


func over_cup(at: Vector2, metres: float, on: bool) -> void:
	ui.skin.over_jack(at, metres, on and _sheet == null and not is_instance_valid(_pop))


func _process(_delta: float) -> void:
	if ui == null:
		return
	# The match bar makes way, and there is no wind here.
	ui.board.visible = false
	ui.weather_box.visible = false
	_card.position = ui.board.position + Vector2(-3.0, 0.0) * Kit.S
	var view := get_viewport_rect().size
	ui.overview_button.position = Vector2(view.x - 60.0 * Kit.S, ui.menu_button.position.y)
	ui.overview_button.size = Vector2(48, 48) * Kit.S
	_reach_tag.visible = pulling
	if pulling:
		_reach_tag.text = "%d m" % int(round(reach)) if reach >= 3.0 else "%.1f m" % reach
		_reach_tag.position = ui.power_track.position + Vector2(ui.power_track.size.x + 9.0, ui.power_track.size.y * (1.0 - clampf(reach / _far, 0.0, 1.0)) - 18.0)


func pop(big: String, small: String, hold: float = 1.5, tint: String = "gold") -> void:
	if _pop != null and is_instance_valid(_pop):
		_pop.queue_free()
	var view := get_viewport_rect().size
	_pop = Kit.area(self, 0, 0, 390, 124)
	_pop.position = Vector2((view.x - 390.0 * Kit.S) * 0.5, view.y * 0.15)
	_pop.pivot_offset = Vector2(195, 50) * Kit.S
	var size := 56.0
	while size > 28.0 and Kit.width_of(big, size) > 352.0:
		size -= 1.0
	var title := Kit.text(_pop, big, 0, 0, 390, 76, size, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
	if tint == "gold":
		Kit.foil(title)
	else:
		title.add_theme_color_override("font_color", Color(tint))
	if small != "":
		var w := Kit.width_of(small, 17.0) + 34.0
		Kit.plate(_pop, "card", 195.0 - w * 0.5, 76, w, 36)
		Kit.text(_pop, small, 0, 76, 390, 35, 17, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
	_pop.scale = Vector2(0.4, 0.4)
	_pop.modulate.a = 0.0
	var run := _pop.create_tween()
	run.set_parallel(true)
	run.tween_property(_pop, "scale", Vector2.ONE, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	run.tween_property(_pop, "modulate:a", 1.0, 0.12)
	run.chain().tween_interval(hold)
	run.chain().tween_property(_pop, "modulate:a", 0.0, 0.25)
	run.chain().tween_callback(_pop.queue_free)


static func against_par(diff: int) -> String:
	if diff == 0:
		return "Level par"
	return "%d %s par" % [absi(diff), "under" if diff < 0 else "over"]


func sheet(course: Array, card: Array, paid: int = -1) -> void:
	clear_sheet()
	if is_instance_valid(_pop):
		_pop.queue_free()
	var done := card.size() >= course.size()
	var view := get_viewport_rect().size
	var tall := view.y / Kit.S
	var wide := view.x / Kit.S
	_sheet = Control.new()
	_sheet.mouse_filter = MOUSE_FILTER_STOP
	_sheet.set_anchors_preset(PRESET_FULL_RECT)
	_sheet.z_index = 30
	ui.add_child(_sheet)
	Kit.fade(_sheet, 0, 0, wide, tall * 0.5, Color(Kit.NIGHT, 0.35), Color(Kit.NIGHT, 0.60))
	Kit.fade(_sheet, 0, tall * 0.5, wide, tall * 0.5, Color(Kit.NIGHT, 0.60), Kit.NIGHT)
	var pad: Vector2 = ui._safe_pad() / Kit.S
	var col := Kit.area(_sheet, (wide - 390.0) * 0.5, 0, 390, tall)
	var strokes := 0
	var par := 0
	for i in card.size():
		strokes += int(card[i])
		par += int(course[i]["par"])
	var row_h := 56.0
	var box := course.size() * row_h + 16.0
	var low := tall - pad.y - 132.0
	var y := maxf(pad.x + 76.0, (low - box - 150.0) * 0.5)
	Kit.text(col, "Round over" if done else "Scorecard", 0, y, 390, 28, 21, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
	Kit.foil(Kit.text(col, against_par(strokes - par), 0, y + 26.0, 390, 66, 46, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER))
	y += 106.0
	Kit.plate(col, "card", 14, y, 362, box)
	for i in course.size():
		var row: Dictionary = course[i]
		var at := y + 8.0 + i * row_h
		if i > 0:
			var rule := ColorRect.new()
			rule.color = Color(0.62, 0.72, 1.0, 0.16)
			rule.mouse_filter = MOUSE_FILTER_IGNORE
			Kit.put(col, rule, 32, at, 326, 0.8)
		var played := i < card.size()
		Kit.text(col, str(row["name"]), 34, at + 8.0, 220, 22, 17, Kit.WHITE if played else Kit.SOFT, "extra")
		Kit.text(col, "Par %d" % int(row["par"]), 34, at + 30.0, 200, 18, 13, Kit.SOFT, "bold")
		if played:
			var diff := int(card[i]) - int(row["par"])
			var tint := Kit.UP if diff < 0 else (Kit.WHITE if diff == 0 else Kit.DOWN)
			Kit.text(col, str(int(card[i])), 300, at, 58, row_h, 27, tint, "black", HORIZONTAL_ALIGNMENT_CENTER)
		else:
			Kit.text(col, "Next" if i == card.size() else "", 290, at, 78, row_h, 15, Kit.GOLD, "extra", HORIZONTAL_ALIGNMENT_CENTER)
	if paid >= 0:
		var won := "%d gold won" % paid if paid > 0 else "You have won all of today's gold here"
		var size := 17.0 if paid > 0 else 14.0
		var long := Kit.width_of(won, size) + (28.0 if paid > 0 else 0.0)
		if paid > 0:
			Kit.coin(col, 195.0 - long * 0.5, y + box + 13.0, 22)
		Kit.text(col, won, 195.0 - long * 0.5 + (28.0 if paid > 0 else 0.0), y + box + 12.0, long + 6.0, 24, size, Kit.GOLD if paid > 0 else Kit.SOFT)
	if done and counts:
		Kit.big_button(col, "See the table", 14, low, 362, 60, home.emit, "gold", 22)
		_fade_in()
		return
	if done and one_hole:
		Kit.big_button(col, "Play it again", 14, low, 362, 60, again.emit, "gold", 22)
	elif done:
		GoButton.put(col, low, "crazy", again.emit)
	else:
		var go := Kit.button(col, "", 14, low, 362, 60, onward.emit, "Next hole")
		Kit.art(go.face, Kit.tex("ui/play_gold.webp"), -34, -34, 430, 128, "fill")
		Kit.text(go.face, "Next hole", 0, -1, 362, 60, 24, Kit.GOLD_INK, "black", HORIZONTAL_ALIGNMENT_CENTER).remove_theme_color_override("font_shadow_color")
	Kit.big_button(col, "Back to the holes" if one_hole else "Done", 14, low + 72.0, 362, 52, home.emit, "navy", 18)
	_fade_in()


func _fade_in() -> void:
	_sheet.modulate.a = 0.0
	_sheet.create_tween().tween_property(_sheet, "modulate:a", 1.0, 0.25)


func clear_sheet() -> void:
	if _sheet != null and is_instance_valid(_sheet):
		_sheet.queue_free()
	_sheet = null
