class_name ClubCareer
extends RefCounted

## One club season: you plus seven named players, home and away, a table.
## Practice lives in this area. Weather is rolled per fixture.

const LiveFaces := preload("res://scripts/live_faces.gd")
const WeatherScript := preload("res://scripts/weather.gd")

const YOU := "You"
const MODES := PackedStringArray(["random", "still", "max_wind", "max_rain", "ultimate"])
const MODE_NAMES := PackedStringArray(["RANDOM", "STILL", "MAX WIND", "MAX RAIN", "ULTIMATE"])


static func names() -> PackedStringArray:
	var out := PackedStringArray([YOU])
	# You plus seven named players: 8 clubs, 14 home-and-away nights.
	var cap := mini(7, LiveFaces.RIVALS.size())
	for i in cap:
		out.append(str(LiveFaces.RIVALS[i]["name"]))
	return out


static func skill_of(rival: String) -> int:
	for row in LiveFaces.RIVALS:
		if str(row["name"]) == rival:
			return int(row.get("skill", 1))
	return 1


static func mode_label(mode: String) -> String:
	var i := MODES.find(mode)
	if i < 0:
		return "RANDOM"
	return str(MODE_NAMES[i])


static func new_season() -> Dictionary:
	var people := names()
	var table := {}
	for name in people:
		table[name] = {"played": 0, "won": 0, "lost": 0, "for": 0, "against": 0}
	return {
		"year": 1,
		"week": 0,
		"mode": "random",
		"fixtures": _make_fixtures(people),
		"results": [],
		"table": table,
	}


static func ensure(data) -> Dictionary:
	if typeof(data) != TYPE_DICTIONARY or data.is_empty() or not data.has("fixtures"):
		return new_season()
	var season: Dictionary = data
	if not season.has("table") or not season.has("week"):
		return new_season()
	if str(season.get("mode", "")) == "":
		season["mode"] = "random"
	return season


static func next_fixture(season: Dictionary) -> Dictionary:
	var week := int(season.get("week", 0))
	for row in season.get("fixtures", []):
		if int(row.get("week", -1)) == week and not bool(row.get("done", false)):
			return row
	for row in season.get("fixtures", []):
		if not bool(row.get("done", false)):
			return row
	return {}


static func standing_lines(season: Dictionary) -> PackedStringArray:
	var people := names()
	var rows: Array = []
	var table: Dictionary = season.get("table", {})
	for name in people:
		var rec: Dictionary = table.get(name, {"played": 0, "won": 0, "lost": 0, "for": 0, "against": 0})
		var diff := int(rec.get("for", 0)) - int(rec.get("against", 0))
		rows.append({
			"name": name,
			"won": int(rec.get("won", 0)),
			"lost": int(rec.get("lost", 0)),
			"played": int(rec.get("played", 0)),
			"diff": diff,
			"for": int(rec.get("for", 0)),
		})
	rows.sort_custom(func(a, b):
		if int(a["won"]) != int(b["won"]):
			return int(a["won"]) > int(b["won"])
		if int(a["diff"]) != int(b["diff"]):
			return int(a["diff"]) > int(b["diff"])
		return int(a["for"]) > int(b["for"])
	)
	var lines := PackedStringArray()
	for i in rows.size():
		var rec: Dictionary = rows[i]
		lines.append("%d  %s  %dW-%dL  %+d" % [
			i + 1,
			str(rec["name"]),
			int(rec["won"]),
			int(rec["lost"]),
			int(rec["diff"]),
		])
	return lines


static func record_player(season: Dictionary, fixture: Dictionary, you_points: int, them_points: int, you_won: bool) -> Dictionary:
	var them := str(fixture.get("them", "Marlow"))
	_apply_result(season, YOU, them, you_points, them_points, you_won)
	fixture["done"] = true
	fixture["you_points"] = you_points
	fixture["them_points"] = them_points
	var results: Array = season.get("results", [])
	results.append({
		"week": int(fixture.get("week", 0)),
		"them": them,
		"you": you_points,
		"them_pts": them_points,
		"won": you_won,
	})
	season["results"] = results
	_simulate_others(season, int(fixture.get("week", 0)), them)
	var week := int(season.get("week", 0))
	if bool(fixture.get("done", false)):
		season["week"] = mini(week + 1, 13)
	return season


static func fixture_weather(season: Dictionary, fixture: Dictionary) -> GreenWeather:
	var mode := str(season.get("mode", "random"))
	if mode != "random":
		return WeatherScript.roll(mode)
	return WeatherScript.from_dict(fixture)


static func _make_fixtures(people: PackedStringArray) -> Array:
	# Circle method, 8 teams, 7 rounds then reverse venues.
	var n := people.size()
	var order: Array = []
	for i in n:
		order.append(i)
	var fixtures: Array = []
	var week := 0
	for pass in 2:
		var spinning: Array = order.duplicate()
		for _round in n - 1:
			for i in int(n / 2):
				var a: int = spinning[i]
				var b: int = spinning[n - 1 - i]
				if a != 0 and b != 0:
					continue
				var you_home := (a == 0 and pass == 0) or (b == 0 and pass == 1)
				var them_i := b if a == 0 else a
				var weather := WeatherScript.roll("random")
				var packed: Dictionary = weather.to_dict()
				packed["week"] = week
				packed["them"] = people[them_i]
				packed["home"] = you_home
				packed["done"] = false
				fixtures.append(packed)
			week += 1
			var keep = spinning[0]
			var last = spinning[n - 1]
			for i in range(n - 1, 1, -1):
				spinning[i] = spinning[i - 1]
			spinning[1] = last
			spinning[0] = keep
	return fixtures


static func _apply_result(season: Dictionary, a: String, b: String, a_pts: int, b_pts: int, a_won: bool) -> void:
	var table: Dictionary = season.get("table", {})
	var left: Dictionary = table.get(a, {"played": 0, "won": 0, "lost": 0, "for": 0, "against": 0})
	var right: Dictionary = table.get(b, {"played": 0, "won": 0, "lost": 0, "for": 0, "against": 0})
	left["played"] = int(left.get("played", 0)) + 1
	right["played"] = int(right.get("played", 0)) + 1
	left["for"] = int(left.get("for", 0)) + a_pts
	left["against"] = int(left.get("against", 0)) + b_pts
	right["for"] = int(right.get("for", 0)) + b_pts
	right["against"] = int(right.get("against", 0)) + a_pts
	if a_won:
		left["won"] = int(left.get("won", 0)) + 1
		right["lost"] = int(right.get("lost", 0)) + 1
	else:
		left["lost"] = int(left.get("lost", 0)) + 1
		right["won"] = int(right.get("won", 0)) + 1
	table[a] = left
	table[b] = right
	season["table"] = table


static func _simulate_others(season: Dictionary, week: int, skip: String) -> void:
	var people := names()
	var rest: Array = []
	for name in people:
		if name == YOU or name == skip:
			continue
		rest.append(name)
	rest.shuffle()
	var i := 0
	while i + 1 < rest.size():
		var a := str(rest[i])
		var b := str(rest[i + 1])
		var a_skill := skill_of(a)
		var b_skill := skill_of(b)
		var a_chance := 0.5 + 0.12 * float(a_skill - b_skill)
		var a_won := randf() < clampf(a_chance, 0.22, 0.78)
		var a_pts := randi_range(4, 12) if a_won else randi_range(1, 7)
		var b_pts := randi_range(1, 7) if a_won else randi_range(4, 12)
		_apply_result(season, a, b, a_pts, b_pts, a_won)
		i += 2
