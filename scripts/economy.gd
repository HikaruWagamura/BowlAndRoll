class_name ClubEconomy
extends RefCounted

## Gold, diamonds, catalogue. Elo never reads this file.

const GOLD_PLAY := 25
const GOLD_WIN := 40
const STARTER_GOLD := 180
const STARTER_DIAMONDS := 12
const STARTER_SPECIAL := 2
const PACK_COUNT := 4

const SPECIALS := [
	{"id": "explode", "name": "EXPLODE", "blurb": "Blasts the head on first knock.", "fill": Color("#E12A32"), "ink": Color("#FFF6E8")},
	{"id": "precision", "name": "PRECISION", "blurb": "Draws as tight to the jack as the green allows.", "fill": Color("#5AD4EA"), "ink": Color("#07101C")},
	{"id": "speed", "name": "SPEED", "blurb": "A fast, heavy knock through the head.", "fill": Color("#E85A12"), "ink": Color("#FFF6E8")},
	{"id": "phantom", "name": "PHANTOM", "blurb": "Takes a bigger curve on the same line.", "fill": Color("#7A3DFF"), "ink": Color("#F4F7FF")},
	{"id": "magnet", "name": "MAGNET", "blurb": "When it rests, it pulls live bowls toward the jack.", "fill": Color("#D4A017"), "ink": Color("#1A1208")},
	{"id": "freeze", "name": "FREEZE", "blurb": "After it sits, nothing moves it this end.", "fill": Color("#9BE7FF"), "ink": Color("#07101C")},
]

const GRASS := [
	{"id": "championship", "name": "Championship", "a": Color(0.40, 0.82, 0.20), "b": Color(0.16, 0.60, 0.16), "pattern": 0, "width": 0.46},
	{"id": "emerald", "name": "Deep emerald", "a": Color(0.12, 0.48, 0.22), "b": Color(0.06, 0.28, 0.14), "pattern": 0, "width": 0.52},
	{"id": "summer", "name": "Light summer", "a": Color(0.55, 0.86, 0.28), "b": Color(0.32, 0.68, 0.18), "pattern": 0, "width": 0.40},
	{"id": "forest", "name": "Forest", "a": Color(0.18, 0.42, 0.16), "b": Color(0.10, 0.26, 0.10), "pattern": 0, "width": 0.58},
	{"id": "bluegreen", "name": "Blue green", "a": Color(0.18, 0.58, 0.48), "b": Color(0.10, 0.36, 0.34), "pattern": 0, "width": 0.46},
	{"id": "olive", "name": "Olive", "a": Color(0.48, 0.58, 0.18), "b": Color(0.28, 0.36, 0.10), "pattern": 0, "width": 0.50},
	{"id": "autumn", "name": "Autumn", "a": Color(0.62, 0.52, 0.16), "b": Color(0.36, 0.28, 0.08), "pattern": 0, "width": 0.44},
	{"id": "frost", "name": "Frosted winter", "a": Color(0.55, 0.70, 0.58), "b": Color(0.32, 0.44, 0.38), "pattern": 0, "width": 0.48},
	{"id": "stripe_premium", "name": "Premium stripe", "a": Color(0.38, 0.78, 0.22), "b": Color(0.12, 0.42, 0.14), "pattern": 0, "width": 0.28},
	{"id": "check", "name": "Checkerboard", "a": Color(0.36, 0.72, 0.20), "b": Color(0.14, 0.42, 0.14), "pattern": 1, "width": 1.10},
	{"id": "diagonal", "name": "Diagonal cut", "a": Color(0.42, 0.80, 0.22), "b": Color(0.16, 0.50, 0.16), "pattern": 2, "width": 0.70},
	{"id": "circle", "name": "Circular cut", "a": Color(0.40, 0.76, 0.22), "b": Color(0.18, 0.48, 0.16), "pattern": 3, "width": 1.40},
	{"id": "tournament", "name": "Tournament green", "a": Color(0.28, 0.70, 0.22), "b": Color(0.10, 0.38, 0.14), "pattern": 0, "width": 0.34},
	{"id": "lime", "name": "Lime bowl", "a": Color(0.62, 0.90, 0.22), "b": Color(0.34, 0.62, 0.12), "pattern": 0, "width": 0.42},
	{"id": "moss", "name": "Moss bank", "a": Color(0.24, 0.46, 0.18), "b": Color(0.12, 0.28, 0.10), "pattern": 2, "width": 0.62},
	{"id": "sunfade", "name": "Sun-fade stripes", "a": Color(0.50, 0.84, 0.24), "b": Color(0.72, 0.78, 0.20), "pattern": 0, "width": 0.38},
]

