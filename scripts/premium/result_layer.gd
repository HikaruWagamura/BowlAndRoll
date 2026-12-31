extends "res://scripts/premium/screen.gd"

## What a match was worth. Opens over the menu after a rated or career game,
## then hands over to the rank up when there is one.

var night := {}
var stage := "result"
var _count := 0.0
var _number: Label
var _togo: Label
var _bar_box: Control
var _tween: Tween
var _again := Callable()


func open(result: Dictionary, again: Callable) -> void:
	night = result
	_again = again
	stage = "result"
	visible = true
	rebuild()
	_climb()


## The club has done its own sum. Use its number, not the phone's guess.
func correct(after: int, delta: int) -> void:
	if not visible or stage != "result" or not bool(night.get("rated", false)):
		return
	if int(night.get("after", 0)) == after:
		return
	night["after"] = after
	night["delta"] = delta
	rebuild()


func build() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	if stage == "rank":
		_rank_up()
	else:
		_result()


func _result() -> void:
	var won := bool(night.get("won", false))
	var drawn := int(night.get("you", 0)) == int(night.get("them", 0))
	var rated := bool(night.get("rated", false))
	var k := W / 390.0
	var low := H - B - 18.0 - 50.0 - 15.0 - 58.0
	var facts_y := low - 90.0
	var mid_y := facts_y - (112.0 if rated else 0.0) - (0.0 if not night.has("ask") else 72.0)
	var card_y := mid_y - 94.0
	var hero_h := maxf(440.0, card_y + 60.0) * k
	Kit.art(self, Kit.tex("scenes/result.webp" if won else "scenes/hall.webp"), 0, 0, W, hero_h, "cover").modulate = Color.WHITE if won else Color(0.62, 0.66, 0.8)
	Kit.fade(self, 0, 0, W, 170, Color(0.02, 0.04, 0.125, 0.8), Color(0.02, 0.04, 0.125, 0))
	Kit.fade(self, 0, hero_h - 190.0, W, 192, Color(Kit.NIGHT, 0), Kit.NIGHT)
	column()
	var title := "Victory" if won else ("Drawn" if drawn else "Beaten")
	Kit.foil(Kit.text(col, title, 10, T + 16.0, 370, 66, 54, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER), "gold" if won else "steel")

	var rival := str(night.get("rival", "Club"))
	Kit.plate(col, "card", 14, card_y, 362, 80)
	Kit.bowl(col, your_bowl(), 22, card_y + 2.0, 58)
	Kit.text(col, "You", 84, card_y, 46, 80, 16)
	Kit.text(col, "%d" % int(night.get("you", 0)), 122, card_y, 60, 80, 38, Kit.GOLD if won else Color("#A9BCEE"), "black", HORIZONTAL_ALIGNMENT_RIGHT)
	Kit.text(col, "\u2013", 184, card_y, 22, 80, 26, Color("#7F97DB"), "black", HORIZONTAL_ALIGNMENT_CENTER)
	Kit.text(col, "%d" % int(night.get("them", 0)), 208, card_y, 60, 80, 38, Color("#A9BCEE") if won else Kit.WHITE)
	Kit.text(col, rival.split(" ")[0], 246, card_y, 62, 80, 16, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_RIGHT)
	Kit.bowl(col, str(night.get("rival_bowl", "")), 312, card_y + 2.0, 58, rival)

	if rated:
		_rating_card(mid_y)
	if night.has("ask"):
		var ask_y := mid_y + (112.0 if rated else 0.0)
		var done := bool(night.get("ask_done", false))
		Kit.plate(col, "green" if done else "card", 14, ask_y, 362, 60)
		Kit.text(col, str(night["ask"]), 28, ask_y + 8.0, 250, 24, 15)
		Kit.text(col, "Done. The captain pays up" if done else "Not tonight", 28, ask_y + 30.0, 250, 20, 13, Kit.WHITE if done else Kit.SOFT, "bold")
		if done:
			Kit.coin(col, 300, ask_y + 20.0, 20)
			Kit.text(col, str(int(night.get("ask_gold", 0))), 325, ask_y, 44, 60, 18, Kit.GOLD)

	var closest := float(night.get("closest", -1.0))
	var facts := [["%.2f m" % closest if closest >= 0.0 else "None", "closest bowl"], [str(int(night.get("touchers", 0))), "touchers"], [str(int(night.get("best_end", 0))), "best end"]]
	for i in facts.size():
		var x := 14.0 + 124.0 * i
		Kit.plate(col, "card", x, facts_y, 114, 72)
		Kit.foil(Kit.text(col, str(facts[i][0]), x, facts_y + 10.0, 114, 32, 24, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER))
		Kit.text(col, str(facts[i][1]), x, facts_y + 42.0, 114, 20, 13, Color("#C9D8FF"), "bold", HORIZONTAL_ALIGNMENT_CENTER)

	Kit.big_button(col, "Play another" if _again.is_valid() else "Carry on", 14, low, 362, 58, _next.bind(true))
	Kit.big_button(col, "See the table" if bool(night.get("career", false)) else ("See the league" if rated else "Back to the club"), 14, low + 73.0, 362, 50, _next.bind(false), "navy", 16)


