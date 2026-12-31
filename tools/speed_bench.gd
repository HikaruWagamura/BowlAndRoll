extends Node
## Scratch: times the menus, the pull and the roll, best and worst frames.
var main
func run(m) -> void:
	main = m
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	main.profile.player_name = "Hikaru"
	main.profile.name_claimed = true
	await get_tree().create_timer(3.0).timeout
	for s in ["home", "career", "shop", "setup", "home", "career", "shop", "setup", "home"]:
		var t := Time.get_ticks_usec()
		main.menu._show(s)
		var a := Time.get_ticks_usec() - t
		await RenderingServer.frame_post_draw
		print("BENCH tap %s work=%.0fms on_screen=%.0fms" % [s, a / 1000.0, (Time.get_ticks_usec() - t) / 1000.0])
		await get_tree().create_timer(1.2).timeout
		await _rate("menu " + s, 1.5)
	for lap in 2:
		var t := Time.get_ticks_usec()
		main._play({"rink": "lawn", "live": true, "live_host": true, "opponent": "ai", "rival": "Marlow", "difficulty": 1, "ditch": true, "back": "home", "match_index": 1, "live_points": 7, "weather_mode": "off", "level": 0})
		await RenderingServer.frame_post_draw
		print("BENCH start lawn %.0fms" % [(Time.get_ticks_usec() - t) / 1000.0])
		var g = main.current
		await get_tree().create_timer(2.0).timeout
		g._finish_jack(Vector3(0.0, 0.0, -32.0))
		await get_tree().create_timer(3.5).timeout
		await _rate("lawn ready", 4.0)
		g.gesture.phase = "pull"
		g.gesture._raw_power = 0.7
		g.gesture._raw_aim = Vector3(0.05, 0.0, -1.0).normalized()
		g.gesture._raw_hold = g.gesture.anchor + Vector3(0.0, 0.0, 0.55)
		await get_tree().create_timer(1.0).timeout
		await _rate("lawn pulling", 4.0)
		g.gesture.busy()
		g.disc.fire_taken(Vector3(0.05, 0.0, -1.0).normalized(), g.disc.weight_for_length(30.0, 0.0))
		await _rate("lawn rolling", 5.0)
		await get_tree().create_timer(2.0).timeout
	get_tree().quit()
func _rate(what: String, secs: float) -> void:
	var n := 0
	var worst := 0.0
	var t := Time.get_ticks_usec()
	var last := t
	while Time.get_ticks_usec() - t < secs * 1000000.0:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		worst = maxf(worst, (now - last) / 1000.0)
		last = now
		n += 1
	print("BENCH rate %-16s frame=%.1fms worst=%.0fms draws=%d tris=%d" % [what, (last - t) / 1000.0 / n, worst, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
