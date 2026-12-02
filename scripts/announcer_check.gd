extends SceneTree

## Headless: announcer keepers load, gore keys stay out of pools.
##   godot --headless --path . --script res://scripts/announcer_check.gd

const KEEP := [
	"ooh_thats_gotta_hurt",
	"somebody_call_a_doctor",
	"how_embarrassing",
	"ha_ha_clean_up_on_aisle_4",
	"that_definitely_shouldnt_bend_that_way",
	"thats_gonna_leave_a_mark",
	"holy_crap_what_a_beating",
	"are_you_not_entertained",
	"the_human_body_is_a_fragile_thing",
	"well_thats_unfortunate",
	"what_a_snoozefest",
	"come_on_do_something",
	"and_thats_why_i_love_my_job",
	"that_looks_painful",
	"i_definitely_heard_a_crack",
	"more_resistance_from_a_used_tissue",
	"honestly_what_are_we_even_doing_here",
	"that_is_what_we_call_some_weak_sauce",
	"boo",
]

const SKIP := [
	"hope_you_got_insurance_for_that_face",
	"one_way_ticket_to_the_nursing_home",
	"desensitized_as_a_corpse",
	"human_anatomy_101_chapter_1",
	"viewer_discretion_is_advised",
	"and_i_call_that_move_the_feeding_tube",
	"instant_vegetable",
	"fist_acquainted_with_that_face",
	"the_cleanup_crew_will_be_getting_a_raise",
	"sticks_and_stones_but_also_fists",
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
	if not bool(listed.get("that_definitely_shouldnt_bend_that_way", false)):
		missing.append("side_ditch_pool")
	if not bool(listed.get("the_human_body_is_a_fragile_thing", false)):
		missing.append("fragile_pool")
	var leaked: PackedStringArray = PackedStringArray()
	for key in SKIP:
		if key == "that_definitely_shouldnt_bend_that_way":
			continue
		if bool(listed.get(key, false)):
			leaked.append(key)
	var music_n := 0
	for name in PackedStringArray(["bgm_01.mp3", "bgm_02.mp3", "bgm_03.mp3"]):
		if ResourceLoader.exists("res://assets/audio/music/%s" % name):
			music_n += 1
	var said := str(voice.say("ditch", true))
	var file_n := int(voice.FILES.size())
	print("ANNOUNCERCHECK clips=%d keep_missing=%d leaked=%d music=%d files=%d said=%s" % [
		loaded, missing.size(), leaked.size(), music_n, file_n, said,
	])
	if not missing.is_empty():
		print("MISSING %s" % ",".join(missing))
	if not leaked.is_empty():
		print("LEAKED %s" % ",".join(leaked))
	var ok: bool = missing.is_empty() and leaked.is_empty() and loaded >= KEEP.size() and music_n == 3 and said != "" and file_n == 29
	quit(0 if ok else 2)
