class_name Feel
extends Node

## Short synthesized cues. Match colour is the announcer bank.
## Scott's commentary files are gone. HUD shouts stay on screen.
## Haptics use the device vibrator and, on the web, navigator.vibrate.

const CrowdScript := preload("res://scripts/crowd.gd")
const AnnouncerScript := preload("res://scripts/announcer.gd")
const MUSIC_FOLDER := "res://assets/audio/music"
const PREMIUM := {
	"release": preload("res://assets/audio/sfx/premium/release.wav"),
	"soft": preload("res://assets/audio/sfx/premium/soft.wav"),
	"hit": preload("res://assets/audio/sfx/premium/hard.wav"),
	"jack": preload("res://assets/audio/sfx/premium/jack.wav"),
	"bank": preload("res://assets/audio/sfx/premium/bank.wav"),
	"good": preload("res://assets/audio/sfx/premium/good.wav"),
	"tension": preload("res://assets/audio/sfx/premium/tension.wav"),
	"rankup": preload("res://assets/audio/sfx/premium/rankup.wav"),
}
const BOARD := {
	"click": preload("res://assets/audio/sfx/board/click.wav"),
	"peg": preload("res://assets/audio/sfx/board/peg.wav"),
	"rail": preload("res://assets/audio/sfx/board/rail.wav"),
	"drop": preload("res://assets/audio/sfx/board/drop.wav"),
	"flick": preload("res://assets/audio/sfx/board/flick.wav"),
	"hole": preload("res://assets/audio/sfx/board/hole.wav"),
	"swell": preload("res://assets/audio/sfx/board/swell.wav"),
}
## The special bowls, loaded the first time each is needed.
const SPECIAL := "res://assets/audio/sfx/special/%s.wav"
const SLIDE := preload("res://assets/audio/sfx/board/slide.wav")
const MURMUR := preload("res://assets/audio/sfx/board/murmur.wav")
const GRASS := preload("res://assets/audio/sfx/premium/roll.wav")
## Bowls that lie touching report a contact every frame. One knock each.
const KNOCK_GAP_MS := 70
const MUSIC_FILES := ["bgm_01.mp3", "bgm_02.mp3", "bgm_03.mp3"]

var roll_amount := 0.0
var _unlocked := false
var _players: Array[AudioStreamPlayer] = []
var _next_player := 0
var _roll: AudioStreamPlayer
var _streams := {}
var _real := {}
var _last_aim_bucket := -1
var _last_knock := -1000
var _board_at := {}
## How many of the crowd should be on their feet, 0 to 1.
signal crowd_up(level: float)
var _slide: AudioStreamPlayer
var _murmur: AudioStreamPlayer
var _murmur_on := false
var _hushed := false
var voice
var crowd
var announcer
var _music: AudioStreamPlayer
var _tracks: Array = []
var _track_i := 0


func _ready() -> void:
	add_to_group("bowl_feel")
	for i in 6:
		var player := AudioStreamPlayer.new()
		player.bus = "Master"
		add_child(player)
		_players.append(player)
	_roll = AudioStreamPlayer.new()
	# A baked loop, not a live generator. The generator underran into a
	# crank every time the camera jumped to the head.
	var grass := GRASS.duplicate() as AudioStreamWAV
	grass.loop_mode = AudioStreamWAV.LOOP_FORWARD
	grass.loop_begin = 0
	grass.loop_end = int(grass.get_length() * grass.mix_rate)
	_roll.stream = grass
	_roll.volume_db = -80.0
	add_child(_roll)
	_streams["release"] = _make_whoosh()
	_streams["hit"] = _make_hit(210.0, 0.09, 36.0)
	_streams["ding"] = _make_ting(2093.0, 0.18)
	_streams["jack"] = _make_bell()
	_streams["bank"] = _make_hit(120.0, 0.07, 28.0)
	_streams["tick"] = _make_hit(1480.0, 0.035, 70.0)
	_streams["aim"] = _make_aim_tick()
	_streams["settle"] = _make_ting(1318.5, 0.16)
	_streams["chime"] = _make_bing()
	_streams["clap"] = _make_ting(1760.0, 0.14)
	_streams["sparkle"] = _make_ting(2349.3, 0.16)
	_streams["cheer"] = _make_bing()
	for key in PREMIUM:
		_streams[key] = PREMIUM[key]
	_load_sfx()
	voice = null
	crowd = CrowdScript.new()
	crowd.name = "Crowd"
	add_child(crowd)
	announcer = AnnouncerScript.new()
	announcer.name = "Announcer"
	add_child(announcer)
	_setup_music()
	apply_mix()


