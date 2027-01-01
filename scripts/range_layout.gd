class_name RangeLayout
extends RefCounted

## The Range: a floodlit arena, 40 metres wide and 78 long, full of targets.
## Everything scores on where a bowl stops, except the neon gates you roll
## through and the gold jacks you knock. Ranked never reads this file.

const LENGTH := 78.0
const HALF_WIDTH := 20.0
const NEAR_Z := 6.0
const TEE := Vector3(0.0, 0.0, -3.2)
const BOWLS := 5
const PACE := 1.0
const DRAG := 3.6
## A full pull runs this far, and the pull is even all the way up.
const REACH := 80.0
## Stop inside this much of a target and it pays double.
const BULL := 0.34
const JACK_PAY := 100
const POST := 0.25
## Stop just off a target and you still get a little.
const CLOSE := 1.5
const CLOSE_PAY := 25
## Points are for the record. Gold won in one round stops here.
const GOLD_CAP := 1000

const BLUE := Color("#1F6BFF")
const GREEN := Color("#12B866")
const PURPLE := Color("#8A3DFF")
const RED := Color("#F0263F")
const ORANGE := Color("#FF8A1E")
const CYAN := Color("#18D4F5")
const GOLD := Color("#FFB41E")


## Further back sits higher, like the far stand of an arena, so every target
## faces you. It is only for the eye. The green still plays flat.
static func lift(z: float) -> float:
	var away := maxf(0.0, -z - 8.0)
	return 0.00105 * away * away


