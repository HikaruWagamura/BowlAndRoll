class_name CrazyHoles
extends RefCounted

## Crazy Bowls. Every hole is drawn by hand. Each has four pin positions. The
## day picks three holes and which pin is out, so everybody plays the same
## course.
## x is across, y here is the world's z. You bowl towards minus z.

const PINS := 4
const ROUND := 3


static func count() -> int:
	return _all().size()


static func today() -> int:
	return int(Time.get_unix_time_from_system() / 86400.0)


## Today's three, one from each group, so a round is never three of a kind.
static func deal(day: int) -> Array:
	var every := _all()
	var out: Array = []
	for i in ROUND:
		var hole: Dictionary = every[i + ROUND * posmod(day + i, every.size() / ROUND)]
		put_pin(hole, posmod(day + i, PINS))
		hole["place"] = i + 1
		out.append(hole)
	return out


## Every hole there is, for the picker and the checks.
static func all_holes(day: int = 0) -> Array:
	var out := _all()
	for i in out.size():
		put_pin(out[i], posmod(day + i, PINS))
		out[i]["place"] = i + 1
	return out


static func only(index: int, day: int) -> Array:
	var hole: Dictionary = all_holes(day)[index]
	hole["place"] = 1
	return [hole]


static func put_pin(hole: Dictionary, pin: int) -> void:
	hole["pin"] = pin
	hole["cup"] = hole["pins"][pin]


static func _all() -> Array:
	return [_windmill(), _crossing(), _snow(), _dogleg(), _stepping(), _igloo(), _hilltop(), _causeway(), _chicane()]


static func _windmill() -> Dictionary:
	return {
		"number": 1, "name": "The Windmill", "par": 2, "theme": "park",
		"tip": "Time it between the sails", "reach": 24.0,
		"lands": [PackedVector2Array([
			Vector2(-1.9, 1.5), Vector2(1.9, 1.5), Vector2(1.9, -11.0), Vector2(3.4, -12.5), Vector2(3.4, -19.4),
			Vector2(1.8, -21.0), Vector2(-1.8, -21.0), Vector2(-3.4, -19.4), Vector2(-3.4, -12.5), Vector2(-1.9, -11.0)])],
		"open": [[]], "bridge": {}, "ice": PackedVector2Array(),
		"blocks": [[Vector2(-1.45, -8.6), Vector2(0.60, 0.85)], [Vector2(1.45, -8.6), Vector2(0.60, 0.85)]],
		"gates": [],
		"mill": {"at": Vector2(0.0, -8.6), "front": -7.46, "hub": 2.6, "long": 2.42, "spin": 0.72},
		"bumps": [[Vector2(0.0, -14.1), 1.7, 0.20]],
		"way": [Vector2(0.0, -10.9)],
		"pins": [Vector2(0.0, -17.4), Vector2(2.1, -15.2), Vector2(-2.1, -18.3), Vector2(1.4, -19.5)],
	}


static func _crossing() -> Dictionary:
	return {
		"number": 2, "name": "Lantern Lagoon", "par": 3, "theme": "lagoon",
		"tip": "Over the bridge, then off the bank", "reach": 27.0,
		"lands": [
			PackedVector2Array([Vector2(-2.0, 1.5), Vector2(2.0, 1.5), Vector2(2.0, -5.6), Vector2(-2.0, -5.6)]),
			PackedVector2Array([Vector2(-2.3, -10.6), Vector2(2.3, -10.6), Vector2(2.3, -14.2), Vector2(9.8, -14.2), Vector2(9.8, -19.4), Vector2(0.9, -19.4), Vector2(-2.3, -16.2)]),
		],
		# The sides of each land that run straight into the water.
		"open": [[2], [0]],
		"bridge": {"from": -5.6, "to": -10.6, "half": 1.05, "rise": 0.26},
		"ice": PackedVector2Array(), "blocks": [], "gates": [], "mill": {},
		"bumps": [],
		"way": [Vector2(0.0, -11.4), Vector2(0.9, -16.8)],
		"pins": [Vector2(7.9, -16.8), Vector2(5.2, -15.6), Vector2(8.5, -18.2), Vector2(4.6, -18.1)],
	}


