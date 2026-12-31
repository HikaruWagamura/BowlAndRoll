extends SceneTree

## Rules check for the round board, against the National Crokinole
## Association rules. Real table, real physics, no pictures.
## godot --headless --fixed-fps 60 --path . --script res://tools/crok_check.gd

const Metrics := preload("res://scripts/table_metrics.gd")
var c
var bad := 0


func _initialize() -> void:
	_run.call_deferred()


func ok(what: String, yes: bool) -> void:
	if not yes:
		bad += 1
	print("PASS  " if yes else "FAIL  ", what)


func fresh() -> void:
	c._ai_token += 1
	c._clear_pucks()
	c.resolving = false
	c.shooting_puck = null


func put(mine: bool, at: Vector2):
	var puck = c._spawn_puck(mine, at)
	puck.played = true
	return puck


func shoot(mine: bool, from: Vector2, to: Vector2, power: float):
	var puck = put(mine, from)
	puck.velocity = Vector3(to.x - from.x, 0.0, to.y - from.y).normalized() * Metrics.launch_speed(power)
	puck.moving = true
	c._begin_shot_rules(puck)
	c.resolving = true
	c._test_hold_turns = true
	while c.resolving:
		await physics_frame
	return puck


func _run() -> void:
	c = load("res://scenes/Crokinole.tscn").instantiate()
	root.add_child(c)
	await physics_frame
	var south := Vector2(0.0, Metrics.start_radius())
	var line: float = Metrics.RING_15

	fresh()
	var a = await shoot(true, south, Vector2.ZERO, 0.56)
	ok("open 20 drops and scores 20", a.sunk and a.ring_points() == 20)
	fresh()
	a = await shoot(true, south, Vector2.ZERO, 0.95)
	ok("a hard shot runs over the hole", not a.sunk)
	fresh()
	a = await shoot(true, south, Vector2.ZERO, 0.30)
	ok("board clear, short of the 15: comes off", a.removed)
	fresh()
	var foe = put(false, Vector2(0.62, 0.1))
	a = await shoot(true, south, Vector2.ZERO, 0.56)
	ok("their disc on, no hit: even a 20 comes off", a.removed and a.ring_points() == 0 and foe.on_playing_surface())
	fresh()
	foe = put(false, Vector2(0.0, 0.5))
	a = await shoot(true, south, Vector2(0.0, 0.5), 0.6)
	ok("a straight hit stands", not a.removed and c.shot_hit_opp)
	fresh()
	var own = put(true, Vector2(0.0, 0.75))
	foe = put(false, Vector2(0.0, 0.58))
	a = await shoot(true, south, Vector2(0.0, 0.75), 0.7)
	ok("a hit off your own disc counts", not a.removed and not own.removed)
	fresh()
	own = put(true, Vector2(0.0, 0.8))
	foe = put(false, Vector2(-0.7, 0.0))
	a = await shoot(true, south, Vector2(0.0, 0.8), 0.45)
	ok("no hit: your struck disc comes off too", a.removed and own.removed and not foe.removed)
	fresh()
	var ditched = put(false, Vector2(0.0, -1.3))
	ditched.in_ditch = true
	foe = put(false, Vector2(0.7, 0.3))
	a = await shoot(true, south, Vector2(0.09, -1.3), 1.0)
	ok("a knock in the ditch is not a hit", not c.shot_hit_opp and a.removed)
	fresh()
	foe = put(false, Vector2(0.0, 1.0))
	a = await shoot(false, Vector2(0.0, -Metrics.start_radius()), Vector2.ZERO, 0.56)
	ok("the far side plays by the same rules", a.sunk)
	fresh()
	a = put(true, Vector2(Metrics.RING_5 - Metrics.DISC_RADIUS * 0.5, 0.0))
	c._clear_outer_line()
	ok("touching the outer line goes in the ditch", a.in_ditch and a.ring_points() == 0 and not a.on_playing_surface())
	fresh()
	a = put(true, Vector2(Metrics.RING_5 - Metrics.DISC_RADIUS - 0.01, 0.0))
	c._clear_outer_line()
	ok("just clear of it stays for 5", a.ring_points() == 5)
	ok("on the 15 line scores 10", Metrics.points_for(line, false) == 10)
	ok("on the 10 line scores 5", Metrics.points_for(Metrics.RING_10, false) == 5)
	ok("on the 15 line is legal on a clear board", Metrics.touches_15(line + Metrics.DISC_RADIUS * 0.9))

	c.end_number = 4
	c.match_you = 4
	c.match_them = 4
	ok("level after four plays on", c._has_next())
	c.match_you = 6
	ok("ahead after four is a win", not c._has_next())

	# Whole games, both sides played by the head, so turns and rounds are real.
	c._test_hold_turns = false
	for level in [0, 1, 4]:
		c.start_level = level
		var twenties := 0
		var shots := 0
		var fouls := 0
		var opens := 0
		var open_20 := 0
		var worst := 0.0
		for game in 3:
			c.end_number = game + 1
			c.end_applied = false
			c.match_you = 0
			c.match_them = 0
			c._start_round()
			if game == 0:
				ok("round 1: you lead", c.active_puck != null and not c.ai_turn)
			if game == 1:
				ok("round 2: they lead", c.ai_turn and c.active_puck == null)
			var guard := 0
			while not c.end_applied and guard < 60000:
				guard += 1
				if c.active_puck != null and not c.resolving and not c.ai_turn and c.discs_left > 0:
					var spin := randf() * 0.04 - 0.02
					c.disc.fire_at(Vector3(-c.active_puck.position.x + spin, 0.0, -c.active_puck.position.z), 0.56 + randf() * 0.3)
				await physics_frame
				if c.ai_turn and c.resolving and c.shooting_puck != null and not c.shooting_puck.has_meta("seen"):
					c.shooting_puck.set_meta("seen", true)
					shots += 1
					var was_open: bool = c.required_inner
					var clock := Time.get_ticks_msec()
					var mark = c.shooting_puck
					while c.resolving:
						await physics_frame
					worst = maxf(worst, float(Time.get_ticks_msec() - clock))
					opens += 1 if was_open else 0
					if mark.sunk:
						twenties += 1
						open_20 += 1 if was_open else 0
					if mark.removed:
						fouls += 1
			ok("level %d round %d finishes, all discs played" % [level, game + 1], c.end_applied and c.discs_left == 0 and c.opponent_left == 0)
		print("      level %d: %d shots, %d twenties, %d of %d open 20s, %d fouls" % [level, shots, twenties, open_20, opens, fouls])
	print("CROK CHECK ", "OK" if bad == 0 else "%d FAILED" % bad)
	quit(0 if bad == 0 else 1)