static func deal(round_seed: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([round_seed, 77011])
	var flip := -1.0 if rng.randf() < 0.5 else 1.0
	var t: Array = []
	# name, shape, points, colour, across, out, radius
	_add(t, rng, flip, "Blue ring", "circle", 50, BLUE, -3.6, 12.6, 2.1)
	_add(t, rng, flip, "Blue ring", "circle", 50, BLUE, 3.8, 13.8, 2.1)
	_add(t, rng, flip, "Blue ring", "circle", 100, BLUE, -9.8, 14.8, 2.0)
	_add(t, rng, flip, "Blue ring", "circle", 100, BLUE, 10.0, 15.8, 2.0)
	_add(t, rng, flip, "Red ring", "circle", -50, RED, 0.2, 18.8, 1.5)
	_add(t, rng, flip, "Green ring", "circle", 150, GREEN, -6.5, 21.0, 2.3)
	_add(t, rng, flip, "Green ring", "circle", 150, GREEN, 7.0, 22.4, 2.3)
	_add(t, rng, flip, "Green star", "star", 250, GREEN, -13.8, 22.0, 2.2)
	_add(t, rng, flip, "Green ring", "circle", 250, GREEN, 13.4, 26.0, 2.2)
	_add(t, rng, flip, "Green star", "star", 200, GREEN, 2.2, 28.6, 2.4)
	_add(t, rng, flip, "Purple hex", "hex", 300, PURPLE, -6.5, 32.8, 2.5)
	_add(t, rng, flip, "Red ring", "circle", -100, RED, -12.6, 28.6, 1.9)
	_add(t, rng, flip, "Red ring", "circle", -100, RED, 5.4, 36.0, 1.7)
	_add(t, rng, flip, "Purple hex", "hex", 350, PURPLE, 10.6, 43.2, 2.5)
	_add(t, rng, flip, "Purple hex", "hex", 350, PURPLE, -12.0, 44.4, 2.5)
	_add(t, rng, flip, "Diamond", "diamond", 500, CYAN, 7.0, 51.4, 2.1)
	_add(t, rng, flip, "Diamond", "diamond", 600, CYAN, -7.6, 54.6, 2.5)
	_add(t, rng, flip, "Diamond", "diamond", 750, CYAN, 14.8, 58.4, 2.4)
	_add(t, rng, flip, "Diamond", "diamond", 750, CYAN, -15.0, 60.0, 2.3)
	var runner := _add(t, rng, flip, "Runner", "circle", 400, ORANGE, 0.0, 41.0, 2.2)
	runner["sweep"] = 3.4
	runner["pace"] = rng.randf_range(0.62, 0.80) * (1.0 if rng.randf() < 0.5 else -1.0)
	runner["home"] = runner["pos"]
	t.append({"name": "Grand gold", "shape": "circle", "gold": 1000, "color": GOLD, "pos": _at(0.0, 65.5), "radius": 3.1, "kind": "super"})
	var gate_x: float = [-2.9, 3.1][rng.randi() % 2]
	var gates := [
		{"pos": _at(gate_x, 24.6), "half": 1.35, "times": 2, "color": CYAN},
		{"pos": _at(-gate_x * 0.72, 49.5), "half": 1.15, "times": 3, "color": Color("#FF3DC8")},
	]
	return {
		"length": LENGTH,
		"half": HALF_WIDTH,
		"near": NEAR_Z,
		"tee": TEE,
		"targets": t,
		"gates": gates,
		"jacks": [_at(4.0 * flip + rng.randf_range(-0.4, 0.4), 18.0), _at(-1.2 * flip, 35.0), _at(3.4 * flip, 53.5)],
		"waters": [
			{"pos": _at(12.6 * flip, 33.0), "radius": 3.0, "rx": 3.7, "rz": 2.7},
			{"pos": _at(-7.8, 65.0), "radius": 3.0, "rx": 3.5, "rz": 2.9},
			{"pos": _at(7.8, 65.0), "radius": 3.0, "rx": 3.5, "rz": 2.9},
		],
		"sands": [
			{"pos": _at(-14.2 * flip, 36.0), "radius": 2.5},
			{"pos": _at(0.9 * flip, 58.4), "radius": 1.7},
		],
	}


static func _at(x: float, out: float) -> Vector3:
	return Vector3(x, 0.0, TEE.z - out)


static func _add(t: Array, rng: RandomNumberGenerator, flip: float, name: String, shape: String, gold: int, color: Color, x: float, out: float, radius: float) -> Dictionary:
	var made := {
		"name": name,
		"shape": shape,
		"gold": gold,
		"color": color,
		"pos": _at(x * flip + rng.randf_range(-0.35, 0.35), out + rng.randf_range(-0.5, 0.5)),
		"radius": radius,
		"kind": "minus" if gold < 0 else "zone",
	}
	t.append(made)
	return made


## How far out the edge is in this direction, as a share of the radius.
static func edge(shape: String, angle: float) -> float:
	if shape == "hex":
		var a := fposmod(angle, PI / 3.0) - PI / 6.0
		return cos(PI / 6.0) / cos(a) * 1.05
	if shape == "diamond":
		return 1.0 / (absf(cos(angle)) + absf(sin(angle))) * 1.12
	if shape == "star":
		return 0.86 + 0.14 * cos(angle * 5.0 + PI * 0.5)
	return 1.0


## 0 in the middle, 1 on the edge, more than 1 outside.
static func reach_of(target: Dictionary, pos: Vector3) -> float:
	var at: Vector3 = target["pos"]
	var away := Vector2(pos.x - at.x, pos.z - at.z)
	return away.length() / (float(target["radius"]) * edge(str(target["shape"]), away.angle()))


static func wet_at(course: Dictionary, pos: Vector3) -> bool:
	for pond in course.get("waters", []):
		var at: Vector3 = pond["pos"]
		var dx := (pos.x - at.x) / (float(pond["rx"]) * 0.82)
		var dz := (pos.z - at.z) / (float(pond["rz"]) * 0.82)
		if dx * dx + dz * dz <= 1.0:
			return true
	return false


static func sand_at(course: Dictionary, pos: Vector3) -> bool:
	for trap in course.get("sands", []):
		var at: Vector3 = trap["pos"]
		if Vector2(pos.x - at.x, pos.z - at.z).length() <= float(trap["radius"]) * 0.88:
			return true
	return false


## What one bowl earns. `index` is the target it stopped on, or -1.
static func score_at(course: Dictionary, pos: Vector3, wet: bool, sand: bool) -> Dictionary:
	if wet:
		return {"gold": 0, "label": "In the water", "kind": "water", "index": -1, "bull": false}
	var targets: Array = course.get("targets", [])
	for i in targets.size():
		var away := reach_of(targets[i], pos)
		if away > 1.0:
			continue
		var gold := int(targets[i]["gold"])
		var bull := gold > 0 and away <= BULL
		return {
			"gold": gold * (2 if bull else 1),
			"label": str(targets[i]["name"]),
			"kind": str(targets[i]["kind"]),
			"color": targets[i]["color"],
			"index": i,
			"bull": bull,
		}
	if sand or sand_at(course, pos):
		return {"gold": 0, "label": "In the sand", "kind": "sand", "index": -1, "bull": false}
	for target in targets:
		if int(target["gold"]) > 0 and reach_of(target, pos) <= CLOSE:
			return {"gold": CLOSE_PAY, "label": "So close", "kind": "close", "color": target["color"], "index": -1, "bull": false}
	return {"gold": 0, "label": "Missed", "kind": "miss", "index": -1, "bull": false}


## Did this step of the roll go through the gate?
static func through(gate: Dictionary, from: Vector3, to: Vector3) -> bool:
	var at: Vector3 = gate["pos"]
	if (from.z - at.z) * (to.z - at.z) > 0.0 or is_equal_approx(from.z, to.z):
		return false
	var x := lerpf(from.x, to.x, (at.z - from.z) / (to.z - from.z))
	return absf(x - at.x) < float(gate["half"]) - POST


## The gates stand on real posts. Clip one and the bowl comes off it.
static func posts(course: Dictionary) -> Array:
	var out: Array = []
	for gate in course.get("gates", []):
		for side in [-1.0, 1.0]:
			var at: Vector3 = gate["pos"]
			out.append({"pos": Vector3(at.x + side * float(gate["half"]), 0.0, at.z), "radius": POST})
	return out
