class_name Announcer
extends Node

## Colour commentary from the pack clips in assets/audio/announcer.
## Rotate within a pool so the same gag does not fire twice in a row.
## The file list is compiled into AnnouncerBank so an exported pck cannot
## lose bank.json and go silent.

const FOLDER := "res://assets/audio/announcer"
const BANK_PATH := "res://assets/audio/announcer/bank.json"
const Bank := preload("res://scripts/announcer_bank.gd")
const MIN_GAP := 2.0
var FILES: PackedStringArray = PackedStringArray()
var POOLS := {}

var _clips := {}
var _player: AudioStreamPlayer
var _last_key := ""
var _last_at := -99.0
var _last_pool := ""


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.bus = "Master"
	_player.volume_db = -1.0
	add_child(_player)
	_load_bank()


func is_talking() -> bool:
	return _player != null and _player.playing


func last_said() -> String:
	return _last_key


func say(pool: String, force: bool = false) -> String:
	if not POOLS.has(pool):
		return say_clip(pool, force)
	if not _can_talk(force):
		return ""
	var keys: Array = POOLS[pool].duplicate()
	if keys.is_empty():
		return ""
	if _last_pool == pool and keys.size() > 1:
		keys.erase(_last_key)
	_shuffle(keys)
	for key in keys:
		if _play_key(str(key), force):
			_last_pool = pool
			return str(key)
	return ""


func say_clip(key: String, force: bool = false) -> String:
	if key == "":
		return ""
	if not _can_talk(force):
		return ""
	if _play_key(key, force):
		_last_pool = key
		return key
	return ""


func clip_count() -> int:
	var n := 0
	for key in _clips.keys():
		n += (_clips[key] as Array).size()
	return n


func has_clip(key: String) -> bool:
	return _clips.has(key) and not (_clips[key] as Array).is_empty()


func _can_talk(force: bool) -> bool:
	if force:
		return true
	if is_talking():
		return false
	var now := Time.get_ticks_msec() * 0.001
	return now - _last_at >= MIN_GAP


func apply_gain(db: float) -> void:
	if _player != null:
		_player.volume_db = -1.0 + db


func _play_key(key: String, force: bool) -> bool:
	if not _clips.has(key):
		return false
	var takes: Array = _clips[key]
	if takes.is_empty():
		return false
	var now := Time.get_ticks_msec() * 0.001
	if not force and key == _last_key and now - _last_at < 18.0:
		return false
	var clip: AudioStream = takes[randi() % takes.size()]
	if clip == null or clip.get_length() < 0.2:
		return false
	_player.stop()
	_player.stream = clip
	_player.play()
	_last_key = key
	_last_at = now
	return true


func _load_bank() -> void:
	_clips.clear()
	_apply_bank()
	for name in FILES:
		_try_add(str(name))


func _apply_bank() -> void:
	FILES = Bank.files()
	POOLS = {}
	var baked: Dictionary = Bank.pools()
	for pool_name in baked.keys():
		var keys: Array = []
		for key in baked[pool_name]:
			keys.append(str(key))
		POOLS[str(pool_name)] = keys
	var data = _read_json_bank()
	if typeof(data) != TYPE_DICTIONARY:
		return
	var listed = data.get("files", [])
	if typeof(listed) == TYPE_ARRAY and listed.size() >= 300:
		FILES = PackedStringArray()
		for name in listed:
			FILES.append(str(name))
	var raw_pools = data.get("pools", {})
	if typeof(raw_pools) != TYPE_DICTIONARY:
		return
	for pool_name in raw_pools.keys():
		var keys: Array = []
		var listed_keys = raw_pools[pool_name]
		if typeof(listed_keys) != TYPE_ARRAY:
			continue
		for key in listed_keys:
			keys.append(str(key))
		POOLS[str(pool_name)] = keys


func _read_json_bank():
	if FileAccess.file_exists(BANK_PATH):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(BANK_PATH))
		if typeof(parsed) == TYPE_DICTIONARY:
			return parsed
	if ResourceLoader.exists(BANK_PATH):
		var res = load(BANK_PATH)
		if res is JSON:
			return (res as JSON).data
		if typeof(res) == TYPE_DICTIONARY:
			return res
	return null


func _try_add(file_name: String) -> void:
	if file_name.ends_with(".remap"):
		file_name = file_name.trim_suffix(".remap")
	if file_name.ends_with(".import"):
		file_name = file_name.trim_suffix(".import")
	var ext := file_name.get_extension().to_lower()
	if ext != "mp3" and ext != "wav" and ext != "ogg":
		return
	var key := _key_for(file_name.get_file().get_basename())
	if key == "":
		return
	if not _clips.has(key):
		_clips[key] = []
	var path := "%s/%s" % [FOLDER, file_name]
	for existing in _clips[key]:
		if existing is AudioStream and (existing as AudioStream).resource_path == path:
			return
	var stream := _load_clip(path, ext)
	if stream is AudioStream and stream.get_length() >= 0.2:
		_clips[key].append(stream)


func _load_clip(path: String, ext: String) -> Resource:
	# Raw OggS bytes first (editor, and packs that keep the originals).
	# ResourceLoader.load of a remap is what the phone uses after import.
	if ext == "ogg":
		var raw := _load_raw(path, ext)
		if raw is AudioStream and (raw as AudioStream).get_length() >= 0.2:
			return raw
	if ResourceLoader.exists(path):
		var loaded: Resource = load(path)
		if loaded is AudioStream and (loaded as AudioStream).get_length() >= 0.2:
			return loaded
	return _load_raw(path, ext)


func _load_raw(path: String, ext: String) -> Resource:
	if ext == "ogg":
		var bytes := FileAccess.get_file_as_bytes(path)
		if bytes.size() < 4 or bytes[0] != 79 or bytes[1] != 103 or bytes[2] != 103 or bytes[3] != 83:
			return null
		return AudioStreamOggVorbis.load_from_file(path)
	if ext == "mp3":
		var bytes := FileAccess.get_file_as_bytes(path)
		if bytes.is_empty():
			return null
		var mp3 := AudioStreamMP3.new()
		mp3.data = bytes
		return mp3
	return null


func _key_for(stem: String) -> String:
	var body := stem
	var cut := stem.find("_")
	if cut > 0 and stem.substr(0, cut).is_valid_int():
		body = stem.substr(cut + 1)
	return body.replace("-", "_").to_lower()


func _shuffle(keys: Array) -> void:
	for i in range(keys.size() - 1, 0, -1):
		var j := randi() % (i + 1)
		var tmp = keys[i]
		keys[i] = keys[j]
		keys[j] = tmp
