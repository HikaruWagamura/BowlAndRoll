extends "res://scripts/premium/screen.gd"

## The main menu.

const Rewards := preload("res://scripts/rewards.gd")
const GoButton := preload("res://scripts/premium/go_button.gd")
const TILE := 86.0


func build() -> void:
	var profile = menu.profile
	# Short phones lose sky and grass, never the buttons.
	var lower := 60.0 + 14.0 + 60.0 + 11.0 + TILE + 10.0 + TILE + 12.0
	var play_y := H - nav_room() - lower
	# The jack stands just clear of the gold button on every phone.
	var tall := maxf(512.0 * W / 390.0, play_y + 26.0)
	var wide := tall * 1100.0 / 1297.0
	Kit.art(self, Kit.tex("scenes/home_green.webp"), (W - wide) * 0.5, play_y + 26.0 - tall, wide, tall, "fill")
	Kit.fade(self, 0, 0, W, 150, Color(0.02, 0.04, 0.125, 0.86), Color(0.02, 0.04, 0.125, 0))
	Kit.fade(self, 0, play_y - 84.0, W, 111, Color(Kit.NIGHT, 0), Kit.NIGHT)
	var under := ColorRect.new()
	under.color = Kit.NIGHT
	under.mouse_filter = MOUSE_FILTER_IGNORE
	Kit.put(self, under, 0, play_y + 26.0, W, H - play_y - 26.0)
	column()
	var y := T + 12.0

	var level := str(profile.level())
	var name_w := clampf(Kit.width_of(str(profile.player_name), 15.0, "extra") + 4.0, 86.0, 118.0)
	var pill_w := 60.0 + name_w + 9.0 + Kit.width_of(level, 21.0) + 18.0
	var me := Kit.button(col, "navy", 12, y, pill_w, 52, menu._show.bind("profile"), "Your profile")
	Kit.bowl(me.face, your_bowl(), 5, 3, 46)
	Kit.text(me.face, str(profile.player_name), 60, 6, name_w, 22, 15, Kit.WHITE, "extra")
	Kit.bar(me.face, 60, 31, name_w, 11, profile.xp_ratio(), "bar_gold")
	Kit.foil(Kit.text(me.face, level, 60.0 + name_w + 9.0, 0, 40, 52, 21))

	Kit.icon_button(col, "gear", "Settings", 334, y + 4.0, 44, menu._show.bind("settings"))
	var gold := Kit.thousands(profile.gold())
	var gold_w := Kit.width_of(gold, 16.0) + 50.0
	var purse := Kit.button(col, "navy", 326.0 - gold_w, y + 4.0, gold_w, 44, menu._show.bind("shop"), "%s gold. Open the shop" % gold)
	Kit.coin(purse.face, 9, 11, 22)
	Kit.text(purse.face, gold, 38, 0, gold_w - 42.0, 44, 16, Kit.GOLD)

	var mark_h := clampf(play_y - (y + 60.0) - 112.0, 92.0, 142.0)
	var mark_w := mark_h * 1.507
	Kit.art(col, menu.logo_tex, (390.0 - mark_w) * 0.5, y + 56.0, mark_w, mark_h)

	var play := Kit.button(col, "", 14, play_y, 362, 60, menu._open_play, "Play")
	_breathe(Kit.art(play.face, Kit.tex("ui/play_gold.webp"), -34, -34, 430, 128, "fill"))
	shine(Kit.art(play.face, Kit.tex("ui/play_gold.webp"), -34, -34, 430, 128, "fill"))
	Kit.text(play.face, "Play", 0, -1, 362, 60, 27, Kit.GOLD_INK, "black", HORIZONTAL_ALIGNMENT_CENTER).remove_theme_color_override("font_shadow_color")

	if not (profile.purse()["seen"] as Dictionary).has("pins"):
		badge(play.face, 322, -9, "New games")
	var strip_y := play_y + 74.0
	var words: PackedStringArray = menu.ranked.headline()
	var strip := Kit.button(col, "card", 14, strip_y, 362, 60, menu._show.bind("rank_home"), words[0])
	Kit.crest(strip.face, Ranked.tier(menu.ranked.rating()), 6, -7, 72)
	Kit.text(strip.face, words[0], 88, 8, 236, 24, 16)
	Kit.text(strip.face, words[1], 88, 30, 240, 20, 13, Color("#C9D8FF"), "bold")
	Kit.icon(strip.face, "right", 330, 19, 22, Color("#FFD866"))

	var tile_y := strip_y + 71.0
	_tile(14, tile_y, "red", "Live game", "First to 5", menu._open_lobby)
	_tile(200, tile_y, "purple", "Career", _career_line(), menu._show.bind("career"))
	_tile(14, tile_y + TILE + 10.0, "green", "Today", _today_line(), menu._show.bind("today"), _calls())
	_tile(200, tile_y + TILE + 10.0, "orange", "Range", GoButton.short(menu.profile, "range"), menu._launch_range)


func _tile(x: float, y: float, colour: String, title: String, sub: String, go: Callable, calls: int = 0) -> void:
	var hit := Kit.button(col, "", x, y, 176, TILE, go, title)
	# One after another, a little behind the gold button.
	shine(Kit.art(hit.face, Kit.tex("tiles/home_%s.webp" % colour), -24, -24, 224, 134, "fill"), -0.5 - (x + y) * 0.0016, 0.26)
	Kit.text(hit.face, title, 14, 20, 110, 24, 18)
	Kit.text(hit.face, sub, 14, 43, 92, 20, 13, Kit.WHITE, "bold")
	if calls > 0:
		badge(hit.face, 164, -8, str(calls))


## The glow behind the gold button swells and settles, slowly.
func _breathe(glow: TextureRect) -> void:
	glow.pivot_offset = glow.size * 0.5
	glow.modulate.a = 0.0
	var loop := glow.create_tween().set_loops()
	loop.tween_property(glow, "modulate:a", 0.75, 1.3).set_trans(Tween.TRANS_SINE)
	loop.parallel().tween_property(glow, "scale", Vector2(1.022, 1.09), 1.3).set_trans(Tween.TRANS_SINE)
	loop.tween_property(glow, "modulate:a", 0.0, 1.5).set_trans(Tween.TRANS_SINE)
	loop.parallel().tween_property(glow, "scale", Vector2.ONE, 1.5).set_trans(Tween.TRANS_SINE)


func _calls() -> int:
	return Rewards.waiting(menu.profile.purse()) + int(menu.events.calls())


func _today_line() -> String:
	var days := Rewards.run_length(menu.profile.purse())
	return "%d day run" % days if days > 0 else "Win gold"


func _career_line() -> String:
	var season: Dictionary = menu.profile.season()
	var week := int(season.get("week", 0))
	var cup := int(Career.CUP_WEEKS[0])
	if week < cup and cup - week <= 9:
		return "Cup in %d wks" % (cup - week) if cup - week > 1 else "Cup next"
	return "Week %d" % mini(week + 1, 52)
