extends SceneTree

## Headless: the 750 pack clips load, old gore bank is gone.
##   godot --headless --path . --script res://scripts/announcer_check.gd -- --menutest
## --menutest keeps OTA from downloading a live pack over the clips.

const KEEP := [
	"oh_dear_hes_bowled_that_like_hes_never_seen_a",
	"oh_what_a_shot_what_an_absolutely_outrageous_piece_of",
	"oh_hes_so_close_so_close_and_yet_so_painfully",
	"thats_a_proper_jack_attack",
	"a_big_moment_on_the_green_lets_see_if_he",
	"a_lovely_smooth_approach_the_bowl_is_on_its_way",
	"oh_thats_a_lovely_effort_just_a_little_holiday_for",
	"thats_another_good_end_for_them_theyll_be_very_happy",
	"all_eyes_on_the_first_delivery_lets_see_how_we",
	"and_were_off_lets_get_this_match_underway",
	"thats_the_end_of_that_one_the_next_end_could",
	"thats_another_set_of_bowls_accounted_for_lets_see_what",
	"its_been_nip_and_tuck_throughout_but_theyve_managed_to",
	"i_think_we_should_all_be_allowed_one_day_a",
	"ive_just_googled_how_to_become_a_millionaire_apparently_step",
]

const NEED_POOLS := [
	"ditch", "side_ditch", "miss", "awful", "short", "heavy", "knock", "smash", "show", "come_on",
	"fragile", "near", "jack", "tactical", "unexpected", "tension",
	"roast", "colour", "finish", "ahead", "behind", "aim",
	"lead_1", "trail_1", "lead_2", "trail_2", "last_bowl", "match_point",
	"pressure", "banter",
	"end_win", "end_lose", "end_close", "end_early", "end_business", "end_general",
	"start_of_match", "end_open", "end_of_match",
]

const GONE := [
	"ooh_thats_gotta_hurt",
	"hope_you_got_insurance_for_that_face",
	"one_way_ticket_to_the_nursing_home",
	"instant_vegetable",
	"and_i_call_that_move_the_feeding_tube",
]

# Strong lines. They belong in the awful pool and nowhere else.
const HARSH := [
	"that_is_absolutely_dreadful_ive_seen_better_shots_from_a",
	"well_hes_certainly_made_a_statement_unfortunately_its_a_statement",
	"that_was_ambitious_stupid_but_ambitious",
	"oh_dear_hes_bowled_that_like_hes_never_seen_a",
	"hes_bowled_that_with_all_the_precision_of_a_blindfolded",
	"oh_thats_a_shocker_an_absolute_unmitigated_shocker",
	"i_wouldnt_trust_him_to_bowl_a_ball_into_a",
	"hes_playing_with_the_confidence_of_someone_who_has_absolutely",
	"hes_released_that_bowl_with_the_confidence_of_a_man",
]


func _initialize() -> void:
	var script: Script = load("res://scripts/announcer.gd")
	var voice: Node = script.new()
	root.add_child(voice)
	call_deferred("_report", voice)


func _report(voice: Node) -> void:
	var loaded := int(voice.clip_count())
	var missing: PackedStringArray = PackedStringArray()
	for key in KEEP:
		if not bool(voice.has_clip(key)):
			missing.append(key)
	var pools: Dictionary = voice.POOLS
	var listed := {}
	for pool_name in pools.keys():
		for key in pools[pool_name]:
			listed[str(key)] = true
	for pool_name in NEED_POOLS:
		if not pools.has(pool_name):
			missing.append("%s_pool" % pool_name)
			continue
		var keys: Array = pools[pool_name]
		if keys.is_empty():
			missing.append("%s_pool" % pool_name)
	var leaked: PackedStringArray = PackedStringArray()
	for key in GONE:
		if bool(voice.has_clip(key)) or bool(listed.get(key, false)):
			leaked.append(key)
	var awful_keys: Array = pools.get("awful", [])
	for key in HARSH:
		if not awful_keys.has(key):
			missing.append(key)
		for pool_name in pools.keys():
			if str(pool_name) == "awful":
				continue
			if (pools[pool_name] as Array).has(key):
				leaked.append(key)
	var music_n := 0
	for name in PackedStringArray(["bgm_01.mp3", "bgm_02.mp3", "bgm_03.mp3"]):
		if ResourceLoader.exists("res://assets/audio/music/%s" % name):
			music_n += 1
	var said := str(voice.say("ditch", true))
	var show_said := str(voice.say("show", true))
	var jack_said := str(voice.say("jack", true))
	var finish_said := str(voice.say("finish", true))
	var ahead_said := str(voice.say("ahead", true))
	var behind_said := str(voice.say("behind", true))
	var lead_said := str(voice.say("lead_1", true))
	var last_said := str(voice.say("last_bowl", true))
	var banter_said := str(voice.say("banter", true))
	var end_win_said := str(voice.say("end_win", true))
	var end_lose_said := str(voice.say("end_lose", true))
	var open_said := str(voice.say("start_of_match", true))
	var end_match_said := str(voice.say("end_of_match", true))
	var file_n := int(voice.FILES.size())
	var scott := 0
	for name in PackedStringArray(["showtime.wav", "winner.wav", "you_win.wav", "great.wav"]):
		if ResourceLoader.exists("res://assets/audio/commentary/%s" % name):
			scott += 1
	print("ANNOUNCERCHECK clips=%d keep_missing=%d leaked=%d music=%d files=%d scott=%d said=%s show=%s jack=%s finish=%s ahead=%s behind=%s lead=%s last=%s banter=%s end_win=%s end_lose=%s open=%s end_match=%s" % [
		loaded, missing.size(), leaked.size(), music_n, file_n, scott, said, show_said, jack_said, finish_said, ahead_said, behind_said, lead_said, last_said, banter_said, end_win_said, end_lose_said, open_said, end_match_said,
	])
	if not missing.is_empty():
		print("MISSING %s" % ",".join(missing))
	if not leaked.is_empty():
		print("LEAKED %s" % ",".join(leaked))
	var ok: bool = (
		missing.is_empty()
		and leaked.is_empty()
		and loaded == 750
		and music_n == 3
		and said != ""
		and show_said != ""
		and jack_said != ""
		and finish_said != ""
		and ahead_said != ""
		and behind_said != ""
		and lead_said != ""
		and last_said != ""
		and banter_said != ""
		and end_win_said != ""
		and end_lose_said != ""
		and open_said != ""
		and end_match_said != ""
		and file_n == 750
		and scott == 0
	)
	quit(0 if ok else 2)
