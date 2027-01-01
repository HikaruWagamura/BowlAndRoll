extends SceneTree

## Headless check: grass is a looping wav (not a generator), result cues
## are little tings, hit.wav is not loaded. Run:
##   godot --headless --path . --script res://scripts/sfx_check.gd -- --menutest

func _initialize() -> void:
	var feel_script: Script = load("res://scripts/feel.gd")
	var feel: Node = feel_script.new()
	root.add_child(feel)
	call_deferred("_report", feel)


func _report(feel: Node) -> void:
	var hit_wav := bool(feel.has_real("hit"))
	var has_ding: bool = feel._streams.has("ding")
	var has_chime: bool = feel._streams.has("chime")
	var has_hit: bool = feel._streams.has("hit")
	var has_release: bool = feel._streams.has("release")
	var has_aim: bool = feel._streams.has("aim")
	var roll_stream: AudioStream = feel._roll.stream
	var generator := roll_stream is AudioStreamGenerator
	var looping := false
	if roll_stream is AudioStreamWAV:
		looping = (roll_stream as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_FORWARD
	feel.set_roll(0.6)
	var rolling_db: float = feel._roll.volume_db
	var rolling := bool(feel._roll.playing)
	feel.set_roll(0.0)
	feel.result_ting(3)
	print("SFXCHECK hit_wav=%s ding=%s chime=%s hit=%s release=%s aim=%s roll_db=%.1f generator=%s loop=%s rolling=%s rolling_db=%.1f" % [
		"1" if hit_wav else "0",
		"1" if has_ding else "0",
		"1" if has_chime else "0",
		"1" if has_hit else "0",
		"1" if has_release else "0",
		"1" if has_aim else "0",
		feel._roll.volume_db,
		"1" if generator else "0",
		"1" if looping else "0",
		"1" if rolling else "0",
		rolling_db,
	])
	_dump_cue(feel._streams.get("ding"), "result_ting.wav")
	_dump_cue(feel._streams.get("ding"), "jack_first_bowl.wav")
	_dump_cue(feel._streams.get("chime"), "result_bing.wav")
	_dump_cue(feel._streams.get("tick"), "take_tick.wav")
	var ok: bool = (
		not hit_wav
		and has_ding
		and has_chime
		and has_hit
		and has_release
		and has_aim
		and feel._roll.volume_db <= -22.0
		and not generator
		and looping
		and rolling
		and rolling_db > -50.0
		and not bool(feel._roll.playing)
	)
	quit(0 if ok else 2)


func _dump_cue(stream: Variant, file_name: String) -> void:
	if stream is AudioStreamWAV:
		var path := "/opt/cursor/artifacts/%s" % file_name
		(stream as AudioStreamWAV).save_to_wav(path)
		print("SFXDUMP %s" % path)