func unlock() -> void:
	if _unlocked or not _allows_sound():
		return
	_unlocked = true


func set_roll(speed_ratio: float) -> void:
	var ratio := clampf(speed_ratio, 0.0, 1.0)
	if ratio < 0.018:
		roll_amount = 0.0
		_stop_grass()
		return
	# Quiet grass on a running bowl. A looping wav, never a live generator.
	roll_amount = lerpf(0.10, 0.34, pow(ratio, 0.72))
	unlock()
	if _roll == null:
		return
	# A hush under the game, well below the knock and the crowd. It eases in
	# and out, and the pitch barely moves, so it never whirrs.
	var want := lerpf(-38.0, -21.0, sqrt(ratio)) + _game_gain_db()
	_roll.pitch_scale = lerpf(0.88, 1.06, sqrt(ratio))
	if not _roll.playing:
		_roll.volume_db = want - 12.0
		_roll.play()
		return
	_roll.volume_db = move_toward(_roll.volume_db, want, 60.0 * get_process_delta_time())


func _stop_grass() -> void:
	if _roll == null:
		return
	_roll.volume_db = -80.0
	if _roll.playing:
		_roll.stop()


func tap() -> void:
	unlock()
	_play("tick", 1.0, -8.0)
	_vibrate(12)


func ding() -> void:
	unlock()
	_play("ding", 1.0, -11.0)
	_vibrate(10)


func aim(power_ratio: float) -> void:
	var bucket := int(power_ratio * 4.0)
	if bucket == _last_aim_bucket:
		return
	_last_aim_bucket = bucket
	if bucket <= 0:
		return
	unlock()
	_play("aim", lerpf(1.06, 0.88, power_ratio), -20.0)
	_vibrate(6 + bucket * 2)


func release(power_ratio: float) -> void:
	unlock()
	_last_aim_bucket = -1
	_play("release", lerpf(1.08, 0.92, power_ratio), lerpf(-9.0, -4.0, power_ratio))
	_vibrate(int(round(lerpf(12.0, 24.0, power_ratio))))


func ready_special(kind: String) -> void:
	if not _streams.has("special_" + kind):
		_streams["special_" + kind] = load(SPECIAL % kind)


func special(kind: String, db: float = 0.0, pitch: float = 0.0) -> void:
	print("FILM say %s %.1f at %s pitch %.3f" % [kind, db, Engine.get_meta("film_n", -1), pitch])
	unlock()
	if not _streams.has("special_" + kind):
		_streams["special_" + kind] = load(SPECIAL % kind)
	_play("special_" + kind, pitch if pitch > 0.0 else randf_range(0.98, 1.03), db)


## Wood sounds for the round board.
func board(kind: String, speed: float) -> void:
	unlock()
	var hard := clampf(speed / 3.2, 0.0, 1.0)
	var now := Time.get_ticks_msec()
	if kind == "click" or kind == "peg":
		if now - int(_board_at.get(kind, -1000)) < 34 or speed < 0.05:
			return
		_board_at[kind] = now
	if not _streams.has("board_" + kind):
		_streams["board_" + kind] = BOARD[kind]
	var level := lerpf(-19.0, -2.0, sqrt(hard))
	if kind == "hole":
		level = -1.0
	_play("board_" + kind, randf_range(0.95, 1.06), level)
	if kind == "hole":
		_vibrate_pattern(18, 60, 46)
	elif speed > 0.5 and kind != "drop":
		_vibrate(int(lerpf(6.0, 30.0, hard)))


