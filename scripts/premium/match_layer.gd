extends "res://scripts/premium/screen.gd"

## Finding somebody to play. Bowls fly through the ring until one of them is
## yours to beat, then you both walk out. One line says what is going on.

const PACE := 5.2
const GAP := 146.0
var state := "search"
var _names: Array = []
var _at := 0.0
var _from := 0.0
var _to := 0.0
var _land := -1.0
var _rail: Control
var _bowls: Array = []
var _line: Label
var _sub: Label
var _fill: Control
var _keep: Label
var _middle: Label
var _ring_y := 200.0
var _passed := 0
var rival := {}


func attach(owner_menu) -> void:
	super(owner_menu)
	for ident in Kit.LENT:
		_names.append(ident)


func open(next: String) -> void:
	state = next
	_land = -1.0
	rebuild()


func build() -> void:
	_line = null
	_sub = null
	_fill = null
	_keep = null
	_middle = null
	_rail = null
	match state:
		"search", "land":
			_search()
		"versus":
			_versus()
		"friend":
			_friend()


func _rules() -> String:
	var opt: Dictionary = menu.live_options
	var ends := int(opt.get("ends", 0))
	if ends > 0:
		return "One end" if ends == 1 else "%d ends" % ends
	return "First to %d" % maxi(1, int(opt.get("points", 7)))


