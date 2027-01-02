extends RefCounted

## Local Bowl & Roll profile. Wins, challenges, and the disc colour stay on this device.

const Kit := preload("res://scripts/kit.gd")
const LiveFaces := preload("res://scripts/live_faces.gd")
const ClubRating := preload("res://scripts/club_rating.gd")
const Honours := preload("res://scripts/honours.gd")
const ClubCareer := preload("res://scripts/career.gd")
const ClubEconomy := preload("res://scripts/economy.gd")
const Ranked := preload("res://scripts/premium/ranked_data.gd")
const Rewards := preload("res://scripts/rewards.gd")
const TRAIL := 10
## Paid once for each new rank, never twice for the same one.
const RANK_GOLD := ClubEconomy.GOLD_RANK

const COLORS: Array[Color] = [
	Color("#e12a32"),
	Color("#c41018"),
	Color("#5ad4ea"),
	Color("#d4a017"),
	Color("#7a3dff"),
	Color("#f4f4f6"),
]
const COLOR_NAMES: PackedStringArray = ["Club red", "Match red", "Ice", "Gold", "Violet", "Chalk"]
const CHALLENGE_XP := {"hole": 25, "fifteen": 15, "draw": 20}

var player_name := "Flicker"
var name_claimed := false
var device := ""
var wins := 0
var losses := 0
var xp := 0
var rounds := 0
var disc_index := Kit.DISC_BLUE
var bowl_color := 1
var bowl_skin := "club"
var disc_skin := "club"
var bowl_slot := 0
var slot_skins := PackedStringArray(["club", "club", "club", "club"])
var slot_colors := PackedInt32Array([1, 1, 1, 1])
var sound := true
var music := true
var game_volume := 1.0
var music_volume := 0.22
var haptics := true
var notifications := true
var notifications_asked := false
var cleared: PackedStringArray = PackedStringArray()
var best_drive := 0.0
var best_mark := 9999.0
var solo_cleared := 0
var solo_wins := 0
var best_crazy := 0
var best_range := 0
var best_pins := 0
var live_wins := 0
var live_losses := 0
var club_rating := ClubRating.START
var club_games := 0
var last_rating_delta := 0
var last_rating_vs := 0
var club_month := ""
var month_wins := 0
var month_losses := 0
var month_games := 0
var rating_trail: Array = []
var rating_recent := ""
var best_tier := -1
var prize_week := ""
## Club games played with no connection, kept until the club can count them.
var owed_club: Array = []
var honours: PackedStringArray = PackedStringArray()
var face_id := 0
var face_photo := false
var results: PackedStringArray = PackedStringArray()
var friends: PackedStringArray = PackedStringArray()
var career := {}
var wallet := {}
## What the last Range or Crazy Bowls round paid.
var round_gold := 0


func level() -> int:
	return 1 + int(xp / 40)


func xp_ratio() -> float:
	return float(xp % 40) / 40.0


func face_color() -> Color:
	return LiveFaces.color_at(face_id)


func disc_color() -> Color:
	return Kit.palette(disc_index)["a"]


func kit() -> Dictionary:
	if bowl_skin == "photo":
		bowl_skin = "photo_left"
	Kit.active_slot = clampi(bowl_slot, 0, Kit.SLOT_COUNT - 1)
	return {
		"bowl_skin": bowl_skin,
		"bowl_color": bowl_color,
		"disc_skin": disc_skin,
		"disc_color": disc_index,
		"bowl_slot": clampi(bowl_slot, 0, Kit.SLOT_COUNT - 1),
	}


func slot_skin(index: int) -> String:
	var i := clampi(index, 0, slot_skins.size() - 1)
	return str(slot_skins[i])


func slot_color(index: int) -> int:
	var i := clampi(index, 0, slot_colors.size() - 1)
	return int(slot_colors[i])


func set_slot(index: int, skin_id: String, color_index: int) -> void:
	var i := clampi(index, 0, Kit.SLOT_COUNT - 1)
	while slot_skins.size() < Kit.SLOT_COUNT:
		slot_skins.append("club")
	while slot_colors.size() < Kit.SLOT_COUNT:
		slot_colors.append(1)
	slot_skins[i] = skin_id
	slot_colors[i] = color_index
	if i == bowl_slot:
		bowl_skin = skin_id
		bowl_color = color_index


