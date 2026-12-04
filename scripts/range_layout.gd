class_name RangeLayout
extends RefCounted

## A Topgolf-style bowls range you can see in one look: rings, ramps,
## water, bunkers, and a clubhouse. Six bowls. Gold for the landings.
## Live Elo never reads this file.

const LENGTH := 54.0
const HALF_WIDTH := 14.5
const TEE := Vector3(0.0, 0.0, -2.2)
const BOWLS := 6
const PACE := 0.80
const DRAG := 2.28


static func deal(round_seed: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([round_seed, 77011])
	var patches: Array = _patches(rng)
	var holes: Array = _super_holes(rng)
	var waters: Array = _waters()
	var sands: Array = _sands(rng)
	var ramps: Array = _ramps()
	var bumps: Array = _bumps(rng)
	var trees: Array = _trees(rng)
	return {
		"length": LENGTH,
		"half": HALF_WIDTH,
		"tee": TEE,
		"bowls": BOWLS,
		"patches": patches,
		"holes": holes,
		"waters": waters,
		"sands": sands,
		"ramps": ramps,
		"bumps": bumps,
		"trees": trees,
	}


static func wet_at(course: Dictionary, pos: Vector3) -> bool:
	for pond in course.get("waters", []):
		if _in_circle(pos, pond["pos"], float(pond["radius"]) * 0.82):
			return true
	return false


static func sand_at(course: Dictionary, pos: Vector3) -> bool:
	for trap in course.get("sands", []):
		if _in_circle(pos, trap["pos"], float(trap["radius"]) * 0.88):
			return true
	return false


static func score_rest(course: Dictionary, pos: Vector3) -> Dictionary:
	return score_at(course, pos, wet_at(course, pos), sand_at(course, pos))


static func score_at(course: Dictionary, pos: Vector3, wet: bool, sand: bool) -> Dictionary:
	if wet:
		return {"gold": 0, "label": "WATER", "kind": "water"}
	if sand:
		return {"gold": 0, "label": "BUNKER", "kind": "sand"}
	for hole in course.get("holes", []):
		if _in_circle(pos, hole["pos"], float(hole["radius"])):
			var gold := int(hole["gold"])
			if _in_bonus(course, pos):
				gold *= 2
			return {"gold": gold, "label": str(hole["name"]), "kind": "super"}
	var best := {"gold": 0, "label": "MISS", "kind": "miss"}
	for patch in course.get("patches", []):
		if int(patch["gold"]) <= int(best["gold"]):
			continue
		if _in_patch(pos, patch):
			best = {"gold": int(patch["gold"]), "label": str(patch["name"]), "kind": str(patch.get("kind", "zone"))}
	if _in_bonus(course, pos) and int(best["gold"]) > 0 and str(best.get("kind", "")) != "bonus":
		best = {"gold": int(best["gold"]) * 2, "label": "BONUS x2", "kind": "bonus"}
	return best


static func _in_bonus(course: Dictionary, pos: Vector3) -> bool:
	for patch in course.get("patches", []):
		if str(patch.get("kind", "")) != "bonus":
			continue
		if _in_patch(pos, patch):
			return true
	return false


static func _patches(rng: RandomNumberGenerator) -> Array:
	var sway := rng.randf_range(-0.7, 0.7)
	var out: Array = []
	out.append(_circle("100", 100, Color(0.18, 0.78, 1.0), Vector3(-6.4 + sway, 0.0, -11.2), 2.35))
	out.append(_circle("100", 100, Color(0.18, 0.78, 1.0), Vector3(6.4 + sway * 0.4, 0.0, -11.6), 2.35))
	out.append(_circle("250", 250, Color(0.28, 0.95, 0.32), Vector3(-6.6 - sway * 0.3, 0.0, -18.4), 2.15))
	out.append(_circle("250", 250, Color(0.28, 0.95, 0.32), Vector3(6.6, 0.0, -18.8), 2.15))
	out.append(_circle("BONUS x2", 200, Color(0.22, 0.92, 0.38), Vector3(rng.randf_range(-0.8, 0.8), 0.0, -20.6), 2.05, "bonus"))
	out.append(_circle("300", 300, Color(0.96, 0.28, 0.88), Vector3(-6.9, 0.0, -32.8), 2.05))
	out.append(_circle("300", 300, Color(0.96, 0.28, 0.88), Vector3(6.9, 0.0, -33.2), 2.05))
	out.append(_circle("500", 500, Color(1.0, 0.22, 0.78), Vector3(rng.randf_range(-0.6, 0.6), 0.0, -36.4), 2.25))
	out.append(_circle("750", 750, Color(1.0, 0.84, 0.18), Vector3(-6.3 + sway, 0.0, -42.4), 2.12))
	out.append(_circle("750", 750, Color(1.0, 0.84, 0.18), Vector3(6.3, 0.0, -42.8), 2.12))
	return out


static func _super_holes(rng: RandomNumberGenerator) -> Array:
	return [{
		"name": "1000",
		"gold": 1000,
		"pos": Vector3(rng.randf_range(-0.8, 0.8), 0.0, -47.6),
		"radius": 2.35,
		"color": Color(1.0, 0.88, 0.16),
	}]


static func _waters() -> Array:
	return [{"pos": Vector3(0.0, 0.0, -27.1), "radius": 3.45}]


static func _sands(rng: RandomNumberGenerator) -> Array:
	return [
		{"pos": Vector3(-11.4, 0.0, -26.2 + rng.randf_range(-0.4, 0.4)), "radius": 2.15},
		{"pos": Vector3(11.4, 0.0, -26.8 + rng.randf_range(-0.4, 0.4)), "radius": 2.15},
	]


static func _ramps() -> Array:
	return [
		{"pos": Vector3(-5.7, 0.0, -26.0), "hx": 1.65, "hz": 3.15, "height": 1.05, "kind": "jump"},
		{"pos": Vector3(5.7, 0.0, -26.0), "hx": 1.65, "hz": 3.35, "height": 1.38, "kind": "high"},
	]


static func _bumps(rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	for i in 6:
		var z := rng.randf_range(-8.0, -50.0)
		var x := rng.randf_range(-HALF_WIDTH + 3.0, HALF_WIDTH - 3.0)
		if absf(x) < 3.2 and z < -22.0 and z > -31.0:
			continue
		out.append({
			"pos": Vector3(x, 0.0, z),
			"radius": rng.randf_range(3.2, 6.5),
			"height": rng.randf_range(-0.12, 0.22),
		})
	return out


static func _trees(rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	for side in [-1.0, 1.0]:
		for i in 8:
			var z := -4.0 - float(i) * 6.2
			out.append({
				"pos": Vector3(side * (HALF_WIDTH + 1.6), 0.0, z + rng.randf_range(-1.2, 1.2)),
				"radius": 0.42,
				"scale": rng.randf_range(1.05, 1.55),
			})
	return out


static func _circle(name: String, gold: int, color: Color, pos: Vector3, radius: float, kind: String = "zone") -> Dictionary:
	return {
		"name": name,
		"gold": gold,
		"color": color,
		"shape": "circle",
		"kind": kind,
		"pos": pos,
		"radius": radius,
	}


static func _in_patch(pos: Vector3, patch: Dictionary) -> bool:
	var shape := str(patch.get("shape", "circle"))
	var at: Vector3 = patch["pos"]
	if shape == "rect":
		return absf(pos.x - at.x) <= float(patch["hx"]) and absf(pos.z - at.z) <= float(patch["hz"])
	if shape == "oval":
		var dx := (pos.x - at.x) / maxf(float(patch["rx"]), 0.2)
		var dz := (pos.z - at.z) / maxf(float(patch["rz"]), 0.2)
		return dx * dx + dz * dz <= 1.0
	return _in_circle(pos, at, float(patch.get("radius", 1.0)))


static func _in_circle(pos: Vector3, at: Vector3, radius: float) -> bool:
	return Vector2(pos.x - at.x, pos.z - at.z).length() <= radius
