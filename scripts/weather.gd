class_name GreenWeather
extends RefCounted

## Match weather. Wind is 0–13 mph and the flags drift slowly around a
## true direction. Physics bakes a constant shove at launch so the bowl
## does not jitter mid-roll. Rain slows the green a little.
## Live games stay still. Career wind is a gentle drift, not a shove.

const RAIN_CLEAR := 0
const RAIN_FINE := 1
const RAIN_HEAVY := 2
const MPH_MAX := 13.0
## 13 mph drifts a draw about half a metre. 1–4 mph stays a flag.
const LATERAL := 0.0028
const DRAG_PER_MPH := 0.010
const JACK_SCALE := 1.55

var rain := RAIN_CLEAR
var base_mph := 0.0
var dir := Vector2(1.0, 0.0)
var _t := 0.0
var _gust := 0.0
var _wobble := 0.0
var _held := false
var _held_mph := 0.0
var _held_dir := Vector2(1.0, 0.0)
var _held_push := Vector2.ZERO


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
	# Flags only. About ±6% speed and ±4° of heading, slow enough that
	# the HUD does not chatter. Physics uses hold_for_shot() instead.
	_gust = 0.045 * sin(_t * 0.21) + 0.02 * sin(_t * 0.47 + 0.8)
	_wobble = 0.055 * sin(_t * 0.17) + 0.02 * sin(_t * 0.33 + 1.4)


func hold_for_shot() -> void:
	_held_mph = _raw_mph()
	_held_dir = _raw_dir()
	_held_push = _held_dir * _held_mph * LATERAL
	_held = true


func release_shot() -> void:
	_held = false
	_held_push = Vector2.ZERO


func live_mph() -> float:
	if _held:
		return _held_mph
	return _raw_mph()


func live_dir() -> Vector2:
	if _held:
		return _held_dir
	return _raw_dir()


func _raw_mph() -> float:
	if base_mph < 0.15:
		return 0.0
	return clampf(base_mph * (1.0 + _gust), 0.0, MPH_MAX)


func _raw_dir() -> Vector2:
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
		return 0.32
	if rain == RAIN_FINE:
		return 0.12
	return 0.0


func rain_amount() -> float:
	if rain >= RAIN_HEAVY:
		return 1.0
	if rain == RAIN_FINE:
		return 0.42
	return 0.0


func extra_drag(vel: Vector2, is_jack: bool) -> float:
	var wet := rain_drag()
	# During a delivery the shove is the baked accel. Do not re-dot
	# against the heading or drag chatters as the bowl curls.
	if _held:
		return wet
	var speed := vel.length()
	if speed < 0.05:
		return wet
	var along := vel.normalized().dot(live_dir())
	# Headwind adds resistance. Tailwind never speeds the bowl past dry.
	var wind := live_mph() * DRAG_PER_MPH * (-along)
	if is_jack:
		wind *= JACK_SCALE
	return wet + maxf(wind, -wet * 0.25)


func accel(vel: Vector2, is_jack: bool) -> Vector2:
	var scale := JACK_SCALE if is_jack else 1.0
	if _held:
		return _held_push * scale
	var mph := live_mph()
	if mph < 0.15:
		return Vector2.ZERO
	var wind := live_dir() * mph
	return wind * LATERAL * scale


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
