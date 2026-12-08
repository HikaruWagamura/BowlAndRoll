class_name RangeLayout
extends RefCounted

## A Topgolf-style bowls range you can see in one look: scoring rings,
## half and dead traps, water, bunkers, and a clubhouse. Six bowls.
## Gold for the landings. Live Elo never reads this file.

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
		"ramps": [],
		"bumps": bumps,
		"trees": trees,
	}


static func wet_at(course: Dictionary, pos: Vector3) -> bool:
	for pond in course.get("waters", []):
		if _in_pond(pos, pond, 0.82):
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
	if _in_kind(course, pos, "dead"):
		return {"gold": 0, "label": "0", "kind": "dead"}
	if _in_kind(course, pos, "minus"):
		for patch in course.get("patches", []):
			if str(patch.get("kind", "")) != "minus":
				continue
			if _in_patch(pos, patch):
				return {"gold": int(patch["gold"]), "label": str(patch["name"]), "kind": "minus"}
	var gold := 0
	var label := "MISS"
	var kind := "miss"
	for hole in course.get("holes", []):
		if _in_circle(pos, hole["pos"], float(hole["radius"])):
			gold = int(hole["gold"])
			label = str(hole["name"])
			kind = "super"
			break
	if kind != "super":
		for patch in course.get("patches", []):
			var patch_kind := str(patch.get("kind", "zone"))
			if patch_kind == "bonus" or patch_kind == "half" or patch_kind == "dead" or patch_kind == "minus":
				continue
			if int(patch["gold"]) <= gold:
				continue
			if _in_patch(pos, patch):
				gold = int(patch["gold"])
				label = str(patch["name"])
				kind = patch_kind
	if gold > 0 and _in_kind(course, pos, "bonus"):
		gold *= 2
		if kind != "super":
			label = "BONUS x2"
			kind = "bonus"
	if gold > 0 and _in_kind(course, pos, "half"):
		gold = int(gold * 0.5)
		label = "½ × %s" % label
		kind = "half"
	return {"gold": gold, "label": label, "kind": kind}


static func _in_kind(course: Dictionary, pos: Vector3, kind: String) -> bool:
	for patch in course.get("patches", []):
		if str(patch.get("kind", "")) != kind:
			continue
		if _in_patch(pos, patch):
			return true
	return false


static func _in_bonus(course: Dictionary, pos: Vector3) -> bool:
	return _in_kind(course, pos, "bonus")


static func _patches(rng: RandomNumberGenerator) -> Array:
	var sway := rng.randf_range(-0.45, 0.45)
	var out: Array = []
	out.append(_circle("50", 50, Color(0.55, 0.82, 1.0), Vector3(-5.0 + sway * 0.2, 0.0, -7.8), 1.25))
	out.append(_rect("50", 50, Color(0.55, 0.82, 1.0), Vector3(5.0, 0.0, -8.1), 1.35, 0.95))
	out.append(_oval("100", 100, Color(0.18, 0.78, 1.0), Vector3(-5.2 + sway, 0.0, -12.4), 2.05, 1.45))
	out.append(_circle("100", 100, Color(0.18, 0.78, 1.0), Vector3(5.2, 0.0, -12.7), 1.85))
	out.append(_circle("0", 0, Color(0.62, 0.08, 0.14), Vector3(rng.randf_range(-0.4, 0.4), 0.0, -14.9), 0.88, "dead"))
	out.append(_rect("0", 0, Color(0.52, 0.06, 0.12), Vector3(-6.6, 0.0, -15.4), 0.95, 0.70, "dead"))
	out.append(_circle("150", 150, Color(0.22, 0.88, 0.62), Vector3(-8.0, 0.0, -16.6), 1.32))
	out.append(_oval("150", 150, Color(0.22, 0.88, 0.62), Vector3(8.0, 0.0, -16.9), 1.55, 1.05))
	out.append(_oval("-100", -100, Color(0.42, 0.05, 0.10), Vector3(0.2, 0.0, -18.4), 1.45, 0.88, "minus"))
	out.append(_circle("250", 250, Color(0.28, 0.95, 0.32), Vector3(-5.0 - sway * 0.3, 0.0, -19.5), 1.82))
	out.append(_rect("250", 250, Color(0.28, 0.95, 0.32), Vector3(5.1, 0.0, -19.8), 1.70, 1.20))
	out.append(_rect("½", 0, Color(1.0, 0.42, 0.10), Vector3(-7.5, 0.0, -22.2), 1.20, 0.78, "half"))
	out.append(_oval("BONUS x2", 200, Color(0.22, 0.92, 0.38), Vector3(rng.randf_range(-0.5, 0.5), 0.0, -22.6), 2.10, 1.40, "bonus"))
	out.append(_rect("½", 0, Color(1.0, 0.42, 0.10), Vector3(7.5, 0.0, -23.0), 1.20, 0.78, "half"))
	out.append(_oval("200", 200, Color(0.40, 0.92, 0.28), Vector3(-9.6, 0.0, -24.0), 1.35, 0.95))
	out.append(_oval("200", 200, Color(0.40, 0.92, 0.28), Vector3(9.6, 0.0, -24.3), 1.35, 0.95))
	out.append(_rect("-50", -50, Color(0.55, 0.08, 0.12), Vector3(-10.4, 0.0, -27.4), 1.15, 0.72, "minus"))
	out.append(_rect("-50", -50, Color(0.55, 0.08, 0.12), Vector3(10.4, 0.0, -27.8), 1.15, 0.72, "minus"))
	out.append(_circle("0", 0, Color(0.62, 0.08, 0.14), Vector3(rng.randf_range(-0.35, 0.35), 0.0, -31.2), 0.90, "dead"))
	out.append(_rect("300", 300, Color(0.96, 0.28, 0.88), Vector3(-5.3, 0.0, -33.6), 1.65, 1.15))
	out.append(_circle("300", 300, Color(0.96, 0.28, 0.88), Vector3(5.3, 0.0, -34.0), 1.72))
	out.append(_circle("½", 0, Color(1.0, 0.42, 0.10), Vector3(0.0, 0.0, -35.8), 1.05, "half"))
	out.append(_oval("400", 400, Color(0.98, 0.38, 0.82), Vector3(-7.8 + sway * 0.3, 0.0, -36.6), 1.45, 1.05))
	out.append(_circle("400", 400, Color(0.98, 0.38, 0.82), Vector3(7.8, 0.0, -37.0), 1.28))
	out.append(_circle("0", 0, Color(0.62, 0.08, 0.14), Vector3(6.4, 0.0, -40.6), 0.86, "dead"))
	out.append(_rect("0", 0, Color(0.52, 0.06, 0.12), Vector3(-9.0, 0.0, -34.4), 0.90, 0.68, "dead"))
	out.append(_circle("500", 500, Color(1.0, 0.22, 0.78), Vector3(rng.randf_range(-0.4, 0.4), 0.0, -38.8), 1.92))
	out.append(_oval("750", 750, Color(1.0, 0.84, 0.18), Vector3(-5.1 + sway, 0.0, -43.2), 2.00, 1.40))
	out.append(_circle("750", 750, Color(1.0, 0.84, 0.18), Vector3(5.1, 0.0, -43.6), 1.78))
	return out


