extends SceneTree

## Headless checks for the local league pyramid. Run with Godot -s.


func _init() -> void:
	var failed := 0
	failed += _check_opening()
	failed += _check_tiers()
	failed += _check_calendar()
	failed += _check_points()
	failed += _check_promotion()
	failed += _check_relegation()
	failed += _check_letter()
	failed += _check_record_survives()
	failed += _check_old_save()
	failed += _check_faces()
	failed += _check_race()
	if failed > 0:
		push_error("CAREER_CHECK failed %d" % failed)
		quit(1)
		return
	print("CAREER_CHECK ok")
	quit(0)


func _fail(msg: String) -> int:
	push_error(msg)
	return 1


func _check_old_save() -> int:
	var old := ClubCareer.ensure({"version": 1, "year": 3, "record": {"won": 9, "lost": 4, "trophies": ["Year 2 Club Cup"]}, "purse_due": 7})
	var record: Dictionary = old["record"]
	if int(record["won"]) != 9 or int(record["lost"]) != 4 or record["trophies"] != ["Year 2 Club Cup"]:
		return _fail("an old save lost its record: %s" % str(record))
	if int(old["year"]) != 3 or int(old["purse_due"]) != 7 or int(old["version"]) != ClubCareer.VERSION:
		return _fail("an old save lost its year or gold")
	return 0


func _check_opening() -> int:
	var season := ClubCareer.new_season(1)
	if ClubCareer.division_of(season) != 3:
		return _fail("you should start in division 3")
	var seen := {}
	for key in ["1", "2", "3"]:
		var block: Dictionary = season["divisions"][key]
		var names: Array = block["names"]
		if names.size() != 12:
			return _fail("division %s has %d" % [key, names.size()])
		for name in names:
			if seen.has(name):
				return _fail("duplicate %s" % str(name))
			seen[name] = true
	if not seen.has(ClubCareer.YOU):
		return _fail("you are missing")
	var rounds: Array = season["cards"]["3"]
	if rounds.size() != ClubCareer.LEAGUE_NIGHTS:
		return _fail("expected 22 rounds, got %d" % rounds.size())
	return 0


func _check_tiers() -> int:
	var season := ClubCareer.new_season(1)
	var averages: Array = []
	for div in [1, 2, 3]:
		averages.append(_average_mark(season, div))
	if not (float(averages[0]) > float(averages[1]) and float(averages[1]) > float(averages[2])):
		return _fail("tier averages should rise: %s" % str(averages))
	var best := ""
	var worst := ""
	var best_mark := -1.0
	var worst_mark := 999.0
	var block: Dictionary = season["divisions"]["1"]
	for name in block["names"]:
		if str(name) == ClubCareer.YOU:
			continue
		var mark := ClubCareer.mark_of(season, str(name))
		if mark > best_mark:
			best_mark = mark
			best = str(name)
		if mark < worst_mark:
			worst_mark = mark
			worst = str(name)
	var top: Dictionary = ClubCareer.delivery_of(season, best)
	var tail: Dictionary = ClubCareer.delivery_of(season, worst)
	if int(top["difficulty"]) != 2 or int(tail["difficulty"]) != 2:
		return _fail("division 1 should all be hard, got %s and %s" % [str(top), str(tail)])
	if float(top["touch"]) < 0.85:
		return _fail("number one should be very good, touch %s" % str(top["touch"]))
	if float(tail["touch"]) > 0.3:
		return _fail("the bottom of hard should be loose, touch %s" % str(tail["touch"]))
	if float(top["touch"]) - float(tail["touch"]) < 0.5:
		return _fail("hard players are too alike")
	var easy := ""
	var third: Dictionary = season["divisions"]["3"]
	var low := 999.0
	for name in third["names"]:
		if str(name) == ClubCareer.YOU:
			continue
		var mark := ClubCareer.mark_of(season, str(name))
		if mark < low:
			low = mark
			easy = str(name)
	if ClubCareer.ai_difficulty(season, easy) != 0:
		return _fail("division 3 floor should be easy")
	if ClubCareer.ai_difficulty(season, best) <= ClubCareer.ai_difficulty(season, easy):
		return _fail("the top tier should outrank the floor")
	return 0