func set_slide(ratio: float) -> void:
	if _slide == null:
		_slide = _loop_of(SLIDE)
	if ratio <= 0.004 or not _allows_sound():
		_slide.volume_db = move_toward(_slide.volume_db, -60.0, 4.0)
		if _slide.volume_db <= -59.0 and _slide.playing:
			_slide.stop()
		return
	if not _slide.playing:
		_slide.play()
	_slide.volume_db = lerpf(-34.0, -13.0, sqrt(clampf(ratio, 0.0, 1.0))) + _game_gain_db()
	_slide.pitch_scale = lerpf(0.62, 1.25, clampf(ratio, 0.0, 1.0))


func _loop_of(from: AudioStream) -> AudioStreamPlayer:
	var stream := from.duplicate() as AudioStreamWAV
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = int(stream.get_length() * stream.mix_rate)
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = -60.0
	add_child(player)
	return player


## People talking quietly. hush() takes them down to nothing and back.
func murmur(on: bool) -> void:
	_murmur_on = on
	if on and _murmur == null:
		_murmur = _loop_of(MURMUR)


func hush(on: bool) -> void:
	_hushed = on


## The crowd going up, from a ripple to the whole bank.
func swell(amount: float, voices: bool = true) -> void:
	unlock()
	if not _streams.has("board_swell"):
		_streams["board_swell"] = BOARD["swell"]
	_play("board_swell", randf_range(0.94, 1.04), lerpf(-22.0, -9.0, clampf(amount, 0.0, 1.0)))
	if voices and crowd != null:
		crowd.play("roar" if amount > 0.85 else ("cheer" if amount > 0.45 else "clap"))


func _process(delta: float) -> void:
	if _murmur == null:
		return
	var want := -60.0
	if _murmur_on and _allows_sound():
		want = (-44.0 if _hushed else -27.0) + _game_gain_db()
	_murmur.volume_db = move_toward(_murmur.volume_db, want, delta * (26.0 if want < _murmur.volume_db else 14.0))
	if _murmur.volume_db > -58.0 and not _murmur.playing:
		_murmur.play()
	elif _murmur.volume_db <= -58.0 and _murmur.playing:
		_murmur.stop()


func contact(speed: float, hit_jack: bool, hit_bank: bool) -> void:
	unlock()
	var amount := clampf(speed / 12.0, 0.25, 1.0)
	if hit_jack:
		toucher()
		return
	elif hit_bank:
		_play("bank", lerpf(1.12, 0.92, amount), lerpf(-14.0, -5.0, amount))
		_vibrate(int(round(lerpf(10.0, 22.0, amount))))
	else:
		var now := Time.get_ticks_msec()
		if now - _last_knock < KNOCK_GAP_MS:
			return
		_last_knock = now
		# A kiss and a clash are different sounds, not one sound louder.
		if speed < 2.2:
			_play("soft", randf_range(0.96, 1.05), lerpf(-16.0, -7.0, clampf(speed / 2.2, 0.0, 1.0)))
		else:
			_play("hit", randf_range(0.96, 1.04), lerpf(-9.0, -2.0, amount))
		_vibrate(int(round(lerpf(14.0, 34.0, amount))))
		if speed > 5.4:
			rib("smash", true)
		elif speed > 2.8:
			if randf() < 0.45:
				rib("unexpected", true)
			else:
				rib("knock", true)


func toucher() -> String:
	unlock()
	_play("jack", randf_range(0.98, 1.03), -4.0)
	crowd_toucher()
	# Commentator is the announcer bank. HUD still says TOUCHER.
	var extra := rib("jack", true)
	result_ting(3)
	_vibrate_pattern(16, 36, 22)
	return extra if extra != "" else "toucher"


