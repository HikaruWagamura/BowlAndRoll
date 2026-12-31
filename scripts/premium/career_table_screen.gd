extends "res://scripts/premium/screen.gd"

## The league table, all three divisions.

var division := 0


func build() -> void:
	var season: Dictionary = menu.profile.season()
	var yours := Career.division_of(season)
	var shown := division if division > 0 else yours
	var rows: Array = Career.table_rows(season, shown)
	var top := Kit.area(self, 0, 0, W, T + 134.0)
	top.clip_contents = true
	Kit.art(top, Kit.tex("scenes/trophy.webp"), 0, -120.0 * W / 390.0, W, 450.0 * W / 390.0, "cover").modulate = Color(0.55, 0.55, 0.6)
	Kit.fade(self, 0, T + 134.0, W, 420, Color("#0E1B4A"), Kit.NIGHT)
	column()
	var nights := int(rows[0].get("played", 0)) if rows.size() > 0 else 0
	for row in rows:
		nights = maxi(nights, int(row.get("played", 0)))
	head("Division %d" % shown, "Night %d of %d" % [nights, Career.LEAGUE_NIGHTS], menu._show.bind("career"), "up", "Top 3 scouted" if shown == 1 else "Top 3 go up")
	tabs(T + 70.0, [["3", "Div 3"], ["2", "Div 2"], ["1", "Div 1"]], str(shown), _pick)
	var y := T + 140.0
	var heads := [["W", 218.0], ["D", 246.0], ["L", 274.0], ["+/\u2212", 306.0], ["Pts", 352.0]]
	Kit.text(col, "Bowler", 88, y, 100, 24, 13, Color("#B9CBF8"), "extra")
	for h in heads:
		Kit.text(col, str(h[0]), float(h[1]) - 22.0, y, 44, 24, 13, Color("#B9CBF8"), "extra", HORIZONTAL_ALIGNMENT_CENTER)
	var room := H - nav_room() - y - 34.0
	var each := clampf(room / maxf(1.0, rows.size()), 43.0, 48.0)
	var content := scroll_area(y + 26.0, nav_room(), each * rows.size() + 10.0)
	for i in rows.size():
		_line(content, rows[i], i * each, each - 3.0)
	scroll_ready()


func _pick(ident: String) -> void:
	division = int(ident)
	_content = null
	menu._tap()
	rebuild()


func _line(parent: Control, row: Dictionary, y: float, h: float) -> void:
	var you := bool(row.get("you", false))
	var zone := str(row.get("zone", ""))
	var pos := int(row.get("pos", 0))
	var plate_name := "line"
	if you:
		plate_name = "line_you"
	elif pos <= Career.PROMOTE:
		plate_name = "line_up"
	elif zone == "down":
		plate_name = "line_down"
	var line := Kit.area(parent, 10, y, 370, h)
	Kit.plate(line, plate_name, 0, 0, 370, h)
	Kit.text(line, str(pos), 2, 0, 40, h, 18, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
	Kit.bowl(line, your_bowl() if you else "", 42, h * 0.5 - 18.0, 35, str(row["name"]))
	Kit.text(line, str(row["name"]), 84, 0, 114, h, 15, Kit.WHITE, "extra")
	var gd := int(row.get("gd", 0))
	var cells := [[str(int(row["won"])), 208.0], [str(int(row["drawn"])), 236.0], [str(int(row["lost"])), 264.0], ["0" if gd == 0 else Kit.signed(gd), 296.0]]
	for c in cells:
		Kit.text(line, str(c[0]), float(c[1]) - 22.0, 0, 44, h, 15, Kit.WHITE, "bold", HORIZONTAL_ALIGNMENT_CENTER)
	Kit.text(line, str(int(row["pts"])), 322, 0, 42, h, 18, Kit.GOLD, "black", HORIZONTAL_ALIGNMENT_CENTER)