func _average_mark(season: Dictionary, division: int) -> float:
	var block: Dictionary = season["divisions"][str(division)]
	var total := 0.0
	var count := 0
	for name in block["names"]:
		if str(name) == ClubCareer.YOU:
			continue
		total += ClubCareer.mark_of(season, str(name))
		count += 1
	return total / float(maxi(count, 1))


func _check_calendar() -> int:
	var season := ClubCareer.new_season(2)
	var league := 0
	var cup := 0
	for row in season["fixtures"]:
		var kind := str(row.get("kind", ""))
		if kind == "league":
			league += 1
			if str(row.get("them", "")) == "":
				return _fail("league week %s has no opponent" % str(row.get("week")))
		elif kind == "club_cup":
			cup += 1
	if league != 22:
		return _fail("league nights %d" % league)
	if cup != 5:
		return _fail("cup rounds %d" % cup)
	return 0


func _check_points() -> int:
	seed(3)
	var season := ClubCareer.new_season(1)
	var fixture := {}
	while fixture.is_empty() or str(fixture.get("kind", "")) != "league":
		fixture = ClubCareer.next_fixture(season)
		if str(fixture.get("kind", "")) == "league" and ClubCareer.is_playable(season, fixture):
			break
		season = ClubCareer.advance_week(season, fixture)
		fixture = {}
	season = ClubCareer.record_player(season, fixture, 8, 3, true)
	var you := _you(season)
	if int(you.get("pts", 0)) != 3 or int(you.get("won", 0)) != 1:
		return _fail("win should be 3 points, got %s" % str(you))
	for key in ["1", "2", "3"]:
		for row in ClubCareer.table_rows(season, int(key)):
			if int(row.get("played", 0)) != 1:
				return _fail("%s played %s in division %s" % [row.get("name"), row.get("played"), key])
	fixture = {}
	while true:
		fixture = ClubCareer.next_fixture(season)
		if fixture.is_empty():
			return _fail("season ended before a second league night")
		if str(fixture.get("kind", "")) == "league" and ClubCareer.is_playable(season, fixture):
			break
		season = ClubCareer.advance_week(season, fixture)
	season = ClubCareer.record_player(season, fixture, 5, 5, false)
	you = _you(season)
	if int(you.get("drawn", 0)) != 1 or int(you.get("pts", 0)) != 4:
		return _fail("draw should add 1 point, got %s" % str(you))
	var marks := ClubCareer.form_marks(season)
	if str(marks[marks.size() - 1]) != "D":
		return _fail("form should end in a draw")
	return 0


func _check_promotion() -> int:
	var season := _paint(ClubCareer.new_season(1), 3, true)
	var rolled := ClubCareer.roll_year(season)
	if ClubCareer.division_of(rolled) != 2:
		return _fail("top of division 3 should promote, got %d" % ClubCareer.division_of(rolled))
	if not _you_in(rolled, 2):
		return _fail("you are not on the division 2 list")
	if not _sizes(rolled):
		return _fail("promotion broke a division size")
	if int(rolled.get("purse_due", 0)) != 8:
		return _fail("promotion gold missing")
	return 0


func _check_relegation() -> int:
	var season := _move_you(ClubCareer.new_season(1), 2)
	season = _paint(season, 2, false)
	var rolled := ClubCareer.roll_year(season)
	if ClubCareer.division_of(rolled) != 3:
		return _fail("bottom of division 2 should go down, got %d" % ClubCareer.division_of(rolled))
	if not _sizes(rolled):
		return _fail("relegation broke a division size")
	return 0


func _check_letter() -> int:
	var season := _move_you(ClubCareer.new_season(1), 1)
	season = _paint(season, 1, true)
	var rolled := ClubCareer.roll_year(season)
	if not bool(rolled.get("scouted", false)):
		return _fail("top three in division 1 should get the county letter")
	if ClubCareer.division_of(rolled) != 1:
		return _fail("division 1 champions stay in division 1")
	return 0


