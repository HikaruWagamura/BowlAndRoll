extends "res://scripts/premium/screen.gd"

## The main menu.

const TILE := 78.0
const GAP := 10.0


func build() -> void:
	var profile = menu.profile
	# Short phones lose sky and grass, never the buttons.
	var lower := 64.0 + 17.0 + 68.0 + 12.0 + (TILE + GAP) * 3.0 + 2.0
	var play_y := H - nav_room() - lower
	var sink := play_y - 368.0
	backdrop("scenes/home.webp", minf(-46.0 + sink, 0.0) if sink < 46.0 else 0.0, 500.0)
	Kit.fade(self, 0, 0, W, 150, Color(0.02, 0.04, 0.125, 0.86), Color(0.02, 0.04, 0.125, 0))
	Kit.fade(self, 0, play_y - 40.0, W, 130, Color(Kit.NIGHT, 0), Kit.NIGHT)
	var under := ColorRect.new()
	under.color = Kit.NIGHT
	under.mouse_filter = MOUSE_FILTER_IGNORE
	Kit.put(self, under, 0, play_y + 90.0, W, H - play_y - 90.0)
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

	Kit.big_button(col, "Play a match", 14, play_y, 362, 64, menu._open_play, "gold", 25)

	var strip_y := play_y + 81.0
	var words: PackedStringArray = menu.ranked.headline()
	var strip := Kit.button(col, "card", 14, strip_y, 362, 68, menu._show.bind("rank_home"), words[0])
	Kit.crest(strip.face, Ranked.tier(menu.ranked.rating()), 4, -8, 76)
	Kit.text(strip.face, words[0], 88, 12, 236, 24, 17)
	Kit.text(strip.face, words[1], 88, 36, 240, 20, 13, Color("#C9D8FF"), "bold")
	Kit.icon(strip.face, "right", 330, 23, 22, Color("#FFD866"))

	var tile_y := strip_y + 80.0
	_tile(14, tile_y, "tile_red", "Live game", "First to 7", "tiles/t_live.webp", 88, menu._open_lobby)
	_tile(200, tile_y, "tile_purple", "Career", _career_line(), "nav/cup.webp", 80, menu._show.bind("career"))
	_board_tile(tile_y + TILE + GAP)
	tile_y += (TILE + GAP) * 2.0
	_tile(14, tile_y, "tile_green", "Solo ends", "One bowl, one jack", "tiles/t_solo.webp", 84, menu._launch_solo)
	_tile(200, tile_y, "tile_orange", "Range", "Gold zones", "tiles/t_range.webp", 88, menu._launch_range)


func _tile(x: float, y: float, plate_name: String, title: String, sub: String, image: String, side: float, go: Callable) -> void:
	var hit := Kit.button(col, plate_name, x, y, 176, TILE, go, title)
	var clip := Kit.area(hit.face, 0, 0, 176, TILE - 5.0)
	clip.clip_contents = true
	Kit.art(clip, Kit.tex("ui/halo.png"), 14, -22, 146, 146)
	Kit.art(clip, Kit.tex(image), 178.0 - side, TILE - side * 0.86, side, side * 0.86)
	Kit.text(hit.face, title, 13, 6, 150, 26, 18)
	Kit.wrap(Kit.text(hit.face, sub, 13, 31, 84, 36, 12.5, Kit.WHITE, "bold")).vertical_alignment = VERTICAL_ALIGNMENT_TOP


## The round board, right across, with the table itself on the button.
func _board_tile(y: float) -> void:
	var hit := Kit.button(col, "goldcard", 14, y, 362, TILE, menu._open_board, "Crock and Hole")
	var clip := Kit.area(hit.face, 4, 4, 354, TILE - 13.0)
	clip.clip_contents = true
	var whole := Kit.tex("match/board_top.webp")
	var top := AtlasTexture.new()
	top.atlas = whole
	# Only the playing surface: 13 of the 17.8 inches the picture covers.
	var wide := whole.get_width() * 13.0 / 17.8
	var edge := (whole.get_width() - wide) * 0.5
	top.region = Rect2(edge, edge, wide, wide)
	var disc := Panel.new()
	disc.mouse_filter = MOUSE_FILTER_IGNORE
	disc.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var skin := StyleBoxFlat.new()
	skin.bg_color = Color("#7A3A14")
	skin.set_corner_radius_all(int(79.0 * Kit.S))
	disc.add_theme_stylebox_override("panel", skin)
	Kit.put(clip, disc, 190, -47, 158, 158)
	Kit.art(disc, top, 3, 3, 152, 152)
	Kit.art(clip, Kit.tex("match/disc_b.webp"), 206, 24, 34, 34)
	Kit.art(clip, Kit.tex("match/disc_r.webp"), 242, 5, 30, 30)
	Kit.text(hit.face, "Crock & Hole", 13, 13, 180, 28, 20)
	Kit.text(hit.face, "Flick for the 20", 13, 39, 180, 20, 13, Kit.WHITE, "bold")


func _career_line() -> String:
	var season: Dictionary = menu.profile.season()
	var week := int(season.get("week", 0))
	var cup := int(Career.CUP_WEEKS[0])
	if week < cup and cup - week <= 9:
		return "Cup in %d weeks" % (cup - week) if cup - week > 1 else "Cup next week"
	return "Division %d, week %d" % [Career.division_of(season), mini(week + 1, 52)]