func disc_name() -> String:
	return str(Kit.palette(disc_index)["name"])


func record_text() -> String:
	return "%dW  ·  %dL" % [wins, losses]


func is_cleared(challenge_id: String) -> bool:
	return challenge_id in cleared


func load_profile() -> void:
	var cfg := ConfigFile.new()
	if cfg.load("user://flickdisc.cfg") != OK:
		return
	player_name = str(cfg.get_value("player", "name", "Flicker"))
	if player_name.strip_edges() == "":
		player_name = "Flicker"
	device = str(cfg.get_value("player", "device", ""))
	name_claimed = bool(cfg.get_value("player", "name_claimed", false))
	if not name_claimed and player_name.strip_edges().to_lower() != "flicker":
		name_claimed = true
	wins = int(cfg.get_value("player", "wins", 0))
	losses = int(cfg.get_value("player", "losses", 0))
	xp = int(cfg.get_value("player", "xp", 0))
	rounds = int(cfg.get_value("player", "rounds", 0))
	disc_index = int(cfg.get_value("player", "disc", Kit.DISC_BLUE))
	bowl_color = int(cfg.get_value("player", "bowl_color", 1))
	bowl_skin = str(cfg.get_value("player", "bowl_skin", "club"))
	disc_skin = str(cfg.get_value("player", "disc_skin", "club"))
	bowl_slot = clampi(int(cfg.get_value("player", "bowl_slot", 0)), 0, Kit.SLOT_COUNT - 1)
	slot_skins = PackedStringArray()
	slot_colors = PackedInt32Array()
	for i in Kit.SLOT_COUNT:
		var fallback_skin := bowl_skin if i == 0 else "club"
		var fallback_color := bowl_color if i == 0 else 1
		slot_skins.append(str(cfg.get_value("player", "slot_%d_skin" % i, fallback_skin)))
		slot_colors.append(int(cfg.get_value("player", "slot_%d_color" % i, fallback_color)))
	bowl_skin = slot_skin(bowl_slot)
	bowl_color = slot_color(bowl_slot)
	if bowl_skin == "split":
		bowl_skin = "club"
	if bowl_skin == "photo":
		bowl_skin = "photo_left"
	if disc_skin == "both":
		disc_skin = "club"
	if disc_skin.begins_with("photo"):
		disc_skin = "club"
	sound = bool(cfg.get_value("player", "sound", true))
	music = bool(cfg.get_value("player", "music", true))
	game_volume = clampf(float(cfg.get_value("player", "game_volume", 1.0)), 0.0, 1.0)
	music_volume = clampf(float(cfg.get_value("player", "music_volume", 0.22)), 0.0, 1.0)
	# Old default sat too loud under the quieter bed. Keep a custom slider.
	if absf(music_volume - 0.38) < 0.001:
		music_volume = 0.22
	haptics = bool(cfg.get_value("player", "haptics", true))
	notifications = bool(cfg.get_value("player", "notifications", true))
	notifications_asked = bool(cfg.get_value("player", "notifications_asked", false))
	best_drive = float(cfg.get_value("player", "best_drive", 0.0))
	best_mark = float(cfg.get_value("player", "best_mark", 9999.0))
	solo_cleared = int(cfg.get_value("player", "solo_cleared", 0))
	solo_wins = int(cfg.get_value("player", "solo_wins", 0))
	best_crazy = int(cfg.get_value("player", "best_crazy", 0))
	best_pins = int(cfg.get_value("player", "best_pins", 0))
	best_range = int(cfg.get_value("player", "best_range", 0))
	live_wins = int(cfg.get_value("player", "live_wins", 0))
	live_losses = int(cfg.get_value("player", "live_losses", 0))
	club_rating = int(cfg.get_value("player", "club_rating", ClubRating.START))
	club_games = int(cfg.get_value("player", "club_games", 0))
	last_rating_delta = int(cfg.get_value("player", "last_rating_delta", 0))
	last_rating_vs = int(cfg.get_value("player", "last_rating_vs", 0))
	club_month = str(cfg.get_value("player", "club_month", ""))
	month_wins = int(cfg.get_value("player", "month_wins", 0))
	month_losses = int(cfg.get_value("player", "month_losses", 0))
	month_games = int(cfg.get_value("player", "month_games", 0))
	if club_games <= 0:
		club_rating = ClubRating.START
	rating_trail = []
	for part in str(cfg.get_value("player", "rating_trail", "")).split(",", false):
		if str(part).is_valid_int():
			rating_trail.append(int(part))
	rating_recent = str(cfg.get_value("player", "rating_recent", ""))
	best_tier = int(cfg.get_value("player", "best_tier", Ranked.tier_index(club_rating)))
	prize_week = str(cfg.get_value("player", "prize_week", ""))
	owed_club = []
	for part in str(cfg.get_value("player", "owed_club", "")).split(",", false):
		var bits := str(part).split(":")
		if bits.size() == 2:
			owed_club.append({"skill": int(bits[0]), "won": bits[1] == "1"})
	roll_month()
	honours = PackedStringArray()
	var medals := str(cfg.get_value("player", "honours", ""))
	if medals != "":
		for part in medals.split(","):
			var ident := str(part).strip_edges()
			if ident != "":
				honours.append(ident)
	face_id = clampi(int(cfg.get_value("player", "face_id", 0)), 0, 7)
	face_photo = bool(cfg.get_value("player", "face_photo", false))
	if face_photo and not FileAccess.file_exists(LiveFaces.photo_path()):
		face_photo = false
	results = PackedStringArray()
	var history := str(cfg.get_value("player", "results", ""))
	if history != "":
		for part in history.split("|"):
			var line := str(part).strip_edges()
			if line != "":
				results.append(line)
	cleared = PackedStringArray()
	var raw := str(cfg.get_value("player", "cleared", ""))
	if raw != "":
		for part in raw.split(","):
			var ident := str(part).strip_edges()
			if ident != "":
				cleared.append(ident)
	friends = PackedStringArray()
	var mates := str(cfg.get_value("player", "friends", ""))
	if mates != "":
		for part in mates.split(","):
			var ident := str(part).strip_edges()
			if ident != "":
				friends.append(ident)
	var blob := str(cfg.get_value("player", "career", ""))
	career = {}
	if blob != "":
		var parsed = JSON.parse_string(blob)
		if typeof(parsed) == TYPE_DICTIONARY:
			career = parsed
	career = ClubCareer.ensure(career)
	var purse := str(cfg.get_value("player", "wallet", ""))
	wallet = {}
	if purse != "":
		var money = JSON.parse_string(purse)
		if typeof(money) == TYPE_DICTIONARY:
			wallet = money
	wallet = ClubEconomy.ensure_wallet(wallet)
	_keep_looks()
	check_tally_honours()