func _check_record_survives() -> int:
	seed(5)
	var season := ClubCareer.new_season(1)
	var fixture: Dictionary = ClubCareer.next_fixture(season)
	while not (str(fixture.get("kind", "")) == "league" and ClubCareer.is_playable(season, fixture)):
		season = ClubCareer.advance_week(season, fixture)
		fixture = ClubCareer.next_fixture(season)
	season = ClubCareer.record_player(season, fixture, 9, 2, true)
	var played := int(season["record"].get("played", 0))
	var rolled := ClubCareer.roll_year(season)
	if int(rolled["record"].get("played", 0)) != played:
		return _fail("career record was wiped")
	if int(rolled["record"].get("seasons", 0)) != 1:
		return _fail("season count should tick")
	if ClubCareer.table_rows(rolled)[0].get("played", 1) != 0:
		return _fail("the new year should open on a fresh table")
	return 0


func _check_faces() -> int:
	var seen := {}
	if ClubCareer.emoji_of("You") != "🙂":
		return _fail("you should keep a simple face")
	for row in ClubCareer.CAST:
		var name := str(row["name"])
		var face := ClubCareer.emoji_of(name)
		if face == "":
			return _fail("%s has no face" % name)
		if face == "🙂":
			return _fail("%s stole your face" % name)
		if seen.has(face):
			return _fail("%s and %s share a face" % [name, seen[face]])
		seen[face] = name
	if ClubCareer.emoji_of("Sally Quinn") == ClubCareer.emoji_of("Carl Voss"):
		return _fail("Sally and Carl should not share a face")
	return 0


func _check_race() -> int:
	var season := ClubCareer.new_season(1)
	if ClubCareer.race_of(season) != "to_11":
		return _fail("new career should be first to 11")
	if ClubCareer.match_index_of(season) != 4:
		return _fail("first to 11 should be match index 4")
	season = ClubCareer.skip_idle_weeks(season)
	var line := ClubCareer.format_line(ClubCareer.next_fixture(season), season)
	if line.find("First to 11") < 0:
		return _fail("fixture line should say first to 11, got %s" % line)
	if ClubCareer.rink_id_of("Sally Quinn") == "":
		return _fail("Sally needs a rink")
	return 0


func _you(season: Dictionary) -> Dictionary:
	for row in ClubCareer.table_rows(season):
		if bool(row.get("you", false)):
			return row
	return {}


func _you_in(season: Dictionary, division: int) -> bool:
	var block: Dictionary = season["divisions"][str(division)]
	return ClubCareer.YOU in block["names"]


func _sizes(season: Dictionary) -> bool:
	for key in ["1", "2", "3"]:
		var block: Dictionary = season["divisions"][key]
		if block["names"].size() != 12:
			return false
	return true


func _paint(season: Dictionary, division: int, you_top: bool) -> Dictionary:
	var block: Dictionary = season["divisions"][str(division)]
	var table: Dictionary = block["table"]
	for name in block["names"]:
		var row: Dictionary = table[str(name)]
		var won := 1
		if str(name) == ClubCareer.YOU:
			won = 10 if you_top else 0
		else:
			won = 0 if you_top else 4
		row["won"] = won
		row["played"] = won
		row["for"] = won * 8
		row["against"] = 2
		table[str(name)] = row
	block["table"] = table
	season["divisions"][str(division)] = block
	return season


func _move_you(season: Dictionary, division: int) -> Dictionary:
	var from_div := ClubCareer.division_of(season)
	if from_div == division:
		return season
	var source: Dictionary = season["divisions"][str(from_div)]
	var target: Dictionary = season["divisions"][str(division)]
	var source_names: Array = source["names"]
	var target_names: Array = target["names"]
	source_names.erase(ClubCareer.YOU)
	var displaced := str(target_names.pop_back())
	target_names.push_front(ClubCareer.YOU)
	source_names.append(displaced)
	source["names"] = source_names
	target["names"] = target_names
	source["table"] = _blank(source_names)
	target["table"] = _blank(target_names)
	season["divisions"][str(from_div)] = source
	season["divisions"][str(division)] = target
	season["division"] = division
	var cards: Dictionary = season["cards"]
	cards[str(from_div)] = ClubCareer._circle_rounds(source_names)
	cards[str(division)] = ClubCareer._circle_rounds(target_names)
	season["cards"] = cards
	return season


func _blank(names: Array) -> Dictionary:
	var table := {}
	for name in names:
		table[str(name)] = {"played": 0, "won": 0, "drawn": 0, "lost": 0, "for": 0, "against": 0}
	return table
