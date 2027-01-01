extends "res://scripts/premium/screen.gd"

## Your friends, with a Play button on every one of them.


func attach(owner_menu) -> void:
	super(owner_menu)
	kept = [menu.friend_add_edit, menu.friend_search_box, menu.friend_join_edit]
	for edit in [menu.friend_add_edit, menu.friend_join_edit]:
		var skin := StyleBoxFlat.new()
		skin.bg_color = Color("#050B22")
		skin.border_color = Color(0.36, 0.5, 0.92, 0.6)
		skin.set_border_width_all(2)
		skin.set_corner_radius_all(int(17 * Kit.S))
		skin.content_margin_left = 22
		skin.content_margin_right = 14
		for state in ["normal", "focus"]:
			edit.add_theme_stylebox_override(state, skin)
		edit.add_theme_font_override("font", Kit.EXTRA)
		edit.add_theme_font_size_override("font_size", 23)
		edit.custom_minimum_size = Vector2.ZERO
	menu.friend_search_box.resized.connect(func() -> void:
		if visible:
			menu._redraw_soon()
	)


func build() -> void:
	backdrop("scenes/home.webp", -46.0, 500.0).modulate = Color(0.60, 0.62, 0.78)
	Kit.fade(self, 0, 0, W, 500.0 * W / 390.0, Color(0.02, 0.04, 0.125, 0.45), Kit.NIGHT)
	column()
	head("Friends", "Find them, then play them", menu._show.bind(menu.friends_back))
	var c := scroll_area(T + 74.0, B, 900.0)
	var y := 8.0
	_field(c, menu.friend_add_edit, y, "Search a name", "Find", menu._search_friend_from.bind("friend"))
	y += 64.0
	var hits: VBoxContainer = menu.friend_search_box
	if hits.get_child_count() > 0:
		var tall := hits.get_combined_minimum_size().y / Kit.S
		Kit.put(c, hits, 14, y, 362, tall)
		y += tall + 14.0
	else:
		add_child(hits)
		hits.visible = true
		hits.position = Vector2(-2000, 0)
	var mates: Array = Array(menu.profile.friends)
	Kit.text(c, "Your friends", 18, y, 240, 30, 21)
	y += 38.0
	if mates.is_empty():
		Kit.plate(c, "card", 14, y, 362, 164)
		Kit.art(c, Kit.tex("tiles/t_live.webp"), 135, y + 8.0, 120, 100)
		Kit.text(c, "Nobody here yet", 20, y + 108.0, 350, 26, 18, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
		Kit.text(c, "Search a name, or swap a code below", 20, y + 133.0, 350, 20, 13, Kit.SOFT, "bold", HORIZONTAL_ALIGNMENT_CENTER)
		y += 178.0
	for who in mates:
		_mate(c, str(who), y)
		y += 76.0
	y += 10.0
	Kit.text(c, "Play with a code", 18, y, 240, 30, 21)
	y += 38.0
	_field(c, menu.friend_join_edit, y, "Type their code", "Join", menu._join_friend_code)
	y += 66.0
	var host := strip(c, y, 64, "Give out your code", str(menu.room_code), menu._host_friend_table)
	host.visible = true
	y += 80.0
	c.custom_minimum_size.y = y * Kit.S
	scroll_ready()


func _field(c: Control, edit: LineEdit, y: float, hint: String, words: String, go: Callable) -> void:
	edit.placeholder_text = hint
	Kit.put(c, edit, 14, y, 250, 52)
	Kit.big_button(c, words, 272, y, 104, 50, func() -> void:
		menu._tap()
		go.call()
	, "gold", 18)


func _mate(c: Control, who: String, y: float) -> void:
	var tint := Kit.bowl_tint("", who)
	Kit.plate(c, "row", 14, y, 362, 68)
	Kit.plate(c, "row_tint", 14, y, 362, 68, tint)
	Kit.bowl(c, "", 22, y + 5.0, 58, who)
	Kit.text(c, who, 92, y + 11.0, 130, 24, 17)
	var key := who.strip_edges().to_lower()
	var rating := int(menu.club_standings.get(key, {}).get("rating", Ranked.ClubRating.START))
	Kit.crest(c, Ranked.tier(rating), 90, y + 35.0, 24)
	Kit.text(c, str(rating), 117, y + 36.0, 100, 20, 14, Kit.SOFT, "bold")
	Kit.big_button(c, "Play", 236, y + 11.0, 88, 44, menu._challenge_friend.bind(who), "gold", 17)
	var off := Kit.button(c, "", 330, y + 11.0, 40, 44, menu._drop_friend.bind(who), "Remove %s" % who)
	var cross := Kit.area(off.face, 12, 14, 16, 16)
	cross.draw.connect(func() -> void:
		var s := cross.size
		cross.draw_line(Vector2.ZERO, s, Color("#C9D8FF"), 3.5, true)
		cross.draw_line(Vector2(s.x, 0), Vector2(0, s.y), Color("#C9D8FF"), 3.5, true)
	)
