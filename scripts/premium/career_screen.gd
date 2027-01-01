extends "res://scripts/premium/screen.gd"

## Career home: the road through the season, tonight's match, and what it
## is worth.

const Asks := preload("res://scripts/premium/career_asks.gd")
## Where the eleven stones sit on the road picture, and how big they look.
const NODES := [
	[48.2, 316.1, 1.1], [125.5, 296.4, 1.064], [204.2, 306.1, 1.082], [281.6, 289.4, 1.052],
	[301.6, 240.5, 0.963], [234.5, 221.7, 0.928], [166.6, 211.0, 0.909], [108.9, 187.9, 0.867],
	[138.0, 152.8, 0.803], [195.0, 144.8, 0.788], [245.3, 134.6, 0.77],
]

var more := false


func build() -> void:
	var season: Dictionary = menu.profile.season()
	var fixture: Dictionary = Career.next_fixture(season)
	var done := fixture.is_empty() or str(fixture.get("stage", "")) == "end"
	if done:
		_season_over(season)
		return
	var card_block := 356.0
	var road_h := clampf(H - nav_room() - card_block - 50.0 - T, 220.0, 420.0)
	var k := W / 390.0
	var road_y := T + road_h - 372.0 * k
	backdrop("scenes/road.webp", road_y, 380.0)
	var dusk := ColorRect.new()
	dusk.color = Color("#0A1642")
	dusk.mouse_filter = MOUSE_FILTER_IGNORE
	if road_y < T - 60.0:
		Kit.put(self, dusk, 0, 0, W, T + 40.0)
		Kit.fade(self, 0, T + 40.0, W, 60, Color("#0A1642"), Color(Color("#0A1642"), 0))
	else:
		dusk.free()
		Kit.fade(self, 0, 0, W, T + 110.0, Color("#0A1642"), Color(Color("#0A1642"), 0))
	Kit.fade(self, 0, road_y + 316.0 * k, W, 66.0 * k, Color(Kit.NIGHT, 0), Kit.NIGHT)
	_road(season, fixture, road_y, k)
	column()
	head("Career", "Year %d, %s" % [int(season.get("year", 1)), Career.division_title(Career.division_of(season)).capitalize()], menu._show.bind("home"), "clock", "Week %d" % (int(fixture.get("week", 0)) + 1))
	Kit.icon_button(col, "gear", "Career settings", 330, T + 66.0, 46, menu._open_career_sheet)
	var from := T + road_h - 10.0
	var content := scroll_area(from, nav_room(), card_block + 58.0)
	_match_card(content, season, fixture, 24.0)
	scroll_ready()
	if more:
		_options(season)


func _options(season: Dictionary) -> void:
	var shut := func() -> void:
		more = false
		rebuild()
	var sheet := dim_sheet(296.0, "Career matches", shut, nav_room())
	Kit.text(sheet, "Match", 28, 56, 86, 44, 15, Kit.SOFT, "extra")
	choice(sheet, ["To 11", "4 ends", "To 21"], maxi(0, Career.RACES.find(Career.race_of(season))), 104, 56, 260, 44, func(i: int) -> void:
		menu._tap()
		menu._set_career_race(str(Career.RACES[i]))
	)
	Kit.text(sheet, "Weather", 28, 110, 86, 44, 15, Kit.SOFT, "extra")
	choice(sheet, ["Any", "Still", "Wind", "Rain", "Both"], maxi(0, Career.MODES.find(str(season.get("mode", "random")))), 104, 110, 260, 44, func(i: int) -> void:
		menu._tap()
		menu._set_career_mode(str(Career.MODES[i]))
	)
	Kit.big_button(sheet, "Done", 24, 168, 342, 54, shut)
	Kit.big_button(sheet, "Start my career again", 24, 234, 342, 44, menu._confirm_restart_career, "navy", 15)