## Your last bowl of a deciding end.
func tension() -> void:
	unlock()
	_play("tension", 1.0, -6.0)
	_vibrate_pattern(22, 110, 34)


func rank_up() -> void:
	unlock()
	_play("rankup", 1.0, -3.0)
	_vibrate_pattern(24, 60, 48)


## Shot bowl, close in.
func good() -> void:
	unlock()
	_play("good", 1.0, -9.0)


func praise(level: int, skippable: bool = false) -> String:
	unlock()
	# Quiet bowls skip a line sometimes. HUD still uses Great / Amazing.
	if skippable and level <= 1 and randf() < 0.38:
		return ""
	# Voice is the announcer bank only. HUD still uses Great / Amazing.
	var pool := "colour"
	if level >= 3:
		pool = "show"
	elif level <= 0:
		pool = "near"
	elif randf() < 0.28:
		pool = "tactical"
	rib(pool, level >= 3 or level <= 0)
	if level >= 4:
		_vibrate_pattern(18, 48, 26)
		return "amazing"
	if level >= 3:
		_vibrate_pattern(18, 48, 26)
		return "great"
	if level >= 1:
		_vibrate(18)
		return "great" if level >= 2 else "good"
	_vibrate(12)
	return "not_bad"


func result_ting(level: int = 1) -> void:
	# Little bings when the result card comes up. Never the old organ/cheer.
	unlock()
	_stop_grass()
	if level >= 3:
		_play("chime", 1.0, -12.0)
	elif level >= 1:
		_play("ding", lerpf(0.96, 1.06, clampf(float(level) / 3.0, 0.0, 1.0)), -13.0)
	else:
		_play("settle", 1.0, -15.0)


func crowd_for(level: int) -> String:
	crowd_up.emit([0.12, 0.10, 0.22, 0.5, 0.75, 1.0][clampi(level, -1, 4) + 1])
	if level >= 2:
		swell(float(level) / 4.0, false)
	if not _allows_sound() or crowd == null:
		return ""
	unlock()
	var kind := "clap"
	match clampi(level, -1, 4):
		-1:
			kind = "ooh"
		0:
			kind = "polite"
		1:
			kind = "clap" if randf() > 0.28 else "polite"
		2:
			kind = "cheer" if randf() > 0.32 else "clap"
		3:
			kind = "cheer"
		4:
			kind = "cheer"
	if crowd.play(kind, true):
		return kind
	return ""


func crowd_toucher() -> String:
	crowd_up.emit(0.7)
	if not _allows_sound() or crowd == null:
		return ""
	unlock()
	crowd.play("gasp", true)
	crowd.play("cheer", true)
	return "gasp"


func crowd_score(key: String) -> String:
	crowd_up.emit(1.0 if key.begins_with("you_win") or key == "stolen" or key == "winner" else 0.35)
	if key.begins_with("you_win"):
		swell(1.0, false)
	if not _allows_sound() or crowd == null:
		return ""
	unlock()
	var kind := "polite"
	match key:
		"you_win_match", "you_win":
			kind = "applause"
		"you_win_end", "winner", "stolen":
			kind = "applause"
		"they_win_match", "they_win_end", "tied_end":
			kind = "ooh"
		"showtime", "last_end", "match_point":
			kind = "cheer"
	if crowd.play(kind, true):
		return kind
	if kind == "applause" and crowd.play("roar", true):
		return "roar"
	return ""


func line(key: String, force: bool = false) -> bool:
	return rib(_pool_for_score(key), force) != ""


func rib(kind: String, force: bool = false) -> String:
	if not _allows_sound() or announcer == null:
		return ""
	unlock()
	return announcer.say(kind, force)


func rib_clip(key: String, force: bool = false) -> String:
	if not _allows_sound() or announcer == null:
		return ""
	unlock()
	return announcer.say_clip(key, force)