func save_profile() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("player", "name", player_name)
	cfg.set_value("player", "device", device_id())
	cfg.set_value("player", "name_claimed", name_claimed)
	cfg.set_value("player", "wins", wins)
	cfg.set_value("player", "losses", losses)
	cfg.set_value("player", "xp", xp)
	cfg.set_value("player", "rounds", rounds)
	cfg.set_value("player", "disc", disc_index)
	cfg.set_value("player", "bowl_color", bowl_color)
	cfg.set_value("player", "bowl_skin", bowl_skin)
	cfg.set_value("player", "disc_skin", disc_skin)
	cfg.set_value("player", "bowl_slot", clampi(bowl_slot, 0, Kit.SLOT_COUNT - 1))
	for i in Kit.SLOT_COUNT:
		cfg.set_value("player", "slot_%d_skin" % i, slot_skin(i))
		cfg.set_value("player", "slot_%d_color" % i, slot_color(i))
	cfg.set_value("player", "sound", sound)
	cfg.set_value("player", "music", music)
	cfg.set_value("player", "game_volume", game_volume)
	cfg.set_value("player", "music_volume", music_volume)
	cfg.set_value("player", "haptics", haptics)
	cfg.set_value("player", "notifications", notifications)
	cfg.set_value("player", "notifications_asked", notifications_asked)
	cfg.set_value("player", "cleared", ",".join(cleared))
	cfg.set_value("player", "best_drive", best_drive)
	cfg.set_value("player", "best_mark", best_mark)
	cfg.set_value("player", "solo_cleared", solo_cleared)
	cfg.set_value("player", "solo_wins", solo_wins)
	cfg.set_value("player", "best_crazy", best_crazy)
	cfg.set_value("player", "best_range", best_range)
	cfg.set_value("player", "best_pins", best_pins)
	cfg.set_value("player", "live_wins", live_wins)
	cfg.set_value("player", "live_losses", live_losses)
	cfg.set_value("player", "club_rating", club_rating)
	cfg.set_value("player", "club_games", club_games)
	cfg.set_value("player", "last_rating_delta", last_rating_delta)
	cfg.set_value("player", "last_rating_vs", last_rating_vs)
	cfg.set_value("player", "club_month", club_month)
	cfg.set_value("player", "month_wins", month_wins)
	cfg.set_value("player", "month_losses", month_losses)
	cfg.set_value("player", "month_games", month_games)
	var steps := PackedStringArray()
	for step in rating_trail:
		steps.append(str(int(step)))
	cfg.set_value("player", "rating_trail", ",".join(steps))
	cfg.set_value("player", "rating_recent", rating_recent)
	cfg.set_value("player", "best_tier", best_tier)
	cfg.set_value("player", "prize_week", prize_week)
	var owed := PackedStringArray()
	for row in owed_club:
		owed.append("%d:%d" % [int(row["skill"]), 1 if bool(row["won"]) else 0])
	cfg.set_value("player", "owed_club", ",".join(owed))
	cfg.set_value("player", "honours", ",".join(honours))
	cfg.set_value("player", "face_id", face_id)
	cfg.set_value("player", "face_photo", face_photo)
	cfg.set_value("player", "results", "|".join(results))
	cfg.set_value("player", "friends", ",".join(friends))
	cfg.set_value("player", "career", JSON.stringify(ClubCareer.ensure(career)))
	cfg.set_value("player", "wallet", JSON.stringify(ClubEconomy.ensure_wallet(wallet)))
	cfg.save("user://flickdisc.cfg")


