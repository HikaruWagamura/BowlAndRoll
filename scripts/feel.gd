class_name Feel
extends Node

## Short synthesized cues, plus Scott's voice when files sit in
## res://assets/audio/commentary. Missing clips fall back to the synth.
## Haptics use the device vibrator and, on the web, navigator.vibrate.

const CommentaryScript := preload("res://scripts/commentary.gd")
const CrowdScript := preload("res://scripts/crowd.gd")
const AnnouncerScript := preload("res://scripts/announcer.gd")
const MUSIC_FOLDER := "res://assets/audio/music"
const MUSIC_FILES := ["bgm_01.mp3", "bgm_02.mp3", "bgm_03.mp3"]
const PRAISE_POOL := {
	0: ["not_bad", "good", "okay"],
	1: ["good", "great", "nice"],
	2: ["great", "good", "fantastic"],
	3: ["amazing", "wow", "excellent"],
	4: ["outstanding", "perfect", "my_god", "incredible"],
}

var roll_amount := 0.0
var _unlocked := false
var _players: Array[AudioStreamPlayer] = []
var _next_player := 0
var _roll: AudioStreamPlayer
var _roll_state := 0.0
var _roll_low := 0.0
var _roll_soft := 0.0
var _roll_phase := 0.0
var _streams := {}
var _real := {}
var _last_aim_bucket := -1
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
	var generator := AudioStreamGenerator.new()
	generator.mix_rate = 22050
	# A long buffer so the end-of-shot hitch cannot underrun into a buff click.
	generator.buffer_length = 1.2
	_roll.stream = generator
	# Very quiet grass. The old bed was loud enough to sit on the knocks.
	_roll.volume_db = -24.0
	add_child(_roll)
	_streams["release"] = _make_whoosh()
	_streams["hit"] = _make_hit(210.0, 0.09, 36.0)
	_streams["ding"] = _make_ding()
	_streams["jack"] = _make_bell()
	_streams["bank"] = _make_hit(120.0, 0.07, 28.0)
	_streams["tick"] = _make_hit(1480.0, 0.035, 70.0)
	_streams["aim"] = _make_aim_tick()
	_streams["settle"] = _make_hit(240.0, 0.14, 12.0)
	_streams["chime"] = _make_chime()
	_streams["clap"] = _make_clap()
	_streams["sparkle"] = _make_sparkle()
	_streams["cheer"] = _make_cheer()
	_load_sfx()
	voice = CommentaryScript.new()
	voice.name = "Commentary"
	add_child(voice)
	crowd = CrowdScript.new()
	crowd.name = "Crowd"
	add_child(crowd)
	announcer = AnnouncerScript.new()
	announcer.name = "Announcer"
	add_child(announcer)
	_setup_music()
	apply_mix()


func _process(_delta: float) -> void:
	if not _unlocked or _roll == null:
		return
	# Keep the generator running. Stop/start was the overhead doof, and
	# after a stop the grass bed often never came back.
	if not _roll.playing:
		_roll.play()
	var playback := _roll.get_stream_playback()
	if playback == null:
		return
	var frames: int = playback.get_frames_available()
	var target := roll_amount
	while frames > 0:
		if target < 0.012:
			playback.push_frame(Vector2.ZERO)
			frames -= 1
			continue
		var noise := randf() * 2.0 - 1.0
		# Brown rumble, then two slow low-passes so the green is a hush, not grit.
		_roll_state = clampf(_roll_state + noise * 0.020, -1.0, 1.0)
		_roll_low = lerpf(_roll_low, _roll_state, 0.040)
		_roll_soft = lerpf(_roll_soft, _roll_low, 0.068)
		_roll_phase += TAU * lerpf(26.0, 58.0, target) / 22050.0
		var grain := _roll_soft * 0.90 + sin(_roll_phase) * _roll_soft * 0.08
		var sample := grain * target * 0.36
		playback.push_frame(Vector2(sample, sample))
		frames -= 1


func unlock() -> void:
	if _unlocked or not _allows_sound():
		return
	_unlocked = true