func _road(season: Dictionary, fixture: Dictionary, road_y: float, k: float) -> void:
	var nights: Array = []
	var at := 0
	for row in season.get("fixtures", []):
		if str(row.get("kind", "bye")) == "bye" and int(row.get("week", 0)) != int(fixture.get("week", -1)):
			continue
		if int(row.get("week", 0)) == int(fixture.get("week", -1)):
			at = nights.size()
		nights.append(row)
	var first := clampi(at - 2, 0, maxi(0, nights.size() - NODES.size()))
	var hold := Kit.area(self, 0, road_y, 390, 380)
	hold.scale = Vector2(k, k)
	# Far stones first, so the near ones overlap them.
	for i in range(NODES.size() - 1, -1, -1):
		if first + i >= nights.size():
			continue
		var night: Dictionary = nights[first + i]
		var place: Array = NODES[i]
		if road_y + float(place[1]) * k < T + 92.0:
			# A short phone has no room for the far end of the road.
			continue
		var size := float(place[2])
		var now := first + i == at
		var past := bool(night.get("done", false)) and night.has("you_points")
		var stone := "next"
		var mark := str(int(night.get("week", 0)) + 1)
		if now:
			stone = "now"
		elif past:
			stone = "draw" if bool(night.get("draw", false)) else ("win" if bool(night.get("won", false)) else "loss")
			mark = {"draw": "D", "win": "W", "loss": "L"}[stone]
		elif str(night.get("kind", "")) != Career.KIND_LEAGUE:
			stone = "cup"
		var tall := (76.7 if now else 52.2) * size
		var wide := tall * 1.2
		Kit.art(hold, Kit.tex("scenes/pad_%s.webp" % stone), float(place[0]) - wide * 0.5, float(place[1]) - tall * 0.5, wide, tall)
		if now:
			var side := 62.0 * size
			Kit.bowl(hold, your_bowl(), float(place[0]) - side * 0.5, float(place[1]) - side * 0.92, side)
		else:
			var ink := Kit.WHITE if past else Color("#0B1C3E")
			var label := Kit.text(hold, mark, float(place[0]) - 20.0, float(place[1]) - 13.0, 40, 22, 14.0 * size, ink, "black", HORIZONTAL_ALIGNMENT_CENTER)
			# Lie the number down on the stone.
			label.pivot_offset = label.size * 0.5
			label.scale = Vector2(1.0, 0.82)