func _pool_for_score(key: String) -> String:
	match key:
		"you_win_end":
			return "end_win"
		"they_win_end":
			return "end_lose"
		"tied_end":
			return "end_close"
		"you_win_match", "they_win_match":
			return "end_of_match"
		"you_win", "winner", "stolen":
			return "finish"
		"showtime", "last_end":
			return "tension"
		"match_point":
			return "match_point"
		_:
			return "colour"


func mark_found(miss_m: float) -> void:
	unlock()
	if miss_m < 6.0:
		result_ting(3)
		_vibrate_pattern(18, 60, 28)
	elif miss_m < 20.0:
		result_ting(1)
		_vibrate(22)
	else:
		result_ting(0)
		_vibrate(14)


func settled(_closest_m: float) -> void:
	_stop_grass()


func has_real(key: String) -> bool:
	return bool(_real.get(key, false))


func _load_sfx() -> void:
	var folder := "res://assets/audio/sfx"
	for name in PackedStringArray(["hit.wav"]):
		_try_sfx(folder, name)
	var dir := DirAccess.open(folder)
	if dir == null:
		return
	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		if not dir.current_is_dir():
			_try_sfx(folder, file_name)
		file_name = dir.get_next()
	dir.list_dir_end()


func _try_sfx(folder: String, file_name: String) -> void:
	if file_name.ends_with(".import"):
		file_name = file_name.trim_suffix(".import")
	var ext := file_name.get_extension().to_lower()
	if ext != "wav" and ext != "ogg" and ext != "mp3":
		return
	var key := _sfx_key(file_name.get_basename())
	if key == "" or key == "hit" or not _streams.has(key) or bool(_real.get(key, false)):
		return
	var path := "%s/%s" % [folder, file_name]
	if not ResourceLoader.exists(path):
		return
	var stream: Resource = load(path)
	if stream is AudioStream:
		_streams[key] = stream
		_real[key] = true


func _sfx_key(stem: String) -> String:
	var folded := stem.to_lower().replace("-", " ").replace("_", " ")
	var words: PackedStringArray = PackedStringArray()
	for part in folded.split(" ", false):
		if part.is_valid_int():
			continue
		words.append(part)
	var name := " ".join(words)
	match name:
		"hit", "bowl hit", "bowls hit", "bowl contact", "bowls meet", "contact":
			return "hit"
		"bank", "ditch", "rink":
			return "bank"
		"jack", "toucher hit":
			return "jack"
		"release", "whoosh":
			return "release"
		"settle":
			return "settle"
	return ""


func apply_mix() -> void:
	var game_db := _game_gain_db()
	if announcer != null:
		announcer.apply_gain(game_db)
	var host := _music_host()
	if host == null:
		return
	var music_on := _allows_music()
	var music_vol := clampf(_meta_vol("flickdisc_music_volume", 0.22), 0.0, 1.0)
	host.volume_db = linear_to_db(maxf(music_vol, 0.0001)) - 26.0
	if music_on and not _tracks_of(host).is_empty():
		if not host.playing:
			_play_next_track(host, false)
	elif host.playing:
		host.stop()


func _setup_music() -> void:
	if not is_inside_tree():
		return
	if not get_tree().get_nodes_in_group("bowl_music").is_empty():
		return
	_music = AudioStreamPlayer.new()
	_music.name = "Music"
	_music.bus = "Master"
	_music.process_mode = Node.PROCESS_MODE_ALWAYS
	_music.finished.connect(_on_music_finished)
	_music.add_to_group("bowl_music")
	add_child(_music)
	_tracks.clear()
	for name in MUSIC_FILES:
		var path := "%s/%s" % [MUSIC_FOLDER, name]
		if not ResourceLoader.exists(path):
			continue
		var stream: Resource = load(path)
		if stream is AudioStream:
			_tracks.append(stream)
	_tracks.shuffle()
	_track_i = 0
	_music.set_meta("tracks", _tracks)
	_music.set_meta("track_i", 0)