func note_round() -> void:
	rounds += 1
	save_profile()


func season() -> Dictionary:
	career = ClubCareer.ensure(career)
	return career


func save_season(data: Dictionary) -> void:
	career = ClubCareer.ensure(data)
	_pay_career()
	_grant_career_honours()
	save_profile()


func note_career(fixture: Dictionary, you_points: int, them_points: int, you_won: bool) -> void:
	career = ClubCareer.skip_idle_weeks(ClubCareer.record_player(season(), fixture, you_points, them_points, you_won))
	_pay_career()
	_grant_career_honours()
	save_profile()


func _pay_career() -> void:
	var due := int(career.get("purse_due", 0))
	if due <= 0:
		return
	wallet = ClubEconomy.grant_gold(purse(), due, "career")
	career["purse_due"] = 0


func _grant_career_honours() -> void:
	var season: Dictionary = ClubCareer.ensure(career)
	if bool(season.get("club_champ", false)):
		grant_honour("career_club")
	if bool(season.get("county_champ", false)):
		grant_honour("career_county")
	if bool(season.get("scouted", false)) or bool(season.get("qualifier_ok", false)):
		grant_honour("career_scouted")
	if bool(season.get("national_champ", false)):
		grant_honour("career_nationals")
	if bool(season.get("country_champ", false)):
		grant_honour("career_country")
	if int(season.get("week", 0)) >= ClubCareer.WEEKS and ClubCareer.table_place(season) == 1:
		grant_honour("career_table")


func record_match(you_won: bool, players: int = 2, them_rating: int = -1) -> void:
	note_month(you_won)
	if you_won:
		wins += 1
		_push_result("Match won  ·  %d wins" % wins)
		if players == 4:
			grant_honour("pairs")
		elif players == 6:
			grant_honour("triples")
		elif players == 8:
			grant_honour("fours")
	else:
		losses += 1
		_push_result("Match lost  ·  %d losses" % losses)
	xp += 8
	if them_rating > 0:
		apply_rating(you_won, them_rating, false)
	wallet = ClubEconomy.note_play(purse(), you_won, ClubEconomy.win_gold(them_rating, false, 0))
	wallet = ClubEconomy.claim_dailies(wallet)
	Rewards.note(wallet, {"g_match": 1, "g_win": int(you_won)})
	check_tally_honours()
	save_profile()


