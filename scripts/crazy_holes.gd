class_name CrazyHoles
extends RefCounted

## Crazy Bowls. Every hole is drawn by hand. Each has four pin positions, and
## the day picks which one is out, so everybody plays the same course.
## x is across, y here is the world's z. You bowl towards minus z.

const PINS := 4


static func count() -> int:
	return _all().size()


static func today() -> int:
	return int(Time.get_unix_time_from_system() / 86400.0)


static func deal(day: int) -> Array:
	var out := _all()
	for i in out.size():
		put_pin(out[i], posmod(day + i, PINS))
	return out


static func put_pin(hole: Dictionary, pin: int) -> void:
	hole["pin"] = pin
	hole["cup"] = hole["pins"][pin]


static func _all() -> Array:
	return [_windmill(), _crossing(), _snow()]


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
