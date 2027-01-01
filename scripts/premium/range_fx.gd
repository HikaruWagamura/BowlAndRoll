extends "res://scripts/premium/special_fx.gd"

## Sparks, rings and splashes for the Range, drawn by the same one-draw system
## the special bowls use. This green climbs, so everything is set at a height.

const DIRT := Color("#E9CF95")


func _raise(from: int, by: float) -> void:
	for i in range(from, _bits.size()):
		_bits[i].at.y += by
		if _bits[i].mode == FLAT:
			_bits[i].at.y += 0.05
			_bits[i].climb = 0.0021 * maxf(0.0, -_bits[i].at.z - 8.0)


func score_burst(at: Vector3, tint: Color, big: float) -> void:
	var n := _bits.size()
	var on := Vector3(at.x, 0.0, at.z)
	_flat(SHOCK, on, 0.4, 4.5 + big * 3.0, 0.60, tint, 1.0)
	_flat(RING, on, 0.3, 3.0 + big * 2.0, 0.45, Color.WHITE, 0.8)
	_flat(GLOW, on, 3.0, 5.0 + big * 2.0, 0.8, tint, 0.8)
	_put(STAR, FACE, on + Vector3(0, 0.3, 0.1), 2.0 + big, 0.8, 0.30, Color("#FFF3D0"))
	_raise(n, at.y)
	for i in int(18.0 + big * 26.0):
		var ang := _rng.randf() * TAU
		var gold := i % 3 != 0
		var bit := _put(STREAK if i % 2 == 0 else EMBER, FLY if i % 2 == 0 else FACE, at + Vector3(0, 0.25, 0), _rng.randf_range(0.05, 0.10), 0.02, _rng.randf_range(0.6, 1.3), Color("#FFD86A") if gold else tint, Color("#FF9A1E") if gold else tint)
		bit.go = Vector3(cos(ang), 0, sin(ang)) * _rng.randf_range(0.6, 2.6 + big) + Vector3(0, _rng.randf_range(2.4, 4.6 + big), 0)
		bit.fall = 6.5
		bit.drag = 0.7
		bit.long = 2.6


func splash(at: Vector3) -> void:
	var n := _bits.size()
	var on := Vector3(at.x, 0.0, at.z)
	_flat(SHOCK, on, 0.3, 3.0, 0.7, Color("#9EDCFF"), 0.9)
	_flat(RING, on, 0.2, 2.2, 0.9, Color("#D8F2FF"), 0.7).age = -0.12
	_raise(n, at.y)
	for i in 24:
		var ang := _rng.randf() * TAU
		var drop := _put(EMBER, FACE, at + Vector3(0, 0.05, 0), _rng.randf_range(0.07, 0.15), 0.03, _rng.randf_range(0.5, 0.9), Color("#BFE8FF"))
		drop.go = Vector3(cos(ang), 0, sin(ang)) * _rng.randf_range(0.3, 1.4) + Vector3(0, _rng.randf_range(2.0, 4.2), 0)
		drop.fall = 9.0
		drop.solid = 0.5


func puff(at: Vector3) -> void:
	for i in 9:
		var ang := _rng.randf() * TAU
		var bit := _put(SMOKE, FACE, at + Vector3(cos(ang) * 0.15, 0.08, sin(ang) * 0.15), 0.3, 0.9, _rng.randf_range(0.5, 0.9), DIRT)
		bit.go = Vector3(cos(ang) * 0.9, 0.7, sin(ang) * 0.9)
		bit.drag = 2.0
		bit.solid = 0.9
		bit.show = 0.5
		bit.burn = true


func gate_burst(at: Vector3, tint: Color) -> void:
	_put(STAR, FACE, at + Vector3(0, 0.5, 0), 2.4, 1.0, 0.28, Color.WHITE)
	_put(RING, FACE, at + Vector3(0, 0.6, 0), 0.6, 3.4, 0.45, tint)
	for i in 20:
		var ang := PI * float(i) / 19.0
		var bit := _put(STREAK, FLY, at + Vector3(cos(ang) * 1.2, 0.15 + sin(ang) * 1.2, 0), 0.06, 0.02, _rng.randf_range(0.35, 0.7), tint)
		bit.go = Vector3(cos(ang) * 2.4, sin(ang) * 2.4 + 0.5, _rng.randf_range(-1.5, 0.5))
		bit.long = 4.0


## Money on the last bowl: it sheds gold as it runs.
func trail_gold(at: Vector3) -> void:
	var bit := _put(EMBER, FACE, at + Vector3(_rng.randf_range(-0.14, 0.14), _rng.randf_range(-0.08, 0.14), 0.05), 0.09, 0.02, _rng.randf_range(0.4, 0.8), Color("#FFD86A"), Color("#FF9A1E"))
	bit.go = Vector3(_rng.randf_range(-0.4, 0.4), _rng.randf_range(0.3, 1.0), 0.0)
