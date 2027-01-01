class_name ClubCareer
extends RefCounted

## A 52-week club year. Three local divisions of 12, a club cup, and a record that survives the new year.
## County, nationals, and the majors stay locked until a later season. Weather is rolled per week.

const LiveFaces := preload("res://scripts/live_faces.gd")
const WeatherScript := preload("res://scripts/weather.gd")
const ClubEconomy := preload("res://scripts/economy.gd")

const YOU := "You"
const VERSION := 3
const WEEKS := 52
const LEAGUE_NIGHTS := 22
const DIVISION_SIZE := 12
const PROMOTE := 3
const RELEGATE := 2
const WIN_PTS := 3
const DRAW_PTS := 1
const MODES: PackedStringArray = ["random", "still", "max_wind", "max_rain", "ultimate"]
const MODE_NAMES: PackedStringArray = ["RANDOM", "STILL", "MAX WIND", "MAX RAIN", "ULTIMATE"]
const RACES: PackedStringArray = ["to_11", "ends_4", "to_21"]
const RACE_NAMES: PackedStringArray = ["FIRST TO 11", "4 ENDS", "FIRST TO 21"]
const RINK_POOL: PackedStringArray = [
	"club", "village", "garden", "coastal", "harbour", "county",
	"alpine", "desert", "orchard", "meadow", "night", "stadium",
]
const MEND_GOLD := 5
const MEND_WEAR := 36
const PEOPLE: Array[String] = [
	"😎", "🤓", "🤠", "🥳", "😇", "🧐", "😊", "🙂",
	"😉", "😌", "😏", "😺", "🧑", "👨", "👩", "🧓",
	"👴", "👵", "👱", "👨‍🦰", "👩‍🦰", "👨‍🦱", "👩‍🦱", "👨‍🦳",
	"👩‍🦳", "🧔", "👨‍🍳", "👩‍🍳", "👨‍🌾", "👩‍🌾", "👨‍⚕️", "👩‍⚕️",
	"👨‍🎓", "👩‍🎓", "👨‍🏫", "👩‍🏫", "👨‍💼", "👩‍💼", "👨‍🔬", "👩‍🔬",
	"👨‍🎨", "👩‍🎨", "💂", "🕵️", "👷", "👨‍🔧", "👩‍🔧", "🧑‍🎤",
	"🧑‍🚀", "🧑‍⚖️", "🦸", "🧚",
]
const MONTHS: PackedStringArray = [
	"JANUARY", "FEBRUARY", "MARCH", "APRIL", "MAY", "JUNE",
	"JULY", "AUGUST", "SEPTEMBER", "OCTOBER", "NOVEMBER", "DECEMBER",
]
const KIND_LEAGUE := "league"
const KIND_BYE := "bye"
const KIND_CUP := "club_cup"
const KIND_COUNTY := "county"
const KIND_NATIONALS := "nationals"
const KIND_COUNTRY := "country"
const CUP_WEEKS: Array[int] = [18, 19, 20, 21, 22]
const END_WEEK := 51
const COUNTY := [
	{"name": "Holt", "skill": 2},
	{"name": "Pryce", "skill": 2},
	{"name": "Kell", "skill": 3},
]
const NATIONAL := [
	{"name": "Crowe", "skill": 2},
	{"name": "Vale", "skill": 3},
	{"name": "Bishop", "skill": 3},
]
const COUNTRY := [
	{"name": "Wales", "skill": 3},
	{"name": "Scotland", "skill": 3},
]
const CAST := [
	{"name": "Marlow", "skill": 0},
	{"name": "Quinn", "skill": 0},
	{"name": "Vesper", "skill": 1},
	{"name": "Nash", "skill": 1},
	{"name": "Ivy", "skill": 1},
	{"name": "Sable", "skill": 2},
	{"name": "Rook", "skill": 2},
	{"name": "Holt", "skill": 2},
	{"name": "Pryce", "skill": 2},
	{"name": "Kell", "skill": 3},
	{"name": "Crowe", "skill": 2},
	{"name": "Vale", "skill": 3},
	{"name": "Bishop", "skill": 3},
	{"name": "Wales", "skill": 3},
	{"name": "Scotland", "skill": 3},
	{"name": "Ada Fenwick", "skill": 1},
	{"name": "James Wilson", "skill": 2},
	{"name": "David Clarke", "skill": 2},
	{"name": "Peter Harris", "skill": 2},
	{"name": "Mark Evans", "skill": 1},
	{"name": "Robert Smith", "skill": 1},
	{"name": "Tom Adler", "skill": 1},
	{"name": "Leah Croft", "skill": 1},
	{"name": "Owen Blake", "skill": 0},
	{"name": "Nina Holt", "skill": 0},
	{"name": "Carl Voss", "skill": 0},
	{"name": "Ruth Hale", "skill": 2},
	{"name": "Ben Croft", "skill": 1},
	{"name": "Ned Marsh", "skill": 1},
	{"name": "Gail Porter", "skill": 2},
	{"name": "Hugh Lane", "skill": 3},
	{"name": "Tess Ward", "skill": 2},
	{"name": "Ian Cole", "skill": 1},
	{"name": "May Briggs", "skill": 0},
	{"name": "Sally Quinn", "skill": 0},
]
const RESERVE := [
	"Jo Phelps", "Sam Dyer", "Pat Keen", "Lou Ash",
	"Chris Bell", "Rita Shaw", "Glen Howe", "Eve Moss",
]


static func names() -> PackedStringArray:
	var out := PackedStringArray([YOU])
	for row in CAST:
		out.append(str(row["name"]))
	return out


static func _name_hash(ident: String) -> int:
	var h := 2166136261
	for b in ident.to_utf8_buffer():
		h = (h ^ int(b)) * 16777619
		h = h & 0x7fffffff
	return h


