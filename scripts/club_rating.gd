class_name ClubRating
extends RefCounted

## Elo for live and club bowls. Divisions step like a ranked ladder.

const START := 1000
const FLOOR := 100
const LIVE_K := 32.0
const CLUB_K := 16.0
## Easy sits under the base. Medium is the base. Hard is above it.
const AI_RATING := [880, 1000, 1280]
const MONTHS: PackedStringArray = [
	"JANUARY", "FEBRUARY", "MARCH", "APRIL", "MAY", "JUNE",
	"JULY", "AUGUST", "SEPTEMBER", "OCTOBER", "NOVEMBER", "DECEMBER",
]

const DIVISIONS := [
	{"min": 0, "name": "Lead", "tag": "X"},
	{"min": 800, "name": "Second", "tag": "IX"},
	{"min": 1000, "name": "Vice", "tag": "VIII"},
	{"min": 1150, "name": "Skip", "tag": "VII"},
	{"min": 1300, "name": "Club Skip", "tag": "VI"},
	{"min": 1450, "name": "County", "tag": "V"},
	{"min": 1600, "name": "National", "tag": "IV"},
	{"min": 1800, "name": "International", "tag": "III"},
	{"min": 2000, "name": "Champion", "tag": "II"},
	{"min": 2200, "name": "Club Legend", "tag": "I"},
]


static func expected(you: int, them: int) -> float:
	return 1.0 / (1.0 + pow(10.0, float(them - you) / 400.0))


## Club AI wins stop lifting you here. Past this it takes live games.
const CLUB_CEILING := 1299


static func apply(you: int, them: int, won: bool, live: bool) -> int:
	var next := maxi(FLOOR, you + delta(you, them, won, live))
	if not live and won:
		next = maxi(you, mini(next, CLUB_CEILING))
	return next


static func delta(you: int, them: int, won: bool, live: bool) -> int:
	var k := LIVE_K if live else CLUB_K
	var score := 1.0 if won else 0.0
	return int(round(k * (score - expected(you, them))))


static func note() -> String:
	return "Everyone starts at 1000. Beat a stronger player, take more. Lose to a weaker player, drop more. Live games move up to 32. Club players move up to 16. A calendar month is an online season: that month's wins reset on the 1st, and the rating stays."


static func month_key() -> String:
	var dt := Time.get_datetime_dict_from_system(true)
	return "%04d-%02d" % [int(dt.get("year", 2026)), int(dt.get("month", 1))]


static func month_title(key: String = "") -> String:
	var raw := key if key != "" else month_key()
	var parts := raw.split("-")
	var year := parts[0] if parts.size() > 0 else ""
	var month := int(parts[1]) if parts.size() > 1 else 1
	var name := MONTHS[clampi(month - 1, 0, MONTHS.size() - 1)]
	return "%s %s" % [name, year]


static func ai_rating(skill: int) -> int:
	return int(AI_RATING[clampi(skill, 0, 2)])


static func division_at(rating: int) -> Dictionary:
	var found: Dictionary = DIVISIONS[0]
	for row in DIVISIONS:
		if rating >= int(row["min"]):
			found = row
	return found


static func division_name(rating: int) -> String:
	return str(division_at(rating)["name"])


static func face_line(rating: int) -> String:
	var shown := rating if rating > 0 else START
	return "%s  ·  %d" % [division_name(shown), shown]


static func line(rating: int, games: int) -> String:
	if games <= 0:
		return "%s  ·  BASE" % face_line(START)
	return face_line(rating)
