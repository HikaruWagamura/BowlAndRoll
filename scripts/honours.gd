class_name Honours
extends RefCounted

## Bowls medals. Unlock once, keep on the profile.

const LIST := [
	{"id": "toucher", "title": "TOUCHER", "body": "Kiss the jack with a live bowl."},
	{"id": "stolen", "title": "STOLEN END", "body": "Take an end they were holding."},
	{"id": "count_four", "title": "FOUR SHOTS", "body": "Count four in a single end."},
	{"id": "full_house", "title": "FULL HOUSE", "body": "Every bowl of yours counting."},
	{"id": "hat_trick", "title": "HAT-TRICK", "body": "Win three ends on the bounce."},
	{"id": "drive", "title": "DRIVE", "body": "Shove the jack a metre or more."},
	{"id": "pairs", "title": "PAIRS", "body": "Win a four-player match."},
	{"id": "triples", "title": "TRIPLES", "body": "Win a six-player match."},
	{"id": "fours", "title": "FOURS", "body": "Win an eight-player match."},
	{"id": "first_live", "title": "ON THE GREEN", "body": "Win a live game."},
	{"id": "promoted", "title": "PROMOTION", "body": "Step up a club division."},
]


static func ids() -> PackedStringArray:
	var out := PackedStringArray()
	for row in LIST:
		out.append(str(row["id"]))
	return out


static func title_of(ident: String) -> String:
	for row in LIST:
		if str(row["id"]) == ident:
			return str(row["title"])
	return ident.to_upper()


static func body_of(ident: String) -> String:
	for row in LIST:
		if str(row["id"]) == ident:
			return str(row["body"])
	return ""
