extends Node
## Scratch: times screens and matches. Works on the published game and the new one.
var main
func run(m) -> void:
	main = m
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	main.profile.player_name = "Hikaru"
	main.profile.name_claimed = true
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
	for r in ["crokinole", "lawn"]:
		var t := Time.get_ticks_usec()
		main._play({"rink": r, "live": r == "lawn", "live_host": true, "opponent": "ai", "rival": "Marlow", "difficulty": 1, "ditch": true, "back": "home", "match_index": 1, "live_points": 7, "weather_mode": "off", "level": 0})
		var a := Time.get_ticks_usec() - t
		await get_tree().process_frame
		await get_tree().process_frame
		print("BENCH start %s call=%.0fms two_frames=%.0fms" % [r, a / 1000.0, (Time.get_ticks_usec() - t) / 1000.0])
		await get_tree().create_timer(3.0).timeout
		await _rate("match " + r)
	if main.current.rink != null and main.current.rink.get("arena_set") != null:
		var r = main.current.rink
		var set_ = r.arena_set
		main.current.set_process(true)
		var root := get_tree().root
		var parts := {"blades": set_._blades, "bank": set_.bank, "house": set_._house, "wood": set_._wood, "bulbs": set_._bulbs, "arena": set_, "bowl": main.current.disc, "ui": main.current.ui}
		await _rate("base")
		for k in parts:
			parts[k].visible = false
			await _rate("no " + k)
			parts[k].visible = true
		var env = r._env
		env.glow_enabled = false
		await _rate("no glow")
		env.adjustment_enabled = false
		await _rate("no glow/adjust")
		env.adjustment_enabled = true
		r._sun.shadow_enabled = false
		await _rate("no glow/shadow")
		r._sun.shadow_enabled = true
		root.msaa_3d = Viewport.MSAA_DISABLED
		await _rate("no glow/msaa")
		root.msaa_3d = Viewport.MSAA_2X
		root.scaling_3d_scale = 0.85
		await _rate("no glow/.85")
		root.scaling_3d_scale = 1.0
		for mi in r.find_children("*", "MeshInstance3D", true, false):
			if mi.material_override == r._green_mat or (mi.mesh != null and mi.mesh.get_surface_count() > 0 and mi.mesh.surface_get_material(0) == r._green_mat):
				mi.visible = false
		await _rate("no glow/green")
		env.glow_enabled = false
		print("BENCH nodes sky=%s" % env.sky)
	if true:
		for row in main.menu.ClubEconomy.ARENAS:
			main.menu.rink_poster.request(str(row["id"]))
		while not main.menu.rink_poster.idle():
			await get_tree().process_frame
		for k in main.menu.rink_poster.frames:
			print("PIC rink_%s.webp %s" % [k, Marshalls.raw_to_base64(main.menu.rink_poster.frames[k].get_image().save_webp_to_buffer(true, 0.86))])
	get_tree().quit()
func _rate(what: String) -> void:
	var n := 0
	var cpu := 0.0
	var phys := 0.0
	var t := Time.get_ticks_usec()
	while Time.get_ticks_usec() - t < 3500000 or n < 5:
		await get_tree().process_frame
		n += 1
		cpu += Performance.get_monitor(Performance.TIME_PROCESS)
		phys += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
	var took := (Time.get_ticks_usec() - t) / 1000.0
	print("BENCH rate %-16s frame=%.1fms draws=%d tris=%d objects=%d nodes=%d vram=%.0fMB" % [what, took / n, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])
