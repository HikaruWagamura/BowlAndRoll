extends RefCounted

## What the phone knows about the weekly league. The club server does the
## sums. This only holds the last answer and says it in words.

const ClubRating := preload("res://scripts/club_rating.gd")
const Kit := preload("res://scripts/premium/premium_kit.gd")
const TIERS: PackedStringArray = ["lead", "second", "vice", "skip", "clubskip", "county", "national", "international", "champion", "legend"]

var profile
var league := {}
var standing := {}
var _stamp := 0.0


static func tier_index(rating: int) -> int:
	var found := 0
	for i in ClubRating.DIVISIONS.size():
		if rating >= int(ClubRating.DIVISIONS[i]["min"]):
			found = i
	return found


static func tier(rating: int) -> String:
	return TIERS[tier_index(rating)]


static func floor_of(rating: int) -> int:
	return int(ClubRating.DIVISIONS[tier_index(rating)]["min"])


## The next rank up, or an empty row at the very top.
static func next_of(rating: int) -> Dictionary:
	var at := tier_index(rating) + 1
	return ClubRating.DIVISIONS[at] if at < ClubRating.DIVISIONS.size() else {}


static func progress(rating: int) -> float:
	var next := next_of(rating)
	if next.is_empty():
		return 1.0
	var low := floor_of(rating)
	return clampf(float(rating - low) / float(int(next["min"]) - low), 0.0, 1.0)


func rating() -> int:
	return int(profile.club_rating) if profile != null else ClubRating.START


func played() -> bool:
	return profile != null and int(profile.club_games) > 0


func take_standing(card: Dictionary) -> void:
	standing = card
	_stamp = Time.get_unix_time_from_system()


func take_board(msg: Dictionary) -> void:
	var fresh: Variant = msg.get("league", {})
	if typeof(fresh) == TYPE_DICTIONARY and not (fresh as Dictionary).is_empty():
		league = fresh
		_stamp = Time.get_unix_time_from_system()
		return
	# A club server from before the league still sends its rating list.
	var old: Variant = msg.get("rating", [])
	if typeof(old) == TYPE_ARRAY:
		var all: Array = []
		for item in old:
			if typeof(item) == TYPE_DICTIONARY and int(item.get("games", 0)) > 0:
				all.append({"name": str(item.get("name", "")), "rating": int(item.get("rating", 1000)), "games": int(item["games"]), "place": all.size() + 1})
		league = {"all": all, "week": [], "friends": []}


func rows(tab: String) -> Array:
	var found: Variant = league.get(tab, [])
	return found if typeof(found) == TYPE_ARRAY else []


func is_you(row: Dictionary) -> bool:
	return profile != null and str(row.get("name", "")).to_lower() == str(profile.player_name).strip_edges().to_lower()


func your_row(tab: String) -> Dictionary:
	for row in rows(tab):
		if typeof(row) == TYPE_DICTIONARY and is_you(row):
			return row
	return {}


func seconds_left() -> int:
	var raw := int(league.get("left", standing.get("week_left", -1)))
	if raw < 0:
		# No answer from the club yet. The week turns over at Monday, UTC.
		var now := int(Time.get_unix_time_from_system())
		var since_monday := (now + 3 * 86400) % (7 * 86400)
		return 7 * 86400 - since_monday
	return maxi(0, raw - int(Time.get_unix_time_from_system() - _stamp))


func week_place() -> int:
	var mine := your_row("week")
	if not mine.is_empty():
		return int(mine.get("place", 0))
	return int(standing.get("week_place", 0))


func paid_places() -> int:
	return int(league.get("paid", 0))


func score_of(row: Dictionary, tab: String) -> int:
	return int(row.get("rating", 1000)) if tab == "all" else int(row.get("gain", 0))