func note_drive(metres: float, miss: float) -> void:
	var posted := false
	if metres > best_drive + 0.5:
		best_drive = metres
		posted = true
	if miss < best_mark - 0.05:
		best_mark = miss
		posted = true
	if posted:
		var near := "mark %.1f m" % miss
		_push_result("Drive %d m  ·  %s" % [int(round(metres)), near])
		xp += 2
		save_profile()


func note_solo(end_number: int) -> void:
	solo_wins += 1
	if end_number > solo_cleared:
		solo_cleared = end_number
	xp += 12
	_push_result("Solo end %d cleared" % end_number)
	save_profile()


func note_crazy(strokes: int, par: int) -> void:
	round_gold = ClubEconomy.pay_round(purse(), "crazy", ClubEconomy.crazy_gold(strokes, par))
	Rewards.note(purse(), {"g_crazy": 1})
	xp += 8
	var vs := strokes - par
	var line := "EVEN" if vs == 0 else ("%+d" % vs)
	_push_result("Crazy Bowls %d  ·  %s" % [strokes, line])
	save_profile()


func note_pins_round(total: int, strikes: int) -> void:
	best_pins = maxi(best_pins, total)
	round_gold = ClubEconomy.pay_round(purse(), "pins", ClubEconomy.pins_gold(total))
	Rewards.note(purse(), {"g_pins": 1, "g_strikes": strikes}, {"g_pins_top": total})
	xp += 8 + strikes * 2
	_push_result("Pins %d  ·  %d %s" % [total, strikes, "strike" if strikes == 1 else "strikes"])
	save_profile()


## Your fewest on each hole, whichever way you came to play it.
func note_hole(number: int, strokes: int) -> void:
	var best: Dictionary = purse()["hole_best"]
	var key := str(number)
	if not best.has(key) or strokes < int(best[key]):
		best[key] = strokes
		save_profile()


func note_range(gold: int, label: String, kind: String) -> void:
	# These are points. The round pays when it is over.
	xp += 6 if str(kind) == "super" else (3 if gold > 0 else 1)
	save_profile()


func note_range_round(total: int) -> void:
	if total > best_range:
		best_range = total
	round_gold = ClubEconomy.pay_round(purse(), "range", ClubEconomy.range_gold(total))
	Rewards.note(purse(), {"g_range": 1}, {"g_range_top": total})
	xp += 8
	_push_result("Range  ·  %d points" % total)
	save_profile()


func drive_text() -> String:
	if best_drive < 1.0:
		return "NO DRIVE YET"
	return "%d m" % int(round(best_drive))


func crazy_text() -> String:
	if best_crazy <= 0:
		return "NO ROUND YET"
	return "%d STROKES" % best_crazy


func range_text() -> String:
	if best_range <= 0:
		return "NO RANGE YET"
	return "%d POINTS" % best_range


func live_text() -> String:
	return ClubRating.line(club_rating, club_games)


func rating_line() -> String:
	var record := "%dW-%dL" % [wins, losses]
	var month := "MONTH %dW" % month_wins
	if last_rating_delta != 0:
		return "%s  ·  %+d  ·  %s" % [live_text(), last_rating_delta, month]
	return "%s  ·  %s  ·  %s" % [live_text(), record, month]


func rating_detail() -> String:
	roll_month()
	var season := "Online season %s. Wins on the monthly board reset on the 1st. The rating stays. New players start at %d." % [ClubRating.month_title(club_month), ClubRating.START]
	if club_games <= 0:
		return "%s %s" % [season, ClubRating.note()]
	var last := "even" if last_rating_delta == 0 else "%+d" % last_rating_delta
	var vs := last_rating_vs if last_rating_vs > 0 else ClubRating.START
	return "%s Last game %s vs %d. This month %d-%d." % [season, last, vs, month_wins, month_losses]


func roll_month() -> void:
	var key := ClubRating.month_key()
	if club_month != key:
		club_month = key
		month_wins = 0
		month_losses = 0
		month_games = 0


func note_month(you_won: bool) -> void:
	roll_month()
	month_games += 1
	if you_won:
		month_wins += 1
	else:
		month_losses += 1


## The palette name of your bowl, so other phones can draw it.
func bowl_ident() -> String:
	return str(Kit.palette(bowl_color).get("id", "red"))