static func _snow() -> Dictionary:
	return {
		"number": 3, "name": "Slippy Pass", "par": 3, "theme": "snow",
		"tip": "Ice runs on, so go easy", "reach": 22.0,
		"lands": [PackedVector2Array([
			Vector2(-2.0, 1.5), Vector2(2.0, 1.5), Vector2(2.0, -4.6), Vector2(3.1, -6.0), Vector2(3.1, -14.8),
			Vector2(2.6, -15.6), Vector2(2.6, -21.0), Vector2(1.4, -22.2), Vector2(-1.4, -22.2), Vector2(-2.6, -21.0),
			Vector2(-2.6, -15.6), Vector2(-3.1, -14.8), Vector2(-3.1, -6.0), Vector2(-2.0, -4.6)])],
		"open": [[]], "bridge": {},
		"ice": PackedVector2Array([Vector2(-3.1, -6.0), Vector2(3.1, -6.0), Vector2(3.1, -14.8), Vector2(-3.1, -14.8)]),
		"blocks": [], "mill": {},
		# middle, half size, how far it slides, speed, where in the swing it starts
		"gates": [[Vector2(0.0, -8.6), Vector2(0.95, 0.36), 2.05, 1.05, 0.0], [Vector2(0.0, -12.4), Vector2(0.95, 0.36), 2.05, 1.05, PI * 0.5]],
		"bumps": [[Vector2(-1.5, -17.4), 1.1, 0.20]],
		"way": [Vector2(0.0, -15.6)],
		"pins": [Vector2(0.2, -19.4), Vector2(1.6, -17.4), Vector2(-1.5, -20.3), Vector2(1.3, -20.8)],
	}


## Round the corner. The wall on the far side is there to be used.
static func _dogleg() -> Dictionary:
	return {
		"number": 4, "name": "Corner Shop", "par": 3, "theme": "park",
		"tip": "Use the far wall to turn the corner", "reach": 24.0,
		"lands": [PackedVector2Array([
			Vector2(-1.9, 1.5), Vector2(1.9, 1.5), Vector2(1.9, -9.4), Vector2(8.6, -9.4), Vector2(8.6, -14.6),
			Vector2(0.4, -14.6), Vector2(-1.9, -12.3)])],
		"open": [[]], "bridge": {}, "ice": PackedVector2Array(),
		"blocks": [[Vector2(0.95, -5.2), Vector2(0.55, 0.45)]],
		"gates": [], "mill": {},
		"bumps": [[Vector2(3.9, -12.0), 1.5, 0.15]],
		"way": [Vector2(-0.3, -11.6)],
		"pins": [Vector2(6.9, -12.0), Vector2(6.2, -13.2), Vector2(7.2, -10.8), Vector2(5.9, -11.0)],
	}


## Two islands with open water on every long side.
static func _stepping() -> Dictionary:
	return {
		"number": 5, "name": "Castaway", "par": 3, "theme": "lagoon",
		"tip": "No walls at the sides, so nothing saves you", "reach": 24.0,
		"lands": [
			PackedVector2Array([Vector2(-2.3, 1.5), Vector2(2.3, 1.5), Vector2(2.3, -7.0), Vector2(-2.3, -7.0)]),
			PackedVector2Array([Vector2(-2.6, -11.0), Vector2(2.6, -11.0), Vector2(3.0, -16.0), Vector2(1.6, -19.0), Vector2(-1.6, -19.0), Vector2(-3.0, -16.0)]),
		],
		"open": [[1, 2, 3], [0, 1, 5]],
		"bridge": {"from": -7.0, "to": -11.0, "half": 1.05, "rise": 0.18},
		"ice": PackedVector2Array(), "blocks": [], "gates": [], "mill": {}, "bumps": [],
		"way": [Vector2(0.0, -12.0)],
		"pins": [Vector2(0.0, -16.4), Vector2(1.2, -15.0), Vector2(-1.2, -15.6), Vector2(0.4, -17.4)],
	}


