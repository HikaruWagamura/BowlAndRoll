class_name RangeLayout
extends RefCounted

## A Topgolf-style bowls range you can see in one look: painted scoring
## patches of mixed shapes, water, bunkers, and a clubhouse. Five bowls.
## Paint is score-on-rest only — it does not bump or slow the bowl.
## Gold for the landings. Live Elo never reads this file.

const LENGTH := 72.0
const HALF_WIDTH := 14.5
const NEAR_Z := 6.0
const TEE := Vector3(0.0, 0.0, -3.2)
const BOWLS := 5
const PACE := 0.80
const DRAG := 2.28
const GAP := 0.55


static func deal(round_seed: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([round_seed, 77011])
	var waters: Array = _waters()
	var sands: Array = _sands(rng)
	var holes: Array = _super_holes(rng)
	var patches: Array = _fill_board(rng, waters, sands, holes)
	var bumps: Array = _bumps(rng)
	var trees: Array = _trees(rng)
	return {
		"length": LENGTH,
		"half": HALF_WIDTH,
		"near": NEAR_Z,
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
	for hole in course.get("holes", []):
		if _in_circle(pos, hole["pos"], float(hole["radius"])):
			return {"gold": int(hole["gold"]), "label": str(hole["name"]), "kind": "super"}
	for patch in course.get("patches", []):
		if not _in_patch(pos, patch):
			continue
		var gold := int(patch["gold"])
		var kind := str(patch.get("kind", "zone"))
		if gold < 0:
			kind = "minus"
		return {"gold": gold, "label": str(patch["name"]), "kind": kind}
	return {"gold": 0, "label": "MISS", "kind": "miss"}


static func _fill_board(rng: RandomNumberGenerator, waters: Array, sands: Array, holes: Array) -> Array:
	var blockers: Array = []
	for pond in waters:
		blockers.append(_blocker(pond["pos"], float(pond.get("rx", pond["radius"])) + 0.85, float(pond.get("rz", pond["radius"])) + 0.85))
	for trap in sands:
		var rad := float(trap["radius"]) + 0.45
		blockers.append(_blocker(trap["pos"], rad, rad))
	for hole in holes:
		var rad := float(hole["radius"]) + 0.55
		blockers.append(_blocker(hole["pos"], rad, rad))
	var placed: Array = []
	var plus_i := 0
	var minus_i := 0
	var z := rng.randf_range(-12.4, -13.6)
	var row := 0
	var far_row := -LENGTH + 5.4
	while z > far_row:
		var odd := row % 2 == 1
		var xs: Array = [-10.6, -6.4, -2.1, 2.1, 6.4, 10.6]
		if odd or rng.randf() < 0.22:
			xs = [-8.6, -4.3, 0.0, 4.3, 8.6]
		var minus_col := rng.randi_range(0, xs.size() - 1)
		var minus_left := false
		var minus_right := false
		for col in xs.size():
			var x := float(xs[col]) + rng.randf_range(-0.62, 0.62)
			var at_z := z + rng.randf_range(-0.42, 0.42)
			var depth := clampf((absf(at_z) - 12.0) / maxf(LENGTH - 18.0, 1.0), 0.0, 1.0)
			var take_minus := col == minus_col
			if x < 0.0 and minus_left:
				take_minus = false
			if x >= 0.0 and minus_right:
				take_minus = false
			if take_minus and x < 0.0:
				minus_left = true
			elif take_minus:
				minus_right = true
			var gold := 50
			if take_minus:
				var bag_m: Array = [-25, -50]
				if depth > 0.38:
					bag_m = [-50, -75, -100]
				if depth > 0.68:
					bag_m = [-100, -150, -200]
				gold = int(bag_m[minus_i % bag_m.size()])
				minus_i += 1
			else:
				var bag_p: Array = [50, 75, 100, 125]
				if depth > 0.38:
					bag_p = [150, 175, 200, 250]
				if depth > 0.68:
					bag_p = [300, 350, 400, 500, 750]
				gold = int(bag_p[plus_i % bag_p.size()])
				plus_i += 1
			var shape_pick := rng.randi_range(0, 2)
			var shape := "circle"
			if shape_pick == 1:
				shape = "oval"
			elif shape_pick == 2:
				shape = "rect"
			var wide := lerpf(1.85, 1.38, depth)
			var tall := lerpf(1.28, 1.08, depth)
			if absf(x) > 9.0:
				wide = minf(wide, 1.42)
			var yaw := rng.randf_range(-0.28, 0.28) if shape == "rect" else 0.0
			if not _try_add(placed, blockers, shape, gold, Vector3(x, 0.0, at_z), wide, tall, "", yaw):
				_try_add(placed, blockers, shape, gold, Vector3(x, 0.0, at_z), wide * 0.78, tall * 0.78, "", yaw)
		z -= rng.randf_range(3.55, 4.25)
		row += 1
	_try_add(placed, blockers, "oval", 400, Vector3(rng.randf_range(-1.6, 1.6), 0.0, -LENGTH * 0.38), 2.05, 1.38, "bonus")
	for i in 16:
		var at := Vector3(rng.randf_range(-10.8, 10.8), 0.0, rng.randf_range(-14.0, -LENGTH + 6.0))
		var d2 := clampf((absf(at.z) - 12.0) / maxf(LENGTH - 18.0, 1.0), 0.0, 1.0)
		var gold2 := 75 if d2 < 0.4 else (200 if d2 < 0.7 else 400)
		var shape2 := "circle"
		if i % 3 == 1:
			shape2 = "oval"
		elif i % 3 == 2:
			shape2 = "rect"
		var yaw2 := rng.randf_range(-0.28, 0.28) if shape2 == "rect" else 0.0
		_try_add(placed, blockers, shape2, gold2, at, rng.randf_range(1.12, 1.48), rng.randf_range(0.95, 1.22), "", yaw2)
	for i in 10:
		var at := Vector3(rng.randf_range(-10.2, 10.2), 0.0, rng.randf_range(-LENGTH + 8.8, -LENGTH + 4.0))
		var gold3 := 400 if i % 3 == 0 else (500 if i % 3 == 1 else 750)
		var shape3 := "circle" if i % 2 == 0 else "oval"
		_try_add(placed, blockers, shape3, gold3, at, rng.randf_range(1.08, 1.38), rng.randf_range(0.92, 1.18))
	return placed


static func _try_add(placed: Array, blockers: Array, shape: String, gold: int, pos: Vector3, wide: float, tall: float, kind: String = "", yaw: float = 0.0) -> bool:
	if kind == "":
		kind = "minus" if gold < 0 else "zone"
	var patch: Dictionary
	if shape == "rect":
		patch = _rect(str(gold) if kind != "bonus" else "BONUS x2", gold, _color_of(gold, kind), pos, wide, tall, kind, yaw)
	elif shape == "oval":
		patch = _oval(str(gold) if kind != "bonus" else "BONUS x2", gold, _color_of(gold, kind), pos, wide, tall, kind)
	else:
		patch = _circle(str(gold) if kind != "bonus" else "BONUS x2", gold, _color_of(gold, kind), pos, wide, kind)
	if kind == "bonus":
		patch["name"] = "BONUS x2"
	if not _fits(patch, placed, blockers):
		return false
	placed.append(patch)
	return true


static func _fits(patch: Dictionary, placed: Array, blockers: Array) -> bool:
	var box := _rect_of(patch, GAP * 0.5)
	var half := _half(patch)
	if absf(patch["pos"].x) + half.x > HALF_WIDTH - 1.55:
		return false
	if float(patch["pos"].z) + half.y > -11.2:
		return false
	if float(patch["pos"].z) - half.y < -LENGTH + 2.6:
		return false
	for other in placed:
		if box.intersects(_rect_of(other, GAP * 0.5)):
			return false
	for wall in blockers:
		if box.intersects(wall):
			return false
	return true


static func _blocker(at: Vector3, hx: float, hz: float) -> Rect2:
	return Rect2(at.x - hx, at.z - hz, hx * 2.0, hz * 2.0)


static func _rect_of(patch: Dictionary, pad: float) -> Rect2:
	var at: Vector3 = patch["pos"]
	var half := _half(patch)
	var hx := half.x + pad
	var hz := half.y + pad
	var yaw := float(patch.get("yaw", 0.0))
	if absf(yaw) > 0.001:
		var c := absf(cos(yaw))
		var s := absf(sin(yaw))
		var bx := hx * c + hz * s
		var bz := hx * s + hz * c
		return Rect2(at.x - bx, at.z - bz, bx * 2.0, bz * 2.0)
	return Rect2(at.x - hx, at.z - hz, hx * 2.0, hz * 2.0)


static func _half(patch: Dictionary) -> Vector2:
	var shape := str(patch.get("shape", "circle"))
	if shape == "rect":
		return Vector2(float(patch["hx"]), float(patch["hz"]))
	if shape == "oval":
		return Vector2(float(patch["rx"]), float(patch["rz"]))
	var r := float(patch.get("radius", 1.0))
	return Vector2(r, r)


static func _color_of(gold: int, kind: String) -> Color:
	if kind == "bonus":
		return Color(0.18, 0.92, 0.42)
	if gold < 0:
		var t := clampf(float(-gold) / 180.0, 0.0, 1.0)
		return Color(0.78, 0.18, 0.20).lerp(Color(0.42, 0.05, 0.10), t)
	if gold <= 75:
		return Color(0.55, 0.82, 1.0)
	if gold <= 125:
		return Color(0.18, 0.78, 1.0)
	if gold <= 200:
		return Color(0.22, 0.88, 0.62)
	if gold <= 300:
		return Color(0.32, 0.95, 0.34)
	if gold <= 450:
		return Color(0.96, 0.32, 0.86)
	if gold <= 600:
		return Color(1.0, 0.22, 0.78)
	return Color(1.0, 0.84, 0.18)


static func _super_holes(rng: RandomNumberGenerator) -> Array:
	return [{
		"name": "1000",
		"gold": 1000,
		"pos": Vector3(rng.randf_range(-1.1, 1.1), 0.0, -LENGTH + 7.2),
		"radius": 1.55,
		"color": Color(1.0, 0.72, 0.12),
	}]


static func _waters() -> Array:
	return [{"pos": Vector3(0.0, 0.0, -LENGTH * 0.5), "radius": 3.15, "rx": 3.55, "rz": 2.65}]


static func _sands(rng: RandomNumberGenerator) -> Array:
	var pond_z := -LENGTH * 0.5
	return [
		{"pos": Vector3(-11.2, 0.0, pond_z + 0.8 + rng.randf_range(-0.4, 0.4)), "radius": 1.75},
		{"pos": Vector3(11.2, 0.0, pond_z - 0.4 + rng.randf_range(-0.4, 0.4)), "radius": 1.75},
	]


static func _bumps(rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	for i in 5:
		var z := rng.randf_range(-16.0, -LENGTH + 8.0)
		var x := rng.randf_range(-HALF_WIDTH + 3.0, HALF_WIDTH - 3.0)
		if absf(x) < 4.0 and absf(z + LENGTH * 0.5) < 6.0:
			continue
		out.append({
			"pos": Vector3(x, 0.0, z),
			"radius": rng.randf_range(3.2, 6.5),
			"height": rng.randf_range(-0.04, 0.05),
		})
	return out


static func _trees(rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	for side in [-1.0, 1.0]:
		for i in 12:
			var z := 2.0 - float(i) * 6.4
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


static func _rect(name: String, gold: int, color: Color, pos: Vector3, hx: float, hz: float, kind: String = "zone", yaw: float = 0.0) -> Dictionary:
	return {
		"name": name,
		"gold": gold,
		"color": color,
		"shape": "rect",
		"kind": kind,
		"pos": pos,
		"hx": hx,
		"hz": hz,
		"yaw": yaw,
		"radius": maxf(hx, hz),
	}


static func _in_patch(pos: Vector3, patch: Dictionary) -> bool:
	var shape := str(patch.get("shape", "circle"))
	var at: Vector3 = patch["pos"]
	if shape == "rect":
		var local := Vector2(pos.x - at.x, pos.z - at.z).rotated(-float(patch.get("yaw", 0.0)))
		return absf(local.x) <= float(patch["hx"]) and absf(local.y) <= float(patch["hz"])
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