## The line under your name: how far to the next thing worth having.
func chase(tab: String) -> String:
	var mine := your_row(tab)
	if tab == "all":
		var next := next_of(rating())
		if not played():
			return "Play a ranked match to get on the board"
		if next.is_empty():
			return "The top rank there is"
		return "%d to %s" % [int(next["min"]) - rating(), str(next["name"])]
	if mine.is_empty():
		return "Play a ranked match to join this week"
	var place := int(mine.get("place", 1))
	var list := rows(tab)
	if place <= 1:
		if list.size() < 2:
			return "First one in this week"
		return "%d clear of %s" % [int(mine.get("gain", 0)) - int(list[1].get("gain", 0)), str(list[1].get("name", ""))]
	var target := place - 1
	var paid := paid_places()
	if tab == "week" and paid > 0 and place > paid:
		target = paid
	if target > list.size():
		return ""
	var ahead: Dictionary = list[target - 1]
	var gap := int(ahead.get("gain", 0)) - int(mine.get("gain", 0))
	if gap <= 0:
		return "Level with %s" % str(ahead.get("name", ""))
	if tab == "week" and place > paid and paid > 0:
		return "%d behind %s" % [gap, _word(target)]
	return "%d behind %s" % [gap, str(ahead.get("name", ""))]


## Two short lines for the strip on the main menu.
func headline() -> PackedStringArray:
	var left := Kit.time_left(seconds_left())
	if not played():
		return PackedStringArray(["Start your ranked climb", "Win matches to rise through ten ranks"])
	var place := week_place()
	if place <= 0:
		return PackedStringArray(["Join this week's league", "%s left. One match gets you in" % left])
	var title := "You are %s this week" % Kit.ordinal(place)
	if your_row("week").is_empty():
		return PackedStringArray([title, "%s left" % left])
	var paid := paid_places()
	if paid > 0 and place <= paid:
		return PackedStringArray([title, "In the prize places, %s left" % left])
	return PackedStringArray([title, "%s, %s left" % [chase("week"), left]])


static func _word(n: int) -> String:
	var words: PackedStringArray = ["", "first", "second", "third", "fourth", "fifth"]
	return words[n] if n > 0 and n < words.size() else Kit.ordinal(n)


## A full league for screenshots and layout checks. Never shown to players.
static func sample() -> Dictionary:
	var week: Array = []
	var line := [
		["Sable", 1288, 142, 2, "red"], ["Ruth Hale", 1241, 118, 5, "forest"], ["Quinn", 1207, 101, 0, "violet"],
		["Hugh Lane", 1262, 96, -2, "tangerine"], ["Marlow", 1193, 83, 1, "chalk"], ["Tess Ward", 1224, 71, -3, "magenta"],
		["Scott", 1214, 64, 4, "royal"], ["Owen Blake", 1176, 58, 0, "teal"], ["Vesper", 1231, 40, -1, "black"],
		["Ned Marsh", 1189, 22, 1, "gold"], ["Gail Porter", 1168, 17, -2, "mint"], ["Ian Cole", 1183, -6, 0, "coral"],
	]
	for i in line.size():
		var r: Array = line[i]
		var trail: Array = []
		for k in 7:
			trail.append(int(float(r[2]) * float(k) / 6.0 + (k % 3) * 9 * (1 if k < 6 else 0)))
		week.append({"name": r[0], "rating": r[1], "games": 9, "gain": r[2], "moved": r[3], "bowl": r[4], "place": i + 1, "trail": trail, "prize": [500, 300, 200, 100, 100][i] if i < 5 else 0})
	var all: Array = []
	var names := ["Bishop", "Vale", "Crowe", "Kell", "Pryce", "Holt", "Ada Fenwick"]
	for i in names.size():
		all.append({"name": names[i], "rating": 2316 - i * 34, "games": 200, "place": i + 1, "trail": [2100, 2180, 2160, 2210, 2316 - i * 34], "bowl": ["club", "teal", "gold", "black", "coral", "navy", "rose"][i]})
	var friends: Array = []
	for at in [2, 6, 7]:
		var mate: Dictionary = (week[at] as Dictionary).duplicate()
		mate["place"] = friends.size() + 1
		mate["prize"] = 0
		friends.append(mate)
	return {"left": 3 * 86400 + 14 * 3600, "paid": 5, "prizes": [500, 300, 200, 100, 100], "week": week, "all": all, "friends": friends, "you": {"name": "Scott", "all_place": 412, "all_size": 2260}}
