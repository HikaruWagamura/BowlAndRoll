class_name Honours
extends RefCounted

## Bowls medals. Unlock once, keep on the profile.

const LIST := [
	{"id": "wins_25", "title": "25 WINS", "body": "Twenty-five matches on this device.", "art": "bronze", "wins": 25},
	{"id": "wins_50", "title": "50 WINS", "body": "Fifty matches. A proper club record.", "art": "silver", "wins": 50},
	{"id": "wins_100", "title": "100 WINS", "body": "A hundred matches won.", "art": "gold", "wins": 100},
	{"id": "margin_100", "title": "PLUS 100", "body": "Win a hundred more than you have lost.", "art": "gold", "margin": 100},
	{"id": "toucher", "title": "TOUCHER", "body": "Kiss the jack with a live bowl.", "art": "toucher"},
	{"id": "stolen", "title": "STOLEN END", "body": "Take an end they were holding.", "art": "stolen"},
	{"id": "drive", "title": "DRIVE", "body": "Shove the jack a metre or more.", "art": "drive"},
	{"id": "count_four", "title": "FOUR SHOTS", "body": "Count four in a single end.", "art": "house"},
	{"id": "full_house", "title": "FULL HOUSE", "body": "Every bowl of yours counting.", "art": "house"},
	{"id": "hat_trick", "title": "HAT-TRICK", "body": "Win three ends on the bounce.", "art": "medal"},
	{"id": "pairs", "title": "PAIRS", "body": "Win a four-player match.", "art": "medal"},
	{"id": "triples", "title": "TRIPLES", "body": "Win a six-player match.", "art": "medal"},
	{"id": "fours", "title": "FOURS", "body": "Win an eight-player match.", "art": "medal"},
	{"id": "first_live", "title": "ON THE GREEN", "body": "Win a live game.", "art": "medal"},
	{"id": "promoted", "title": "PROMOTION", "body": "Step up a club division.", "art": "medal"},
	{"id": "career_table", "title": "CLUB TOP", "body": "Finish a career year top of the table.", "art": "gold"},
	{"id": "career_club", "title": "CLUB CUP", "body": "Win the club championship.", "art": "gold"},
	{"id": "career_county", "title": "COUNTY", "body": "Get the county call and win it.", "art": "silver"},
	{"id": "career_scouted", "title": "SCOUTED", "body": "The country is watching.", "art": "medal"},
	{"id": "career_nationals", "title": "NATIONALS", "body": "Win the national championship.", "art": "gold"},
	{"id": "career_country", "title": "COUNTRY", "body": "Play for the country.", "art": "gold"},
]


static func ids() -> PackedStringArray:
	var out := PackedStringArray()
	for row in LIST:
		out.append(str(row["id"]))
	return out


static func row_of(ident: String) -> Dictionary:
	for row in LIST:
		if str(row["id"]) == ident:
			return row
	return {}


static func title_of(ident: String) -> String:
	var row := row_of(ident)
	if row.is_empty():
		return ident.to_upper()
	return str(row["title"])


static func body_of(ident: String) -> String:
	var row := row_of(ident)
	if row.is_empty():
		return ""
	return str(row["body"])


static func art_path(ident: String) -> String:
	var row := row_of(ident)
	var key := "medal"
	if not row.is_empty():
		key = str(row.get("art", "medal"))
	if key == "gold":
		return "res://assets/home_board.png"
	return "res://assets/honours/%s.png" % key


static func texture_of(ident: String) -> Texture2D:
	var path := art_path(ident)
	var packed = load(path)
	if packed is Texture2D:
		return packed
	var img := Image.new()
	if img.load(path) == OK:
		return ImageTexture.create_from_image(img)
	packed = load("res://assets/home_board.png")
	if packed is Texture2D:
		return packed
	return null


static func progress_of(ident: String, wins: int, losses: int) -> Vector2i:
	var row := row_of(ident)
	if row.is_empty():
		return Vector2i.ZERO
	var need_wins := int(row.get("wins", 0))
	if need_wins > 0:
		return Vector2i(wins, need_wins)
	var need_margin := int(row.get("margin", 0))
	if need_margin > 0:
		return Vector2i(wins - losses, need_margin)
	return Vector2i.ZERO