func set_roll(speed_ratio: float) -> void:
	var ratio := clampf(speed_ratio, 0.0, 1.0)
	if ratio < 0.018:
		roll_amount = 0.0
		return
	# Quiet grass on a running bowl. Audible, not sitting on the knocks.
	roll_amount = lerpf(0.10, 0.34, pow(ratio, 0.72))
	unlock()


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
	_play("release", lerpf(1.08, 0.88, power_ratio), -10.0)
	_vibrate(int(round(lerpf(12.0, 24.0, power_ratio))))


func contact(speed: float, hit_jack: bool, hit_bank: bool) -> void:
	unlock()
	var amount := clampf(speed / 12.0, 0.25, 1.0)
	if hit_jack:
		toucher()
		return
	elif hit_bank:
		_play("bank", lerpf(1.2, 0.8, amount), -12.0)
		_vibrate(int(round(lerpf(10.0, 22.0, amount))))
	else:
		# Keep the tiny synth knock. The recorded hit.wav plus crowd on
		# contact stacked into a jangle while bowls stayed touching.
		_play("hit", lerpf(1.35, 0.78, amount), -9.0)
		_vibrate(int(round(lerpf(14.0, 34.0, amount))))
		if speed > 5.4:
			rib("smash")
		elif speed > 2.8:
			rib("knock")


func toucher() -> String:
	unlock()
	crowd_toucher()
	if line("toucher", true):
		_vibrate_pattern(16, 36, 22)
		return _last_line()
	_play("clap", 1.0, -11.0)
	_play("sparkle", 1.08, -10.0)
	_vibrate_pattern(16, 36, 22)
	return ""


func praise(level: int, skippable: bool = false) -> String:
	unlock()
	crowd_for(level)
	# Quiet bowls still get a crowd, but not a line every time.
	if skippable and level <= 1 and randf() < 0.38:
		return ""
	var said := _say_from(_pool_for(level))
	var shown := said
	if shown == "":
		var pool := _pool_for(level)
		shown = str(pool[0]) if not pool.is_empty() else "great"
	if said != "":
		if level >= 4:
			rib("show")
		if level >= 3:
			_vibrate_pattern(18, 48, 26)
		else:
			_vibrate(18)
		return shown
	if level >= 3:
		_play("cheer", 1.0, -8.0)
		_play("sparkle", 1.12, -12.0)
		_vibrate_pattern(18, 48, 26)
	elif level >= 1:
		_play("chime", 1.04, -9.0)
		_vibrate(18)
	else:
		_play("sparkle", 1.0, -11.0)
		_vibrate(12)
	return shown


func crowd_for(level: int) -> String:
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
			kind = "roar" if randf() > 0.42 else "cheer"
		4:
			kind = "roar"
	if crowd.play(kind, true):
		if level >= 4:
			crowd.play("applause", true)
		return kind
	return ""


func crowd_toucher() -> String:
	if not _allows_sound() or crowd == null:
		return ""
	unlock()
	crowd.play("gasp", true)
	crowd.play("cheer", true)
	crowd.play("roar", true)
	return "gasp"


func crowd_score(key: String) -> String:
	if not _allows_sound() or crowd == null:
		return ""
	unlock()
	var kind := "polite"
	match key:
		"you_win_match", "you_win":
			crowd.play("roar", true)
			kind = "applause"
		"you_win_end", "winner", "stolen":
			kind = "applause"
			crowd.play("roar", true)
		"they_win_match", "they_win_end", "tied_end":
			kind = "ooh"
		"showtime", "last_end", "match_point":
			kind = "cheer"
	if crowd.play(kind, true):
		return kind
	if kind == "applause" and crowd.play("roar", true):
		return "roar"
	return ""


func _pool_for(level: int) -> Array:
	var clamped := clampi(level, 0, 4)
	if PRAISE_POOL.has(clamped):
		return PRAISE_POOL[clamped]
	return ["great"]


func _say_from(keys: Array) -> String:
	if keys.is_empty():
		return ""
	var order: Array = keys.duplicate()
	for i in range(order.size() - 1, 0, -1):
		var j := randi() % (i + 1)
		var tmp: String = str(order[i])
		order[i] = order[j]
		order[j] = tmp
	for key in order:
		if line(key):
			return _last_line()
	return ""


