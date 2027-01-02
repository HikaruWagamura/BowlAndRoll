extends RefCounted

## What the club says about today's challenges, the dares and the cup, and the
## way into each of them. A score bowled with no signal is kept and sent later.

const Holes := preload("res://scripts/crazy_holes.gd")
const Money := preload("res://scripts/economy.gd")
const NAMES := {"range": "Daily Range", "crazy": "Daily Crazy Bowls", "pins": "Weekly Pins"}

var menu
var view := {}
var heard_at := 0
## When each owed score last went off, so one answer in the post is not asked twice.
var _sent := {}


func _init(owner_menu) -> void:
	menu = owner_menu


func wallet() -> Dictionary:
	return menu.profile.purse()


func request() -> void:
	if menu.profile.needs_username() or menu.dump_quiet:
		return
	menu._ensure_live_net()
	menu.live_net.send_event({"type": "events"})


func online() -> bool:
	return not view.is_empty()


## The club's day. It turns over at midnight UTC for everybody at once.
static func day() -> int:
	return Holes.today()


static func range_seed(of_day: int) -> int:
	return 1000003 + of_day * 7919


func board(game: String) -> Dictionary:
	var got: Variant = view.get(game, {})
	return got if typeof(got) == TYPE_DICTIONARY and int(view.get("day", -1)) == day() else {}


func cup() -> Dictionary:
	return view.get("cup", {})


func dares() -> Array:
	return view.get("dares", [])


## Dares from somebody else that you have not answered.
func open_dares() -> int:
	var n := 0
	for dare in dares():
		if not bool(dare["yours"]) and dare["mine"] == null and not tried("dare:%s" % dare["code"]):
			n += 1
	return n


func seconds_left(what: String) -> int:
	var left := int(view.get(what, 0)) if what != "cup" else int(cup().get("ends", 0))
	return maxi(0, left - int((Time.get_ticks_msec() - heard_at) / 1000.0))


# ---- One go each -------------------------------------------------------------

func tried(key: String) -> bool:
	return (wallet()["tries"] as Dictionary).has(key)


func _mark(key: String, score: Variant) -> void:
	var tries: Dictionary = wallet()["tries"]
	tries[key] = score
	while tries.size() > 40:
		tries.erase(tries.keys()[0])
	menu.profile.save_profile()


func try_score(key: String) -> Variant:
	return (wallet()["tries"] as Dictionary).get(key, null)


static func key_of(event: Dictionary) -> String:
	match str(event["kind"]):
		"daily":
			return "%s:%d" % [event["game"], int(event["day"])]
		"cup":
			return "cup:%d" % int(event["seed"])
		"dare":
			return "dare:%s" % event["code"]
	return ""


func _ready_to_play() -> bool:
	if menu.profile.needs_username():
		menu._open_identity_sheet(true)
		menu._toast("Pick your nickname first, so the club knows whose score it is.")
		return false
	menu._tap()
	return true


func play_daily(game: String) -> void:
	var event := {"kind": "daily", "game": game, "day": day(), "seed": range_seed(day()), "title": NAMES[game]}
	if tried(key_of(event)) or not _ready_to_play():
		return
	menu._emit_play({"rink": game, "back": "events", "event": event})


func play_cup() -> void:
	var now := cup()
	var event := {"kind": "cup", "game": "range", "seed": int(now.get("seed", 0)), "title": "Weekend Cup"}
	if int(event["seed"]) <= 0 or not bool(now.get("alive", false)) or tried(key_of(event)) or not _ready_to_play():
		return
	menu._emit_play({"rink": "range", "back": "events", "event": event})


func answer(dare: Dictionary) -> void:
	var event := {"kind": "dare", "game": dare["game"], "seed": int(dare["seed"]), "code": dare["code"], "beat": int(dare["score"]), "who": dare["name"], "bowls": 1, "title": "Beat %s" % dare["name"]}
	if tried(key_of(event)) or not _ready_to_play():
		return
	menu._emit_play({"rink": dare["game"], "back": "events", "event": event})


## Bowl until you like one, then send it.
func set_dare(game: String, to: String) -> void:
	if not _ready_to_play():
		return
	var event := {"kind": "set", "game": game, "seed": 1 + randi() % 2000000000, "to": to, "bowls": 1, "title": "For %s" % to}
	menu._emit_play({"rink": game, "back": "events", "event": event})


func enter_cup() -> void:
	if _ready_to_play():
		menu._ensure_live_net()
		menu.live_net.send_event({"type": "cup_enter"})


# ---- From the green ----------------------------------------------------------

## The first bowl is away, so this go is used.
func begun(event: Dictionary) -> void:
	if str(event["kind"]) != "set":
		_mark(key_of(event), null)