static func emoji_of(name: String) -> String:
	var ident := name.strip_edges()
	if ident == "" or ident == YOU:
		return "🙂"
	var assigned := {}
	var used := { "🙂": true }
	var roster: Array = []
	for row in CAST:
		roster.append(str(row["name"]))
	for extra in RESERVE:
		roster.append(str(extra))
	for row in COUNTY:
		var ident_c := str(row["name"])
		if ident_c not in roster:
			roster.append(ident_c)
	for row in NATIONAL:
		var ident_n := str(row["name"])
		if ident_n not in roster:
			roster.append(ident_n)
	for row in COUNTRY:
		var ident_k := str(row["name"])
		if ident_k not in roster:
			roster.append(ident_k)
	roster.sort()
	for who in roster:
		var h := _name_hash(str(who))
		var pick := PEOPLE[h % PEOPLE.size()]
		var guard := 0
		while used.has(pick) and guard < PEOPLE.size():
			h += 1
			pick = PEOPLE[h % PEOPLE.size()]
			guard += 1
		used[pick] = true
		assigned[str(who)] = pick
	if assigned.has(ident):
		return str(assigned[ident])
	return PEOPLE[_name_hash(ident) % PEOPLE.size()]


static func rink_id_of(name: String, yours: String = "club") -> String:
	if name == YOU or name.strip_edges() == "":
		return yours if yours != "" else "club"
	return str(RINK_POOL[_name_hash(name) % RINK_POOL.size()])


static func rink_title_of(name: String, yours: String = "club") -> String:
	var ident := rink_id_of(name, yours)
	return str(ClubEconomy.arena_of(ident).get("name", "Club green"))


static func venue_arena(season: Dictionary, fixture: Dictionary, yours: String = "club") -> String:
	if bool(fixture.get("home", true)):
		return yours if yours != "" else "club"
	return rink_id_of(str(fixture.get("them", "")), yours)


static func race_of(season: Dictionary) -> String:
	var race := str(season.get("race", "to_11"))
	if RACES.find(race) < 0:
		return "to_11"
	return race


static func race_label(race: String) -> String:
	var i := RACES.find(race)
	if i < 0:
		return "FIRST TO 11"
	return str(RACE_NAMES[i])


static func match_index_of(season: Dictionary) -> int:
	match race_of(season):
		"ends_4":
			return 1
		"to_21":
			return 3
		_:
			return 4


static func wear_of(season: Dictionary) -> int:
	return clampi(int(season.get("green_wear", 0)), 0, 100)


static func wear_line(season: Dictionary) -> String:
	var wear := wear_of(season)
	if wear >= 70:
		return "Needs a cut"
	if wear >= 35:
		return "Worn"
	return "Good"


static func mend_green(season: Dictionary) -> Dictionary:
	season["green_wear"] = maxi(0, wear_of(season) - MEND_WEAR)
	return season


static func mark_of(season: Dictionary, rival: String) -> float:
	var marks: Dictionary = season.get("marks", {})
	if marks.has(rival):
		return float(marks[rival])
	return 30.0


static func delivery_of(season: Dictionary, rival: String) -> Dictionary:
	# 0 easy, 1 medium, 2 hard. Touch is only the hard band:
	# the division leader is close to 1, the bottom of hard is near 0.
	var mark := mark_of(season, rival)
	var difficulty := 0
	if mark >= 64.0:
		difficulty = 2
	elif mark >= 38.0:
		difficulty = 1
	var touch := clampf((mark - 58.0) / 40.0, 0.0, 0.92)
	return {"mark": mark, "difficulty": difficulty, "touch": touch}


static func ai_difficulty(season: Dictionary, rival: String) -> int:
	return int(delivery_of(season, rival)["difficulty"])


static func ai_touch(season: Dictionary, rival: String) -> float:
	return float(delivery_of(season, rival)["touch"])


static func quality_line(season: Dictionary, rival: String) -> String:
	var mark := mark_of(season, rival)
	if mark >= 88.0:
		return "The one to beat. Hard, and not quite perfect."
	if mark >= 76.0:
		return "Hard. Tidy most ends, then a loose one."
	if mark >= 64.0:
		return "Hard, but the weight wanders."
	if mark >= 48.0:
		return "Steady. A medium hand."
	if mark >= 34.0:
		return "Club standard."
	return "Still learning the length."


static func skill_of(rival: String) -> int:
	for row in CAST:
		if str(row["name"]) == rival:
			return int(row.get("skill", 1))
	for row in COUNTY:
		if str(row["name"]) == rival:
			return int(row.get("skill", 2))
	for row in NATIONAL:
		if str(row["name"]) == rival:
			return int(row.get("skill", 3))
	for row in COUNTRY:
		if str(row["name"]) == rival:
			return int(row.get("skill", 3))
	for row in LiveFaces.RIVALS:
		if str(row["name"]) == rival:
			return int(row.get("skill", 1))
	return 1


static func mode_label(mode: String) -> String:
	var i := MODES.find(mode)
	if i < 0:
		return "RANDOM"
	return str(MODE_NAMES[i])


static func month_of(week: int) -> String:
	return str(MONTHS[clampi(int(float(week) * 12.0 / float(WEEKS)), 0, 11)])


static func kind_title(kind: String) -> String:
	match kind:
		KIND_LEAGUE:
			return "LEAGUE"
		KIND_CUP:
			return "CLUB CUP"
		KIND_COUNTY:
			return "COUNTY"
		KIND_NATIONALS:
			return "NATIONALS"
		KIND_COUNTRY:
			return "COUNTRY"
		_:
			return "TABLE WEEK"


static func stage_title(stage: String) -> String:
	match stage:
		"r32":
			return "Round of 32"
		"r16":
			return "Round of 16"
		"qf":
			return "Quarter-final"
		"sf":
			return "Semi-final"
		"final":
			return "Final"
		"heat":
			return "Heat"
		"tie":
			return "Tie"
		"call":
			return "Call-up"
		"qualifier":
			return "Qualifier"
		"end":
			return "Season's end"
		_:
			return ""