func _on_music_finished() -> void:
	_play_next_track(_music, true)


func _play_next_track(host: AudioStreamPlayer, advance: bool) -> void:
	var tracks := _tracks_of(host)
	if tracks.is_empty() or not _allows_music():
		return
	var idx := int(host.get_meta("track_i", 0))
	if advance:
		idx = (idx + 1) % tracks.size()
	host.set_meta("track_i", idx)
	host.stream = tracks[idx]
	host.play()


func _music_host() -> AudioStreamPlayer:
	if _music != null:
		return _music
	if not is_inside_tree():
		return null
	var nodes := get_tree().get_nodes_in_group("bowl_music")
	if nodes.is_empty():
		return null
	return nodes[0] as AudioStreamPlayer


func _tracks_of(host: AudioStreamPlayer) -> Array:
	if host != null and host.has_meta("tracks"):
		return host.get_meta("tracks")
	return _tracks


func _play(key: String, pitch: float, db: float) -> void:
	if not _allows_sound():
		return
	if not _streams.has(key):
		return
	var player := _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	player.stream = _streams[key]
	player.pitch_scale = pitch
	player.volume_db = db + _game_gain_db()
	player.play()


func _vibrate(duration_ms: int) -> void:
	if not _allows_haptics():
		return
	Input.vibrate_handheld(duration_ms)
	if OS.has_feature("web"):
		JavaScriptBridge.eval("navigator.vibrate && navigator.vibrate(%d);" % duration_ms, true)


func _vibrate_pattern(first_ms: int, gap_ms: int, second_ms: int) -> void:
	if not _allows_haptics():
		return
	if OS.has_feature("web"):
		JavaScriptBridge.eval("navigator.vibrate && navigator.vibrate([%d,%d,%d]);" % [first_ms, gap_ms, second_ms], true)
		return
	Input.vibrate_handheld(first_ms)
	_pulse_later(second_ms, first_ms + gap_ms)


func _allows_sound() -> bool:
	if not is_inside_tree():
		return true
	var tree_root := get_tree().root
	if tree_root.has_meta("flickdisc_sound"):
		return bool(tree_root.get_meta("flickdisc_sound"))
	return true


func _allows_music() -> bool:
	if not is_inside_tree():
		return true
	var tree_root := get_tree().root
	if tree_root.has_meta("flickdisc_music"):
		return bool(tree_root.get_meta("flickdisc_music"))
	return true


func _game_gain_db() -> float:
	return linear_to_db(maxf(_meta_vol("flickdisc_game_volume", 1.0), 0.0001))


func _meta_vol(key: String, fallback: float) -> float:
	if not is_inside_tree():
		return fallback
	var tree_root := get_tree().root
	if tree_root.has_meta(key):
		return float(tree_root.get_meta(key))
	return fallback


static func push_mix(tree: SceneTree, profile) -> void:
	if tree == null or profile == null:
		return
	tree.root.set_meta("flickdisc_sound", bool(profile.get("sound")))
	tree.root.set_meta("flickdisc_music", bool(profile.get("music")))
	tree.root.set_meta("flickdisc_game_volume", float(profile.get("game_volume")))
	tree.root.set_meta("flickdisc_music_volume", float(profile.get("music_volume")))
	tree.call_group("bowl_feel", "apply_mix")


func _allows_haptics() -> bool:
	if not is_inside_tree():
		return true
	var tree_root := get_tree().root
	if tree_root.has_meta("flickdisc_haptics"):
		return bool(tree_root.get_meta("flickdisc_haptics"))
	return true


func _pulse_later(duration_ms: int, delay_ms: int) -> void:
	await get_tree().create_timer(delay_ms / 1000.0).timeout
	Input.vibrate_handheld(duration_ms)