func owe_club(skill: int, won: bool) -> void:
	owed_club.append({"skill": skill, "won": won})
	while owed_club.size() > 10:
		owed_club.remove_at(0)
	save_profile()


## The first time you reach a rank the club pays. Returns the gold.
func claim_rank() -> int:
	var at := Ranked.tier_index(club_rating)
	if at <= best_tier:
		return 0
	var gold := RANK_GOLD * (at - best_tier)
	best_tier = at
	wallet = ClubEconomy.grant_gold(purse(), gold, "rank")
	save_profile()
	return gold


## Last week's league prize. Safe to call twice with the same week.
func take_prize(prize: Dictionary) -> int:
	var week := str(prize.get("week", ""))
	var gold := clampi(int(prize.get("gold", 0)), 0, 5000)
	if week == "" or gold <= 0 or week <= prize_week:
		return 0
	prize_week = week
	wallet = ClubEconomy.grant_gold(purse(), gold, "league")
	_push_result("Weekly league  ·  %d gold" % gold)
	save_profile()
	return gold


func pay_ask(gold: int) -> void:
	wallet = ClubEconomy.grant_gold(purse(), gold, "captain")
	save_profile()


func rating_card() -> Dictionary:
	roll_month()
	var shown := ClubRating.START if club_games <= 0 else club_rating
	return {
		"bowl": bowl_ident(),
		"rating": shown,
		"games": club_games,
		"wins": wins,
		"losses": losses,
		"month": club_month,
		"month_wins": month_wins,
		"month_losses": month_losses,
		"month_games": month_games,
	}


func apply_server_card(card: Dictionary) -> void:
	if card.is_empty():
		return
	roll_month()
	if card.has("week_left"):
		_take_club_word(card)
		return
	var changed := false
	var games := int(card.get("games", 0))
	if games >= club_games:
		var next := ClubRating.START if games <= 0 else int(card.get("rating", ClubRating.START))
		if next != club_rating or games != club_games:
			club_rating = next
			club_games = games
			changed = true
	var server_wins := int(card.get("wins", 0))
	var server_losses := int(card.get("losses", 0))
	if server_wins >= wins and server_losses >= losses and (server_wins != wins or server_losses != losses):
		wins = server_wins
		losses = server_losses
		changed = true
	if str(card.get("month", "")) == club_month and int(card.get("month_games", 0)) >= month_games:
		var next_wins := int(card.get("month_wins", 0))
		var next_losses := int(card.get("month_losses", 0))
		var next_games := int(card.get("month_games", 0))
		if next_wins != month_wins or next_losses != month_losses or next_games != month_games:
			month_wins = next_wins
			month_losses = next_losses
			month_games = next_games
			changed = true
	if changed:
		save_profile()


## The club keeps the score now, so its card replaces the phone's own sum.
func _take_club_word(card: Dictionary) -> void:
	var games := int(card.get("games", 0))
	club_games = games
	club_rating = ClubRating.START if games <= 0 else int(card.get("rating", ClubRating.START))
	if str(card.get("month", "")) == club_month:
		month_wins = int(card.get("month_wins", month_wins))
		month_losses = int(card.get("month_losses", month_losses))
		month_games = int(card.get("month_games", month_games))
	var trail: Variant = card.get("trail", [])
	if typeof(trail) == TYPE_ARRAY and (trail as Array).size() > 0:
		rating_trail = []
		for step in trail:
			rating_trail.append(int(step))
		rating_recent = str(card.get("recent", rating_recent))
	save_profile()


func has_honour(ident: String) -> bool:
	return ident in honours


func purse() -> Dictionary:
	wallet = ClubEconomy.ensure_wallet(wallet)
	_own_titles()
	return wallet


func save_wallet(data: Dictionary) -> void:
	wallet = ClubEconomy.ensure_wallet(data)
	save_profile()


func gold() -> int:
	return int(purse().get("gold", 0))


func diamonds() -> int:
	return int(purse().get("diamonds", 0))


func special_count(ident: String) -> int:
	return ClubEconomy.special_count(purse(), ident)


func take_special(ident: String) -> bool:
	if special_count(ident) <= 0:
		return false
	wallet = ClubEconomy.take_special(purse(), ident)
	save_profile()
	return true