static func division_of(season: Dictionary) -> int:
	return clampi(int(season.get("division", 3)), 1, 3)


static func division_title(division: int) -> String:
	return "LOCAL DIVISION %d" % clampi(division, 1, 3)


static func zone_caption(division: int) -> String:
	if division <= 1:
		return "Top 3 are scouted for county. Bottom 2 go down."
	if division == 2:
		return "Top 3 are promoted. Bottom 2 go down."
	return "Top 3 are promoted. This is the floor."


static func new_season(year: int = 1) -> Dictionary:
	var opened := _opening_rosters()
	var season := _season_from_rosters(year, opened["divisions"], opened["reserve"], _fresh_record(), "random", {})
	season["bulletin"] = "The local leagues are drawn. You start in Division 3. Three points for a win."
	return season


static func roll_year(season: Dictionary) -> Dictionary:
	var moved := _move_pyramid(season)
	var record: Dictionary = moved["record"]
	var built := _season_from_rosters(
		int(season.get("year", 1)) + 1,
		moved["divisions"],
		moved["reserve"],
		record,
		str(season.get("mode", "random")),
		moved["marks"]
	)
	built["scouted"] = bool(moved.get("scouted", false))
	built["bulletin"] = str(moved.get("bulletin", "A new year."))
	built["purse_due"] = int(season.get("purse_due", 0)) + int(moved.get("gold", 0))
	built["race"] = race_of(season)
	built["green_wear"] = wear_of(season)
	return built


static func ensure(data) -> Dictionary:
	if typeof(data) != TYPE_DICTIONARY or data.is_empty():
		return new_season()
	var season: Dictionary = data
	if int(season.get("version", 1)) < VERSION:
		var fresh := new_season(maxi(1, int(season.get("year", 1))))
		fresh["mode"] = str(season.get("mode", "random"))
		if str(fresh["mode"]) == "":
			fresh["mode"] = "random"
		fresh["bulletin"] = "The local leagues are drawn. You start in Division 3."
		return _keep_record(fresh, season)
	if not season.has("fixtures") or not season.has("divisions") or not season.has("cards") or not season.has("week"):
		return _keep_record(new_season(maxi(1, int(season.get("year", 1)))), season)
	var rows: Array = season.get("fixtures", [])
	if rows.size() != WEEKS:
		var fresh := new_season(maxi(1, int(season.get("year", 1))))
		fresh["mode"] = str(season.get("mode", "random"))
		return _keep_record(fresh, season)
	if str(season.get("mode", "")) == "":
		season["mode"] = "random"
	if str(season.get("race", "")) == "" or RACES.find(str(season.get("race", ""))) < 0:
		season["race"] = "to_11"
	if not season.has("green_wear"):
		season["green_wear"] = 0
	if typeof(season.get("record", {})) != TYPE_DICTIONARY:
		season["record"] = _fresh_record()
	_ensure_marks(season)
	return season


## A season too old to carry on is drawn again, but the wins, trophies and
## unpaid gold in it are still yours.
static func _keep_record(fresh: Dictionary, old: Dictionary) -> Dictionary:
	var had: Variant = old.get("record", {})
	if typeof(had) == TYPE_DICTIONARY:
		var record: Dictionary = fresh["record"]
		for key in record:
			if not had.has(key):
				continue
			if typeof(record[key]) in [TYPE_INT, TYPE_FLOAT] and typeof(had[key]) in [TYPE_INT, TYPE_FLOAT]:
				record[key] = int(had[key])
			elif typeof(record[key]) == typeof(had[key]):
				record[key] = had[key].duplicate(true) if typeof(had[key]) in [TYPE_ARRAY, TYPE_DICTIONARY] else had[key]
	fresh["purse_due"] = maxi(0, int(old.get("purse_due", 0)))
	return fresh


static func next_fixture(season: Dictionary) -> Dictionary:
	_prepare_week(season)
	var week := int(season.get("week", 0))
	if week >= WEEKS:
		return {}
	for row in season.get("fixtures", []):
		if int(row.get("week", -1)) == week:
			return row
	return {}


static func skip_idle_weeks(season: Dictionary) -> Dictionary:
	# Empty table weeks are not a game. Jump to the next night you can bowl,
	# and keep the last real bulletin so a win is not replaced by "quiet week".
	var keep := str(season.get("bulletin", ""))
	var guard := 0
	while guard < WEEKS:
		var fixture := next_fixture(season)
		if fixture.is_empty():
			break
		if str(fixture.get("stage", "")) == "end":
			break
		if is_playable(season, fixture):
			break
		advance_week(season, fixture)
		guard += 1
	if keep != "":
		season["bulletin"] = keep
	return season


static func is_playable(season: Dictionary, fixture: Dictionary) -> bool:
	if fixture.is_empty():
		return false
	var kind := str(fixture.get("kind", KIND_BYE))
	if kind == KIND_BYE:
		return false
	if not _eligible(season, kind):
		return false
	return str(fixture.get("them", "")) != ""


static func format_line(fixture: Dictionary, season: Dictionary = {}) -> String:
	var kind := str(fixture.get("kind", KIND_BYE))
	var stage := stage_title(str(fixture.get("stage", "")))
	var home := bool(fixture.get("home", true))
	var them := str(fixture.get("them", ""))
	var yours := str(season.get("arena", "club"))
	var race := "First to 11"
	match race_of(season):
		"ends_4":
			race = "4 ends"
		"to_21":
			race = "First to 21"
		_:
			race = "First to 11"
	var green := rink_title_of(YOU if home else them, yours)
	var venue := "Home · %s" % green if home else "Away · %s" % green
	if kind == KIND_BYE:
		if str(fixture.get("stage", "")) == "end":
			return "The table is final. A new year waits."
		return "No league night. The other clubs are resting."
	if kind == KIND_LEAGUE:
		return "%s · %s · %s." % [venue, race, division_title(int(fixture.get("division", 3))).to_lower().capitalize()]
	if stage != "":
		return "%s · %s · %s." % [stage, venue, race]
	return "%s · %s." % [venue, race]