const CARPETS := [
	{"id": "carpet_blue", "name": "Light blue carpet", "a": Color(0.55, 0.74, 0.92), "b": Color(0.38, 0.56, 0.78), "pattern": 4, "width": 0.18},
	{"id": "carpet_navy", "name": "Navy indoor", "a": Color(0.22, 0.34, 0.58), "b": Color(0.14, 0.22, 0.40), "pattern": 4, "width": 0.16},
	{"id": "carpet_ice", "name": "Ice hall", "a": Color(0.72, 0.84, 0.94), "b": Color(0.50, 0.64, 0.80), "pattern": 1, "width": 0.90},
	{"id": "carpet_royal", "name": "Royal indoor", "a": Color(0.28, 0.28, 0.62), "b": Color(0.72, 0.62, 0.22), "pattern": 0, "width": 0.40},
]

const ARENAS := [
	{"id": "club", "name": "Club green", "blurb": "Trees, clubhouse, outdoor green.", "indoor": false, "pace": 1.0, "theme": "club", "gold": 0, "diamonds": 0},
	{"id": "coastal", "name": "Coastal green", "blurb": "Sea light and a brighter sky.", "indoor": false, "pace": 1.03, "theme": "coast", "gold": 140, "diamonds": 35},
	{"id": "garden", "name": "Garden club", "blurb": "Hedges and a soft summer sky.", "indoor": false, "pace": 0.98, "theme": "garden", "gold": 120, "diamonds": 30},
	{"id": "stadium", "name": "Championship stadium", "blurb": "Seating, banners, flood-ready.", "indoor": false, "pace": 1.0, "theme": "stadium", "gold": 200, "diamonds": 55},
	{"id": "night", "name": "Night floodlit", "blurb": "Evening sky and lamps. Same green.", "indoor": false, "pace": 1.0, "theme": "night", "gold": 220, "diamonds": 60},
	{"id": "indoor", "name": "Indoor carpet", "blurb": "Light blue carpet hall. Quicker floor. No wind or rain.", "indoor": true, "pace": 1.18, "theme": "indoor", "gold": 180, "diamonds": 50},
	{"id": "royal_in", "name": "Royal indoor", "blurb": "Indoor arena with a quicker carpet.", "indoor": true, "pace": 1.14, "theme": "royal_in", "gold": 260, "diamonds": 80},
]

const LIGHTS := [
	{"id": "day", "name": "Bright day", "sky": 0.0, "sun": 1.22, "flood": false},
	{"id": "overcast", "name": "Overcast", "sky": 0.35, "sun": 0.72, "flood": false},
	{"id": "sunset", "name": "Golden sunset", "sky": 0.22, "sun": 0.85, "flood": false},
	{"id": "evening", "name": "Evening", "sky": 0.55, "sun": 0.42, "flood": false},
	{"id": "night", "name": "Night", "sky": 0.82, "sun": 0.12, "flood": true},
	{"id": "flood", "name": "Floodlit", "sky": 0.78, "sun": 0.18, "flood": true},
]

const TITLES := [
	{"id": "clubmate", "name": "Club mate", "earn": ""},
	{"id": "precision", "name": "Precision player", "earn": "career_club"},
	{"id": "strategist", "name": "The strategist", "earn": "stolen"},
	{"id": "elite", "name": "Elite bowler", "earn": "wins_50"},
	{"id": "rising", "name": "Rising star", "earn": "wins_25"},
	{"id": "veteran", "name": "Veteran", "earn": "wins_100"},
	{"id": "champion", "name": "Club champion", "earn": "career_club"},
	{"id": "county", "name": "County call", "earn": "career_county"},
	{"id": "country", "name": "Country shirt", "earn": "career_country"},
]