func _last_line() -> String:
	if voice != null:
		return voice.last_said()
	return ""


func line(key: String, force: bool = false) -> bool:
	if not _allows_sound() or voice == null:
		return false
	unlock()
	return voice.say(key, force)


func rib(kind: String, force: bool = false) -> String:
	if not _allows_sound() or announcer == null:
		return ""
	if voice != null and voice.is_talking() and not force:
		return ""
	unlock()
	return announcer.say(kind, force)


func rib_clip(key: String, force: bool = false) -> String:
	if not _allows_sound() or announcer == null:
		return ""
	if voice != null and voice.is_talking() and not force:
		return ""
	unlock()
	return announcer.say_clip(key, force)


func mark_found(miss_m: float) -> void:
	unlock()
	if miss_m < 6.0:
		_play("chime", 1.0, -5.0)
		_vibrate_pattern(18, 60, 28)
	elif miss_m < 20.0:
		_play("jack", lerpf(1.1, 0.85, clampf(miss_m / 20.0, 0.0, 1.0)), -4.0)
		_vibrate(22)
	else:
		_play("settle", 0.9, -7.0)
		_vibrate(14)


func settled(_closest_m: float) -> void:
	# The overhead cut is silent. Praise and crowd already fire from the result.
	# Playing anything here stacked a doof on the camera hitch.
	set_roll(0.0)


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
	if voice != null and voice._player != null:
		voice._player.volume_db = -3.0 + game_db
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


func _make_ding() -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * 0.16)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var p1 := 0.0
	var p2 := 0.0
	for i in count:
		var t := float(i) / float(rate)
		var env := exp(-t * 16.0)
		p1 += TAU * 1046.5 / float(rate)
		p2 += TAU * 1568.0 / float(rate)
		samples[i] = (sin(p1) * 0.55 + sin(p2) * 0.22) * env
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


func _make_chime() -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * 0.42)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var phases := [0.0, 0.0, 0.0]
	var freqs := [523.25, 659.25, 783.99]
	for i in count:
		var t := float(i) / float(rate)
		var sample := 0.0
		for n in 3:
			var start := float(n) * 0.07
			var env := 0.0 if t < start else exp(-(t - start) * 6.0)
			phases[n] += TAU * freqs[n] / float(rate)
			sample += sin(phases[n]) * env
		samples[i] = sample * 0.42
	return _wav(samples, rate)


func _make_clap() -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * 0.34)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var bursts := [0.0, 0.042, 0.086, 0.15, 0.21]
	for i in count:
		var t := float(i) / float(rate)
		var env := 0.0
		for n in bursts.size():
			var start := float(bursts[n])
			if t >= start:
				var fall := exp(-(t - start) * 42.0)
				var amp := 1.0 if n < 3 else 0.62
				env = maxf(env, fall * amp)
		var noise := randf() * 2.0 - 1.0
		samples[i] = noise * env * 0.48
	return _wav(samples, rate)


func _make_sparkle() -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * 0.28)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var phases := [0.0, 0.0, 0.0]
	var freqs := [988.0, 1480.0, 1976.0]
	for i in count:
		var t := float(i) / float(rate)
		var sample := 0.0
		for n in 3:
			var start := float(n) * 0.045
			var env := 0.0 if t < start else exp(-(t - start) * 9.0)
			phases[n] += TAU * freqs[n] / float(rate)
			sample += sin(phases[n]) * env
		samples[i] = sample * 0.28
	return _wav(samples, rate)


func _make_cheer() -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * 0.55)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var phases := [0.0, 0.0, 0.0, 0.0]
	var freqs := [523.25, 659.25, 783.99, 1046.5]
	for i in count:
		var t := float(i) / float(rate)
		var sample := 0.0
		for n in 4:
			var start := float(n) * 0.055
			var env := 0.0 if t < start else exp(-(t - start) * 5.2)
			phases[n] += TAU * freqs[n] / float(rate)
			sample += sin(phases[n]) * env
		samples[i] = sample * 0.34
	return _wav(samples, rate)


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