static func standing_lines(season: Dictionary) -> PackedStringArray:
	var rows: Array = table_rows(season)
	var lines := PackedStringArray()
	for row in rows:
		var rec: Dictionary = row
		lines.append("%d  %s  %dpts  %+d" % [
			int(rec["pos"]),
			str(rec["name"]),
			int(rec["pts"]),
			int(rec["gd"]),
		])
	return lines


static func table_place(season: Dictionary, division: int = -1) -> int:
	var div := division if division > 0 else division_of(season)
	var rows: Array = table_rows(season, div)
	for row in rows:
		if str(row["name"]) == YOU:
			return int(row["pos"])
	return rows.size()


static func table_rows(season: Dictionary, division: int = -1) -> Array:
	var div := division if division > 0 else division_of(season)
	var block := _block(season, div)
	var people: Array = block.get("names", [])
	var table: Dictionary = block.get("table", {})
	var rows: Array = []
	for name in people:
		var rec: Dictionary = table.get(str(name), _blank_row())
		var sf := int(rec.get("for", 0))
		var sa := int(rec.get("against", 0))
		var won := int(rec.get("won", 0))
		var drawn := int(rec.get("drawn", 0))
		rows.append({
			"name": str(name),
			"played": int(rec.get("played", 0)),
			"won": won,
			"drawn": drawn,
			"lost": int(rec.get("lost", 0)),
			"sf": sf,
			"sa": sa,
			"gd": sf - sa,
			"pts": won * WIN_PTS + drawn * DRAW_PTS,
			"you": str(name) == YOU,
		})
	rows.sort_custom(func(a, b):
		if int(a["pts"]) != int(b["pts"]):
			return int(a["pts"]) > int(b["pts"])
		if int(a["gd"]) != int(b["gd"]):
			return int(a["gd"]) > int(b["gd"])
		if int(a["sf"]) != int(b["sf"]):
			return int(a["sf"]) > int(b["sf"])
		if bool(a["you"]) != bool(b["you"]):
			return bool(a["you"])
		return str(a["name"]) < str(b["name"])
	)
	for i in rows.size():
		rows[i]["pos"] = i + 1
		rows[i]["zone"] = _zone_at(div, i, rows.size())
	return rows


static func record_line(season: Dictionary) -> String:
	var rec: Dictionary = season.get("record", _fresh_record())
	var trophies: Array = rec.get("trophies", [])
	var cup := ""
	if not trophies.is_empty():
		cup = "  ·  %d trophies" % trophies.size()
	return "CAREER  %dP  %dW  %dD  %dL  ·  %d GOLD%s" % [
		int(rec.get("played", 0)),
		int(rec.get("won", 0)),
		int(rec.get("drawn", 0)),
		int(rec.get("lost", 0)),
		int(rec.get("gold", 0)),
		cup,
	]


static func form_marks(season: Dictionary) -> PackedStringArray:
	var marks := PackedStringArray()
	var form: Array = season.get("form", [])
	for mark in form:
		marks.append(str(mark))
	while marks.size() < 5:
		marks.insert(0, "·")
	if marks.size() > 5:
		marks = marks.slice(marks.size() - 5, marks.size())
	return marks


static func path_state(season: Dictionary) -> PackedStringArray:
	var div := division_of(season)
	var out := PackedStringArray()
	out.append("OPEN" if div == 3 else "WON")
	if div == 2:
		out.append("OPEN")
	elif div < 2:
		out.append("WON")
	else:
		out.append("LOCK")
	out.append("OPEN" if div == 1 else "LOCK")
	var week := int(season.get("week", 0))
	if bool(season.get("club_champ", false)):
		out.append("WON")
	elif week >= CUP_WEEKS[0] and week <= CUP_WEEKS[CUP_WEEKS.size() - 1] and _in_cup(season):
		out.append("LIVE")
	elif week < CUP_WEEKS[0]:
		out.append("WAIT")
	else:
		out.append("LOCK")
	if bool(season.get("scouted", false)):
		out.append("LIVE")
	elif bool(season.get("watched", false)):
		out.append("WAIT")
	else:
		out.append("LOCK")
	return out


static func record_player(season: Dictionary, fixture: Dictionary, you_points: int, them_points: int, you_won: bool) -> Dictionary:
	if bool(fixture.get("done", false)):
		return season
	var kind := str(fixture.get("kind", KIND_LEAGUE))
	var them := str(fixture.get("them", "Marlow"))
	var draw := you_points == them_points
	var won := you_won and not draw
	fixture["done"] = true
	fixture["you_points"] = you_points
	fixture["them_points"] = them_points
	fixture["won"] = won
	fixture["draw"] = draw
	var results: Array = season.get("results", [])
	results.append({
		"week": int(fixture.get("week", 0)),
		"kind": kind,
		"them": them,
		"you": you_points,
		"them_pts": them_points,
		"won": won,
		"draw": draw,
	})
	season["results"] = results
	_note_form(season, won, draw)
	_note_record(season, you_points, them_points, won, draw, kind)
	if bool(fixture.get("home", true)):
		season["green_wear"] = clampi(wear_of(season) + 8, 0, 100)
	var scout_note := false
	if kind == KIND_LEAGUE:
		var div := int(fixture.get("division", division_of(season)))
		var round_index := int(fixture.get("round", 0))
		_play_scheduled(season, div, round_index, you_points, them_points, won, draw, true)
		for other in [1, 2, 3]:
			if other == div:
				continue
			_play_scheduled(season, other, round_index, 0, 0, false, false, false)
		if div == 1 and table_place(season, 1) <= PROMOTE and not bool(season.get("watched", false)):
			season["watched"] = true
			scout_note = true
	elif kind == KIND_CUP:
		_resolve_cup(season, them, won)
	if draw:
		season["bulletin"] = "Drew with %s  %d–%d." % [them, you_points, them_points]
	elif won:
		season["bulletin"] = "Beat %s  %d–%d." % [them, you_points, them_points]
	else:
		season["bulletin"] = "%s won  %d–%d." % [them, them_points, you_points]
	if bool(season.get("club_champ", false)) and kind == KIND_CUP:
		season["bulletin"] = "Club champions. Beat %s  %d–%d." % [them, you_points, them_points]
	if scout_note:
		season["bulletin"] = "A county scout was on the bank. " + str(season.get("bulletin", ""))
	_finish_week(season)
	return season


