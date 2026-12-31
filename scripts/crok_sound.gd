extends Node

## The Crock & Hole table: wood on wood. Every sound is struck from a few
## ringing modes, the way a real disc or board rings, and played at the
## speed of the knock. Lawn bowls keeps its own sounds in feel.gd.

const RATE := 22050
const VOICES := 8

## Built once and kept, so a second match starts with them ready.
static var _bank := {}

var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _slide: AudioStreamPlayer
var _slide_level := 0.0
var _last_at := {}
var _last_speed := {}


func _ready() -> void:
	for i in VOICES:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)
	_slide = AudioStreamPlayer.new()
	_slide.volume_db = -80.0
	add_child(_slide)
	_build()


## One sound a frame, so opening the table never hitches on a phone.
func _build() -> void:
	for key in ["clack", "tap", "peg", "drop", "ditch", "flick", "slide"]:
		if _bank.has(key):
			continue
		_bank[key] = _make(key)
		await get_tree().process_frame
		if not is_inside_tree():
			return


func _make(key: String) -> AudioStreamWAV:
	match key:
		"clack":
			return _strike([[930.0, 0.42, 58.0], [1610.0, 0.34, 78.0], [2740.0, 0.20, 115.0], [410.0, 0.26, 44.0]], 0.20, 0.40, 0.30)
		"tap":
			return _strike([[1040.0, 0.34, 92.0], [1830.0, 0.20, 130.0], [480.0, 0.20, 74.0]], 0.12, 0.14, 0.10)
		"peg":
			return _strike([[2280.0, 0.36, 66.0], [3490.0, 0.20, 92.0], [1210.0, 0.22, 60.0], [5200.0, 0.08, 150.0]], 0.16, 0.24, 0.04)
		"drop":
			return _drop()
		"ditch":
			return _strike([[168.0, 0.50, 26.0], [292.0, 0.30, 36.0], [540.0, 0.12, 54.0]], 0.26, 0.10, 0.45)
		"flick":
			return _strike([[620.0, 0.26, 105.0], [1420.0, 0.12, 150.0]], 0.08, 0.30, 0.16)
	return _slide_loop()


## modes: [pitch, loudness, how fast it dies]. click is the edge of the
## knock, thud is the board underneath giving a little.
func _strike(modes: Array, seconds: float, click: float, thud: float) -> AudioStreamWAV:
	var out := PackedFloat32Array()
	out.resize(int(seconds * RATE))
	var last := 0.0
	var edge := 0.0
	for i in out.size():
		var t := float(i) / RATE
		var s := 0.0
		for mode in modes:
			s += sin(TAU * float(mode[0]) * t) * float(mode[1]) * exp(-t * float(mode[2]))
		var noise := randf() * 2.0 - 1.0
		edge = 0.7 * (edge + noise - last)
		last = noise
		s += edge * click * exp(-t * 700.0)
		s += sin(TAU * 105.0 * t) * thud * exp(-t * 38.0)
		out[i] = s * minf(1.0, t / 0.0005)
	return _wav(out)


## Over the lip, down on the bottom of the cup, one small bounce.
func _drop() -> AudioStreamWAV:
	var out := PackedFloat32Array()
	out.resize(int(0.42 * RATE))
	for hit in [[0.0, 0.30, 720.0], [0.055, 0.85, 300.0], [0.150, 0.30, 340.0]]:
		var from := int(float(hit[0]) * RATE)
		for i in range(from, out.size()):
			var t := float(i - from) / RATE
			var env := minf(1.0, t / 0.0008)
			var pitch: float = hit[2]
			var s := sin(TAU * pitch * t) * 0.55 * exp(-t * 26.0)
			s += sin(TAU * pitch * 2.31 * t) * 0.24 * exp(-t * 44.0)
			s += sin(TAU * 118.0 * t) * 0.40 * exp(-t * 30.0)
			s += (randf() * 2.0 - 1.0) * 0.22 * exp(-t * 420.0)
			out[i] += s * env * float(hit[1])
	return _wav(out)


