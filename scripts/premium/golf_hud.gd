extends "res://scripts/premium/pins_hud.gd"

## Crazy Bowls wears the same kit as Pins, with a golf card on it.

var _name := ""
var _par := 2


static func word_for(strokes: int, par: int) -> String:
	if strokes == 1:
		return "Hole in one!"
	match strokes - par:
		-2: return "Eagle!"
		-1: return "Birdie!"
		0: return "Par"
		1: return "Bogey"
		2: return "Double bogey"
	return "In the cup"


func _draw_top() -> void:
	_wipe(_top)
	_top = Kit.area(root, (W - 390.0) * 0.5, 0, 390, T + 150.0)
	Kit.fade(_top, (390.0 - W) * 0.5, 0, W, T + 130.0, Color(0.01, 0.02, 0.07, 0.80), Color(0.01, 0.02, 0.07, 0)).mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hit := Kit.button(_top, "navy", 14, T + 8.0, 46, 46, _pause, "Pause")
	for i in 2:
		var line := ColorRect.new()
		line.color = Color.WHITE
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		Kit.put(hit.face, line, 16.0 + 9.0 * i, 14, 5, 17)
	Kit.foil(Kit.text(_top, _name, 70, T + 6.0, 250, 34, 26, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER))
	var now := 1
	if game != null:
		now = maxi(1, game.strokes + (0 if game.rolling or game.holed or game.over else 1))
	Kit.text(_top, "Stroke %d" % now, 70, T + 39.0, 250, 22, 16, Kit.WHITE, "extra", HORIZONTAL_ALIGNMENT_CENTER)
	var chip := Kit.area(_top, 322, T + 8.0, 54, 46)
	Kit.plate(chip, "card", 0, 0, 54, 46)
	Kit.text(chip, "Par", 0, 5, 54, 16, 11, Kit.SOFT, "bold", HORIZONTAL_ALIGNMENT_CENTER)
	Kit.text(chip, str(_par), 0, 17, 54, 26, 20, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)


## One dot a stroke, in place of the card of ends.
func _ends(onto: Control, x: float, y: float, wide: float, tall: float, _size: int) -> void:
	var left: int = game.MOST
	var each := 24.0
	var start := x + (wide - each * float(left)) * 0.5
	Kit.plate(onto, "pill", start - 10.0, y + tall * 0.5 - 18.0, each * float(left) + 20.0, 36)
	for i in left:
		var dot := Panel.new()
		var skin := StyleBoxFlat.new()
		var used: bool = i < game.strokes
		skin.bg_color = Color("#F5B120") if used else Color(1, 1, 1, 0.16)
		skin.set_corner_radius_all(20)
		if i == _par - 1:
			skin.border_color = Color.WHITE
			skin.set_border_width_all(2)
		dot.add_theme_stylebox_override("panel", skin)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		Kit.put(onto, dot, start + each * float(i) + 5.0, y + tall * 0.5 - 7.0, 14, 14)


func rolling(on: bool) -> void:
	super(on)
	_draw_top()


func show_hole(title: String, par: int) -> void:
	_name = title
	_par = par
	_draw_all()
	shout("Hole 1", "Time it past the sails", "steel", 1.8)
	_wipe(_hint)
	_hint = Kit.text(root, "Pull back and let go", W * 0.5 - 180.0, H * 0.575, 360, 30, 19, Kit.WHITE, "extra", HORIZONTAL_ALIGNMENT_CENTER)


func show_sunk(strokes: int, vs: int) -> void:
	_draw_top()
	shout(word_for(strokes, strokes - vs), "%d %s" % [strokes, "stroke" if strokes == 1 else "strokes"], "gold", 2.1)


func show_end_hole(strokes: int, par: int, sunk: bool) -> void:
	_cover()
	_busy = true
	_draw_low()
	Kit.fade(_sheet, 0, 0, W, H, Color(0.01, 0.02, 0.07, 0.20), Color(0.01, 0.02, 0.07, 0.94))
	var page := Kit.area(_sheet, (W - 390.0) * 0.5, H - B - 390.0, 390, 390)
	Kit.foil(Kit.text(page, word_for(strokes, par) if sunk else "Picked up", 0, 0, 390, 54, 40, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER))
	var vs := strokes - par
	var facts := [["Strokes", str(strokes)], ["Par", str(par)], ["Score", "Even" if vs == 0 else "%+d" % vs]]
	for i in 3:
		var x := 14.0 + 122.0 * i
		Kit.plate(page, "card", x, 74, 118, 70)
		Kit.text(page, facts[i][0], x, 85, 118, 18, 13, Kit.SOFT, "bold", HORIZONTAL_ALIGNMENT_CENTER)
		Kit.text(page, facts[i][1], x, 103, 118, 32, 24, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
	Kit.text(page, "Eight more holes are on the way", 0, 160, 390, 24, 15, Kit.SOFT, "bold", HORIZONTAL_ALIGNMENT_CENTER)
	Kit.big_button(page, "Play again", 14, 204, 362, 60, func() -> void: again.emit(), "gold", 23)
	Kit.big_button(page, "Done", 14, 276, 362, 48, func() -> void: leave_requested.emit(), "navy", 16)
