extends SceneTree

## First-frame rain should not fill the sky. Run:
##   godot --path . --script res://scripts/rain_flash_check.gd

const RinkScript := preload("res://scripts/rink_view.gd")
const WeatherScript := preload("res://scripts/weather.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DisplayServer.window_set_size(Vector2i(540, 1170))
	var rink: Node3D = RinkScript.new()
	rink.name = "Rink"
	root.add_child(rink)
	var weather = WeatherScript.roll("max_rain")
	rink.apply_weather(weather)
	rink.reset_view()
	print("RAINCHECK preprocess=%.2f emitting=%s wet=%.2f" % [
		float(rink._rain.preprocess) if rink._rain != null else -1.0,
		"1" if rink._rain != null and rink._rain.emitting else "0",
		float(weather.rain_amount()),
	])
	# Skip the unpainted buffer so the first shot is the green, not black.
	for _i in 3:
		await process_frame
	await _dump("rain_start_1")
	await process_frame
	await _dump("rain_start_2")
	for _j in 10:
		await process_frame
	await _dump("rain_start_12")
	print("RAINCHECK done")
	quit(0 if rink._rain != null and rink._rain.preprocess <= 0.001 else 2)


func _dump(name: String) -> void:
	await process_frame
	var tex: Texture2D = root.get_viewport().get_texture()
	if tex == null:
		print("RAINCHECK skip %s" % name)
		return
	var img := tex.get_image()
	if img == null:
		print("RAINCHECK skip %s" % name)
		return
	DirAccess.make_dir_recursive_absolute("/opt/cursor/artifacts")
	img.save_png("/opt/cursor/artifacts/%s.png" % name)
	print("RAINCHECK shot %s" % name)