static func advance_week(season: Dictionary, fixture: Dictionary) -> Dictionary:
	if fixture.is_empty():
		_finish_week(season)
		return season
	var kind := str(fixture.get("kind", KIND_BYE))
	fixture["done"] = true
	if kind == KIND_BYE or not _eligible(season, kind):
		if str(fixture.get("stage", "")) == "end":
			season["bulletin"] = _awards_line(season)
		else:
			season["bulletin"] = "A quiet week. The table holds."
		if kind != KIND_BYE and not _eligible(season, kind):
			season["bulletin"] = _locked_line(kind)
			fixture["kind"] = KIND_BYE
			fixture["them"] = ""
	_finish_week(season)
	return season


static func fixture_weather(season: Dictionary, fixture: Dictionary) -> GreenWeather:
	var mode := str(season.get("mode", "random"))
	if mode != "random":
		return WeatherScript.roll(mode)
	if fixture.has("mph"):
		return WeatherScript.from_dict(fixture)
	return WeatherScript.roll_for_week(int(fixture.get("week", 0)), str(fixture.get("kind", KIND_LEAGUE)), mode)


static func _fresh_record() -> Dictionary:
	return {
		"played": 0,
		"won": 0,
		"drawn": 0,
		"lost": 0,
		"for": 0,
		"against": 0,
		"gold": 0,
		"trophies": [],
		"seasons": 0,
		"letters": 0,
		"best_division": 3,
	}


static func _blank_row() -> Dictionary:
	return {"played": 0, "won": 0, "drawn": 0, "lost": 0, "for": 0, "against": 0}


static func _opening_rosters() -> Dictionary:
	var ranked: Array = []
	for row in CAST:
		ranked.append({"name": str(row["name"]), "skill": int(row.get("skill", 1))})
	ranked.sort_custom(func(a, b):
		if int(a["skill"]) != int(b["skill"]):
			return int(a["skill"]) > int(b["skill"])
		return str(a["name"]) < str(b["name"])
	)
	var ordered: Array = []
	for row in ranked:
		ordered.append(str(row["name"]))
	var d1: Array = ordered.slice(0, DIVISION_SIZE)
	var d2: Array = ordered.slice(DIVISION_SIZE, DIVISION_SIZE * 2)
	var d3: Array = [YOU]
	d3.append_array(ordered.slice(DIVISION_SIZE * 2, ordered.size()))
	var reserve: Array = []
	for name in RESERVE:
		reserve.append(str(name))
	return {
		"divisions": {"1": d1, "2": d2, "3": d3},
		"reserve": reserve,
	}


static func _band(division: int) -> Vector2:
	# x is the floor of the division, y is the number one.
	if division <= 1:
		return Vector2(66.0, 96.0)
	if division == 2:
		return Vector2(42.0, 72.0)
	return Vector2(18.0, 48.0)


static func _stamp_marks(marks: Dictionary, names: Array, division: int) -> void:
	var band := _band(division)
	var ordered: Array = []
	for name in names:
		var who := str(name)
		if who == YOU or marks.has(who):
			continue
		ordered.append(who)
	if ordered.is_empty():
		return
	if ordered.size() == 1:
		marks[str(ordered[0])] = band.x
		return
	ordered.sort_custom(func(a, b):
		if skill_of(str(a)) != skill_of(str(b)):
			return skill_of(str(a)) > skill_of(str(b))
		return str(a) < str(b)
	)
	var last := float(ordered.size() - 1)
	for i in ordered.size():
		marks[str(ordered[i])] = lerpf(band.y, band.x, float(i) / last)


static func _ensure_marks(season: Dictionary) -> void:
	var marks: Dictionary = season.get("marks", {})
	if typeof(marks) != TYPE_DICTIONARY:
		marks = {}
	var divisions: Dictionary = season.get("divisions", {})
	for key in ["1", "2", "3"]:
		var block: Dictionary = divisions.get(key, {})
		_stamp_marks(marks, block.get("names", []), int(key))
	season["marks"] = marks


static func _season_from_rosters(year: int, divisions: Dictionary, reserve: Array, record: Dictionary, mode: String, marks: Dictionary) -> Dictionary:
	var packed := {}
	var cards := {}
	for key in ["1", "2", "3"]:
		var names: Array = divisions.get(key, [])
		packed[key] = {"names": names.duplicate(), "table": _blank_table(names)}
		cards[key] = _circle_rounds(names)
	var div := 3
	for key in ["1", "2", "3"]:
		var names: Array = packed[key]["names"]
		if YOU in names:
			div = int(key)
	var kept: Dictionary = record.duplicate(true)
	if div < int(kept.get("best_division", 3)):
		kept["best_division"] = div
	var cup := _cup_draw(packed)
	var kept_marks: Dictionary = marks.duplicate()
	for key in ["1", "2", "3"]:
		_stamp_marks(kept_marks, packed[key]["names"], int(key))
	return {
		"version": VERSION,
		"year": year,
		"week": 0,
		"mode": mode if mode != "" else "random",
		"division": div,
		"divisions": packed,
		"cards": cards,
		"reserve": reserve.duplicate(),
		"fixtures": _make_year(div, cards),
		"results": [],
		"form": [],
		"record": kept,
		"table": packed[str(div)]["table"],
		"cup_alive": cup,
		"club_champ": false,
		"county_call": false,
		"county_champ": false,
		"scouted": false,
		"watched": false,
		"qualifier_ok": false,
		"national_wins": 0,
		"national_champ": false,
		"country_champ": false,
		"purse_due": 0,
		"marks": kept_marks,
		"bulletin": "A new local year.",
		"race": "to_11",
		"green_wear": 0,
	}