const FRAMES := [
	{"id": "none", "name": "Plain", "color": Color("#F5C84B")},
	{"id": "silver", "name": "Silver", "color": Color("#C8D2E0")},
	{"id": "gold", "name": "Gold", "color": Color("#F5C84B")},
	{"id": "emerald", "name": "Emerald", "color": Color("#2DBE6C")},
	{"id": "sapphire", "name": "Sapphire", "color": Color("#1C6CFF")},
	{"id": "diamond", "name": "Diamond", "color": Color("#F4F7FF")},
]

const EMOJIS := [
	{"id": "brilliant", "name": "Brilliant shot"},
	{"id": "unbelievable", "name": "Unbelievable"},
	{"id": "good_game", "name": "Good game"},
	{"id": "close", "name": "Close one"},
	{"id": "delivery", "name": "What a delivery"},
	{"id": "well_played", "name": "Well played"},
	{"id": "lucky", "name": "Lucky"},
	{"id": "applause", "name": "Applause"},
]

const CATS := PackedStringArray([
	"featured", "specials", "bowls", "rinks", "grass", "carpet", "lights", "frames", "titles", "emojis", "diamonds",
])
const CAT_NAMES := PackedStringArray([
	"FEATURED", "SPECIALS", "BOWLS", "RINKS", "GRASS", "CARPET", "LIGHTS", "FRAMES", "TITLES", "EMOJIS", "DIAMONDS",
])


static func default_wallet() -> Dictionary:
	var specials := {}
	for row in SPECIALS:
		specials[str(row["id"])] = STARTER_SPECIAL
	return {
		"gold": STARTER_GOLD,
		"diamonds": STARTER_DIAMONDS,
		"owned": PackedStringArray([
			"arena_club", "grass_championship", "carpet_carpet_blue", "light_day",
			"frame_none", "title_clubmate",
			"emoji_brilliant", "emoji_well_played", "emoji_good_game", "emoji_applause",
		]),
		"specials": specials,
		"arena": "club",
		"grass": "championship",
		"carpet": "carpet_blue",
		"light": "day",
		"frame": "none",
		"title": "clubmate",
		"banner": "",
		"effects_off": false,
		"daily": {},
		"ledger": [],
	}


static func ensure_wallet(data) -> Dictionary:
	var base := default_wallet()
	if typeof(data) != TYPE_DICTIONARY:
		return base
	var wallet: Dictionary = data
	base["gold"] = maxi(0, int(wallet.get("gold", STARTER_GOLD)))
	base["diamonds"] = maxi(0, int(wallet.get("diamonds", STARTER_DIAMONDS)))
	var owned := PackedStringArray()
	for ident in wallet.get("owned", base["owned"]):
		owned.append(str(ident).replace(":", "_"))
	if owned.is_empty():
		owned = base["owned"]
	base["owned"] = owned
	var specials: Dictionary = base["specials"]
	var saved: Dictionary = wallet.get("specials", {})
	for key in specials.keys():
		specials[key] = maxi(0, int(saved.get(key, STARTER_SPECIAL)))
	base["specials"] = specials
	base["arena"] = str(wallet.get("arena", "club"))
	base["grass"] = str(wallet.get("grass", "championship"))
	base["carpet"] = str(wallet.get("carpet", "carpet_blue"))
	base["light"] = str(wallet.get("light", "day"))
	base["frame"] = str(wallet.get("frame", "none"))
	base["title"] = str(wallet.get("title", "clubmate"))
	base["banner"] = str(wallet.get("banner", ""))
	base["effects_off"] = bool(wallet.get("effects_off", false))
	base["daily"] = wallet.get("daily", {})
	base["ledger"] = wallet.get("ledger", [])
	return base