func _rating_card(y: float) -> void:
	var before := int(night.get("before", 1000))
	var after := int(night.get("after", before))
	var shown := int(round(lerpf(float(before), float(after), _count)))
	Kit.plate(col, "goldcard", 14, y, 362, 98)
	Kit.crest(col, Ranked.tier(before), 16, y, 98)
	var w := Kit.width_of(str(maxi(before, after)), 40.0)
	_number = Kit.text(col, str(shown), 118, y + 8.0, w + 26.0, 46, 40)
	var delta := after - before
	Kit.text(col, Kit.signed(delta), 118.0 + w + 14.0, y + 16.0, 90, 34, 24, Kit.UP if delta >= 0 else Kit.DOWN)
	Kit.plate(col, "track", 118, y + 54.0, 240, 16)
	_bar_box = Kit.plate(col, "bar_gold", 121, y + 57.0, maxf(10.0, 234.0 * Ranked.progress(shown)), 10)
	_togo = Kit.text(col, _to_go(shown), 118, y + 72.0, 240, 20, 13, Kit.GOLD_SOFT, "extra")


func _to_go(rating: int) -> String:
	var next := Ranked.next_of(rating)
	return "The top rank there is" if next.is_empty() else "%d to %s" % [int(next["min"]) - rating, str(next["name"])]


func _climb() -> void:
	if _tween != null:
		_tween.kill()
	_count = 0.0
	if not bool(night.get("rated", false)):
		return
	_tween = create_tween()
	_tween.tween_interval(0.45)
	_tween.tween_method(_set_count, 0.0, 1.0, 1.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _set_count(value: float) -> void:
	_count = value
	if stage != "result" or _number == null or not is_instance_valid(_number) or not _number.is_inside_tree():
		return
	var before := int(night.get("before", 1000))
	var shown := int(round(lerpf(float(before), float(int(night.get("after", before))), value)))
	_number.text = str(shown)
	_togo.text = _to_go(shown)
	_bar_box.size.x = maxf(10.0, 234.0 * Ranked.progress(shown)) * Kit.S


func _next(again: bool) -> void:
	menu._tap()
	var before := int(night.get("before", 0))
	var after := int(night.get("after", 0))
	if stage == "result" and bool(night.get("rated", false)) and Ranked.tier_index(after) > Ranked.tier_index(before):
		stage = "rank"
		night["again"] = again
		_content = null
		rebuild()
		if menu.feel != null and menu.feel.has_method("rank_up"):
			menu.feel.rank_up()
		return
	_leave(bool(night.get("again", again)) if stage == "rank" else again)


func _leave(again: bool) -> void:
	visible = false
	if again and _again.is_valid():
		_again.call()
	elif bool(night.get("career", false)):
		menu._show("career" if again else "career_table")
	elif bool(night.get("rated", false)) and not again:
		menu._show("rankings")
	else:
		menu._show(str(night.get("back", "home")))


func _see_ranks() -> void:
	menu._tap()
	visible = false
	menu._show("ranks")


func _rank_up() -> void:
	var after := int(night.get("after", 1000))
	var tier := Ranked.tier(after)
	var k := maxf(W / 390.0, H / 844.0)
	Kit.art(self, Kit.tex("scenes/hall.webp"), (W - 675.0 * k) * 0.5, -24.0, 675.0 * k, 866.0 * k, "cover")
	Kit.fade(self, 0, H * 0.45, W, H * 0.55, Color(Kit.NIGHT, 0), Kit.NIGHT)
	column()
	var low := H - B - 20.0 - 50.0 - 15.0 - 58.0
	var side := clampf(low - T - 250.0, 220.0, 400.0)
	Kit.text(col, "You have gone up a rank", 10, T + 34.0, 370, 30, 20, Kit.WHITE, "extra", HORIZONTAL_ALIGNMENT_CENTER)
	var y := T + 74.0
	var crest := Kit.crest(col, tier, (390.0 - side) * 0.5, y, side)
	y += side + 4.0
	Kit.foil(Kit.text(col, str(Ranked.ClubRating.division_name(after)), 6, y, 378, 72, 56, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER))
	var gold := int(night.get("rank_gold", 0))
	var words := "Rating %d" % after
	var w := Kit.width_of(words, 16.0, "extra") + 32.0
	var gold_w := Kit.width_of(str(gold), 16.0, "extra") + 58.0 if gold > 0 else 0.0
	var x := 195.0 - (w + (gold_w + 9.0 if gold > 0 else 0.0)) * 0.5
	Kit.plate(col, "card", x, y + 84.0, w, 42)
	Kit.text(col, words, x, y + 84.0, w, 42, 16, Kit.WHITE, "extra", HORIZONTAL_ALIGNMENT_CENTER)
	if gold > 0:
		x += w + 9.0
		Kit.plate(col, "card", x, y + 84.0, gold_w, 42)
		Kit.coin(col, x + 15.0, y + 96.0, 18)
		Kit.text(col, str(gold), x + 40.0, y + 84.0, gold_w - 44.0, 42, 16, Kit.GOLD, "extra")
	Kit.big_button(col, "Carry on", 14, low, 362, 58, _next.bind(true))
	Kit.big_button(col, "See all ten ranks", 14, low + 73.0, 362, 50, _see_ranks, "navy", 16)
	crest.pivot_offset = crest.size * 0.5
	crest.scale = Vector2(1.7, 1.7)
	crest.modulate.a = 0.0
	var pop := create_tween().set_parallel(true)
	pop.tween_property(crest, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop.tween_property(crest, "modulate:a", 1.0, 0.18)