static func _blank_table(people: Array) -> Dictionary:
	var table := {}
	for name in people:
		table[str(name)] = _blank_row()
	return table


static func _cup_draw(divisions: Dictionary) -> Array:
	var pool: Array = []
	for key in ["1", "2", "3"]:
		var block: Dictionary = divisions.get(key, {})
		for name in block.get("names", []):
			if str(name) != YOU:
				pool.append(str(name))
	pool.sort_custom(func(a, b):
		if skill_of(str(a)) != skill_of(str(b)):
			return skill_of(str(a)) < skill_of(str(b))
		return str(a) < str(b)
	)
	while pool.size() > 31:
		pool.pop_front()
	pool.append(YOU)
	pool.shuffle()
	return pool


static func _make_year(division: int, cards: Dictionary) -> Array:
	var plan := {}
	var stages := ["r32", "r16", "qf", "sf", "final"]
	for i in CUP_WEEKS.size():
		plan[CUP_WEEKS[i]] = {"kind": KIND_CUP, "stage": stages[i], "them": "", "home": true}
	plan[END_WEEK] = {"kind": KIND_BYE, "stage": "end", "them": ""}
	var open: Array = []
	for w in WEEKS:
		if plan.has(w):
			continue
		open.append(w)
	var rounds: Array = cards.get(str(division), [])
	var count := mini(LEAGUE_NIGHTS, rounds.size())
	var picks := _spread(open, count)
	for i in picks.size():
		var week: int = int(picks[i])
		var round_pairs: Array = rounds[i]
		var opp := _opponent_in(round_pairs)
		plan[week] = {
			"kind": KIND_LEAGUE,
			"stage": "",
			"them": str(opp.get("them", "")),
			"home": bool(opp.get("home", true)),
			"round": i,
			"division": division,
		}
	var fixtures: Array = []
	for w in WEEKS:
		var spec: Dictionary = plan.get(w, {"kind": KIND_BYE, "stage": ""})
		var kind := str(spec.get("kind", KIND_BYE))
		var weather := WeatherScript.roll_for_week(w, kind, "random")
		var packed: Dictionary = weather.to_dict()
		packed["week"] = w
		packed["kind"] = kind
		packed["stage"] = str(spec.get("stage", ""))
		packed["them"] = str(spec.get("them", ""))
		packed["home"] = bool(spec.get("home", w % 2 == 0))
		packed["done"] = false
		packed["round"] = int(spec.get("round", -1))
		packed["division"] = int(spec.get("division", division))
		packed["match_index"] = 1
		fixtures.append(packed)
	return fixtures


static func _spread(open: Array, count: int) -> Array:
	var used := {}
	var picks: Array = []
	if open.is_empty() or count <= 0:
		return picks
	for i in count:
		var idx := clampi(int(float(i) * float(open.size()) / float(count)), 0, open.size() - 1)
		var guard := 0
		while used.has(idx) and guard < open.size():
			idx = (idx + 1) % open.size()
			guard += 1
		used[idx] = true
		picks.append(int(open[idx]))
	picks.sort()
	return picks


static func _opponent_in(round_pairs: Array) -> Dictionary:
	for pair in round_pairs:
		var a := str(pair[0])
		var b := str(pair[1])
		if a == YOU:
			return {"them": b, "home": true}
		if b == YOU:
			return {"them": a, "home": false}
	return {"them": "", "home": true}


static func _circle_rounds(people: Array) -> Array:
	var n := people.size()
	var rounds: Array = []
	if n < 2 or n % 2 != 0:
		return rounds
	var order: Array = people.duplicate()
	for tour in 2:
		var spinning: Array = order.duplicate()
		for _round in n - 1:
			var pairs: Array = []
			for i in int(n / 2):
				var a := str(spinning[i])
				var b := str(spinning[n - 1 - i])
				if tour == 1:
					pairs.append([b, a])
				else:
					pairs.append([a, b])
			rounds.append(pairs)
			var keep = spinning[0]
			var last = spinning[n - 1]
			for i in range(n - 1, 1, -1):
				spinning[i] = spinning[i - 1]
			spinning[1] = last
			spinning[0] = keep
	return rounds


static func _prepare_week(season: Dictionary) -> void:
	var week := int(season.get("week", 0))
	var fixture := {}
	for row in season.get("fixtures", []):
		if int(row.get("week", -1)) == week:
			fixture = row
			break
	if fixture.is_empty():
		return
	var kind := str(fixture.get("kind", KIND_BYE))
	if kind == KIND_CUP and str(fixture.get("them", "")) == "":
		_assign_cup_opponent(season, fixture)
	if kind != KIND_BYE and not _eligible(season, kind):
		fixture["kind"] = KIND_BYE
		fixture["them"] = ""


static func _assign_cup_opponent(season: Dictionary, fixture: Dictionary) -> void:
	var alive: Array = season.get("cup_alive", [])
	if alive.is_empty():
		alive = _cup_draw(season.get("divisions", {}))
		season["cup_alive"] = alive
	var pool: Array = []
	for name in alive:
		if str(name) != YOU:
			pool.append(str(name))
	if pool.is_empty():
		fixture["them"] = "Marlow"
		fixture["home"] = true
		return
	pool.shuffle()
	fixture["them"] = str(pool[0])
	fixture["home"] = true