static func products() -> Array:
	var out: Array = []
	out.append(_product("feat_starter", "featured", "Club starter", "Earn gold in play, or spend diamonds. Same items both ways.", 0, 0, "common", "info"))
	out.append(_product("feat_indoor", "featured", "Indoor carpet hall", "Light blue carpet, quicker floor, no weather.", 180, 50, "rare", "arena", "indoor"))
	for row in SPECIALS:
		out.append(_product("pack_%s" % row["id"], "specials", "%s pack" % row["name"], "%s Four bowls." % row["blurb"], 100, 40, "rare", "pack", str(row["id"])))
		out.append(_product("pack3_%s" % row["id"], "specials", "%s three-pack" % row["name"], "Twelve bowls.", 270, 100, "rare", "pack3", str(row["id"])))
	out.append(_product("bowl_carbon", "bowls", "Carbon wrap", "Dark carbon face. Same outdoor physics.", 120, 30, "common", "kit_skin", "carbon"))
	out.append(_product("bowl_marble", "bowls", "Marble wrap", "Stone face. Same outdoor physics.", 120, 30, "common", "kit_skin", "marble"))
	out.append(_product("bowl_metal", "bowls", "Metal wrap", "Brushed metal. Same outdoor physics.", 140, 35, "common", "kit_skin", "metal"))
	out.append(_product("bowl_flame", "bowls", "Flame wrap", "Hot wrap. Same outdoor physics.", 160, 40, "rare", "kit_skin", "flame"))
	out.append(_product("bowl_galaxy", "bowls", "Galaxy wrap", "Night sky wrap. Same outdoor physics.", 180, 50, "rare", "kit_skin", "galaxy"))
	out.append(_product("bowl_camo", "bowls", "Woodland wrap", "Club camo. Same outdoor physics.", 110, 28, "common", "kit_skin", "camo"))
	out.append(_product("bowl_royal", "bowls", "Royal palette", "Deep blue club colours.", 80, 20, "common", "kit_pal", "10"))
	out.append(_product("bowl_gold", "bowls", "Gold palette", "Championship gold.", 80, 20, "common", "kit_pal", "4"))
	out.append(_product("bowl_black", "bowls", "Black palette", "Match black.", 80, 20, "common", "kit_pal", "21"))
	out.append(_product("bowl_ice", "bowls", "Ice palette", "Precision blue.", 90, 22, "common", "kit_pal", "8"))
	out.append(_product("bowl_violet", "bowls", "Violet palette", "Phantom purple.", 90, 22, "common", "kit_pal", "12"))
	for row in ARENAS:
		out.append(_product("arena_%s" % row["id"], "rinks", str(row["name"]), str(row["blurb"]), int(row["gold"]), int(row["diamonds"]), "rare" if bool(row["indoor"]) else "common", "arena", str(row["id"])))
	for row in GRASS:
		var ident := str(row["id"])
		var price := 0 if ident == "championship" else 90
		var diamonds := 0 if price == 0 else 22
		out.append(_product("grass_%s" % ident, "grass", str(row["name"]), "Outdoor lawn look. Same 68 m rink.", price, diamonds, "common", "grass", ident))
	for row in CARPETS:
		var ident := str(row["id"])
		var price := 0 if ident == "carpet_blue" else 110
		var diamonds := 0 if price == 0 else 28
		out.append(_product("carpet_%s" % ident, "carpet", str(row["name"]), "Indoor surface. Used with an indoor rink.", price, diamonds, "rare", "carpet", ident))
	for row in LIGHTS:
		var ident := str(row["id"])
		var diamonds := 0
		var gold := 0
		if ident == "night" or ident == "flood":
			gold = 220
			diamonds = 55
		elif ident != "day":
			gold = 110
			diamonds = 28
		out.append(_product("light_%s" % ident, "lights", str(row["name"]), "Lighting only on an outdoor green.", gold, diamonds, "rare" if diamonds > 50 else "common", "light", ident))
	for row in FRAMES:
		var ident := str(row["id"])
		out.append(_product("frame_%s" % ident, "frames", str(row["name"]), "Profile frame.", 0 if ident == "none" else 70, 0 if ident == "none" else 18, "common", "frame", ident))
	for row in TITLES:
		out.append(_product("title_%s" % row["id"], "titles", str(row["name"]), "Shown on Me.", 60 if str(row.get("earn", "")) == "" else 0, 16 if str(row.get("earn", "")) == "" else 0, "common", "title", str(row["id"])))
	for row in EMOJIS:
		out.append(_product("emoji_%s" % row["id"], "emojis", str(row["name"]), "Match reaction.", 40, 10, "common", "emoji", str(row["id"])))
	out.append(_product("ex_dia_10", "diamonds", "10 diamonds", "Club exchange. Gold in, diamonds out.", 250, 0, "rare", "exchange", "10"))
	out.append(_product("ex_dia_40", "diamonds", "40 diamonds", "Club exchange. Gold in, diamonds out.", 900, 0, "rare", "exchange", "40"))
	out.append(_product("iap_note", "diamonds", "Store diamond packs", "Apple and Google purchases ship with the next store build. This pack will not mint diamonds from a fake receipt.", 0, 0, "legendary", "iap"))
	return out