static func _super_holes(rng: RandomNumberGenerator) -> Array:
	return [{
		"name": "1000",
		"gold": 1000,
		"pos": Vector3(rng.randf_range(-0.5, 0.5), 0.0, -46.0),
		"radius": 2.25,
		"color": Color(1.0, 0.62, 0.12),
	}]


static func _waters() -> Array:
	return [{"pos": Vector3(0.0, 0.0, -27.2), "radius": 3.15, "rx": 3.55, "rz": 2.65}]


static func _sands(rng: RandomNumberGenerator) -> Array:
	return [
		{"pos": Vector3(-11.2, 0.0, -26.4 + rng.randf_range(-0.3, 0.3)), "radius": 1.75},
		{"pos": Vector3(11.2, 0.0, -27.0 + rng.randf_range(-0.3, 0.3)), "radius": 1.75},
	]


static func _bumps(rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	for i in 6:
		var z := rng.randf_range(-8.0, -50.0)
		var x := rng.randf_range(-HALF_WIDTH + 3.0, HALF_WIDTH - 3.0)
		if absf(x) < 4.0 and z < -23.0 and z > -32.0:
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
				"pos": Vector3(side * (HALF_WIDTH + 2.9), 0.0, z + rng.randf_range(-1.2, 1.2)),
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


static func _oval(name: String, gold: int, color: Color, pos: Vector3, rx: float, rz: float, kind: String = "zone") -> Dictionary:
	return {
		"name": name,
		"gold": gold,
		"color": color,
		"shape": "oval",
		"kind": kind,
		"pos": pos,
		"rx": rx,
		"rz": rz,
		"radius": maxf(rx, rz),
	}


static func _rect(name: String, gold: int, color: Color, pos: Vector3, hx: float, hz: float, kind: String = "zone") -> Dictionary:
	return {
		"name": name,
		"gold": gold,
		"color": color,
		"shape": "rect",
		"kind": kind,
		"pos": pos,
		"hx": hx,
		"hz": hz,
		"radius": maxf(hx, hz),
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


static func _in_pond(pos: Vector3, pond: Dictionary, shrink: float) -> bool:
	var at: Vector3 = pond["pos"]
	var rx := float(pond.get("rx", pond["radius"])) * shrink
	var rz := float(pond.get("rz", pond["radius"])) * shrink
	var dx := (pos.x - at.x) / maxf(rx, 0.2)
	var dz := (pos.z - at.z) / maxf(rz, 0.2)
	return dx * dx + dz * dz <= 1.0