func _search() -> void:
	var k := W / 390.0
	var foot := H - B - 14.0
	var low := foot - 232.0
	var stand := minf(low - 18.0, 455.0 * k + T)
	hall(stand)
	_ring_y = stand - (421.0 - 206.0) * hall_k
	_rail = Kit.area(self, 0, _ring_y - 110.0, W, 220)
	_bowls.clear()
	for i in 5:
		_bowls.append(Kit.art(_rail, null, 0, 0, 150, 150))
	var glow := Kit.art(self, Kit.tex("ui/halo.png"), W * 0.5 - 170.0, _ring_y - 170.0, 340, 340)
	glow.modulate = Color(1, 1, 1, 0.5)
	# You are already out there, waiting on the grass.
	Kit.bowl(self, your_bowl(), W * 0.5 - 45.0, stand - 74.0, 90)
	column()
	head("Finding a match" if state == "search" else "Match found", _rules(), menu._cancel_live_search, "people" if menu.live_club_note != "" else "", menu.live_club_note.replace(" on now", ""))
	_line = Kit.text(col, "", 14, low, 362, 32, 24, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
	_sub = Kit.text(col, "", 14, low + 31.0, 362, 22, 14, Kit.SOFT, "bold", HORIZONTAL_ALIGNMENT_CENTER)
	if state == "search":
		Kit.plate(col, "track", 75, low + 62.0, 240, 14)
		_fill = Kit.plate(col, "bar_gold", 78, low + 65.0, 8, 8)
		var y := low + 94.0
		if menu.live_searching:
			Kit.big_button(col, "Play a club player now", 14, y, 362, 58, menu._play_club_ai, "gold", 20)
			var ask := Kit.button(col, "navy", 14, y + 72.0, 178, 50, menu._open_friends.bind("lobby"), "Invite a friend")
			Kit.text(ask.face, "Invite a friend", 0, 0, 178, 50, 15, Kit.WHITE, "extra", HORIZONTAL_ALIGNMENT_CENTER)
			var wait := Kit.button(col, "navy", 198, y + 72.0, 178, 50, menu._keep_looking, "Keep looking")
			_keep = Kit.text(wait.face, "", 0, 0, 178, 50, 15, Kit.WHITE, "extra", HORIZONTAL_ALIGNMENT_CENTER)
	_say()
	_lay_rail()


## What is true right now, in one line.
func _say() -> void:
	if _line == null:
		return
	if state == "land":
		_line.text = "Here they come"
		_sub.text = "A live player" if bool(rival.get("live", false)) else "Nobody live was free, so a club player steps in"
		return
	if not menu.live_searching:
		_line.text = "Finding a club player"
		_sub.text = ""
		return
	_line.text = "Looking for a live player" if menu.live_reached else "Calling the club"
	if _keep != null:
		_keep.text = "Keep looking" if menu.live_auto else "Bring one in"
	var left: float = menu.live_left
	_sub.text = "A club player steps in after %d" % int(ceil(left)) if menu.live_auto else "Waiting as long as it takes, %d:%02d" % [int(menu.live_clock) / 60, int(menu.live_clock) % 60]
	if _fill != null:
		var part: float = menu.live_part if menu.live_auto else 0.5 + 0.5 * sin(menu.live_clock * 1.6)
		_fill.size.x = lerpf(8.0, 234.0, clampf(part, 0.0, 1.0)) * Kit.S


## Slow the bowls down so that this one stops in the ring.
func land(who: Dictionary, secs: float) -> void:
	rival = who
	state = "land"
	rebuild()
	var ident: String = who["bowl"]
	var stop := int(ceil(_at)) + 5
	_names[stop % _names.size()] = ident
	_from = _at
	_to = float(stop)
	_land = 0.0
	create_tween().tween_property(self, "_land", 1.0, secs)


func meet(who: Dictionary) -> void:
	rival = who
	state = "versus"
	rebuild()


func _process(delta: float) -> void:
	if not is_visible_in_tree() or _rail == null:
		return
	if state == "land":
		_at = lerpf(_from, _to, 1.0 - pow(1.0 - clampf(_land, 0.0, 1.0), 2.6))
	else:
		_at += PACE * delta * (0.45 if menu._effects_off() else 1.0)
		_say()
	var now := int(round(_at))
	if now != _passed:
		_passed = now
		if menu.feel != null and state == "land":
			menu.feel.tap()
	_lay_rail()


func _lay_rail() -> void:
	if _rail == null:
		return
	var near := int(round(_at))
	for i in 5:
		var step := near + i - 2
		var off := float(step) - _at
		var close := clampf(1.0 - absf(off) * 0.62, 0.0, 1.0)
		var side := lerpf(64.0, 176.0, close) * Kit.S
		var bowl: TextureRect = _bowls[i]
		bowl.texture = Kit.bowl_tex(_names[posmod(step, _names.size())])
		bowl.size = Vector2(side, side)
		bowl.position = Vector2((W * 0.5 + off * GAP) * Kit.S - side * 0.5, 110.0 * Kit.S - side * 0.5)
		bowl.pivot_offset = bowl.size * 0.5
		bowl.rotation = off * 1.5
		bowl.modulate = Color(1, 1, 1, clampf(0.10 + close * 1.1, 0.0, 1.0))
		bowl.z_index = 1 if absf(off) < 0.5 else 0


func _pair(y: float, h: float, waiting: bool) -> Array:
	var me := versus_card(col, 14, y, h, "tier_international", your_bowl(), str(menu.profile.player_name), menu.ranked.rating(), "")
	var them: Control
	if waiting:
		them = mystery_card(col, 204, y, h, "Your friend" if str(rival.get("name", "")) == str(menu.live_table_code) else str(rival.get("name", "Your friend")))
		(them.get_child(them.get_child_count() - 1) as Label).text = "On their way"
	else:
		them = versus_card(col, 204, y, h, "tier_national", str(rival.get("bowl", "")), str(rival.get("name", "")), int(rival.get("rating", 1000)), str(rival.get("line", "")), str(rival.get("name", "")))
	return [me, them]


func _versus() -> void:
	var foot := H - B - 24.0
	var h := clampf(H * 0.32, 226.0, 266.0)
	var y := T + 100.0 + maxf(0.0, (foot - T - 100.0 - h - 130.0) * 0.72)
	hall(y + h + 46.0, 0.8)
	column()
	Kit.foil(Kit.text(col, "Match found" if bool(rival.get("live", false)) else "Club player", 10, maxf(T + 20.0, y - 96.0), 370, 50, 38, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER))
	var both := _pair(y, h, false)
	_middle = Kit.text(col, "VS", 125, y + versus_y(h, 80.0), 140, 80, 56, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
	Kit.foil(_middle)
	_middle.pivot_offset = _middle.size * 0.5
	var facts := [
		["Match", _rules().replace("First to", "To")],
		["Bowls", "%d each" % menu._bowls_each_for(int(menu.live_options.get("players", 2)))],
		["Each shot", "30 sec"],
		["Ditch", "On" if bool(menu.live_options.get("ditch", true)) else "Off"],
	]
	var top := minf(y + h + 34.0, foot - 90.0)
	Kit.plate(col, "card", 14, top, 362, 84)
	for i in 4:
		Kit.text(col, facts[i][0], 14.0 + 90.5 * i, top + 14.0, 90, 20, 12.5, Kit.SOFT, "bold", HORIZONTAL_ALIGNMENT_CENTER)
		Kit.text(col, facts[i][1], 14.0 + 90.5 * i, top + 35.0, 90, 30, 19, Kit.GOLD, "black", HORIZONTAL_ALIGNMENT_CENTER)
	if menu._effects_off() or not is_inside_tree():
		return
	# In from either side, and the letters land as they meet.
	var move := create_tween().set_parallel(true)
	for i in 2:
		var card: Control = both[i]
		var home := card.position.x
		card.position.x = home + (-260.0 if i == 0 else 260.0) * Kit.S
		move.tween_property(card, "position:x", home, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_middle.scale = Vector2(3.0, 3.0)
	_middle.modulate.a = 0.0
	move.tween_property(_middle, "scale", Vector2.ONE, 0.30).set_delay(0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	move.tween_property(_middle, "modulate:a", 1.0, 0.10).set_delay(0.24)
	_sparks(y + versus_y(h, 0.0))


func count(number: String) -> void:
	if _middle == null:
		return
	_middle.text = number
	_middle.scale = Vector2(1.9, 1.9)
	create_tween().tween_property(_middle, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _sparks(y: float) -> void:
	var burst := CPUParticles2D.new()
	burst.texture = Kit.tex("match/spark.webp")
	burst.position = Vector2(195.0, y) * Kit.S
	burst.one_shot = true
	burst.explosiveness = 0.95
	burst.amount = 46
	burst.lifetime = 0.9
	burst.spread = 180.0
	burst.gravity = Vector2(0, 520)
	burst.initial_velocity_min = 160.0
	burst.initial_velocity_max = 620.0
	burst.scale_amount_min = 0.10
	burst.scale_amount_max = 0.42
	burst.color = Color(1.0, 0.82, 0.36)
	burst.emitting = false
	col.add_child(burst)
	burst.create_tween().tween_property(burst, "emitting", true, 0.0).set_delay(0.30)


func _friend() -> void:
	var here := bool(menu.live_found_live)
	var hosting: bool = menu.live_mode == "host"
	var by_code: bool = hosting and str(rival.get("name", "")) == str(menu.live_table_code)
	var foot := H - B - 14.0
	var h := clampf(H * 0.30, 210.0, 256.0)
	var y := T + 100.0 + maxf(0.0, (foot - T - h - 360.0) * 0.4)
	hall(y + h + 46.0, 0.85)
	column()
	head("Play a friend", _rules(), menu._cancel_live_search)
	_pair(y, h, not here)
	Kit.foil(Kit.text(col, "VS", 135, y + versus_y(h, 60.0), 120, 60, 46, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER))
	y += h + 30.0
	var who := str(rival.get("name", "Your friend"))
	var title := "They're in" if here else ("Holding the rink" if hosting else "Stepping onto the rink")
	Kit.text(col, title, 14, y, 362, 34, 25, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
	var words := "Opening the green." if here else ("The match starts when you both land." if not hosting else ("Send them this code, then stay here until they join." if by_code else "%s has been asked. Stay here, the match starts the moment they join." % who))
	Kit.wrap(Kit.text(col, words, 34, y + 36.0, 322, 44, 15, Kit.SOFT, "bold", HORIZONTAL_ALIGNMENT_CENTER))
	y += 94.0
	if hosting and not here:
		var share := Kit.button(col, "gold", 14, y, 362, 64, menu._copy_live_code, "Copy the code")
		var code := str(menu.live_table_code if menu.live_table_code != "" else menu.room_code)
		Kit.text(share.face, code, 22, 0, 200, 62, 28, Kit.GOLD_INK)
		Kit.text(share.face, "Copy", 236, 0, 104, 62, 18, Color("#5A3A06"), "extra", HORIZONTAL_ALIGNMENT_RIGHT)
	Kit.big_button(col, "Leave the rink", 14, foot - 50.0, 362, 50, menu._cancel_live_search, "navy", 16)
