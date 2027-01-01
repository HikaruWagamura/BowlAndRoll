extends RefCounted

## The rules of the ground on a Crazy Bowls hole: kerbs, water, ice, sails and
## sliding blocks. It draws nothing. The bowl asks it where it may go, the
## aiming dots ask it where they would go, and the checks play shots on it.

const BOUNCE := 0.62
const ICE_KEEPS := 0.84
const CUP_RADIUS := 0.36
const DRAG := 2.32
const PACE := 0.55
const SLOPE := 11.5
const STOP := 0.15

var hole: Dictionary = {}
var cup := Vector3.ZERO
var clock := 0.0
## Off while the aiming dots are worked out, so they do not jump about.
var moving := true
var walls: Array = []
var _bridge := PackedVector2Array()
var _mill: Dictionary = {}


func setup(next: Dictionary) -> void:
	hole = next
	cup = Vector3(next["cup"].x, 0.0, next["cup"].y)
	_mill = next["mill"]
	walls.clear()
	var lands: Array = next["lands"]
	for n in lands.size():
		var land: PackedVector2Array = lands[n]
		for i in land.size():
			if not (next["open"][n] as Array).has(i):
				walls.append([land[i], land[(i + 1) % land.size()]])
	_bridge = PackedVector2Array()
	var span: Dictionary = next["bridge"]
	if not span.is_empty():
		var h: float = span["half"]
		_bridge = PackedVector2Array([Vector2(-h, span["from"] + 0.1), Vector2(h, span["from"] + 0.1), Vector2(h, span["to"] - 0.1), Vector2(-h, span["to"] - 0.1)])


func bridge_poly() -> PackedVector2Array:
	return _bridge


func height_at(x: float, z: float) -> float:
	var up := 0.0
	for bump in hole["bumps"]:
		var u := Vector2(x, z).distance_to(bump[0]) / float(bump[1])
		if u < 1.0:
			var w := 1.0 - u * u
			up += float(bump[2]) * w * w
	var span: Dictionary = hole["bridge"]
	if not span.is_empty() and z < float(span["from"]) and z > float(span["to"]):
		var s := sin(PI * (z - float(span["from"])) / (float(span["to"]) - float(span["from"])))
		up += float(span["rise"]) * s * s
	return up


func on_ground(p: Vector2) -> bool:
	for land in hole["lands"]:
		if Geometry2D.is_point_in_polygon(p, land):
			return true
	return not _bridge.is_empty() and Geometry2D.is_point_in_polygon(p, _bridge)


func on_ice(p: Vector2) -> bool:
	var ice: PackedVector2Array = hole["ice"]
	return not ice.is_empty() and Geometry2D.is_point_in_polygon(p, ice)


func gate_x(i: int, at: float) -> float:
	var g: Array = hole["gates"][i]
	return (g[0] as Vector2).x + sin(at * float(g[3]) + float(g[4])) * float(g[2])


func sail_turn(at: float) -> float:
	return at * float(_mill["spin"]) if not _mill.is_empty() else 0.0


## Moves a bowl out of anything solid. Gives back place, speed, how hard it
## hit, and whether it has gone in the water.
func solve(pos: Vector3, vel: Vector3, r: float, delta: float) -> Array:
	var p := Vector2(pos.x, pos.z)
	var v := Vector2(vel.x, vel.z)
	if on_ice(p) and v.length() > 0.30:
		v += v.normalized() * DRAG * ICE_KEEPS * delta
	var hit := 0.0
	for wall in walls:
		var near := Geometry2D.get_closest_point_to_segment(p, wall[0], wall[1])
		var away := p - near
		var gap := away.length()
		if gap >= r or gap < 0.0001:
			continue
		var n := away / gap
		p = near + n * r
		var into := -v.dot(n)
		if into > 0.0:
			v += n * into * (1.0 + BOUNCE)
			hit = maxf(hit, into)
	for block in hole["blocks"]:
		var met := _box(p, v, r, block[0], block[1], Vector2.ZERO)
		p = met[0]
		v = met[1]
		hit = maxf(hit, met[2])
	if moving:
		for i in (hole["gates"] as Array).size():
			var g: Array = hole["gates"][i]
			var speed := (gate_x(i, clock + 0.01) - gate_x(i, clock)) / 0.01
			var met := _box(p, v, r, Vector2(gate_x(i, clock), (g[0] as Vector2).y), g[1], Vector2(speed, 0.0))
			p = met[0]
			v = met[1]
			hit = maxf(hit, met[2])
		if not _mill.is_empty():
			var drop := float(_mill["hub"]) - 0.30
			var angle := fposmod(sail_turn(clock) + PI * 0.25, PI * 0.5) - PI * 0.25
			if float(_mill["long"]) * cos(angle) > drop:
				var x := (_mill["at"] as Vector2).x + tan(angle) * drop
				var met := _box(p, v, r, Vector2(x, float(_mill["front"])), Vector2(0.17, 0.06), Vector2(float(_mill["spin"]) * drop, 0.0))
				p = met[0]
				v = met[1]
				hit = maxf(hit, met[2])
	return [Vector3(p.x, pos.y, p.y), Vector3(v.x, vel.y, v.y), hit, not on_ground(p)]


