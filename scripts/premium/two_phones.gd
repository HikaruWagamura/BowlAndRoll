extends Node

## Scratch only. One of two phones playing each other through a private club.

var main
var who := "Ada"
var plan := "even"
var _last := Vector3.ZERO
var _busy := false
var _count := 0
var _said := ""


func _arg(key: String, other: String) -> String:
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--%s=" % key):
			return str(a).substr(key.length() + 3)
	return other


func run(owner_main) -> void:
	main = owner_main
	who = _arg("name", "Ada")
	plan = _arg("plan", "even")
	main.profile.player_name = who
	main.profile.name_claimed = true
	main.profile.device = "phone-%s" % who
	await get_tree().create_timer(1.0).timeout
	main.menu._launch_live()
	main.menu.live_options["ends"] = 2
	main.menu.live_net.club_peer_left.connect(func() -> void: say("PEER LEFT signal"))
	var t := 0.0
	while main.current == null and t < 60.0:
		await get_tree().create_timer(0.1).timeout
		t += 0.1
	var g = main.current
	if g == null:
		say("FAIL no match")
		get_tree().quit(1)
		return
	say("START opponent=%s host=%s rival=%s weather=%s" % [g.opponent, g.live_host, g.live_rival, JSON.stringify(g.weather.to_dict())])
	if str(g.opponent) != "live":
		say("FAIL not live")
		get_tree().quit(1)
		return
	main.current.match_decided.connect(func(won: bool) -> void: say("DECIDED won=%s" % won))
	_play(g)


func say(line: String) -> void:
	print("TWO %s %s" % [who, line])


func _physics_process(_d: float) -> void:
	var g = main.current if main != null else null
	if g == null or not is_instance_valid(g) or g.disc == null:
		return
	var now: bool = g.disc.shot_in_progress
	if now:
		_last = g.disc.global_position
	if _busy and not now:
		_count += 1
		_note(g, _count)
	_busy = now


func _note(g, n: int) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var spots := []
	for b in g.settled:
		if is_instance_valid(b):
			spots.append("%.3f,%.3f" % [b.global_position.x, b.global_position.z])
	var j: Vector3 = g.jack.global_position if g.jack != null else Vector3.ZERO
	say("REST %02d end=%d throw=%d ball=%.3f,%.3f jack=%.3f,%.3f score=%d-%d head=%s" % [n, g.end_number, g.throw_index, _last.x, _last.z, j.x, j.z, g.you_points, g.them_points, " ".join(spots)])


func _play(g) -> void:
	var began := Time.get_ticks_msec()
	var shot := 0
	var stuck := 0.0
	while is_instance_valid(g) and Time.get_ticks_msec() - began < 420000:
		await get_tree().create_timer(0.25).timeout
		if not is_instance_valid(g):
			break
		var state := "turn=%s flying=%s jack=%s left=%d done=%s status=%s" % [g._my_live_turn(), g.disc.shot_in_progress, g.delivering_jack, g.throws_left, g.match_complete, g.ui.status_label.text.left(40)]
		stuck = stuck + 0.25 if _said == state.left(60) else 0.0
		_said = state.left(60)
		if stuck > 45.0:
			say("STUCK %s" % state)
			break
		if g.match_complete:
			say("COMPLETE %d-%d mine=%d theirs=%d title=%s | %s | %s button=%s rating=%d" % [g.you_points, g.them_points, g._your_points(), g._their_points(), g.ui.summary_title.text, g.ui.summary_shots.text, g.ui.summary_detail.text.replace("\n", " / "), g.ui.next_button.text, main.profile.club_rating])
			if DisplayServer.get_name() != "headless":
				await get_tree().create_timer(1.0).timeout
				await RenderingServer.frame_post_draw
				var pic := get_viewport().get_texture().get_image()
				pic.resize(540, int(540.0 * pic.get_height() / pic.get_width()))
				print("PIC over.jpg %s" % Marshalls.raw_to_base64(pic.save_jpg_to_buffer(0.85)))
			await get_tree().create_timer(6.0).timeout
			break
		if g.throws_left <= 0 and not g.delivering_jack:
			if g.disc.shot_in_progress or not g._end_counted or (plan == "slow" and who == "Bob"):
				continue
			await get_tree().create_timer(3.0).timeout
			if is_instance_valid(g) and g.throws_left <= 0 and g._end_counted and not g.disc.shot_in_progress and not g.match_complete:
				say("NEXT END")
				g._on_next_level_requested()
			continue
		if g._my_live_turn() and not g.disc.shot_in_progress and str(g.gesture.phase) != "busy":
			shot += 1
			if who == "Bob" and shot == {"leave": 2, "leavelate": 4}.get(plan, 99):
				say("HANGS UP")
				get_tree().quit()
				return
			var want: float = 26.0 if g.delivering_jack else float(g.jack_length) + [0.4, -0.6, 1.1, 0.0][shot % 4]
			g.gesture.direct_hold = g.gesture.anchor
			g.gesture.direct_aim = Vector3([0.012, -0.02, 0.03, 0.0][shot % 4], 0.0, -1.0).normalized()
			g._on_shot_fired(g.disc.weight_for_length(want, 0.0), 0.0)
			say("FIRES %d jack=%s" % [shot, g.delivering_jack])
			await get_tree().create_timer(0.6).timeout
	if is_instance_valid(g) and g.match_complete:
		g.ui.leave_requested.emit()
		await get_tree().create_timer(2.0).timeout
		say("BACK HOME menu=%s rating=%d" % [main.current == null, main.profile.club_rating])
	say("END OF PLAN")
	get_tree().quit()