static func _resolve_cup(season: Dictionary, them: String, you_won: bool) -> void:
	var alive: Array = []
	for name in season.get("cup_alive", []):
		alive.append(str(name))
	if not you_won:
		alive.erase(YOU)
		var week := int(season.get("week", 0))
		for row in season.get("fixtures", []):
			if int(row.get("week", -1)) > week and str(row.get("kind", "")) == KIND_CUP:
				row["kind"] = KIND_BYE
				row["them"] = ""
				row["stage"] = ""
		season["bulletin"] = "Out of the club cup. The league goes on."
		season["cup_alive"] = alive
		return
	alive.erase(them)
	var rest: Array = []
	for name in alive:
		if str(name) != YOU:
			rest.append(str(name))
	rest.shuffle()
	var winners: Array = [YOU]
	var i := 0
	while i + 1 < rest.size():
		var a := str(rest[i])
		var b := str(rest[i + 1])
		var a_won := randf() < clampf(0.5 + (mark_of(season, a) - mark_of(season, b)) / 160.0, 0.24, 0.76)
		winners.append(a if a_won else b)
		i += 2
	if i < rest.size():
		winners.append(str(rest[i]))
	season["cup_alive"] = winners
	var stage := ""
	for row in season.get("fixtures", []):
		if int(row.get("week", -1)) == int(season.get("week", 0)):
			stage = str(row.get("stage", ""))
	if stage == "final":
		season["club_champ"] = true
		_add_trophy(season, "Year %d Club Cup" % int(season.get("year", 1)))
		var champ: Dictionary = season.get("record", _fresh_record())
		champ["gold"] = int(champ.get("gold", 0)) + int(ClubEconomy.GOLD_CAREER["champion"])
		season["record"] = champ
		_add_gold(season, int(ClubEconomy.GOLD_CAREER["champion"]))


static func _in_cup(season: Dictionary) -> bool:
	if bool(season.get("club_champ", false)):
		return true
	for name in season.get("cup_alive", []):
		if str(name) == YOU:
			return true
	return false


static func _eligible(season: Dictionary, kind: String) -> bool:
	match kind:
		KIND_LEAGUE, KIND_BYE:
			return true
		KIND_CUP:
			return _in_cup(season)
		KIND_COUNTY, KIND_NATIONALS, KIND_COUNTRY:
			return false
		_:
			return false


static func _locked_line(kind: String) -> String:
	match kind:
		KIND_COUNTY:
			return "No county call."
		KIND_NATIONALS:
			return "Not scouted."
		KIND_COUNTRY:
			return "No country shirt."
		_:
			return "A week off."


static func _finish_week(season: Dictionary) -> void:
	var week := int(season.get("week", 0))
	season["week"] = mini(week + 1, WEEKS)
	if int(season.get("week", 0)) >= WEEKS:
		season["bulletin"] = _awards_line(season)


static func _awards_line(season: Dictionary) -> String:
	var div := division_of(season)
	var place := table_place(season, div)
	var line := "Year done. %s on %s." % [_ordinal(place), division_title(div)]
	if div > 1 and place <= PROMOTE:
		line += " Promotion is yours if you start the new year."
	elif div < 3 and place > DIVISION_SIZE - RELEGATE:
		line += " The bottom two go down."
	elif div == 1 and place <= PROMOTE:
		line += " County have a letter ready."
	return line


static func _ordinal(n: int) -> String:
	if n == 1:
		return "1st"
	if n == 2:
		return "2nd"
	if n == 3:
		return "3rd"
	return "%dth" % n


static func _zone_at(division: int, index: int, count: int) -> String:
	if index < PROMOTE:
		return "up"
	if division < 3 and index >= count - RELEGATE:
		return "down"
	return "stay"


static func _block(season: Dictionary, division: int) -> Dictionary:
	var divisions: Dictionary = season.get("divisions", {})
	var block = divisions.get(str(division), {})
	if typeof(block) != TYPE_DICTIONARY:
		return {"names": [], "table": {}}
	return block


static func _ordered_names(season: Dictionary, division: int) -> Array:
	var names: Array = []
	for row in table_rows(season, division):
		names.append(str(row["name"]))
	return names


static func _move_pyramid(season: Dictionary) -> Dictionary:
	var d1 := _ordered_names(season, 1)
	var d2 := _ordered_names(season, 2)
	var d3 := _ordered_names(season, 3)
	var you_div := division_of(season)
	var you_place := table_place(season, you_div)
	var letter := you_div == 1 and you_place <= PROMOTE
	var up := you_div > 1 and you_place <= PROMOTE
	var down := you_div < 3 and you_place > DIVISION_SIZE - RELEGATE
	var promoted_d3: Array = d3.slice(0, PROMOTE)
	var promoted_d2: Array = d2.slice(0, PROMOTE)
	var relegated_d1: Array = d1.slice(d1.size() - RELEGATE, d1.size())
	var relegated_d2: Array = d2.slice(d2.size() - RELEGATE, d2.size())
	var d1_stay: Array = d1.slice(0, d1.size() - RELEGATE)
	var d1_next: Array = d1_stay.duplicate()
	d1_next.append_array(promoted_d2)
	var reserve: Array = []
	for name in season.get("reserve", []):
		reserve.append(str(name))
	var retired := ""
	if d1_next.size() > DIVISION_SIZE:
		var drop_from: Array = d1_stay.duplicate()
		drop_from.reverse()
		for name in drop_from:
			if str(name) == YOU:
				continue
			retired = str(name)
			d1_next.erase(retired)
			break
	if retired != "":
		reserve.append(retired)
	var d2_stay: Array = d2.slice(PROMOTE, d2.size() - RELEGATE)
	var d2_next: Array = d2_stay.duplicate()
	d2_next.append_array(relegated_d1)
	d2_next.append_array(promoted_d3)
	var d3_stay: Array = d3.slice(PROMOTE, d3.size())
	var d3_next: Array = d3_stay.duplicate()
	d3_next.append_array(relegated_d2)
	if reserve.is_empty():
		reserve.append("New Bowler %d" % int(season.get("year", 1)))
	var intake := str(reserve.pop_front())
	d3_next.append(intake)
	var marks: Dictionary = season.get("marks", {}).duplicate()
	if typeof(marks) != TYPE_DICTIONARY:
		marks = {}
	if retired != "":
		marks.erase(retired)
	marks[intake] = 18.0 + float(absi(intake.hash()) % 9)
	var record: Dictionary = season.get("record", _fresh_record()).duplicate(true)
	record["seasons"] = int(record.get("seasons", 0)) + 1
	if letter:
		record["letters"] = int(record.get("letters", 0)) + 1
	var gold := 0
	if up:
		gold += int(ClubEconomy.GOLD_CAREER["promoted"])
	var bulletin := "Another year in %s." % division_title(you_div)
	if up:
		bulletin = "Promoted to %s." % division_title(you_div - 1)
	elif down:
		bulletin = "Relegated to %s." % division_title(you_div + 1)
	if letter:
		bulletin += " County sent a letter. They are watching."
	elif bool(season.get("scouted", false)):
		bulletin += " County already know your name."
	if retired != "":
		bulletin += " %s retired from Division 1." % retired
	if intake != "":
		bulletin += " %s joins Division 3." % intake
	record["gold"] = int(record.get("gold", 0)) + gold
	return {
		"divisions": {"1": d1_next, "2": d2_next, "3": d3_next},
		"reserve": reserve,
		"record": record,
		"bulletin": bulletin,
		"gold": gold,
		"scouted": letter or bool(season.get("scouted", false)),
		"marks": marks,
	}