## A disc on waxed maple. The end is folded into the start so it loops clean.
func _slide_loop() -> AudioStreamWAV:
	var count := int(0.7 * RATE)
	var fold := int(0.08 * RATE)
	var raw := PackedFloat32Array()
	raw.resize(count + fold)
	var low := 0.0
	var body := 0.0
	for i in raw.size():
		var noise := randf() * 2.0 - 1.0
		low += 0.34 * (noise - low)
		body += 0.05 * (noise - body)
		raw[i] = (low - body) * 0.42 + body * 0.55
	var out := raw.slice(0, count)
	for i in fold:
		var t := float(i) / float(fold)
		out[i] = raw[i] * sqrt(t) + raw[count + i] * sqrt(1.0 - t)
	var wav := _wav(out)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = count
	return wav


func _wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var peak := 0.001
	for s in samples:
		peak = maxf(peak, absf(s))
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(samples[i] / peak * 0.89 * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	return wav


func flick(power: float) -> void:
	_play("flick", lerpf(1.12, 0.92, power), lerpf(-19.0, -10.0, power))


## A disc on a disc. A kiss ticks, a proper hit cracks. True if it sounded.
func knock(speed: float) -> bool:
	if not _fresh("knock", speed):
		return false
	var hard := clampf(speed / 3.4, 0.0, 1.0)
	if hard < 0.32:
		_play("tap", randf_range(0.97, 1.05), lerpf(-28.0, -13.0, hard / 0.32))
	else:
		_play("clack", lerpf(1.10, 0.92, hard) * randf_range(0.98, 1.02), lerpf(-13.0, -3.0, (hard - 0.32) / 0.68))
	return true


func peg(speed: float) -> bool:
	if not _fresh("peg", speed):
		return false
	var hard := clampf(speed / 3.4, 0.0, 1.0)
	_play("peg", randf_range(0.97, 1.04), lerpf(-24.0, -5.0, sqrt(hard)))
	return true


func ditch(speed: float) -> bool:
	if not _fresh("ditch", speed):
		return false
	var hard := clampf(speed / 3.0, 0.0, 1.0)
	_play("ditch", lerpf(1.08, 0.94, hard), lerpf(-20.0, -6.0, sqrt(hard)))
	return true


func drop() -> void:
	_play("drop", 1.0, -4.0)


## The hiss of whatever is moving quickest. Fades out as it stops.
func slide(speed: float, delta: float) -> void:
	var want := clampf(speed / 3.6, 0.0, 1.0)
	_slide_level = lerpf(_slide_level, want, 1.0 - exp(-delta * (30.0 if want > _slide_level else 16.0)))
	if _slide_level < 0.015 or not _allowed():
		if _slide.playing:
			_slide.stop()
		return
	if not _bank.has("slide"):
		return
	_slide.volume_db = lerpf(-36.0, -17.0, sqrt(_slide_level)) + _gain()
	_slide.pitch_scale = lerpf(0.62, 1.20, _slide_level)
	if not _slide.playing:
		_slide.stream = _bank["slide"]
		_slide.play()


## Discs that settle against each other touch many times a second. Only a
## new knock, or a harder one, is worth hearing.
func _fresh(key: String, speed: float) -> bool:
	if speed < 0.07:
		return false
	var now := Time.get_ticks_msec()
	if now - int(_last_at.get(key, -1000)) < 45 and speed < float(_last_speed.get(key, 0.0)) * 1.25:
		return false
	_last_at[key] = now
	_last_speed[key] = speed
	return true


func _play(key: String, pitch: float, db: float) -> void:
	if not _bank.has(key) or not _allowed():
		return
	var player := _players[_next]
	_next = (_next + 1) % VOICES
	player.stream = _bank[key]
	player.pitch_scale = pitch
	player.volume_db = db + _gain()
	player.play()


func _allowed() -> bool:
	return not is_inside_tree() or bool(get_tree().root.get_meta("flickdisc_sound", true))


func _gain() -> float:
	return linear_to_db(maxf(float(get_tree().root.get_meta("flickdisc_game_volume", 1.0)), 0.0001))
