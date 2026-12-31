extends RefCounted

## The far side's head for the round board. It plays candidate shots
## through a small copy of the table, keeps the best legal one, then a
## human-sized wobble is put on it. Same discs, same pegs, same rules.

const Metrics = preload("res://scripts/table_metrics.gd")

## Aim wobble in radians, power wobble, and how many shots it weighs up.
const SKILL := [
	{"aim": 0.062, "power": 0.050, "looks": 10},
	{"aim": 0.034, "power": 0.030, "looks": 26},
	{"aim": 0.022, "power": 0.014, "looks": 54},
]
const STEP := 1.0 / 90.0

var _at: Array[Vector2] = []
var _mine: Array[bool] = []
var _pegs: Array[Vector2] = []


func set_table(spots: Array[Vector2], mine: Array[bool]) -> void:
	_at = spots
	_mine = mine
	_pegs.clear()
	for peg in Metrics.peg_positions():
		_pegs.append(Vector2(peg.x, peg.z))


## Every shot worth a look from these start spots, best guesses first.
func options(starts: Array[Vector2], looks: int) -> Array:
	var out: Array = []
	var foes: Array[Vector2] = []
	for i in _at.size():
		if not _mine[i]:
			foes.append(_at[i])
	if foes.is_empty():
		for from in starts:
			for power in [0.53, 0.56, 0.59]:
				out.append([from, power, Vector2.ZERO])
	else:
		# Discs worth most are the ones to shift.
		foes.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.length() < b.length())
		for thick in [0.0, 0.55, -0.55, 1.05, -1.05]:
			for power in [0.62, 0.78, 0.94, 0.52]:
				for foe in foes:
					for from in starts:
						var line := (foe - from).normalized()
						var to: Vector2 = foe + line.orthogonal() * thick * Metrics.DISC_RADIUS
						out.append([from, power, to])
	return out.slice(0, looks)


## Points swing for the shooter if this shot is played.
func weigh(from: Vector2, to: Vector2, power: float) -> float:
	var at := _at.duplicate()
	var mine := _mine.duplicate()
	at.append(from)
	mine.append(true)
	var me := at.size() - 1
	var speed: Array[Vector2] = []
	speed.resize(at.size())
	speed.fill(Vector2.ZERO)
	speed[me] = (to - from).normalized() * Metrics.launch_speed(power)
	var gone := {}
	var twenty := {}
	var struck := {me: true}
	var hit := false
	var foes := 0
	for flag in _mine:
		if not flag:
			foes += 1
	var touch := Metrics.DISC_RADIUS * 2.0
	var post := Metrics.DISC_RADIUS + Metrics.PEG_RADIUS
	for _tick in 330:
		var live := false
		for i in at.size():
			if speed[i] == Vector2.ZERO or gone.has(i):
				continue
			live = true
			var v := speed[i]
			var pace := v.length() - Metrics.SURFACE_DRAG * STEP
			if pace <= 0.0:
				speed[i] = Vector2.ZERO
				continue
			v = v.normalized() * pace
			at[i] += v * STEP
			var r: float = at[i].length()
			if r > Metrics.SURFACE_RADIUS - Metrics.DISC_RADIUS * 0.25:
				gone[i] = true
				speed[i] = Vector2.ZERO
				continue
			if r < Metrics.HOLE_CATCH and pace < Metrics.HOLE_SPEED:
				gone[i] = true
				twenty[i] = true
				speed[i] = Vector2.ZERO
				continue
			if absf(r - Metrics.PEG_RING) < post:
				for peg in _pegs:
					var off: Vector2 = at[i] - peg
					if off.length_squared() < post * post:
						var n := off.normalized()
						at[i] = peg + n * post
						var into := v.dot(n)
						if into < 0.0:
							v -= n * into * (1.0 + Metrics.PEG_RESTITUTION)
			for j in at.size():
				if j == i or gone.has(j):
					continue
				var gap: Vector2 = at[j] - at[i]
				if gap.length_squared() >= touch * touch:
					continue
				var n := gap.normalized()
				var push := (v - speed[j]).dot(n)
				at[i] = at[j] - n * touch
				if push > 0.0:
					struck[i] = true
					struck[j] = true
					if mine[i] != mine[j]:
						hit = true
					var give := n * push * (1.0 + Metrics.DISC_RESTITUTION) * 0.5
					# The same rub the real discs have, so thin hits come out true.
					var side := Vector2(-n.y, n.x)
					var slip := (v - speed[j]).dot(side)
					var rub := side * signf(slip) * minf(absf(slip) / 6.0, Metrics.GRAZE * give.length())
					v -= give + rub
					speed[j] += give + rub
			speed[i] = v
		if not live:
			break
	var legal := hit
	if foes == 0:
		legal = false
		for i in struck.keys():
			if twenty.has(i) or (not gone.has(i) and Metrics.touches_15(at[i].length())):
				legal = true
	var total := 0.0
	for i in at.size():
		var worth := 0.0
		if not legal and struck.has(i):
			worth = 0.0
		elif twenty.has(i):
			worth = 20.0
		elif not gone.has(i):
			worth = float(Metrics.points_for(at[i].length(), false))
		total += worth if mine[i] else -worth
	return total if legal else total - 4.0