static func _play_scheduled(season: Dictionary, division: int, round_index: int, you_points: int, them_points: int, you_won: bool, draw: bool, apply_you: bool) -> void:
	var cards: Dictionary = season.get("cards", {})
	var rounds: Array = cards.get(str(division), [])
	if round_index < 0 or round_index >= rounds.size():
		return
	var pairs: Array = rounds[round_index]
	for pair in pairs:
		var a := str(pair[0])
		var b := str(pair[1])
		var you_here := a == YOU or b == YOU
		if you_here:
			if not apply_you:
				continue
			if a == YOU:
				_apply_result(season, division, YOU, b, you_points, them_points, you_won, draw)
			else:
				var they_won := (not draw) and (not you_won)
				_apply_result(season, division, a, YOU, them_points, you_points, they_won, draw)
		else:
			_play_ai_pair(season, division, a, b)


static func _apply_result(season: Dictionary, division: int, a: String, b: String, a_pts: int, b_pts: int, a_won: bool, draw: bool) -> void:
	var divisions: Dictionary = season.get("divisions", {})
	var block: Dictionary = divisions.get(str(division), {})
	var table: Dictionary = block.get("table", {})
	var left: Dictionary = table.get(a, _blank_row())
	var right: Dictionary = table.get(b, _blank_row())
	left["played"] = int(left.get("played", 0)) + 1
	right["played"] = int(right.get("played", 0)) + 1
	left["for"] = int(left.get("for", 0)) + a_pts
	left["against"] = int(left.get("against", 0)) + b_pts
	right["for"] = int(right.get("for", 0)) + b_pts
	right["against"] = int(right.get("against", 0)) + a_pts
	if draw:
		left["drawn"] = int(left.get("drawn", 0)) + 1
		right["drawn"] = int(right.get("drawn", 0)) + 1
	elif a_won:
		left["won"] = int(left.get("won", 0)) + 1
		right["lost"] = int(right.get("lost", 0)) + 1
	else:
		left["lost"] = int(left.get("lost", 0)) + 1
		right["won"] = int(right.get("won", 0)) + 1
	table[a] = left
	table[b] = right
	block["table"] = table
	divisions[str(division)] = block
	season["divisions"] = divisions
	if division == division_of(season):
		season["table"] = table


static func _play_ai_pair(season: Dictionary, division: int, a: String, b: String) -> void:
	var gap := mark_of(season, a) - mark_of(season, b)
	if absf(gap) <= 8.0 and randf() < 0.18:
		var tied := randi_range(3, 8)
		_apply_result(season, division, a, b, tied, tied, false, true)
		return
	var a_won := randf() < clampf(0.5 + gap / 160.0, 0.24, 0.76)
	var a_pts := randi_range(6, 12) if a_won else randi_range(1, 6)
	var b_pts := randi_range(1, 6) if a_won else randi_range(6, 12)
	_apply_result(season, division, a, b, a_pts, b_pts, a_won, false)


static func _note_form(season: Dictionary, won: bool, draw: bool) -> void:
	var form: Array = season.get("form", [])
	if draw:
		form.append("D")
	elif won:
		form.append("W")
	else:
		form.append("L")
	while form.size() > 5:
		form.pop_front()
	season["form"] = form


static func _note_record(season: Dictionary, you_points: int, them_points: int, won: bool, draw: bool, kind: String) -> void:
	var rec: Dictionary = season.get("record", _fresh_record())
	rec["played"] = int(rec.get("played", 0)) + 1
	rec["for"] = int(rec.get("for", 0)) + you_points
	rec["against"] = int(rec.get("against", 0)) + them_points
	var gold := 8
	if draw:
		rec["drawn"] = int(rec.get("drawn", 0)) + 1
		gold = int(ClubEconomy.GOLD_CAREER["draw"])
	elif won:
		rec["won"] = int(rec.get("won", 0)) + 1
		gold = int(ClubEconomy.GOLD_CAREER["cup" if kind == KIND_CUP else "win"])
	else:
		rec["lost"] = int(rec.get("lost", 0)) + 1
		gold = int(ClubEconomy.GOLD_CAREER["loss"])
	rec["gold"] = int(rec.get("gold", 0)) + gold
	season["record"] = rec
	_add_gold(season, gold)


static func _add_gold(season: Dictionary, amount: int) -> void:
	season["purse_due"] = int(season.get("purse_due", 0)) + amount


static func _add_trophy(season: Dictionary, title: String) -> void:
	var rec: Dictionary = season.get("record", _fresh_record())
	var trophies: Array = rec.get("trophies", [])
	if title not in trophies:
		trophies.append(title)
	rec["trophies"] = trophies
	season["record"] = rec