## Designs used to be free to try. Whatever a player was wearing when that
## stopped is theirs for good. Runs once.
func _keep_looks() -> void:
	if bool(wallet.get("looks_kept", false)):
		return
	var skins := [bowl_skin, disc_skin]
	var colours := [bowl_color]
	if disc_index != Kit.DISC_BLUE:
		colours.append(disc_index)
	for i in slot_skins.size():
		skins.append(slot_skins[i])
		colours.append(slot_colors[i])
	for skin_id in skins:
		if not may_wear(str(skin_id)):
			ClubEconomy.add_owned(wallet, Kit.sold_as(str(skin_id)))
	for index in colours:
		if not may_colour(int(index)):
			ClubEconomy.add_owned(wallet, "bowl_%s" % Kit.palette(int(index))["id"])
	for i in Kit.SLOT_COUNT:
		if FileAccess.file_exists(Kit.face_path("a", i)) or FileAccess.file_exists(Kit.face_path("b", i)):
			ClubEconomy.add_owned(wallet, "bowl_paint")
	wallet["looks_kept"] = true


func may_wear(skin_id: String) -> bool:
	return Kit.FREE_SKINS.has(skin_id) or ClubEconomy.owns(wallet, Kit.sold_as(skin_id))


func may_colour(index: int, for_disc: bool = false) -> bool:
	if Kit.FREE_COLOURS.has(index) or (for_disc and index == Kit.DISC_BLUE):
		return true
	return ClubEconomy.owns(wallet, "bowl_%s" % Kit.palette(index)["id"])


func may_paint() -> bool:
	return ClubEconomy.owns(wallet, "bowl_paint")


## Buys it without putting it on. Says why not, or "" when it is yours.
func unlock(ident: String, pay: String = "gold") -> String:
	var product: Dictionary = ClubEconomy.product_of(ident)
	var err := ClubEconomy.can_buy(purse(), product, pay)
	if err == "":
		wallet = ClubEconomy.apply_buy(purse(), product, pay)
		save_profile()
	return err


func free_goes(game: String) -> int:
	return ClubEconomy.free_goes(purse(), game)


func go_price(game: String) -> int:
	return ClubEconomy.go_price(purse(), game)


func take_go(game: String) -> bool:
	if not ClubEconomy.take_go(purse(), game):
		return false
	save_profile()
	return true


func owns_item(ident: String) -> bool:
	return ClubEconomy.owns(purse(), ident)


func buy_product(ident: String, pay: String = "gold") -> String:
	var product: Dictionary = ClubEconomy.product_of(ident)
	var err := ClubEconomy.can_buy(purse(), product, pay)
	if err != "":
		return err
	wallet = ClubEconomy.apply_buy(purse(), product, pay)
	var kind := str(product.get("kind", ""))
	if kind == "kit_skin" or kind == "kit_pal":
		_wear(kind, str(product.get("payload", "")))
	save_profile()
	return ""


func equip_look(kind: String, ident: String) -> void:
	if kind == "kit_skin" or kind == "kit_pal":
		_wear(kind, ident)
	else:
		var bag := purse()
		if kind in ["grass", "carpet", "surface"]:
			ClubEconomy.lay(bag, kind, ident)
		else:
			bag[kind] = ident
		wallet = bag
	save_profile()


## Puts a design or a colour on all four bowls.
func _wear(kind: String, ident: String) -> void:
	if kind == "kit_skin" and ident != "":
		bowl_skin = ident
		for i in slot_skins.size():
			slot_skins[i] = ident
	elif kind == "kit_pal" and ident.is_valid_int():
		bowl_color = int(ident)
		for i in slot_colors.size():
			slot_colors[i] = bowl_color
			# Some designs hide the colour. Show them what they picked.
			if Kit.hides_colour(slot_skins[i]):
				slot_skins[i] = "both"
		if Kit.hides_colour(bowl_skin):
			bowl_skin = "both"


func grant_honour(ident: String) -> bool:
	if ident == "" or ident in honours:
		return false
	honours.append(ident)
	xp += 12
	_push_result("%s  ·  honour" % Honours.title_of(ident))
	purse()
	save_profile()
	return true


## A title is yours once you hold the medal it goes with.
func _own_titles() -> void:
	for row in ClubEconomy.TITLES:
		if str(row["earn"]) != "" and has_honour(str(row["earn"])):
			wallet = ClubEconomy.add_owned(wallet, "title_%s" % row["id"])


