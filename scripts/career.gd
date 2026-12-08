class_name ClubCareer
extends RefCounted

## A fake calendar year: 52 weeks, 14 league nights, cups, and a call-up path.
## Practice lives in this area. Weather is rolled per week.

const LiveFaces := preload("res://scripts/live_faces.gd")
const WeatherScript := preload("res://scripts/weather.gd")

const YOU := "You"
const VERSION := 2
const WEEKS := 52
const LEAGUE_NIGHTS := 14
const MODES: PackedStringArray = ["random", "still", "max_wind", "max_rain", "ultimate"]
const MODE_NAMES: PackedStringArray = ["RANDOM", "STILL", "MAX WIND", "MAX RAIN", "ULTIMATE"]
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


static func names() -> PackedStringArray:
	var out := PackedStringArray([YOU])
	var cap := mini(7, LiveFaces.RIVALS.size())
	for i in cap:
		out.append(str(LiveFaces.RIVALS[i]["name"]))
	return out


static func skill_of(rival: String) -> int:
	for row in LiveFaces.RIVALS:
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
	return 1


static func ai_difficulty(rival: String) -> int:
	return clampi(skill_of(rival), 0, 2)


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


static func new_season(year: int = 1) -> Dictionary:
	var people := names()
	var table := {}
	for name in people:
		table[name] = {"played": 0, "won": 0, "drawn": 0, "lost": 0, "for": 0, "against": 0}
	var cup: Array = []
	for name in people:
		cup.append(name)
	return {
		"version": VERSION,
		"year": year,
		"week": 0,
		"mode": "random",
		"fixtures": _make_year(people),
		"results": [],
		"table": table,
		"cup_alive": cup,
		"club_champ": false,
		"county_call": false,
		"county_champ": false,
		"scouted": false,
		"qualifier_ok": false,
		"national_wins": 0,
		"national_champ": false,
		"country_champ": false,
		"bulletin": "A club year. League nights, a championship, and a call if you earn it.",
	}


static func ensure(data) -> Dictionary:
	if typeof(data) != TYPE_DICTIONARY or data.is_empty():
		return new_season()
	var season: Dictionary = data
	if int(season.get("version", 1)) < VERSION:
		var fresh := new_season(maxi(1, int(season.get("year", 1))))
		fresh["mode"] = str(season.get("mode", "random"))
		if str(fresh["mode"]) == "":
			fresh["mode"] = "random"
		return fresh
	if not season.has("fixtures") or not season.has("table") or not season.has("week"):
		return new_season(maxi(1, int(season.get("year", 1))))
	var rows: Array = season.get("fixtures", [])
	if rows.size() != WEEKS:
		var fresh := new_season(maxi(1, int(season.get("year", 1))))
		fresh["mode"] = str(season.get("mode", "random"))
		return fresh
	if str(season.get("mode", "")) == "":
		season["mode"] = "random"
	return season


static func next_fixture(season: Dictionary) -> Dictionary:
	_prepare_week(season)
	var week := int(season.get("week", 0))
	if week >= WEEKS:
		return {}
	for row in season.get("fixtures", []):
		if int(row.get("week", -1)) == week:
			return row
	return {}


static func is_playable(season: Dictionary, fixture: Dictionary) -> bool:
	if fixture.is_empty():
		return false
	var kind := str(fixture.get("kind", KIND_BYE))
	if kind == KIND_BYE:
		return false
	if not _eligible(season, kind):
		return false
	return str(fixture.get("them", "")) != ""


static func format_line(fixture: Dictionary) -> String:
	var kind := str(fixture.get("kind", KIND_BYE))
	var stage := stage_title(str(fixture.get("stage", "")))
	var home := bool(fixture.get("home", true))
	var venue := "Home" if home else "Away"
	var race := "To 10" if int(fixture.get("match_index", 1)) == 2 else "Four ends"
	if kind == KIND_BYE:
		return "The others are out. The table still moves."
	if stage != "":
		return "%s · %s · %s." % [stage, venue, race]
	return "%s · %s." % [venue, race]