func _box(p: Vector2, v: Vector2, r: float, at: Vector2, half: Vector2, pushing: Vector2) -> Array:
	var d := p - at
	var near := Vector2(clampf(d.x, -half.x, half.x), clampf(d.y, -half.y, half.y))
	var away := d - near
	var gap := away.length()
	if gap >= r:
		return [p, v, 0.0]
	var n := Vector2.ZERO
	if gap > 0.0001:
		n = away / gap
		p = at + near + n * r
	elif half.x - absf(d.x) < half.y - absf(d.y):
		n = Vector2(signf(d.x) if d.x != 0.0 else 1.0, 0.0)
		p.x = at.x + n.x * (half.x + r)
	else:
		n = Vector2(0.0, signf(d.y) if d.y != 0.0 else 1.0)
		p.y = at.y + n.y * (half.y + r)
	var into := -(v - pushing).dot(n)
	if into > 0.0:
		v += n * into * (1.0 + BOUNCE)
		return [p, v, into]
	return [p, v, 0.0]


## The speed that runs this many metres on flat grass.
static func speed_for(metres: float) -> float:
	return sqrt(2.0 * DRAG * maxf(metres, 0.1))


## Soft pulls are putts. The weight comes in late.
func reach_for(power: float) -> float:
	return lerpf(0.9, float(hole["reach"]), pow(clampf(power, 0.0, 1.0), 1.35))


func clear_path(from: Vector2, to: Vector2) -> bool:
	var run := to - from
	var side := run.orthogonal().normalized() * 0.24
	var steps := maxi(2, int(run.length() / 0.3))
	for i in range(1, steps + 1):
		var at := from + run * float(i) / float(steps)
		for p in [at, at + side, at - side]:
			if i < steps and not on_ground(p):
				return false
			for block in hole["blocks"]:
				var d: Vector2 = ((p as Vector2) - block[0]).abs()
				if d.x < (block[1] as Vector2).x and d.y < (block[1] as Vector2).y:
					return false
	return true


## The furthest place you can see along the hole. You always bowl towards it,
## even after running past the cup.
func look_at_from(at: Vector3) -> Vector3:
	var from := Vector2(at.x, at.z)
	var spots: Array = [Vector2(cup.x, cup.z)]
	var way: Array = hole["way"]
	for i in range(way.size() - 1, -1, -1):
		spots.append(way[i])
	for spot in spots:
		if from.distance_to(spot) > 0.9 and clear_path(from, spot):
			return Vector3(spot.x, 0.0, spot.y)
	var best: Vector2 = spots[0]
	return Vector3(best.x, 0.0, best.y)


func heading(at: Vector3) -> Vector3:
	if at.length() < 0.35:
		return Vector3(0.0, 0.0, -1.0)
	var to := look_at_from(at) - at
	to.y = 0.0
	return to.normalized() if to.length() > 0.05 else Vector3(0.0, 0.0, -1.0)


## Plays a shot without showing it, in the same steps as the real thing.
func play_out(disc, from: Vector3, aim: Vector3, speed: float, bias: float, at_clock: float) -> Dictionary:
	var kept := clock
	clock = at_clock
	var tick := 1.0 / float(Engine.physics_ticks_per_second)
	var pos := Vector3(from.x, 0.0, from.z)
	var vel := aim.normalized() * speed
	var axis := Vector2(aim.x, aim.z)
	var r: float = disc.radius
	var end := {"holed": false, "wet": false, "at": pos, "secs": 0.0}
	for n in int(22.0 / tick):
		clock += tick
		var subs := clampi(int(ceil(vel.length() * tick / 0.10)), 6, 48)
		var step := tick / float(subs)
		for _s in subs:
			vel = disc._damp(vel, bias, step, axis, false)
			pos += vel * step
			var y := height_at(pos.x, pos.z)
			vel.x += (y - height_at(pos.x + 0.22, pos.z)) / 0.22 * SLOPE * step
			vel.z += (y - height_at(pos.x, pos.z + 0.22)) / 0.22 * SLOPE * step
			var met := solve(pos, vel, r, step)
			pos = met[0]
			vel = met[1]
			if met[3]:
				end["wet"] = true
				break
			var d := Vector2(pos.x - cup.x, pos.z - cup.z).length()
			if d <= CUP_RADIUS - r * 0.12 and (vel.length() < 2.35 or d < CUP_RADIUS * 0.42):
				end["holed"] = true
				break
			if vel.length() <= STOP:
				vel = Vector3.ZERO
		end["secs"] = float(n) * tick
		if end["holed"] or end["wet"] or vel == Vector3.ZERO:
			break
	end["at"] = pos
	clock = kept
	return end


## The first few metres, for the aiming dots.
func dots(disc, from: Vector3, aim: Vector3, speed: float, bias: float, metres: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	moving = false
	var pos := Vector3(from.x, 0.0, from.z)
	var vel := aim * speed
	var axis := Vector2(aim.x, aim.z)
	var gone := 0.0
	out.append(pos)
	for _i in 120:
		var step := clampf(0.14 / maxf(vel.length(), 0.5), 0.008, 0.05)
		vel = disc._damp(vel, bias, step, axis, false)
		var was := pos
		pos += vel * step
		var met := solve(pos, vel, disc.radius, step)
		pos = met[0]
		vel = met[1]
		gone += was.distance_to(pos)
		out.append(pos)
		if met[3] or vel.length() < STOP or gone >= metres:
			break
	moving = true
	return out
