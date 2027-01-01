extends Control

## The tab bar. It floats above the page, with your own bowl set in the middle.

const Kit := preload("res://scripts/premium/premium_kit.gd")
## Room it takes, the strip of bar inside that, and where the strip starts.
const TALL := 88.0
const STRIP := 74.0
const LIFT := 4.0
const RING := 64.0
const TABS := [
	["home", "Home", "home"],
	["rankings", "Ranked", "shield"],
	["customise", "My bowls", ""],
	["shop", "Shop", "bag"],
	["profile", "Me", "me"],
]
## Pages that belong under a tab without being its front page.
const UNDER := {"rank_home": "rankings", "ranks": "rankings", "career": "home", "career_table": "home", "season_end": "home", "settings": "profile"}

var _go: Callable
var _current := ""
var _bowl := "royal"


func attach(go: Callable) -> void:
	_go = go
	mouse_filter = MOUSE_FILTER_STOP


func paint(current: String, _crest: String, bowl: String, _foot: float, _me: Dictionary = {}) -> void:
	_current = str(UNDER.get(current, current))
	_bowl = bowl
	_draw_tabs()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and _go.is_valid():
		_draw_tabs()


func _draw_tabs() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var wide := size.x / Kit.S
	var high := size.y / Kit.S
	Kit.fade(self, 0, -18, wide, 50, Color(Kit.NIGHT, 0), Kit.NIGHT)
	var floor_rect := ColorRect.new()
	floor_rect.color = Kit.NIGHT
	floor_rect.mouse_filter = MOUSE_FILTER_IGNORE
	Kit.put(self, floor_rect, 0, 31.5, wide, high - 31.5)
	var bar := minf(wide - 24.0, 480.0)
	var left := (wide - bar) * 0.5
	Kit.plate(self, "navbar", left, LIFT, bar, STRIP)
	var each := (bar - 8.0) / float(TABS.size())
	for i in TABS.size():
		var ident := str(TABS[i][0])
		var on := ident == _current
		var hit := Kit.button(self, "", left + 4.0 + each * i, LIFT, each, STRIP, _go.bind(ident), str(TABS[i][1]))
		if ident == "customise":
			var at := Vector2(each - RING, STRIP - RING) * 0.5
			var air := RING * 18.0 / 66.0
			if on:
				Kit.art(hit.face, Kit.tex("ui/halo.png"), at.x - 26.0, at.y - 26.0, RING + 52.0, RING + 52.0).modulate = Color(1.0, 0.82, 0.36, 0.8)
			Kit.art(hit.face, Kit.tex("nav/ring.webp"), at.x - air, at.y - air, RING + air * 2.0, RING + air * 2.0)
			Kit.art(hit.face, Kit.bowl_tex(_bowl), at.x + 2.0, at.y + 2.0, RING - 4.0, RING - 4.0)
			continue
		var side := 38.0 if on else 33.0
		if on:
			Kit.art(hit.face, Kit.tex("ui/halo.png"), each * 0.5 - 34.0, -8, 68, 68).modulate = Color(1.0, 0.78, 0.30, 0.55)
		Kit.art(hit.face, Kit.tex("nav/i_%s_%s.webp" % [TABS[i][2], "gold" if on else "steel"]), (each - side) * 0.5, 27.0 - side * 0.5, side, side)
		Kit.text(hit.face, str(TABS[i][1]), 0, 46, each, 20, 12, Color("#FFD765") if on else Color("#C3D0F6"), "extra", HORIZONTAL_ALIGNMENT_CENTER)
