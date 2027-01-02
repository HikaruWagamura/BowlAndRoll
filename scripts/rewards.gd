extends RefCounted

## The run of days, today's goals and the weekly chest. Everything is earned by
## playing and nothing is left to chance: what is inside is always on show.
## Load this with preload. Ranked never reads this file.

const Money := preload("res://scripts/economy.gd")

## Gold for each day in a row. After the seventh it stays at the last one.
const RUN := [4, 5, 6, 7, 8, 10, 20]
const GOAL_GOLD := 8
const GOALS := 3
const CHEST_STARS := 10
const CHEST_GOLD := 100
const CHEST_DIAMONDS := 2

## count: what today's tally has to reach. best: a score to reach in one go.
const POOL := [
	[
		{"id": "play1", "words": "Play a match", "tally": "g_match", "need": 1},
		{"id": "games2", "words": "Play two games of anything", "tally": "g_any", "need": 2},
		{"id": "games3", "words": "Play three games of anything", "tally": "g_any", "need": 3},
	],
	[
		{"id": "range1", "words": "Bowl a round at the Range", "tally": "g_range", "need": 1},
		{"id": "crazy1", "words": "Finish a round of Crazy Bowls", "tally": "g_crazy", "need": 1},
		{"id": "pins1", "words": "Finish a game of Pins", "tally": "g_pins", "need": 1},
	],
	[
		{"id": "win1", "words": "Win a match", "tally": "g_win", "need": 1},
		{"id": "range1000", "words": "Score 1,000 in one Range round", "tally": "g_range_top", "need": 1000},
		{"id": "strikes2", "words": "Get two strikes at Pins", "tally": "g_strikes", "need": 2},
		{"id": "pins100", "words": "Score 100 in one game of Pins", "tally": "g_pins_top", "need": 100},
	],
]


## Days since 1970 by the clock on the wall, so a day ends at your midnight.
static func day_number() -> int:
	return int(Time.get_unix_time_from_datetime_string(Money.today_key() + "T00:00:00") / 86400.0)


static func week_number(day: int) -> int:
	return int(floor((day + 3) / 7.0))


static func _today(wallet: Dictionary) -> Dictionary:
	return Money._today(wallet)


## Call this once for every finished game. tallies are added up, tops are kept.
static func note(wallet: Dictionary, tallies: Dictionary, tops: Dictionary = {}) -> void:
	var daily := _today(wallet)
	daily["g_any"] = int(daily.get("g_any", 0)) + 1
	for key in tallies:
		daily[key] = int(daily.get(key, 0)) + int(tallies[key])
	for key in tops:
		daily[key] = maxi(int(daily.get(key, 0)), int(tops[key]))
	wallet["daily"] = daily
	_note_run(wallet, day_number())


# ---- The run -----------------------------------------------------------------

static func _note_run(wallet: Dictionary, day: int) -> void:
	var run: Dictionary = wallet.get("run", {})
	var last := int(run.get("day", 0))
	if last == day:
		return
	var gap := day - last
	# One missed day a week is forgiven. Life happens.
	var spare := day - int(run.get("spared", -99)) >= 7
	if last > 0 and gap == 2 and spare:
		run["spared"] = day
		run["count"] = int(run.get("count", 0)) + 1
	elif last > 0 and gap == 1:
		run["count"] = int(run.get("count", 0)) + 1
	else:
		run["count"] = 1
	run["day"] = day
	run["best"] = maxi(int(run.get("best", 0)), int(run["count"]))
	wallet["run"] = run


## Days in a row, counting one that can still be kept going today.
static func run_length(wallet: Dictionary, day: int = day_number()) -> int:
	var run: Dictionary = wallet.get("run", {})
	var gap := day - int(run.get("day", 0))
	var spare := day - int(run.get("spared", -99)) >= 7
	if gap <= 1 or (gap == 2 and spare):
		return int(run.get("count", 0))
	return 0


static func played_today(wallet: Dictionary, day: int = day_number()) -> bool:
	return int((wallet.get("run", {}) as Dictionary).get("day", 0)) == day


static func run_gold(count: int) -> int:
	return int(RUN[clampi(count, 1, RUN.size()) - 1])


static func run_ready(wallet: Dictionary, day: int = day_number()) -> bool:
	return played_today(wallet, day) and int((wallet["run"] as Dictionary).get("paid", 0)) != day


static func claim_run(wallet: Dictionary, day: int = day_number()) -> int:
	if not run_ready(wallet, day):
		return 0
	var gold := run_gold(int(wallet["run"]["count"]))
	wallet["run"]["paid"] = day
	Money.grant_gold(wallet, gold, "day run")
	return gold


# ---- Today's goals -----------------------------------------------------------

static func goals(day: int = day_number()) -> Array:
	var out: Array = []
	for i in GOALS:
		var from: Array = POOL[i]
		out.append(from[posmod(day + int(day / 7.0) * (i + 1), from.size())])
	return out


static func goal_done(wallet: Dictionary, i: int) -> int:
	var goal: Dictionary = goals()[i]
	return mini(int(_today(wallet).get(goal["tally"], 0)), int(goal["need"]))


static func goal_paid(wallet: Dictionary, i: int) -> bool:
	return str(goals()[i]["id"]) in (_today(wallet).get("g_paid", []) as Array)


static func goal_ready(wallet: Dictionary, i: int) -> bool:
	return not goal_paid(wallet, i) and goal_done(wallet, i) >= int(goals()[i]["need"])


static func claim_goal(wallet: Dictionary, i: int) -> int:
	if not goal_ready(wallet, i):
		return 0
	var daily := _today(wallet)
	var paid: Array = daily.get("g_paid", [])
	paid.append(str(goals()[i]["id"]))
	daily["g_paid"] = paid
	wallet["daily"] = daily
	Money.grant_gold(wallet, GOAL_GOLD, "goal")
	var chest := chest_of(wallet)
	chest["stars"] = int(chest["stars"]) + 1
	wallet["chest"] = chest
	return GOAL_GOLD


# ---- The weekly chest --------------------------------------------------------

static func chest_of(wallet: Dictionary, day: int = day_number()) -> Dictionary:
	var chest: Dictionary = wallet.get("chest", {})
	if int(chest.get("week", -1)) != week_number(day):
		return {"week": week_number(day), "stars": 0, "open": false}
	return chest


## The special bowl in this week's chest. The same one for everybody.
static func chest_bowl(day: int = day_number()) -> Dictionary:
	return Money.SPECIALS[posmod(week_number(day), Money.SPECIALS.size())]


static func chest_ready(wallet: Dictionary) -> bool:
	var chest := chest_of(wallet)
	return not bool(chest["open"]) and int(chest["stars"]) >= CHEST_STARS


static func claim_chest(wallet: Dictionary) -> Dictionary:
	if not chest_ready(wallet):
		return {}
	var chest := chest_of(wallet)
	chest["open"] = true
	wallet["chest"] = chest
	Money.grant_gold(wallet, CHEST_GOLD, "chest")
	Money.grant_diamonds(wallet, CHEST_DIAMONDS, "chest")
	var bowl := chest_bowl()
	var held: Dictionary = wallet["specials"]
	held[bowl["id"]] = int(held.get(bowl["id"], 0)) + 1
	return bowl


## How many things are waiting to be collected.
static func waiting(wallet: Dictionary) -> int:
	var n := int(run_ready(wallet)) + int(chest_ready(wallet))
	for i in GOALS:
		n += int(goal_ready(wallet, i))
	return n