## Ice from the bowl nearly to the cup, with one slow gate to beat.
static func _igloo() -> Dictionary:
	return {
		"number": 6, "name": "Frozen Lake", "par": 3, "theme": "snow",
		"tip": "Almost all ice. Barely touch it", "reach": 20.0,
		"lands": [PackedVector2Array([
			Vector2(-2.0, 1.5), Vector2(2.0, 1.5), Vector2(3.1, -2.6), Vector2(3.1, -13.0), Vector2(2.2, -17.0),
			Vector2(-2.2, -17.0), Vector2(-3.1, -13.0), Vector2(-3.1, -2.6)])],
		"open": [[]], "bridge": {},
		"ice": PackedVector2Array([Vector2(-3.1, -2.6), Vector2(3.1, -2.6), Vector2(3.1, -12.2), Vector2(-3.1, -12.2)]),
		"blocks": [], "mill": {},
		"gates": [[Vector2(0.0, -7.6), Vector2(1.10, 0.36), 1.90, 0.80, 0.0]],
		"bumps": [], "way": [],
		"pins": [Vector2(0.0, -14.6), Vector2(1.3, -13.8), Vector2(-1.3, -15.2), Vector2(0.9, -15.6)],
	}


## A big hump in the middle. Too soft and it comes back to you.
static func _hilltop() -> Dictionary:
	return {
		"number": 7, "name": "Camel Hump", "par": 2, "theme": "park",
		"tip": "Go round the hump, not over it", "reach": 24.0,
		"lands": [PackedVector2Array([
			Vector2(-2.0, 1.5), Vector2(2.0, 1.5), Vector2(3.4, -3.4), Vector2(3.4, -14.6), Vector2(1.8, -17.6),
			Vector2(-1.8, -17.6), Vector2(-3.4, -14.6), Vector2(-3.4, -3.4)])],
		"open": [[]], "bridge": {}, "ice": PackedVector2Array(), "blocks": [], "gates": [], "mill": {},
		"bumps": [[Vector2(0.0, -7.6), 2.1, 0.34], [Vector2(0.9, -12.4), 1.0, 0.14]],
		"way": [],
		"pins": [Vector2(0.0, -15.4), Vector2(1.5, -14.4), Vector2(-1.5, -14.8), Vector2(0.5, -16.3)],
	}


## Two posts stand in the gap after a narrow bridge.
static func _causeway() -> Dictionary:
	return {
		"number": 8, "name": "Harbour Posts", "par": 3, "theme": "lagoon",
		"tip": "Over the bridge, then thread the posts", "reach": 25.0,
		"lands": [
			PackedVector2Array([Vector2(-2.0, 1.5), Vector2(2.0, 1.5), Vector2(2.0, -4.6), Vector2(-2.0, -4.6)]),
			PackedVector2Array([Vector2(-3.0, -8.8), Vector2(3.0, -8.8), Vector2(3.0, -18.0), Vector2(1.4, -19.6), Vector2(-1.4, -19.6), Vector2(-3.0, -18.0)]),
		],
		"open": [[2], [0]],
		"bridge": {"from": -4.6, "to": -8.8, "half": 1.05, "rise": 0.20},
		"ice": PackedVector2Array(),
		"blocks": [[Vector2(-1.25, -12.2), Vector2(0.42, 0.42)], [Vector2(1.25, -12.2), Vector2(0.42, 0.42)]],
		"gates": [], "mill": {}, "bumps": [],
		"way": [Vector2(0.0, -9.8)],
		"pins": [Vector2(0.0, -16.6), Vector2(1.6, -15.8), Vector2(-1.6, -16.4), Vector2(0.7, -17.8)],
	}


## Three gates, each out of step with the last. No ice, just nerve.
static func _chicane() -> Dictionary:
	return {
		"number": 9, "name": "Snowplough", "par": 3, "theme": "snow",
		"tip": "Three gates. Pick your moment", "reach": 24.0,
		"lands": [PackedVector2Array([
			Vector2(-2.0, 1.5), Vector2(2.0, 1.5), Vector2(3.1, -2.4), Vector2(3.1, -16.0), Vector2(1.8, -19.4),
			Vector2(-1.8, -19.4), Vector2(-3.1, -16.0), Vector2(-3.1, -2.4)])],
		"open": [[]], "bridge": {}, "ice": PackedVector2Array(), "blocks": [], "mill": {},
		"gates": [
			[Vector2(0.0, -5.4), Vector2(0.85, 0.34), 2.15, 0.85, 0.0],
			[Vector2(0.0, -9.2), Vector2(0.85, 0.34), 2.15, 0.85, PI * 0.66],
			[Vector2(0.0, -13.0), Vector2(0.85, 0.34), 2.15, 0.85, PI * 1.33]],
		"bumps": [], "way": [],
		"pins": [Vector2(0.0, -17.0), Vector2(1.3, -16.2), Vector2(-1.3, -17.2), Vector2(0.5, -18.2)],
	}
