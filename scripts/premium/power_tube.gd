extends Control

## The pull, as a tube of light: glass front, metal rim, and a line that
## climbs from blue through green and gold to red.

const STEPS := 12
var ui


func wear(owner_ui) -> void:
	ui = owner_ui
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)
	var track: Panel = ui.power_track
	track.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	track.clip_contents = false
	for child in track.get_children():
		if child != ui.power_max:
			child.self_modulate.a = 0.0
	track.add_child(self)
	track.move_child(self, 0)


func _process(_delta: float) -> void:
	var now := [ui.power_fill.size.y, size.y]
	if now != _last:
		_last = now
		queue_redraw()


var _last := []


static func heat(t: float) -> Color:
	if t < 0.40:
		return Color("#1FA8FF").lerp(Color("#2FE08A"), t / 0.40)
	if t < 0.72:
		return Color("#2FE08A").lerp(Color("#FFD23C"), (t - 0.40) / 0.32)
	return Color("#FFD23C").lerp(Color("#FF3B3B"), (t - 0.72) / 0.28)


func _pill(rect: Rect2, fill: Color, rim: Color = Color.TRANSPARENT, width: int = 0, glow: Color = Color.TRANSPARENT, spread: int = 0) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_corner_radius_all(int(rect.size.x * 0.5))
	box.corner_detail = 12
	box.border_color = rim
	box.set_border_width_all(width)
	box.shadow_color = glow
	box.shadow_size = spread
	draw_style_box(box, rect)


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 6.0 or h < 40.0:
		return
	var ratio := clampf(ui.power_fill.size.y / maxf(h - 10.0, 1.0), 0.0, 1.0)
	_pill(Rect2(-1, -1, w + 2, h + 4), Color("#04091F"), Color.TRANSPARENT, 0, Color(0, 0.01, 0.08, 0.5), 7)
	_pill(Rect2(0, 0, w, h), Color("#0A1742"), Color("#8FA9EE"), 2)
	_pill(Rect2(3, 3, w - 6, h - 6), Color("#050B26"), Color("#1D3684"), 1)
	# Marks up the inside.
	for i in STEPS:
		if i == 0:
			continue
		var y := h - 7.0 - (h - 14.0) * float(i) / STEPS
		var long := i % 3 == 0
		draw_line(Vector2(w * (0.30 if long else 0.40), y), Vector2(w * (0.70 if long else 0.60), y), Color(0.60, 0.72, 1.0, 0.42 if long else 0.22), 1.6)
	if ratio > 0.035:
		var tall := (h - 12.0) * ratio
		var left := 6.0
		var wide := w - 12.0
		var tip := heat(ratio)
		_pill(Rect2(left, h - 6.0 - tall, wide, tall), Color(tip, 0.0), Color.TRANSPARENT, 0, Color(tip, 0.34), 9)
		# Round at both ends, laid in rows so every colour shows.
		var r := minf(wide * 0.5, tall * 0.5)
		var foot := h - 6.0
		var rows := 36
		var was := Vector2.ZERO
		for k in rows + 1:
			var t := float(k) / rows
			var y := foot - tall * t
			var end := minf(y - (foot - tall), foot - y)
			var half := wide * 0.5
			if end < r:
				half = wide * 0.5 - r + sqrt(maxf(r * r - (r - end) * (r - end), 0.0))
			half = maxf(half, 0.4)
			if k > 0:
				var low := heat(ratio * (t - 1.0 / rows))
				var top := heat(ratio * t)
				draw_primitive(PackedVector2Array([Vector2(w * 0.5 - was.x, was.y), Vector2(w * 0.5 + was.x, was.y), Vector2(w * 0.5 + half, y), Vector2(w * 0.5 - half, y)]), PackedColorArray([low, low, top, top]), PackedVector2Array())
			was = Vector2(half, y)
		if tall > 14.0:
			draw_line(Vector2(left + wide * 0.28, foot - tall + 7.0), Vector2(left + wide * 0.28, foot - 7.0), Color(1, 1, 1, 0.34), wide * 0.16, true)
		draw_circle(Vector2(w * 0.5, foot - tall + r * 0.9), wide * 0.34, Color(1, 1, 1, 0.85), true, -1.0, true)
	# The glass.
	draw_line(Vector2(w * 0.26, 14.0), Vector2(w * 0.26, h - 16.0), Color(1, 1, 1, 0.13), 2.4, true)