func _match_card(parent: Control, season: Dictionary, fixture: Dictionary, y: float) -> void:
	var them := str(fixture.get("them", ""))
	var playable := Career.is_playable(season, fixture)
	Kit.plate(parent, "card", 12, y, 366, 164)
	var place := Career.table_place(season)
	Kit.bowl(parent, your_bowl(), 24, y - 22.0, 88)
	Kit.text(parent, "You, %s" % Kit.ordinal(place), 14, y + 68.0, 108, 22, 15, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
	if playable:
		Kit.bowl(parent, "", 278, y - 22.0, 88, them)
		var where := _place_of(season, them)
		var short := them.split(" ")[0]
		Kit.text(parent, "%s, %s" % [short, Kit.ordinal(where)] if where > 0 else short, 268, y + 68.0, 108, 22, 15, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
	var title := them if playable else "No match"
	var size := 22.0
	while size > 15.0 and Kit.width_of(title, size) > 150.0:
		size -= 1.0
	Kit.text(parent, title, 116, y + 10.0, 158, 30, size, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
	var race: String = {"ends_4": "4 ends", "to_21": "first to 21"}.get(Career.race_of(season), "first to 11")
	Kit.text(parent, "%s, %s" % ["Home" if bool(fixture.get("home", true)) else "Away", race], 116, y + 38.0, 158, 20, 14, Color("#C9D8FF"), "bold", HORIZONTAL_ALIGNMENT_CENTER)
	var sky = Career.fixture_weather(season, fixture)
	var wet: bool = float(sky.rain_amount()) > 0.0
	var words := "%d mph" % int(round(float(sky.live_mph())))
	var w := Kit.width_of(words, 13.0, "extra") + 46.0
	var tag := Kit.area(parent, 195.0 - w * 0.5, y + 63.0, w, 28)
	Kit.plate(tag, "well", 0, 0, w, 28)
	Kit.icon(tag, "rain" if wet else "wind", 11, 5, 18, Color("#8FC0FF"))
	Kit.text(tag, words, 35, 0, w - 40.0, 28, 13, Kit.WHITE, "extra")
	Kit.plate(parent, "green", 24, y + 104.0, 342, 46)
	Kit.text(parent, _stakes(season, fixture, place), 30, y + 104.0, 330, 46, 15, Kit.WHITE, "extra", HORIZONTAL_ALIGNMENT_CENTER)
	y += 176.0
	if playable:
		var ask := Asks.of(season, fixture)
		Kit.plate(parent, "goldcard", 12, y, 366, 62)
		Kit.art(parent, Kit.tex("tiles/t_solo.webp"), 18, y - 4.0, 68, 58)
		Kit.text(parent, str(ask["title"]), 94, y + 9.0, 212, 24, 15)
		Kit.text(parent, "The captain is asking", 94, y + 32.0, 200, 20, 13, Kit.GOLD_SOFT, "bold")
		Kit.coin(parent, 312, y + 21.0, 20)
		Kit.text(parent, str(Asks.GOLD), 337, y, 36, 62, 18, Kit.GOLD)
		y += 74.0
	Kit.big_button(parent, "Play %s" % them if playable else "Carry on to the next week", 12, y, 366, 58, menu._play_career_week, "gold", 20 if them.length() < 14 else 18)
	y += 76.0
	var links := [["table", "Table", "career_table"], ["bag", "My green", "career_green"], ["star", "Practice", "practice"]]
	for i in links.size():
		var hit := Kit.button(parent, "navy", 12.0 + 124.0 * i, y, 118, 46, menu._show.bind(str(links[i][2])), str(links[i][1]))
		Kit.icon(hit.face, str(links[i][0]), 13, 13, 18, Kit.GOLD)
		Kit.text(hit.face, str(links[i][1]), 37, 0, 78, 45, 14, Kit.WHITE, "extra")


func _place_of(season: Dictionary, who: String) -> int:
	for row in Career.table_rows(season):
		if str(row["name"]) == who:
			return int(row["pos"])
	return 0


## Only promise what the table can actually give.
func _stakes(season: Dictionary, fixture: Dictionary, place: int) -> String:
	if not Career.is_playable(season, fixture):
		return "The club is resting this week"
	if str(fixture.get("kind", "")) != Career.KIND_LEAGUE:
		return "Knockout. Win or go home"
	var rows := Career.table_rows(season)
	var division := Career.division_of(season)
	if rows.size() <= Career.PROMOTE or int(rows[0].get("played", 0)) == 0:
		return "Start the league with a win"
	if place <= Career.PROMOTE:
		return "Win to hold your place in the top three"
	var gap := int(rows[Career.PROMOTE - 1]["pts"]) - int(rows[place - 1]["pts"])
	if division < 3 and place > rows.size() - Career.RELEGATE:
		return "Win to climb out of the drop"
	if gap < Career.WIN_PTS:
		return "Win tonight and the top three is on"
	return "%d points off the top three" % gap


func _season_over(season: Dictionary) -> void:
	var place := Career.table_place(season)
	var division := Career.division_of(season)
	var up := place <= Career.PROMOTE
	backdrop("scenes/trophy.webp", T - 6.0, 450.0)
	Kit.fade(self, 0, 0, W, 130, Color(0.02, 0.04, 0.125, 0.86), Color(0.02, 0.04, 0.125, 0))
	Kit.fade(self, 0, T + 300.0, W, 150.0 * W / 390.0, Color(Kit.NIGHT, 0), Kit.NIGHT)
	column()
	head("Year %d" % int(season.get("year", 1)), Career.division_title(division).capitalize(), menu._show.bind("home"))
	var bottom := H - nav_room()
	var y := bottom - 330.0
	Kit.fade(self, 0, y - 70.0, W, 130.0, Color(Kit.NIGHT, 0), Kit.NIGHT)
	Kit.fade(self, 0, y + 60.0, W, H - y - 60.0, Kit.NIGHT, Kit.NIGHT)
	move_child(col, -1)
	var title := "Champions" if place == 1 else ("Going up" if up and division > 1 else "%s place" % Kit.ordinal(place))
	Kit.foil(Kit.text(col, title, 10, y, 370, 62, 52, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER))
	var won := 0
	var played := 0
	for row in season.get("results", []):
		played += 1
		won += 1 if bool(row.get("won", false)) else 0
	var best := 0
	for row in season.get("results", []):
		best = maxi(best, int(row.get("you", 0)) - int(row.get("them_pts", 0)))
	var facts := [["%d" % won, "won of %d" % played], ["+%d" % best, "biggest win"], [Kit.ordinal(place), "in the table"]]
	for i in facts.size():
		_fact(14.0 + 124.0 * i, y + 74.0, 114, str(facts[i][0]), str(facts[i][1]))
	var next := "The table is final. Same division next year."
	if up and division > 1:
		next = "You start next year in Division %d." % (division - 1)
	elif up:
		next = "The county scouts have your name."
	elif division < 3 and place > Career.DIVISION_SIZE - Career.RELEGATE:
		next = "You start next year in Division %d." % (division + 1)
	Kit.plate(col, "card", 14, y + 158.0, 362, 58)
	Kit.text(col, next, 24, y + 158.0, 342, 58, 15, Kit.WHITE, "extra", HORIZONTAL_ALIGNMENT_CENTER)
	Kit.big_button(col, "Start year %d" % (int(season.get("year", 1)) + 1), 14, y + 230.0, 362, 58, menu._play_career_week)


func _fact(x: float, y: float, w: float, value: String, caption: String) -> void:
	Kit.plate(col, "card", x, y, w, 72)
	Kit.foil(Kit.text(col, value, x, y + 10.0, w, 32, 25, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER))
	Kit.text(col, caption, x, y + 42.0, w, 20, 13, Color("#C9D8FF"), "bold", HORIZONTAL_ALIGNMENT_CENTER)
