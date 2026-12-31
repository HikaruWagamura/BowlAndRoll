extends "res://scripts/premium/screen.gd"

## Settings, grouped into cards.


func build() -> void:
	var profile = menu.profile
	backdrop("scenes/hall.webp", -60.0, 500.0).modulate = Color(0.55, 0.56, 0.68)
	Kit.fade(self, 0, 60, W, 380.0 * W / 390.0, Color(Kit.NIGHT, 0.1), Kit.NIGHT)
	var under := ColorRect.new()
	under.color = Kit.NIGHT
	under.mouse_filter = MOUSE_FILTER_IGNORE
	Kit.put(self, under, 0, 60.0 + 379.0 * W / 390.0, W, H)
	column()
	head("Settings", "Sound, phone and updates", menu._show.bind("profile"))
	var c := scroll_area(T + 74.0, nav_room(), 800.0)
	var y := 8.0
	var me := Kit.button(c, "goldcard", 14, y, 362, 82, menu._open_identity_sheet.bind(false), "Change your name")
	menu.face_badge(me.face, 14, 12, 56, Kit.GOLD)
	Kit.text(me.face, str(profile.player_name), 86, 15, 230, 28, 21)
	Kit.text(me.face, "Change your name", 86, 43, 230, 20, 13, Kit.GOLD_SOFT, "bold")
	Kit.icon(me.face, "right", 328, 28, 22, Kit.GOLD)
	y += 96.0
	y = _group(c, "Sound", y, 216.0)
	_toggle(c, y, "Game sounds", profile.sound, menu._toggle_sound)
	_slider(c, y + 48.0, profile.game_volume, menu._on_game_volume, profile.sound)
	_toggle(c, y + 96.0, "Music", profile.music, menu._toggle_music)
	_slider(c, y + 144.0, profile.music_volume, menu._on_music_volume, profile.music)
	y += 206.0
	y = _group(c, "This phone", y, 184.0)
	_toggle(c, y, "Buzz on contact", profile.haptics, menu._toggle_haptics)
	_toggle(c, y + 52.0, "Notifications", profile.notifications, menu._toggle_notifications)
	_toggle(c, y + 104.0, "Moving lights and effects", not bool(profile.purse().get("effects_off", false)), menu._toggle_effects)
	y += 180.0
	y = _group(c, "Game update", y, 130.0)
	var words: String = menu.update_label.text if menu.update_label != null else ""
	Kit.wrap(Kit.text(c, words.split("\n")[0], 32, y - 2.0, 326, 40, 13.5, Kit.SOFT, "bold"))
	Kit.big_button(c, menu.update_button.text if menu.update_button != null else "Check for update", 28, y + 44.0, 334, 48, menu._run_update, "navy", 17)
	y += 126.0
	y = _group(c, "How a round works", y, 128.0)
	var how := Kit.wrap(Kit.text(c, "Drag your bowl back and let go. It curves as it slows. The nearest bowl to the white jack scores, and every one of yours nearer than their best adds another.", 32, y, 326, 96, 14, Kit.SOFT, "bold"))
	how.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	y += 128.0
	c.custom_minimum_size.y = y * Kit.S
	scroll_ready()


## A titled card. Gives back where its first row goes.
func _group(c: Control, title: String, y: float, tall: float) -> float:
	Kit.text(c, title, 20, y, 300, 26, 17)
	Kit.plate(c, "card", 14, y + 30.0, 362, tall - 20.0)
	return y + 36.0


func _toggle(c: Control, y: float, words: String, on: bool, go: Callable) -> void:
	var hit := Kit.button(c, "", 14, y, 362, 50, func() -> void:
		menu._tap()
		go.call()
		menu._redraw_soon()
	, words)
	Kit.text(hit.face, words, 18, 0, 250, 50, 16, Kit.WHITE, "extra")
	var sw := Kit.area(hit.face, 286, 9, 60, 32)
	sw.draw.connect(func() -> void:
		var s := sw.size
		var r := s.y * 0.5
		var tint := Color("#2F6BFF") if on else Color("#050B22")
		sw.draw_circle(Vector2(r, r), r, tint, true, -1.0, true)
		sw.draw_circle(Vector2(s.x - r, r), r, tint, true, -1.0, true)
		sw.draw_rect(Rect2(r, 0, s.x - r * 2.0, s.y), tint)
	)
	if on:
		Kit.art(sw, Kit.tex("ui/coin.png"), 30, 2, 28, 28)
	else:
		Kit.art(sw, Kit.bowl_tex("slate"), 2, 2, 28, 28)


func _slider(c: Control, y: float, value: float, go: Callable, on: bool) -> void:
	var slider: HSlider = menu._volume_slider(value, go)
	slider.modulate.a = 1.0 if on else 0.4
	Kit.put(c, slider, 32, y + 6.0, 326, 28)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("#FFC93C")
	fill.set_corner_radius_all(6)
	for part in ["grabber_area", "grabber_area_highlight"]:
		slider.add_theme_stylebox_override(part, fill)