static func table_rows(season: Dictionary) -> Array:
	return _table_rows(season)


static func standing_lines(season: Dictionary) -> PackedStringArray:
	var rows: Array = _table_rows(season)
	var lines := PackedStringArray()
	for i in rows.size():
		var rec: Dictionary = rows[i]
		lines.append("%d  %s  %dP  %dW-%dD-%dL  SF%d SA%d  %dpts" % [
			i + 1,
			str(rec["name"]),
			int(rec["played"]),
			int(rec["won"]),
			int(rec["drawn"]),
			int(rec["lost"]),
			int(rec["for"]),
			int(rec["against"]),
			int(rec["pts"]),
		])
	return lines


static func table_place(season: Dictionary) -> int:
	var rows: Array = _table_rows(season)
	for i in rows.size():
		if str(rows[i]["name"]) == YOU:
			return i + 1
	return rows.size()


static func path_state(season: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	out.append("OPEN")
	var week := int(season.get("week", 0))
	out.append("WON" if bool(season.get("club_champ", false)) else ("LIVE" if week >= 11 and week <= 13 else "WAIT"))
	if bool(season.get("county_champ", false)):
		out.append("WON")
	elif bool(season.get("county_call", false)) or (week >= 24 and _eligible(season, KIND_COUNTY)):
		out.append("LIVE")
	else:
		out.append("LOCK")
	if bool(season.get("national_champ", false)):
		out.append("WON")
	elif bool(season.get("scouted", false)):
		out.append("LIVE")
	else:
		out.append("LOCK")
	if bool(season.get("country_champ", false)):
		out.append("WON")
	elif bool(season.get("national_champ", false)):
		out.append("LIVE")
	else:
		out.append("LOCK")
	return out


static func record_player(season: Dictionary, fixture: Dictionary, you_points: int, them_points: int, you_won: bool) -> Dictionary:
	var kind := str(fixture.get("kind", KIND_LEAGUE))
	var them := str(fixture.get("them", "Marlow"))
	fixture["done"] = true
	fixture["you_points"] = you_points
	fixture["them_points"] = them_points
	fixture["won"] = you_won
	var results: Array = season.get("results", [])
	results.append({
		"week": int(fixture.get("week", 0)),
		"kind": kind,
		"them": them,
		"you": you_points,
		"them_pts": them_points,
		"won": you_won,
	})
	season["results"] = results
	if kind == KIND_LEAGUE:
		_apply_result(season, YOU, them, you_points, them_points, you_won)
		_simulate_others(season, them)
	elif kind == KIND_CUP:
		_resolve_cup(season, them, you_won)
	elif kind == KIND_COUNTY:
		if you_won and str(fixture.get("stage", "")) == "final":
			season["county_champ"] = true
			season["bulletin"] = "County champions. The country is watching."
		elif not you_won:
			_scrub_later(season, KIND_COUNTY)
	elif kind == KIND_NATIONALS:
		if you_won:
			season["national_wins"] = int(season.get("national_wins", 0)) + 1
		if you_won and int(fixture.get("week", 0)) == 38:
			season["qualifier_ok"] = true
			season["bulletin"] = "Through. Nationals in November."
		if you_won and int(fixture.get("week", 0)) == 48:
			season["national_champ"] = true
			season["bulletin"] = "National champions. Pack for the country."
		elif not you_won:
			_scrub_later(season, KIND_NATIONALS)
			if int(fixture.get("week", 0)) >= 47:
				_scrub_later(season, KIND_COUNTRY)
	elif kind == KIND_COUNTRY:
		if you_won and str(fixture.get("stage", "")) == "final":
			season["country_champ"] = true
			season["bulletin"] = "You played for the country. That is the year."
		elif not you_won:
			_scrub_later(season, KIND_COUNTRY)
	if you_won:
		season["bulletin"] = "Beat %s  %d–%d." % [them, you_points, them_points]
	else:
		season["bulletin"] = "%s  %d–%d. Next week still comes." % [them, you_points, them_points]
	_finish_week(season)
	return season


static func advance_week(season: Dictionary, fixture: Dictionary) -> Dictionary:
	if fixture.is_empty():
		_finish_week(season)
		return season
	var kind := str(fixture.get("kind", KIND_BYE))
	fixture["done"] = true
	if kind == KIND_BYE or not _eligible(season, kind):
		season["bulletin"] = _simulate_table_week(season)
		if kind != KIND_BYE and not _eligible(season, kind):
			season["bulletin"] = _locked_line(kind) + " " + str(season.get("bulletin", ""))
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


static func _make_year(people: PackedStringArray) -> Array:
	var plan := {}
	plan[11] = {"kind": KIND_CUP, "stage": "qf"}
	plan[12] = {"kind": KIND_CUP, "stage": "sf"}
	plan[13] = {"kind": KIND_CUP, "stage": "final"}
	plan[24] = {"kind": KIND_COUNTY, "stage": "heat", "them": str(COUNTY[0]["name"])}
	plan[25] = {"kind": KIND_COUNTY, "stage": "tie", "them": str(COUNTY[1]["name"])}
	plan[26] = {"kind": KIND_COUNTY, "stage": "final", "them": str(COUNTY[2]["name"])}
	plan[36] = {"kind": KIND_NATIONALS, "stage": "qualifier", "them": str(NATIONAL[0]["name"])}
	plan[37] = {"kind": KIND_NATIONALS, "stage": "tie", "them": str(NATIONAL[1]["name"])}
	plan[38] = {"kind": KIND_NATIONALS, "stage": "final", "them": str(NATIONAL[2]["name"])}
	plan[47] = {"kind": KIND_NATIONALS, "stage": "call", "them": str(NATIONAL[1]["name"])}
	plan[48] = {"kind": KIND_NATIONALS, "stage": "final", "them": str(NATIONAL[2]["name"])}
	plan[49] = {"kind": KIND_COUNTRY, "stage": "tie", "them": str(COUNTRY[0]["name"])}
	plan[50] = {"kind": KIND_COUNTRY, "stage": "final", "them": str(COUNTRY[1]["name"])}
	plan[51] = {"kind": KIND_BYE, "stage": "end"}
	var open: Array = []
	for w in WEEKS:
		if not plan.has(w):
			open.append(w)
	var league := _league_pairs(people)
	var used := {}
	for i in league.size():
		var idx := clampi(int(float(i) * float(open.size()) / float(LEAGUE_NIGHTS)), 0, open.size() - 1)
		while used.has(idx):
			idx = (idx + 1) % open.size()
		used[idx] = true
		var week: int = open[idx]
		var pair: Dictionary = league[i]
		plan[week] = {
			"kind": KIND_LEAGUE,
			"stage": "",
			"them": str(pair["them"]),
			"home": bool(pair["home"]),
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
		packed["match_index"] = 2 if kind == KIND_NATIONALS or kind == KIND_COUNTRY else 1
		fixtures.append(packed)
	return fixtures


static func _league_pairs(people: PackedStringArray) -> Array:
	var n := people.size()
	var order: Array = []
	for i in n:
		order.append(i)
	var pairs: Array = []
	for tour in 2:
		var spinning: Array = order.duplicate()
		for _round in n - 1:
			for i in int(n / 2):
				var a: int = spinning[i]
				var b: int = spinning[n - 1 - i]
				if a != 0 and b != 0:
					continue
				var you_home := (a == 0 and tour == 0) or (b == 0 and tour == 1)
				var them_i := b if a == 0 else a
				pairs.append({"them": people[them_i], "home": you_home})
			var keep = spinning[0]
			var last = spinning[n - 1]
			for i in range(n - 1, 1, -1):
				spinning[i] = spinning[i - 1]
			spinning[1] = last
			spinning[0] = keep
	return pairs


static func _prepare_week(season: Dictionary) -> void:
	var week := int(season.get("week", 0))
	if week >= 24 and _eligible(season, KIND_COUNTY):
		season["county_call"] = true
	if week >= 36 and _eligible(season, KIND_NATIONALS):
		season["scouted"] = true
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
		if kind == KIND_COUNTY:
			season["bulletin"] = "County did not call. Top four, or the club cup, gets you in."
		elif kind == KIND_NATIONALS:
			season["bulletin"] = "No scouting call. Win county, or sit top three."
		elif kind == KIND_COUNTRY:
			season["bulletin"] = "Country shirts wait on a nationals win."


static func _assign_cup_opponent(season: Dictionary, fixture: Dictionary) -> void:
	var alive: Array = season.get("cup_alive", [])
	if alive.is_empty():
		for name in names():
			alive.append(name)
		season["cup_alive"] = alive
	var pool: Array = []
	for name in alive:
		if str(name) != YOU:
			pool.append(str(name))
	if pool.is_empty():
		for name in names():
			if name != YOU:
				pool.append(name)
	pool.shuffle()
	fixture["them"] = str(pool[0])
	fixture["home"] = true


static func _resolve_cup(season: Dictionary, them: String, you_won: bool) -> void:
	var alive: Array = []
	for name in season.get("cup_alive", []):
		if str(name) != them:
			alive.append(str(name))
	if not you_won:
		var kept: Array = []
		for name in alive:
			if str(name) != YOU:
				kept.append(str(name))
		alive = kept
		var week := int(season.get("week", 0))
		for row in season.get("fixtures", []):
			if int(row.get("week", -1)) > week and str(row.get("kind", "")) == KIND_CUP:
				row["kind"] = KIND_BYE
				row["them"] = ""
				row["stage"] = ""
		season["bulletin"] = "Out of the club cup. League nights go on."
	else:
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
			var a_won := randf() < 0.5 + 0.1 * float(skill_of(a) - skill_of(b))
			winners.append(a if a_won else b)
			i += 2
		if i < rest.size():
			winners.append(str(rest[i]))
		alive = winners
		if int(season.get("week", 0)) == 13:
			season["club_champ"] = true
			season["bulletin"] = "Club champions. County will have seen that."
	season["cup_alive"] = alive


static func _scrub_later(season: Dictionary, kind: String) -> void:
	var week := int(season.get("week", 0))
	for row in season.get("fixtures", []):
		if int(row.get("week", -1)) > week and str(row.get("kind", "")) == kind:
			row["kind"] = KIND_BYE
			row["them"] = ""
			row["stage"] = ""


static func _eligible(season: Dictionary, kind: String) -> bool:
	match kind:
		KIND_LEAGUE, KIND_CUP, KIND_BYE:
			return true
		KIND_COUNTY:
			if bool(season.get("club_champ", false)):
				return true
			return table_place(season) <= 4
		KIND_NATIONALS:
			if int(season.get("week", 0)) >= 47:
				return bool(season.get("qualifier_ok", false))
			if bool(season.get("county_champ", false)):
				return true
			if bool(season.get("club_champ", false)) and table_place(season) <= 4:
				return true
			return table_place(season) <= 3
		KIND_COUNTRY:
			return bool(season.get("national_champ", false))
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
		var place := table_place(season)
		if place == 1:
			season["bulletin"] = "Year done. You finished top of the table."
		else:
			season["bulletin"] = "Year done. You finished %s on the table." % _ordinal(place)


static func _ordinal(n: int) -> String:
	if n == 1:
		return "1st"
	if n == 2:
		return "2nd"
	if n == 3:
		return "3rd"
	return "%dth" % n


static func _blank_row() -> Dictionary:
	return {"played": 0, "won": 0, "drawn": 0, "lost": 0, "for": 0, "against": 0}


static func _points_of(rec: Dictionary) -> int:
	return int(rec.get("won", 0)) * 3 + int(rec.get("drawn", 0))


static func league_nights_played(season: Dictionary) -> int:
	return int(season.get("table", {}).get(YOU, {}).get("played", 0))


static func trophy_count(season: Dictionary) -> int:
	var n := 0
	if bool(season.get("club_champ", false)):
		n += 1
	if bool(season.get("county_champ", false)):
		n += 1
	if bool(season.get("national_champ", false)):
		n += 1
	if bool(season.get("country_champ", false)):
		n += 1
	return n


static func _table_rows(season: Dictionary) -> Array:
	var people := names()
	var rows: Array = []
	var table: Dictionary = season.get("table", {})
	for name in people:
		var rec: Dictionary = table.get(name, _blank_row())
		var shots_for := int(rec.get("for", 0))
		var shots_against := int(rec.get("against", 0))
		rows.append({
			"name": name,
			"won": int(rec.get("won", 0)),
			"drawn": int(rec.get("drawn", 0)),
			"lost": int(rec.get("lost", 0)),
			"played": int(rec.get("played", 0)),
			"diff": shots_for - shots_against,
			"for": shots_for,
			"against": shots_against,
			"pts": _points_of(rec),
		})
	rows.sort_custom(func(a, b):
		if int(a["pts"]) != int(b["pts"]):
			return int(a["pts"]) > int(b["pts"])
		if int(a["diff"]) != int(b["diff"]):
			return int(a["diff"]) > int(b["diff"])
		return int(a["for"]) > int(b["for"])
	)
	return rows


static func _apply_result(season: Dictionary, a: String, b: String, a_pts: int, b_pts: int, a_won: bool) -> void:
	var table: Dictionary = season.get("table", {})
	var left: Dictionary = table.get(a, _blank_row())
	var right: Dictionary = table.get(b, _blank_row())
	left["played"] = int(left.get("played", 0)) + 1
	right["played"] = int(right.get("played", 0)) + 1
	left["for"] = int(left.get("for", 0)) + a_pts
	left["against"] = int(left.get("against", 0)) + b_pts
	right["for"] = int(right.get("for", 0)) + b_pts
	right["against"] = int(right.get("against", 0)) + a_pts
	if a_pts == b_pts:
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
	season["table"] = table


static func _simulate_others(season: Dictionary, skip: String) -> void:
	var rest: Array = []
	for name in names():
		if name == YOU or name == skip:
			continue
		rest.append(name)
	rest.shuffle()
	var i := 0
	while i + 1 < rest.size():
		_play_ai_pair(season, str(rest[i]), str(rest[i + 1]))
		i += 2


static func _simulate_table_week(season: Dictionary) -> String:
	var rest: Array = []
	for name in names():
		if name != YOU:
			rest.append(name)
	rest.shuffle()
	if rest.size() < 2:
		return "A quiet week at the club."
	var a := str(rest[0])
	var b := str(rest[1])
	var a_won := _play_ai_pair(season, a, b)
	if rest.size() >= 4:
		_play_ai_pair(season, str(rest[2]), str(rest[3]))
	if a_won:
		return "%s beat %s. The table moved." % [a, b]
	return "%s beat %s. The table moved." % [b, a]


static func _play_ai_pair(season: Dictionary, a: String, b: String) -> bool:
	var a_chance := 0.5 + 0.12 * float(skill_of(a) - skill_of(b))
	var draw := randf() < 0.12
	var a_won := false if draw else randf() < clampf(a_chance, 0.22, 0.78)
	var a_pts := 0
	var b_pts := 0
	if draw:
		a_pts = randi_range(6, 10)
		b_pts = a_pts
	elif a_won:
		a_pts = randi_range(4, 12)
		b_pts = randi_range(1, 7)
	else:
		a_pts = randi_range(1, 7)
		b_pts = randi_range(4, 12)
	_apply_result(season, a, b, a_pts, b_pts, a_won)
	return a_won
