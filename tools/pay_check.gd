extends SceneTree

## Plays paid days on a made-up profile and checks every gold payout.
##   godot --headless --path . --script res://tools/pay_check.gd

const Profile := preload("res://scripts/flickdisc_profile.gd")
const Money := preload("res://scripts/economy.gd")
const Art := preload("res://scripts/kit.gd")
const Rewards := preload("res://scripts/rewards.gd")
var bad := 0


func _initialize() -> void:
	_go.call_deferred()


func _say(what: String, got: int, want: int) -> void:
	if got != want:
		bad += 1
	print("PAY %s %s %d%s" % ["ok" if got == want else "BAD", what, got, "" if got == want else ", wanted %d" % want])


## A profile that has already had today's extras.
func _fresh(rating: int = 1000):
	var p = Profile.new()
	p.wallet = Money.default_wallet()
	p.wallet["daily"] = {"day": Money.today_key(), "play": 9, "win": 9, "claimed": ["play", "win", "three"]}
	p.club_rating = rating
	return p


func _paid(p, go: Callable) -> int:
	var before: int = p.gold()
	go.call()
	return p.gold() - before


## Three free goes a day at each game, then five gold.
func _goes() -> void:
	var p = _fresh()
	p.wallet["gold"] = 12
	for want in [[12, 1], [12, 1], [12, 1], [7, 1], [2, 1], [2, 0]]:
		_say("range go allowed", int(p.take_go("range")), want[1])
		_say("gold after it", p.gold(), want[0])
	_say("crazy goes still free", p.free_goes("crazy"), 3)
	p.wallet["daily"]["day"] = "yesterday"
	_say("free range goes the next day", p.free_goes("range"), 3)
	_say("price the next day", p.go_price("range"), 0)
	var q = _fresh()
	for i in 3:
		q.take_go("crazy")
	q.record_match(true, 2, 1000)
	_say("a match does not give goes back", q.free_goes("crazy"), 0)
	_say("a match costs nothing", int(q.gold() >= Money.STARTER_GOLD), 1)


## The run of days, the goals, the chest and Pins.
func _extras() -> void:
	var n = _fresh()
	for want in [[630, 2], [40, 0], [85, 1], [400, 2], [400, 0]]:
		_say("pins game of %d" % want[0], _paid(n, n.note_pins_round.bind(want[0], 0)), want[1])
	_say("pins best kept", n.best_pins, 630)
	var w: Dictionary = Money.default_wallet()
	for step in [[100, 1], [100, 1], [101, 2], [102, 3], [104, 4], [106, 1], [107, 2]]:
		Rewards._note_run(w, step[0])
		_say("run after playing on day %d" % step[0], int(w["run"]["count"]), step[1])
	_say("still going the next morning", Rewards.run_length(w, 108), 2)
	_say("gone after a long gap", Rewards.run_length(w, 120), 0)
	_say("best run", int(w["run"]["best"]), 4)
	var today: int = Rewards.day_number()
	var p = _fresh()
	_say("nothing to collect yet", Rewards.waiting(p.purse()), 0)
	p.record_match(true, 2, 1000)
	_say("run gold is waiting", int(Rewards.run_ready(p.purse())), 1)
	_say("first day pays", _paid(p, func() -> void: Rewards.claim_run(p.purse())), 4)
	_say("and only once", _paid(p, func() -> void: Rewards.claim_run(p.purse())), 0)
	for i in Rewards.GOALS:
		var goal: Dictionary = Rewards.goals(today)[i]
		p.wallet["daily"][goal["tally"]] = int(goal["need"])
		_say("goal %s pays" % goal["id"], _paid(p, func() -> void: Rewards.claim_goal(p.purse(), i)), 8)
		_say("goal %s pays once" % goal["id"], _paid(p, func() -> void: Rewards.claim_goal(p.purse(), i)), 0)
	_say("three stars", int(Rewards.chest_of(p.purse())["stars"]), 3)
	_say("chest stays shut", int(Rewards.claim_chest(p.purse()).is_empty()), 1)
	p.wallet["chest"]["stars"] = 10
	var bowl: String = Rewards.chest_bowl()["id"]
	var had := int(p.purse()["specials"][bowl])
	_say("chest pays", _paid(p, func() -> void: Rewards.claim_chest(p.purse())), 100)
	_say("chest has its bowl", int(p.purse()["specials"][bowl]), had + 1)
	_say("chest opens once", _paid(p, func() -> void: Rewards.claim_chest(p.purse())), 0)
	var back: Dictionary = Money.ensure_wallet(str_to_var(var_to_str(p.wallet)))
	_say("the run survives a save", int(back["run"]["count"]), 1)
	_say("the chest survives a save", int(back["chest"]["open"]), 1)
	for day in 60:
		var ids := {}
		for goal in Rewards.goals(20000 + day):
			ids[goal["id"]] = true
		if ids.size() != 3:
			_say("three different goals on day %d" % day, ids.size(), 3)
	p.note_hole(4, 3)
	p.note_hole(4, 5)
	_say("fewest on a hole is kept", int(p.purse()["hole_best"]["4"]), 3)