func check_tally_honours() -> void:
	if wins >= 25:
		grant_honour("wins_25")
	if wins >= 50:
		grant_honour("wins_50")
	if wins >= 100:
		grant_honour("wins_100")
	if wins - losses >= 100:
		grant_honour("margin_100")


func apply_rating(you_won: bool, them_rating: int, live: bool) -> bool:
	var before_div := ClubRating.division_name(club_rating)
	var before := club_rating
	var opp := them_rating if them_rating > 0 else ClubRating.START
	club_rating = ClubRating.apply(club_rating, opp, you_won, live)
	if rating_trail.is_empty():
		rating_trail.append(before)
	rating_trail.append(club_rating)
	while rating_trail.size() > TRAIL:
		rating_trail.remove_at(0)
	rating_recent = (rating_recent + ("W" if you_won else "L")).right(TRAIL)
	last_rating_delta = club_rating - before
	last_rating_vs = opp
	club_games += 1
	var after_div := ClubRating.division_name(club_rating)
	var promoted := after_div != before_div and you_won
	if promoted:
		grant_honour("promoted")
	save_profile()
	return promoted


func record_live(you_won: bool, rival: String = "", them_rating: int = -1, live: bool = true) -> void:
	note_month(you_won)
	var vs := rival.strip_edges()
	if vs == "":
		vs = "the table"
	if you_won:
		live_wins += 1
		wins += 1
		_push_result("Live Game won  ·  vs %s" % vs)
		if live:
			grant_honour("first_live")
	else:
		live_losses += 1
		losses += 1
		_push_result("Live Game lost  ·  vs %s" % vs)
	xp += 10
	var opp := them_rating if them_rating > 0 else ClubRating.START
	apply_rating(you_won, opp, live)
	wallet = ClubEconomy.note_play(purse(), you_won, ClubEconomy.win_gold(opp, live, Ranked.tier_index(club_rating) - 2))
	wallet = ClubEconomy.claim_dailies(wallet)
	Rewards.note(wallet, {"g_match": 1, "g_win": int(you_won)})
	check_tally_honours()
	save_profile()


func mark_text() -> String:
	if best_mark > 500.0:
		return "MARK NOT FOUND"
	return "%.1f m" % best_mark


func _push_result(line: String) -> void:
	results.insert(0, line)
	while results.size() > 8:
		results.remove_at(results.size() - 1)


func device_id() -> String:
	if device.strip_edges() != "":
		return device.strip_edges()
	var raw := OS.get_unique_id().strip_edges()
	if raw == "":
		raw = "%d-%d" % [Time.get_unix_time_from_system(), randi()]
	device = raw
	return device


func needs_username() -> bool:
	if name_claimed:
		return false
	var ident := player_name.strip_edges()
	return ident == "" or ident.to_lower() == "flicker"


func claim_name(value: String) -> String:
	var ident := clean_name(value)
	if ident.length() < 2:
		return "Pick a name at least two letters long."
	player_name = ident
	name_claimed = true
	save_profile()
	return ""


func clean_name(value: String) -> String:
	var ident := value.strip_edges().replace(",", " ")
	while ident.find("  ") >= 0:
		ident = ident.replace("  ", " ")
	if ident.length() > 16:
		ident = ident.substr(0, 16)
	return ident.strip_edges()


func add_friend(value: String) -> String:
	var ident := clean_name(value)
	if ident == "":
		return "Type a username."
	if ident.to_upper() == player_name.strip_edges().to_upper():
		return "That's your own name."
	for existing in friends:
		if existing.to_upper() == ident.to_upper():
			return "%s is already on your list." % existing
	if friends.size() >= 16:
		return "Sixteen friends is the list."
	friends.append(ident)
	save_profile()
	return ""


func drop_friend(value: String) -> void:
	var ident := clean_name(value).to_upper()
	var next := PackedStringArray()
	for existing in friends:
		if existing.to_upper() != ident:
			next.append(existing)
	friends = next
	save_profile()


func clear_challenge(challenge_id: String) -> bool:
	if challenge_id == "" or challenge_id in cleared:
		return false
	cleared.append(challenge_id)
	xp += int(CHALLENGE_XP.get(challenge_id, 10))
	save_profile()
	return true
