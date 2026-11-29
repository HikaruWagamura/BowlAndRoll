class_name Announcer
extends Node

## Colour commentary from assets/audio/announcer. Gore-coded lines stay
## on disk but are not in the match pools. Rotate within a pool so the
## same gag does not fire twice in a row.

const FOLDER := "res://assets/audio/announcer"
const MIN_GAP := 8.5
# Keepers from the PR #23 bank. Gore / medical / old-age lines stay on
# disk and are never listed here. 05 is left/right ditch only. 13 is a
# bowl that barely leaves the mat.
const POOLS := {
	"ditch": [
		"how_embarrassing",
		"ha_ha_clean_up_on_aisle_4",
		"ha_ha_clean_up_on_aisle_4",
		"well_thats_unfortunate",
		"honestly_what_are_we_even_doing_here",
		"boo",
	],
	"side_ditch": [
		"that_definitely_shouldnt_bend_that_way",
	],
	"miss": [
		"well_thats_unfortunate",
		"what_a_snoozefest",
		"more_resistance_from_a_used_tissue",
		"honestly_what_are_we_even_doing_here",
		"that_is_what_we_call_some_weak_sauce",
		"how_embarrassing",
	],
	"knock": [
		"ooh_thats_gotta_hurt",
		"thats_gonna_leave_a_mark",
		"that_looks_painful",
		"i_definitely_heard_a_crack",
	],
	"smash": [
		"holy_crap_what_a_beating",
		"somebody_call_a_doctor",
		"are_you_not_entertained",
		"and_thats_why_i_love_my_job",
	],
	"show": [
		"are_you_not_entertained",
		"and_thats_why_i_love_my_job",
	],
	"come_on": [
		"come_on_do_something",
		"what_a_snoozefest",
		"honestly_what_are_we_even_doing_here",
		"that_is_what_we_call_some_weak_sauce",
	],
	"fragile": [
		"the_human_body_is_a_fragile_thing",
	],
}

var _clips := {}
var _player: AudioStreamPlayer
var _last_key := ""
var _last_at := -99.0
var _last_pool := ""


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.bus = "Master"
	_player.volume_db = -4.0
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
		_player.volume_db = -4.0 + db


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
	if clip == null:
		return false
	_player.stop()
	_player.stream = clip
	_player.play()
	_last_key = key
	_last_at = now
	return true


func _load_bank() -> void:
	_clips.clear()
	var dir := DirAccess.open(FOLDER)
	if dir == null:
		return
	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		if not dir.current_is_dir():
			_try_add(file_name)
		file_name = dir.get_next()
	dir.list_dir_end()


func _try_add(file_name: String) -> void:
	if file_name.ends_with(".import"):
		return
	var ext := file_name.get_extension().to_lower()
	if ext != "mp3" and ext != "wav" and ext != "ogg":
		return
	var key := _key_for(file_name.get_basename())
	if key == "":
		return
	if not _clips.has(key):
		_clips[key] = []
	var path := "%s/%s" % [FOLDER, file_name]
	if not ResourceLoader.exists(path):
		return
	var stream: Resource = load(path)
	if stream is AudioStream:
		_clips[key].append(stream)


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