func _looks() -> void:
	var p = _fresh()
	for skin in Art.SKINS:
		var id := str(skin["id"])
		var free: bool = id in Art.FREE_SKINS
		_say("%s is %s" % [id, "free" if free else "locked"], int(p.may_wear(id)), int(free))
		if not free:
			_say("%s is in the shop" % id, int(not Money.product_of(Art.sold_as(id)).is_empty()), 1)
	for i in Art.PALETTES.size():
		if not p.may_colour(i):
			var product: Dictionary = Money.product_of("bowl_%s" % Art.palette(i)["id"])
			_say("colour %d is sold as itself" % i, int(product.get("payload", -1)), i)
	for id in Art.FANCY:
		_say("%s picture loads" % id, int(load(Art.WRAPS[id]) is Texture2D), 1)
		_say("%s glow is there if wanted" % id, int(ResourceLoader.exists("res://assets/wraps/fancy/%s_glow.webp" % id)), int(Art.GLOW.has(id)))
	p.wallet["gold"] = 4000
	_say("buying tiger works", int(p.buy_product("bowl_tiger") == ""), 1)
	_say("gold left", p.gold(), 3400)
	_say("tiger is on all four", int(p.slot_skin(3) == "tiger"), 1)
	_say("tiger is yours", int(p.may_wear("tiger")), 1)
	p.buy_product("bowl_navy")
	_say("a colour shows after a wrap", int(p.slot_skin(0) == "both" and p.slot_color(0) == 11), 1)
	_say("cannot buy twice", int(p.unlock("bowl_tiger") == ""), 0)
	_say("gold left", p.gold(), 3200)
	_floors(p)
	# Somebody who had put a design on while they were free.
	var old = _fresh()
	old.slot_skins = PackedStringArray(["carbon", "club", "galaxy", "club"])
	old.slot_colors = PackedInt32Array([1, 4, 1, 1])
	old._keep_looks()
	for id in ["carbon", "galaxy"]:
		_say("keeps %s" % id, int(old.may_wear(id)), 1)
	_say("keeps gold", int(old.may_colour(4)), 1)
	_say("does not get camo", int(old.may_wear("camo")), 0)
	old.slot_skins[1] = "camo"
	old._keep_looks()
	_say("only once", int(old.may_wear("camo")), 0)
	_say("remembered", int(Money.ensure_wallet(old.wallet)["looks_kept"]), 1)


## Every floor is for sale with its pictures, and one goes down at a time.
func _floors(p) -> void:
	for row in Money.Surfaces.ROWS:
		var id := str(row["id"])
		_say("%s is in the shop" % id, int(Money.product_of("surface_%s" % id).get("gold", 0)), int(row["gold"]))
		_say("%s picture loads" % id, int(load("res://assets/premium/surfaces/%s.webp" % id) is Texture2D), 1)
		_say("%s shop photo loads" % id, int(load("res://assets/premium/surfaces/shop/%s.webp" % id) is Texture2D), 1)
	_say("buying molten works", int(p.buy_product("surface_molten") == ""), 1)
	_say("gold after molten", p.gold(), 1400)
	_say("molten is down", int(Money.surface_of(p.purse())["id"] == "molten"), 1)
	_say("and after saving", int(Money.ensure_wallet(p.wallet)["surface"] == "molten"), 1)
	_say("too dear now", int(p.buy_product("surface_neon") == ""), 0)
	p.equip_look("grass", "championship")
	_say("plain grass lifts it", int(Money.surface_of(p.purse())["id"] == "championship"), 1)
	p.equip_look("surface", "molten")
	p.wallet["arena"] = "royal_in"
	_say("it goes down indoors", int(Money.surface_of(p.purse())["id"] == "molten"), 1)
	p.wallet["gold"] = 3200


func _go() -> void:
	_say("a new player starts with", Money.default_wallet()["gold"], 25)
	for row in [["lose to medium", false, 1000, 1], ["beat easy", true, 880, 2], ["beat medium", true, 1000, 3], ["beat hard", true, 1280, 5], ["beat a friend on one phone", true, -1, 2]]:
		var p = _fresh()
		_say(row[0], _paid(p, p.record_match.bind(row[1], 2, row[2])), row[3])
	for row in [[1000, 5], [1200, 6], [2300, 8], [500, 5]]:
		var p = _fresh(row[0])
		_say("live win at %d" % row[0], _paid(p, p.record_live.bind(true, "Sable", row[0], true)), row[1])
	var quiet = _fresh()
	_say("live loss", _paid(quiet, quiet.record_live.bind(false, "Sable", 1000, true)), 1)
	var dawn = _fresh()
	dawn.wallet["daily"] = {}
	_say("first match of the day, won", _paid(dawn, dawn.record_match.bind(true, 2, 1000)), 7)
	var r = _fresh()
	_say("one range bowl", _paid(r, r.note_range.bind(1000, "SUPER", "super")), 0)
	for want in [[5000, 2], [450, 0], [700, 1], [1000, 2], [5000, 0]]:
		_say("range round of %d" % want[0], _paid(r, r.note_range_round.bind(want[0])), want[1])
	var c = _fresh()
	for want in [[8, 1], [4, 3], [12, 1], [5, 0]]:
		_say("crazy round of %d, par 8" % want[0], _paid(c, c.note_crazy.bind(want[0], 8)), want[1])
	var up = _fresh(1160)
	up.best_tier = 2
	_say("new rank", up.claim_rank(), 25)
	_say("same rank again", up.claim_rank(), 0)
	_goes()
	_extras()
	_looks()
	print("PAY bad=%d" % bad)
	quit(1 if bad > 0 else 0)
