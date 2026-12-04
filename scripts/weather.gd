class_name GreenWeather
extends RefCounted

## Match weather. Wind is 0–13 mph and flickers around a true direction.
## Rain slows the green. Live rated games stay still unless both opt in.

const RAIN_CLEAR := 0
const RAIN_FINE := 1
const RAIN_HEAVY := 2
const MPH_MAX := 13.0
## 13 mph drifts a draw about a metre. 1–4 mph stays a flag.
const LATERAL := 0.007
const DRAG_PER_MPH := 0.035
const JACK_SCALE := 1.55

var rain := RAIN_CLEAR
var base_mph := 0.0
var dir := Vector2(1.0, 0.0)
var _t := 0.0
var _gust := 0.0
var _wobble := 0.0


static func roll(mode: String = "random") -> GreenWeather:
	var w := GreenWeather.new()
	w.apply_mode(mode)
	return w


static func roll_for_week(week: int, kind: String, mode: String = "random") -> GreenWeather:
	if mode != "random" and mode != "":
		return roll(mode)
	var w := GreenWeather.new()
	w.apply_week(week, kind)
	return w


static func from_dict(data: Dictionary) -> GreenWeather:
	var w := GreenWeather.new()
	w.rain = int(data.get("rain", RAIN_CLEAR))
	w.base_mph = clampf(float(data.get("mph", 0.0)), 0.0, MPH_MAX)
	var dx := float(data.get("dir_x", 1.0))
	var dz := float(data.get("dir_z", 0.0))
	var planar := Vector2(dx, dz)
	w.dir = planar.normalized() if planar.length() > 0.001 else Vector2(1.0, 0.0)
	return w


func apply_week(week: int, kind: String) -> void:
	var winter := week <= 8 or week >= 48
	var summer := week >= 21 and week <= 33
	var cup := kind == "club_cup" or kind == "county" or kind == "nationals" or kind == "country"
	var pick := randf()
	if winter:
		if pick < 0.28:
			rain = RAIN_CLEAR
		elif pick < 0.68:
			rain = RAIN_FINE
		else:
			rain = RAIN_HEAVY
		base_mph = _roll_mph() + 1.4
	elif summer:
		if pick < 0.62:
			rain = RAIN_CLEAR
		elif pick < 0.90:
			rain = RAIN_FINE
		else:
			rain = RAIN_HEAVY
		base_mph = _roll_mph() * 0.72
	else:
		rain = _roll_rain()
		base_mph = _roll_mph()
	if cup:
		if rain < RAIN_FINE and randf() < 0.45:
			rain = RAIN_FINE
		base_mph += 1.2
	if kind == "nationals" or kind == "country":
		base_mph = maxf(base_mph, 5.0)
		if randf() < 0.35:
			rain = RAIN_HEAVY
	base_mph = clampf(base_mph, 0.0, MPH_MAX)
	if base_mph < 0.4:
		base_mph = 0.0
	dir = _random_dir()


func apply_mode(mode: String) -> void:
	match mode:
		"off", "still":
			rain = RAIN_CLEAR
			base_mph = 0.0
			dir = Vector2(1.0, 0.0)
		"max_wind":
			rain = RAIN_CLEAR
			base_mph = 12.0 + randf() * 1.0
			dir = _random_dir()
		"max_rain":
			rain = RAIN_HEAVY
			base_mph = _roll_mph() * 0.45
			dir = _random_dir()
		"ultimate":
			rain = RAIN_HEAVY
			base_mph = MPH_MAX
			dir = _random_dir()
		_:
			rain = _roll_rain()
			base_mph = _roll_mph()
			dir = _random_dir()
			if base_mph < 0.4:
				base_mph = 0.0


func to_dict() -> Dictionary:
	return {
		"rain": rain,
		"mph": base_mph,
		"dir_x": dir.x,
		"dir_z": dir.y,
	}


func tick(delta: float) -> void:
	_t += delta
	# Stays roughly true: ±14% speed, about ±12° of heading.
	_gust = 0.09 * sin(_t * 0.73) + 0.05 * sin(_t * 1.61 + 0.8)
	_wobble = 0.16 * sin(_t * 0.41) + 0.07 * sin(_t * 1.12 + 1.4)


func live_mph() -> float:
	if base_mph < 0.15:
		return 0.0
	return clampf(base_mph * (1.0 + _gust), 0.0, MPH_MAX)


func live_dir() -> Vector2:
	if dir.length() < 0.001:
		return Vector2(1.0, 0.0)
	return dir.normalized().rotated(_wobble)


func rain_name() -> String:
	if rain >= RAIN_HEAVY:
		return "WHITE RAIN"
	if rain == RAIN_FINE:
		return "FINE RAIN"
	return "CLEAR"


func rain_drag() -> float:
	if rain >= RAIN_HEAVY:
		return 0.88
	if rain == RAIN_FINE:
		return 0.28
	return 0.0


func rain_amount() -> float:
	if rain >= RAIN_HEAVY:
		return 1.0
	if rain == RAIN_FINE:
		return 0.42
	return 0.0


func extra_drag(vel: Vector2, is_jack: bool) -> float:
	var speed := vel.length()
	if speed < 0.05:
		return rain_drag()
	var along := vel.normalized().dot(live_dir())
	# Headwind (against the bowl) adds resistance. Tailwind takes some off.
	var wind := live_mph() * DRAG_PER_MPH * (-along)
	if is_jack:
		wind *= JACK_SCALE
	return rain_drag() + wind


func accel(vel: Vector2, is_jack: bool) -> Vector2:
	var mph := live_mph()
	if mph < 0.15:
		return Vector2.ZERO
	var wind := live_dir() * mph
	var scale := JACK_SCALE if is_jack else 1.0
	var push := wind * LATERAL * scale
	# Cross-wind is the part not along the bowl's path.
	var speed := vel.length()
	if speed > 0.2:
		var along := vel.normalized()
		push -= along * push.dot(along) * 0.35
	return push


func compass() -> float:
	# 0° is down the green (toward −Z, the jack). Clockwise from there.
	var d := live_dir()
	return rad_to_deg(atan2(d.x, -d.y))


func push_name() -> String:
	if live_mph() < 0.4:
		return "STILL"
	var d := live_dir()
	var along := d.dot(Vector2(0.0, -1.0))
	var across := d.x
	if absf(along) >= absf(across):
		return "HEADWIND" if along < 0.0 else "TAILWIND"
	return "FROM LEFT" if across > 0.0 else "FROM RIGHT"


func hud_right() -> String:
	if rain != RAIN_CLEAR:
		return rain_name()
	return push_name()


func line() -> String:
	if live_mph() < 0.4 and rain == RAIN_CLEAR:
		return "STILL  ·  CLEAR"
	if live_mph() < 0.4:
		return rain_name()
	return "%d MPH  ·  %s" % [int(round(live_mph())), rain_name()]


func _roll_rain() -> int:
	var pick := randf()
	if pick < 0.50:
		return RAIN_CLEAR
	if pick < 0.82:
		return RAIN_FINE
	return RAIN_HEAVY


func _roll_mph() -> float:
	var pick := randf()
	if pick < 0.18:
		return randf() * 1.2
	if pick < 0.50:
		return 2.0 + randf() * 3.0
	if pick < 0.76:
		return 6.0 + randf() * 2.5
	if pick < 0.94:
		return 9.0 + randf() * 2.0
	return 12.0 + randf() * 1.0


func _random_dir() -> Vector2:
	var angle := randf() * TAU
	return Vector2(cos(angle), sin(angle)).normalized()