static func product_of(ident: String) -> Dictionary:
	for row in products():
		if str(row["id"]) == ident:
			return row
	return {}


static func special_of(ident: String) -> Dictionary:
	for row in SPECIALS:
		if str(row["id"]) == ident:
			return row
	return {}


static func grass_of(ident: String) -> Dictionary:
	for row in GRASS:
		if str(row["id"]) == ident:
			return row
	return GRASS[0]


static func light_of(ident: String) -> Dictionary:
	for row in LIGHTS:
		if str(row["id"]) == ident:
			return row
	return LIGHTS[0]


static func arena_of(ident: String) -> Dictionary:
	for row in ARENAS:
		if str(row["id"]) == ident:
			return row
	return ARENAS[0]


static func carpet_of(ident: String) -> Dictionary:
	for row in CARPETS:
		if str(row["id"]) == ident:
			return row
	return CARPETS[0]


static func surface_of(wallet: Dictionary) -> Dictionary:
	var arena: Dictionary = arena_of(str(wallet.get("arena", "club")))
	if bool(arena.get("indoor", false)):
		return carpet_of(str(wallet.get("carpet", "carpet_blue")))
	return grass_of(str(wallet.get("grass", "championship")))


static func title_of(ident: String) -> Dictionary:
	for row in TITLES:
		if str(row["id"]) == ident:
			return row
	return TITLES[0]


static func frame_of(ident: String) -> Dictionary:
	for row in FRAMES:
		if str(row["id"]) == ident:
			return row
	return FRAMES[0]


static func cat_name(ident: String) -> String:
	var i := CATS.find(ident)
	if i < 0:
		return ident.to_upper()
	return str(CAT_NAMES[i])


static func owns(wallet: Dictionary, ident: String) -> bool:
	return ident in PackedStringArray(wallet.get("owned", PackedStringArray()))


static func special_count(wallet: Dictionary, ident: String) -> int:
	var bag: Dictionary = wallet.get("specials", {})
	return maxi(0, int(bag.get(ident, 0)))


static func can_buy(wallet: Dictionary, product: Dictionary, pay: String = "gold") -> String:
	if product.is_empty():
		return "Missing item."
	var kind := str(product.get("kind", ""))
	if kind == "info" or kind == "iap":
		return "Needs the store build." if kind == "iap" else "Not for sale."
	if kind == "pack" or kind == "pack3" or kind == "exchange":
		pass
	elif owns(wallet, str(product["id"])):
		return "Owned."
	if kind == "title":
		var row: Dictionary = title_of(str(product.get("payload", "")))
		if str(row.get("earn", "")) != "":
			return "Earned in play."
	var gold := int(product.get("gold", 0))
	var diamonds := int(product.get("diamonds", 0))
	if pay == "diamonds":
		if diamonds <= 0:
			return "No diamond price."
		if int(wallet.get("diamonds", 0)) < diamonds:
			return "Need %d diamonds." % diamonds
		return ""
	if gold <= 0 and diamonds > 0:
		return "Pay with diamonds."
	if gold > 0 and int(wallet.get("gold", 0)) < gold:
		return "Need %d gold." % gold
	return ""


static func grant_specials(wallet: Dictionary, ident: String, count: int) -> Dictionary:
	var bag: Dictionary = wallet.get("specials", {})
	bag[ident] = maxi(0, int(bag.get(ident, 0)) + count)
	wallet["specials"] = bag
	return wallet


static func take_special(wallet: Dictionary, ident: String) -> Dictionary:
	if special_count(wallet, ident) <= 0:
		return wallet
	return grant_specials(wallet, ident, -1)


static func add_owned(wallet: Dictionary, ident: String) -> Dictionary:
	var owned := PackedStringArray(wallet.get("owned", PackedStringArray()))
	if ident != "" and ident not in owned:
		owned.append(ident)
	wallet["owned"] = owned
	return wallet


static func spend_gold(wallet: Dictionary, amount: int, why: String) -> Dictionary:
	wallet["gold"] = maxi(0, int(wallet.get("gold", 0)) - maxi(0, amount))
	_note(wallet, "gold", -amount, why)
	return wallet


