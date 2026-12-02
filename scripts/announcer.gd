class_name Announcer
extends Node

## Colour commentary from assets/audio/announcer. Gore-coded lines stay
## on disk but are not in the match pools. Rotate within a pool so the
## same gag does not fire twice in a row.

const FOLDER := "res://assets/audio/announcer"
const MIN_GAP := 4.0
# Named files, not a directory walk. Exported packs list .import/.remap
# entries, and skipping those left the phone with an empty bank.
const FILES := [
	"01_ooh-thats-gotta-hurt.mp3",
	"02_somebody-call-a-doctor.mp3",
	"03_how-embarrassing.mp3",
	"04_ha-ha-clean-up-on-aisle-4.mp3",
	"05_that-definitely-shouldnt-bend-that-way.mp3",
	"06_thats-gonna-leave-a-mark.mp3",
	"07_hope-you-got-insurance-for-that-face.mp3",
	"08_holy-crap-what-a-beating.mp3",
	"09_are-you-not-entertained.mp3",
	"10_one-way-ticket-to-the-nursing-home.mp3",
	"11_desensitized-as-a-corpse.mp3",
	"12_human-anatomy-101-chapter-1.mp3",
	"13_the-human-body-is-a-fragile-thing.mp3",
	"14_viewer-discretion-is-advised.mp3",
	"15_well-thats-unfortunate.mp3",
	"16_what-a-snoozefest.mp3",
	"17_come-on-do-something.mp3",
	"18_and-i-call-that-move-the-feeding-tube.mp3",
	"19_and-thats-why-i-love-my-job.mp3",
	"20_that-looks-painful.mp3",
	"21_instant-vegetable.mp3",
	"22_i-definitely-heard-a-crack.mp3",
	"23_fist-acquainted-with-that-face.mp3",
	"24_the-cleanup-crew-will-be-getting-a-raise.mp3",
	"25_sticks-and-stones-but-also-fists.mp3",
	"26_more-resistance-from-a-used-tissue.mp3",
	"27_honestly-what-are-we-even-doing-here.mp3",
	"28_that-is-what-we-call-some-weak-sauce.mp3",
	"29_boo.mp3",
]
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
	for name in FILES:
		_try_add(str(name))


func _try_add(file_name: String) -> void:
	if file_name.ends_with(".remap"):
		file_name = file_name.trim_suffix(".remap")
	if file_name.ends_with(".import"):
		file_name = file_name.trim_suffix(".import")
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
	for existing in _clips[key]:
		if existing is AudioStream and (existing as AudioStream).resource_path == path:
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
