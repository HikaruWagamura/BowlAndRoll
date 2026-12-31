extends Node
## Scratch: times screens and matches. Works on the published game and the new one.
var main
func run(m) -> void:
	main = m
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	await get_tree().create_timer(3.0).timeout

	for s in ["hub", "home", "career", "shop", "disc", "setup", "home"]:
		if main.menu.pages.has(s):
			var t := Time.get_ticks_usec()
			main.menu.open_screen(s)
			var a := Time.get_ticks_usec() - t
			await get_tree().process_frame
			await get_tree().process_frame
			print("BENCH open %s call=%.0fms two_frames=%.0fms" % [s, a / 1000.0, (Time.get_ticks_usec() - t) / 1000.0])
			await get_tree().create_timer(1.0).timeout
			await _rate("menu " + s)
	for r in ["lawn", "crokinole"]:
		var t := Time.get_ticks_usec()
		main._play({"rink": r, "live": r == "lawn", "live_host": true, "opponent": "ai", "rival": "Marlow", "difficulty": 1, "ditch": true, "back": "home", "match_index": 1, "live_points": 7, "weather_mode": "off", "level": 0})
		var a := Time.get_ticks_usec() - t
		await get_tree().process_frame
		await get_tree().process_frame
		print("BENCH start %s call=%.0fms two_frames=%.0fms" % [r, a / 1000.0, (Time.get_ticks_usec() - t) / 1000.0])
		await get_tree().create_timer(3.0).timeout
		await _rate("match " + r)
	get_tree().quit()
func _rate(what: String) -> void:
	var n := 0
	var cpu := 0.0
	var phys := 0.0
	var t := Time.get_ticks_usec()
	while Time.get_ticks_usec() - t < 5000000 or n < 5:
		await get_tree().process_frame
		n += 1
		cpu += Performance.get_monitor(Performance.TIME_PROCESS)
		phys += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
	var took := (Time.get_ticks_usec() - t) / 1000.0
	print("BENCH rate %-16s frame=%.1fms draws=%d tris=%d objects=%d nodes=%d vram=%.0fMB" % [what, took / n, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])