func _make_whoosh() -> AudioStreamWAV:
	var rate := 22050
	var seconds := 0.12
	var count := int(rate * seconds)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var phase := 0.0
	for i in count:
		var t := float(i) / float(rate)
		var env := exp(-t * 18.0) * sin(PI * clampf(t / seconds, 0.0, 1.0))
		var freq := lerpf(280.0, 90.0, t / seconds)
		phase += TAU * freq / float(rate)
		var breath := (randf() * 2.0 - 1.0) * 0.05 * (1.0 - t / seconds)
		samples[i] = (sin(phase) * 0.34 + breath) * env
	return _wav(samples, rate)


func _make_aim_tick() -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * 0.045)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var phase := 0.0
	for i in count:
		var t := float(i) / float(rate)
		var env := exp(-t * 48.0)
		phase += TAU * 920.0 / float(rate)
		var noise := randf() * 2.0 - 1.0
		samples[i] = (sin(phase) * 0.62 + noise * 0.10) * env
	return _wav(samples, rate)


func _make_ting(freq: float, seconds: float) -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * seconds)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var p1 := 0.0
	var p2 := 0.0
	for i in count:
		var t := float(i) / float(rate)
		var attack := clampf(t / 0.004, 0.0, 1.0)
		var env := attack * exp(-t * 14.0)
		p1 += TAU * freq / float(rate)
		p2 += TAU * freq * 1.498 / float(rate)
		samples[i] = (sin(p1) * 0.62 + sin(p2) * 0.16) * env
	return _wav(samples, rate)


func _make_hit(freq: float, seconds: float, decay: float) -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * seconds)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var phase := 0.0
	for i in count:
		var t := float(i) / float(rate)
		var env := exp(-t * decay)
		phase += TAU * freq / float(rate)
		var noise := randf() * 2.0 - 1.0
		samples[i] = (sin(phase) * 0.72 + noise * 0.28) * env
	return _wav(samples, rate)


func _make_bell() -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * 0.28)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var p1 := 0.0
	var p2 := 0.0
	for i in count:
		var t := float(i) / float(rate)
		var env := exp(-t * 7.5)
		p1 += TAU * 740.0 / float(rate)
		p2 += TAU * 1180.0 / float(rate)
		samples[i] = (sin(p1) * 0.62 + sin(p2) * 0.38) * env
	return _wav(samples, rate)


func _make_bing() -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * 0.34)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var p1 := 0.0
	var p2 := 0.0
	var p3 := 0.0
	for i in count:
		var t := float(i) / float(rate)
		var first := clampf(t / 0.004, 0.0, 1.0) * exp(-t * 13.0)
		var second := 0.0 if t < 0.055 else clampf((t - 0.055) / 0.004, 0.0, 1.0) * exp(-(t - 0.055) * 12.0)
		p1 += TAU * 1568.0 / float(rate)
		p2 += TAU * 2093.0 / float(rate)
		p3 += TAU * 2637.0 / float(rate)
		samples[i] = (sin(p1) * 0.50 + sin(p2) * 0.18) * first + (sin(p2) * 0.42 + sin(p3) * 0.14) * second
	return _wav(samples, rate)


func _make_grass_loop() -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * 0.90)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var brown := 0.0
	var low := 0.0
	var soft := 0.0
	for i in count:
		brown = clampf(brown + (randf() * 2.0 - 1.0) * 0.018, -1.0, 1.0)
		low = lerpf(low, brown, 0.036)
		soft = lerpf(soft, low, 0.060)
		samples[i] = soft * 0.28
	var fade := mini(int(rate * 0.012), count / 4)
	for i in fade:
		var t := float(i) / float(fade)
		var end_i := count - fade + i
		samples[end_i] = samples[end_i] * (1.0 - t) + samples[i] * t
	var wav := _wav(samples, rate)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = count
	return wav


func _wav(samples: PackedFloat32Array, rate: int) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		var value := clampi(int(samples[i] * 32767.0), -32768, 32767)
		if value < 0:
			value += 65536
		data[i * 2] = value & 255
		data[i * 2 + 1] = (value >> 8) & 255
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	return wav
