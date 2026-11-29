extends SceneTree

## Headless check: the tiny synth knock stays, hit.wav is not loaded,
## and overview/release streams exist. Run:
##   godot --headless --path . --script res://scripts/sfx_check.gd

func _initialize() -> void:
	var feel_script: Script = load("res://scripts/feel.gd")
	var feel: Node = feel_script.new()
	root.add_child(feel)
	call_deferred("_report", feel)


func _report(feel: Node) -> void:
	var hit_wav := bool(feel.has_real("hit"))
	var has_ding: bool = feel._streams.has("ding")
	var has_hit: bool = feel._streams.has("hit")
	var has_release: bool = feel._streams.has("release")
	var has_aim: bool = feel._streams.has("aim")
	print("SFXCHECK hit_wav=%s ding=%s hit=%s release=%s aim=%s roll_db=%.1f" % [
		"1" if hit_wav else "0",
		"1" if has_ding else "0",
		"1" if has_hit else "0",
		"1" if has_release else "0",
		"1" if has_aim else "0",
		feel._roll.volume_db,
	])
	var code := 0 if (not hit_wav and has_ding and has_hit and has_release and has_aim and feel._roll.volume_db <= -22.0) else 2
	quit(code)
