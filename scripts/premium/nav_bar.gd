extends Control

## The tab bar. Six places, with the one you are in lifted out of the bar.

const Kit := preload("res://scripts/premium/premium_kit.gd")
const TABS := [
	["home", "Home", "nav/n_home.webp"],
	["rankings", "Ranked", ""],
	["career", "Career", "nav/cup.webp"],
	["customise", "Bowls", ""],
	["shop", "Shop", "nav/n_shop.webp"],
	["profile", "Me", ""],
]
## Pages that belong under a tab without being its front page.
const UNDER := {"rank_home": "rankings", "ranks": "rankings", "career_table": "career", "season_end": "career", "settings": "profile"}

var _go: Callable
var _current := ""
var _crest := "vice"
var _bowl := "royal"
var _foot := 0.0
## Your picture, or your letter on your colour.
var _me := {}


func attach(go: Callable) -> void:
	_go = go
	mouse_filter = MOUSE_FILTER_STOP


func paint(current: String, crest: String, bowl: String, foot: float, me: Dictionary = {}) -> void:
	_current = str(UNDER.get(current, current))
	_crest = crest
	_bowl = bowl
	_foot = foot
	_me = me
	_draw_tabs()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and _go.is_valid():
		_draw_tabs()


func _draw_tabs() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var wide := size.x / Kit.S
	Kit.plate(self, "nav", 0, 0, wide, size.y / Kit.S)
	var left := maxf(8.0, (wide - 460.0) * 0.5)
	var each := (wide - left * 2.0) / float(TABS.size())
	for i in TABS.size():
		var ident := str(TABS[i][0])
		var on := ident == _current
		var hit := Kit.button(self, "", left + each * i, 0, each, 80, _go.bind(ident), str(TABS[i][1]))
		if on:
			Kit.plate(hit.face, "nav_on", 3, 3, each - 6.0, 72)
		var side := 50.0 if on else 34.0
		var y := -3.0 if on else 16.0
		var x := (each - side) * 0.5
		var image: Texture2D = Kit.tex(str(TABS[i][2])) if str(TABS[i][2]) != "" else null
		if ident == "rankings":
			image = Kit.tex("crests/crest_%s.webp" % _crest)
		elif ident == "customise":
			image = Kit.bowl_tex(_bowl)
		if ident == "profile":
			_draw_me(hit.face, x, y, side)
		else:
			Kit.art(hit.face, image, x, y, side, side)
		Kit.text(hit.face, str(TABS[i][1]), 0, 52, each, 20, 12, Kit.WHITE if on else Color("#AFC2F0"), "extra", HORIZONTAL_ALIGNMENT_CENTER)


func _draw_me(parent: Control, x: float, y: float, side: float) -> void:
	var d := side * 0.86
	var gap := (side - d) * 0.5
	var disc := Panel.new()
	disc.mouse_filter = MOUSE_FILTER_IGNORE
	disc.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var skin := StyleBoxFlat.new()
	skin.bg_color = _me.get("fill", Kit.GOLD)
	skin.set_corner_radius_all(int(d * Kit.S * 0.5))
	disc.add_theme_stylebox_override("panel", skin)
	Kit.put(parent, disc, x + gap, y + gap, d, d)
	var photo: Texture2D = _me.get("photo", null)
	if photo != null:
		Kit.art(disc, photo, 0, 0, d, d, "cover")
	else:
		var letter := Kit.text(disc, str(_me.get("letter", "")), 0, 0, d, d, d * 0.52, _me.get("ink", Kit.GOLD_INK), "black", HORIZONTAL_ALIGNMENT_CENTER)
		letter.remove_theme_color_override("font_shadow_color")