func over(event: Dictionary, score: int) -> void:
	var msg := {}
	match str(event["kind"]):
		"daily":
			_mark(key_of(event), score)
			msg = {"type": "event_score", "game": event["game"], "day": int(event["day"]), "score": score}
		"cup":
			_mark(key_of(event), score)
			msg = {"type": "cup_score", "seed": int(event["seed"]), "score": score}
		"dare":
			_mark(key_of(event), score)
			msg = {"type": "dare_score", "code": event["code"], "score": score}
		"set":
			msg = {"type": "dare_make", "game": event["game"], "seed": int(event["seed"]), "score": score, "to": event["to"]}
	_owe(msg)


## The weekly Pins board takes the best of every game you play.
func post_pins(score: int) -> void:
	var had: Variant = board("pins").get("you", null)
	if menu.profile.needs_username() or score <= 0 or (had != null and int(had["score"]) >= score):
		return
	_owe({"type": "event_score", "game": "pins", "score": score})


func _owe(msg: Dictionary) -> void:
	var owed: Array = wallet()["owed_events"]
	# Only the best Pins score is worth sending.
	if str(msg.get("game", "")) == "pins" and msg["type"] == "event_score":
		owed = owed.filter(func(row) -> bool: return not (str(row.get("game", "")) == "pins" and row["type"] == "event_score"))
	owed.append(msg)
	while owed.size() > 12:
		owed.pop_front()
	wallet()["owed_events"] = owed
	menu.profile.save_profile()
	send_owed()


func send_owed() -> void:
	var owed: Array = wallet()["owed_events"]
	if owed.is_empty() or menu.dump_quiet:
		return
	menu._ensure_live_net()
	if not menu.live_net.connected():
		return
	var now := Time.get_ticks_msec()
	for msg in owed:
		var key := JSON.stringify(msg)
		if now - int(_sent.get(key, -99999)) > 20000:
			_sent[key] = now
			menu.live_net.send_event(msg)


func _settle(pass_by: Callable) -> void:
	var owed: Array = wallet()["owed_events"]
	var left := owed.filter(func(row) -> bool: return not pass_by.call(row))
	if left.size() != owed.size():
		wallet()["owed_events"] = left
		menu.profile.save_profile()


# ---- From the club -----------------------------------------------------------

func take(msg: Dictionary) -> void:
	match str(msg.get("type", "")):
		"events":
			view = msg
			heard_at = Time.get_ticks_msec()
			_settle(func(row: Dictionary) -> bool:
				if row["type"] == "event_score":
					var you: Variant = (view.get(row["game"], {}) as Dictionary).get("you", null)
					return you != null and (str(row["game"]) != "pins" or int(you["score"]) >= int(row["score"]))
				return row["type"] == "cup_score" and bool(cup().get("played", false)))
			_take_gifts()
		"event_refused":
			# The club will never want this one, so stop offering it.
			_settle(func(row: Dictionary) -> bool: return row["type"] == msg.get("what", "") and str(row.get("game", "")) == str(msg.get("game", "")))
			if str(msg.get("error", "")) in ["day_over", "round_over"]:
				menu._toast("That one had already closed.")
			elif str(msg.get("error", "")) == "closed":
				menu._toast("The cup is full for this weekend. Enter from Monday.")
		"dare_made":
			_settle(func(row: Dictionary) -> bool: return row["type"] == "dare_make")
			var to := str(msg.get("to", ""))
			menu._toast("Sent to %s. Let's see." % to if to != "" else "The club doesn't know that name, so nobody got it.")
		"dare_for_you":
			menu._toast("%s says beat my shot!" % msg["dare"]["name"])
			request()
		"dare_done":
			var code := str(msg["dare"]["code"])
			_settle(func(row: Dictionary) -> bool: return row["type"] == "dare_score" and str(row["code"]) == code)
			menu._toast("You beat %s!" % msg["dare"]["name"] if bool(msg["won"]) else "%s keeps it this time." % msg["dare"]["name"])
		"dare_answered":
			menu._toast(("%s beat your shot!" if bool(msg["won"]) else "%s couldn't beat your shot.") % msg["who"])
			request()
	if menu.screen in ["home", "today", "events"]:
		menu._redraw_soon()


func _take_gifts() -> void:
	var taken: Array = wallet()["gifts_taken"]
	for row in view.get("gifts", []):
		var ident := str(row["id"])
		if not ident in taken:
			Money.grant_gold(wallet(), clampi(int(row["gold"]), 0, 100), "event")
			taken.append(ident)
			while taken.size() > 30:
				taken.pop_front()
			menu.profile.save_profile()
			menu._toast("%s. %d gold" % [row["why"], int(row["gold"])])
		if menu.live_net != null:
			menu.live_net.send_event({"type": "gift_claimed", "id": ident})
	view["gifts"] = []


## How many things on the events page want you.
func calls() -> int:
	var n := open_dares()
	if online() and bool(cup().get("alive", false)) and not bool(cup().get("played", true)):
		n += 1
	return n