static func grant_gold(wallet: Dictionary, amount: int, why: String) -> Dictionary:
	wallet["gold"] = maxi(0, int(wallet.get("gold", 0)) + maxi(0, amount))
	_note(wallet, "gold", amount, why)
	return wallet


static func spend_diamonds(wallet: Dictionary, amount: int, why: String) -> Dictionary:
	wallet["diamonds"] = maxi(0, int(wallet.get("diamonds", 0)) - maxi(0, amount))
	_note(wallet, "diamonds", -amount, why)
	return wallet


static func grant_diamonds(wallet: Dictionary, amount: int, why: String) -> Dictionary:
	wallet["diamonds"] = maxi(0, int(wallet.get("diamonds", 0)) + maxi(0, amount))
	_note(wallet, "diamonds", amount, why)
	return wallet


static func apply_buy(wallet: Dictionary, product: Dictionary, pay: String = "gold") -> Dictionary:
	var err := can_buy(wallet, product, pay)
	if err != "":
		return wallet
	if pay == "diamonds":
		spend_diamonds(wallet, int(product.get("diamonds", 0)), str(product.get("name", "buy")))
	elif int(product.get("gold", 0)) > 0:
		spend_gold(wallet, int(product.get("gold", 0)), str(product.get("name", "buy")))
	var kind := str(product.get("kind", ""))
	var payload := str(product.get("payload", ""))
	if kind == "pack":
		grant_specials(wallet, payload, PACK_COUNT)
	elif kind == "pack3":
		grant_specials(wallet, payload, PACK_COUNT * 3)
	elif kind == "exchange":
		grant_diamonds(wallet, int(payload), str(product.get("name", "exchange")))
	else:
		add_owned(wallet, str(product["id"]))
		match kind:
			"grass":
				wallet["grass"] = payload
			"carpet":
				wallet["carpet"] = payload
			"arena":
				wallet["arena"] = payload
			"light":
				wallet["light"] = payload
			"frame":
				wallet["frame"] = payload
			"title":
				wallet["title"] = payload
	return wallet


static func today_key() -> String:
	var t := Time.get_datetime_dict_from_system()
	return "%04d-%02d-%02d" % [int(t.year), int(t.month), int(t.day)]


static func note_play(wallet: Dictionary, won: bool) -> Dictionary:
	grant_gold(wallet, GOLD_PLAY, "match")
	if won:
		grant_gold(wallet, GOLD_WIN, "win")
	var daily: Dictionary = wallet.get("daily", {})
	var day := today_key()
	if str(daily.get("day", "")) != day:
		daily = {"day": day, "play": 0, "win": 0, "claimed": []}
	daily["play"] = int(daily.get("play", 0)) + 1
	if won:
		daily["win"] = int(daily.get("win", 0)) + 1
	wallet["daily"] = daily
	return wallet


static func claim_dailies(wallet: Dictionary) -> Dictionary:
	var daily: Dictionary = wallet.get("daily", {})
	if str(daily.get("day", "")) != today_key():
		return wallet
	var claimed: Array = daily.get("claimed", [])
	if int(daily.get("play", 0)) >= 1 and "play" not in claimed:
		grant_gold(wallet, 20, "daily play")
		claimed.append("play")
	if int(daily.get("win", 0)) >= 1 and "win" not in claimed:
		grant_gold(wallet, 30, "daily win")
		claimed.append("win")
	if int(daily.get("play", 0)) >= 3 and "three" not in claimed:
		grant_gold(wallet, 50, "daily three")
		grant_diamonds(wallet, 1, "daily three")
		claimed.append("three")
	daily["claimed"] = claimed
	wallet["daily"] = daily
	return wallet


static func _note(wallet: Dictionary, currency: String, amount: int, why: String) -> void:
	var ledger: Array = wallet.get("ledger", [])
	ledger.append({"t": Time.get_unix_time_from_system(), "c": currency, "n": amount, "why": why})
	if ledger.size() > 40:
		ledger = ledger.slice(ledger.size() - 40)
	wallet["ledger"] = ledger


static func _product(ident: String, cat: String, name: String, blurb: String, gold: int, diamonds: int, rarity: String, kind: String, payload: String = "") -> Dictionary:
	return {
		"id": ident,
		"cat": cat,
		"name": name,
		"blurb": blurb,
		"gold": gold,
		"diamonds": diamonds,
		"rarity": rarity,
		"kind": kind,
		"payload": payload,
	}
