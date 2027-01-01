extends SceneTree

## Plays paid days on a made-up profile and checks every gold payout.
##   godot --headless --path . --script res://tools/pay_check.gd

const Profile := preload("res://scripts/flickdisc_profile.gd")
const Money := preload("res://scripts/economy.gd")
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
	print("PAY bad=%d" % bad)
	quit(1 if bad > 0 else 0)
