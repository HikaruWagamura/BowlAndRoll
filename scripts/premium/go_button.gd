extends RefCounted

## The gold "Play again" at the end of a Range or Crazy Bowls round. It always
## says what the next go costs before you press it.

const Kit := preload("res://scripts/premium/premium_kit.gd")


static func put(parent: Control, y: float, game: String, press: Callable) -> Button:
	var profile = parent.get_tree().root.get_meta("flickdisc_profile", null)
	var price: int = int(profile.go_price(game)) if profile != null else 0
	var enough: bool = profile == null or int(profile.gold()) >= price
	var spoken := "Play again" if price == 0 else "Play again for %d gold" % price
	var nothing := func() -> void: pass
	var go := Kit.button(parent, "", 14, y, 362, 60, press if enough else nothing, spoken)
	Kit.art(go.face, Kit.tex("ui/play_gold.webp"), -34, -34, 430, 128, "fill")
	var title := "Play again" if price == 0 else "Play again for %d" % price
	var wide := Kit.width_of(title, 22.0)
	var at := 181.0 - (wide + (28.0 if price > 0 else 0.0)) * 0.5
	var ink: Array = [Kit.text(go.face, title, at, 5, wide + 6.0, 28, 22, Kit.GOLD_INK)]
	if price > 0:
		Kit.coin(go.face, at + wide + 6.0, 9, 21)
	ink.append(Kit.text(go.face, line(profile, game), 0, 32, 362, 20, 13, Kit.GOLD_INK, "extra", HORIZONTAL_ALIGNMENT_CENTER))
	for label in ink:
		label.remove_theme_color_override("font_shadow_color")
	if not enough:
		go.face.modulate = Color(0.62, 0.62, 0.68)
	return go


static func line(profile, game: String) -> String:
	if profile == null:
		return ""
	var left: int = profile.free_goes(game)
	if left > 0:
		return "%d free %s left today" % [left, "go" if left == 1 else "goes"]
	if int(profile.gold()) < int(profile.go_price(game)):
		return "Not enough gold. Free goes return tomorrow"
	return "Free goes return tomorrow"


## The same, short enough for a tile.
static func short(profile, game: String) -> String:
	var left: int = profile.free_goes(game)
	if left > 0:
		return "%d free today" % left
	return "%d gold a go" % int(profile.go_price(game))
