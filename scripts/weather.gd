class_name GreenWeather
extends RefCounted

## Match weather. Wind is 0–13 mph and the flags drift slowly around a
## true direction. Physics bakes a constant shove at launch so the bowl
## stays on the grass and does not hitch mid-roll. Rain slows the green
## a little. Indoor halls stay still. Outdoor live and career both blow.

const RAIN_CLEAR := 0
const RAIN_FINE := 1
const RAIN_HEAVY := 2
const MPH_MAX := 13.0
## 13 mph drifts a draw about a metre. 1–4 mph stays a flag.
const LATERAL := 0.0055
const DRAG_PER_MPH := 0.018
const JACK_SCALE := 1.55

var rain := RAIN_CLEAR
var base_mph := 0.0
var dir := Vector2(1.0, 0.0)
var _t := 0.0
## Two phones on one table must feel the same wind, so no gusts in the roll.
var steady := false
var _gust := 0.0
var _wobble := 0.0
var _held := false
var _held_mph := 0.0
var _held_dir := Vector2(1.0, 0.0)
var _held_push := Vector2.ZERO
var _held_drag := 0.0


static func roll(mode: String = "random") -> GreenWeather:
	var w := GreenWeather.new()
	w.apply_mode(mode)
	return w


static func table_seed(table: String) -> int:
	var key := table.strip_edges().to_upper()
	if key == "":
		key = "LIVE"
	var h := 5381
	for i in key.length():
		h = int((h << 5) + h) + key.unicode_at(i)
		h = h & 0x7fffffff
	return h


static func roll_for_table(mode: String, table: String) -> GreenWeather:
	var rng := RandomNumberGenerator.new()
	rng.seed = table_seed(table)
	var w := GreenWeather.new()
	w.apply_mode(mode, rng)
	return w


static func compose(wind: String = "random", wet: String = "random") -> GreenWeather:
	var w := GreenWeather.new()
	w.apply_compose(wind, wet)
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


func apply_mode(mode: String, rng: RandomNumberGenerator = null) -> void:
	match mode:
		"off", "still":
			rain = RAIN_CLEAR
			base_mph = 0.0
			dir = Vector2(1.0, 0.0)
		"max_wind":
			rain = RAIN_CLEAR
			base_mph = 12.0 + _unit(rng) * 1.0
			dir = _random_dir(rng)
		"max_rain":
			rain = RAIN_HEAVY
			base_mph = _roll_mph(rng) * 0.45
			dir = _random_dir(rng)
		"ultimate":
			rain = RAIN_HEAVY
			base_mph = MPH_MAX
			dir = _random_dir(rng)
		_:
			rain = _roll_rain(rng)
			base_mph = _roll_mph(rng)
			dir = _random_dir(rng)
			if base_mph < 0.4:
				base_mph = 0.0


func apply_compose(wind: String, wet: String, rng: RandomNumberGenerator = null) -> void:
	match wind:
		"off", "still", "none":
			base_mph = 0.0
		"medium":
			base_mph = 5.0 + _unit(rng) * 3.5
		"high", "strong":
			base_mph = 10.0 + _unit(rng) * 3.0
		_:
			base_mph = _roll_mph(rng)
	match wet:
		"off", "clear", "none":
			rain = RAIN_CLEAR
		"fine":
			rain = RAIN_FINE
		"heavy", "white":
			rain = RAIN_HEAVY
		_:
			rain = _roll_rain(rng)
	if base_mph < 0.4:
		base_mph = 0.0
	dir = _random_dir(rng)
	if wind == "none" or wind == "still" or wind == "off":
		dir = Vector2(1.0, 0.0)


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


func hold_for_shot(vel: Vector2 = Vector2.ZERO) -> void:
	if steady:
		_gust = 0.0
		_wobble = 0.0
	_held_mph = _raw_mph()
	_held_dir = _raw_dir()
	_held_push = Vector2(_held_dir.x, _held_dir.y) * _held_mph * LATERAL
	var wet := rain_drag()
	_held_drag = wet
	if vel.length() > 0.05:
		var along := vel.normalized().dot(_held_dir)
		var wind := _held_mph * DRAG_PER_MPH * (-along)
		_held_drag = wet + maxf(wind, -wet * 0.25)
	_held = true


func release_shot() -> void:
	_held = false
	_held_push = Vector2.ZERO
	_held_drag = 0.0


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
	# During a delivery use the bake. Re-dotting against heading made
	# drag chatter as the bowl curled.
	if _held:
		var drag := _held_drag
		if is_jack:
			drag = wet + (drag - wet) * JACK_SCALE
		return drag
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
		return Vector2(_held_push.x, _held_push.y) * scale
	var mph := live_mph()
	if mph < 0.15:
		return Vector2.ZERO
	var wind := live_dir() * mph
	return Vector2(wind.x, wind.y) * LATERAL * scale


func compass() -> float:
	# Same vector as accel(). 0° is toward the jack (up the HUD).
	# Clockwise on the phone. +X is the player's right, so a shove
	# to the left rotates the arrow left, not a play-button triangle.
	var d := live_dir()
	if d.length() < 0.001:
		return 0.0
	return rad_to_deg(atan2(d.x, -d.y))


func push_name() -> String:
	if live_mph() < 0.4:
		return "STILL"
	var d := live_dir()
	var along := d.dot(Vector2(0.0, -1.0))
	var across := d.x
	if absf(along) >= absf(across):
		return "HEADWIND" if along < 0.0 else "TAILWIND"
	return "PUSH RIGHT" if across > 0.0 else "PUSH LEFT"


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


func _unit(rng: RandomNumberGenerator = null) -> float:
	if rng != null:
		return rng.randf()
	return randf()


func _roll_rain(rng: RandomNumberGenerator = null) -> int:
	var pick := _unit(rng)
	if pick < 0.50:
		return RAIN_CLEAR
	if pick < 0.82:
		return RAIN_FINE
	return RAIN_HEAVY


func _roll_mph(rng: RandomNumberGenerator = null) -> float:
	var pick := _unit(rng)
	if pick < 0.18:
		return _unit(rng) * 1.2
	if pick < 0.50:
		return 2.0 + _unit(rng) * 3.0
	if pick < 0.76:
		return 6.0 + _unit(rng) * 2.5
	if pick < 0.94:
		return 9.0 + _unit(rng) * 2.0
	return 12.0 + _unit(rng) * 1.0


func _random_dir(rng: RandomNumberGenerator = null) -> Vector2:
	var angle := _unit(rng) * TAU
	return Vector2(cos(angle), sin(angle)).normalized()
