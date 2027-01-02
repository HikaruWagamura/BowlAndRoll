extends "res://scripts/premium/screen.gd"

## The small questions: pick a picture, an invite, are you sure.

var kind := ""
var options := {}


func open(what: String, with: Dictionary = {}) -> void:
	kind = what
	options = with
	rebuild()


func rebuild() -> void:
	super()
	# Pop-ups sit over the page, so the solid night behind a page goes.
	if get_child_count() > 0 and get_child(0) is ColorRect:
		get_child(0).visible = false


func build() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	match kind:
		"face":
			_faces()
		"invite":
			_invite()
		"ask":
			_ask()


func _shut() -> void:
	menu._tap()
	(get_parent() as Control).visible = false


func _faces() -> void:
	var LiveFaces = menu.LiveFaces
	var sheet := dim_sheet(394.0, "Your picture", _shut)
	for i in LiveFaces.FACE_COLORS.size():
		var fill: Color = LiveFaces.color_at(i)
		var x := 28.0 + 86.0 * float(i % 4)
		var y := 60.0 + 86.0 * floorf(i / 4.0)
		var hit := Kit.button(sheet, "", x, y, 76, 76, menu._pick_face.bind(i), "Colour %d" % (i + 1))
		var on: bool = int(menu.profile.face_id) == i and not menu.profile.face_photo
		Kit.picture(hit.face, null, 0, 0, 76, 76, 38, Kit.GOLD if on else Color(1, 1, 1, 0.25))
		Kit.picture(hit.face, null, 4.0 if on else 2.0, 4.0 if on else 2.0, 68.0 if on else 72.0, 68.0 if on else 72.0, 38, fill)
		var mark := Kit.text(hit.face, menu._initial(), 0, 0, 76, 76, 34, LiveFaces.ink_for(fill), "black", HORIZONTAL_ALIGNMENT_CENTER)
		mark.remove_theme_color_override("font_shadow_color")
	Kit.big_button(sheet, "Use a photo", 24, 246, 342, 58, menu._pick_face_photo)
	Kit.big_button(sheet, "Back", 24, 320, 342, 50, _shut, "navy", 16)


func _invite() -> void:
	var who := str(options.get("who", "A friend"))
	var sheet := dim_sheet(378.0, "", menu._decline_invite)
	Kit.art(sheet, Kit.tex("ui/halo.png"), 75, -40, 240, 240)
	Kit.bowl(sheet, "", 128, 14, 134, who)
	Kit.foil(Kit.text(sheet, who, 20, 156, 350, 42, 34, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER))
	Kit.text(sheet, "wants to bowl. %s." % str(options.get("race", "First to 7")), 20, 197, 350, 26, 17, Kit.WHITE, "bold", HORIZONTAL_ALIGNMENT_CENTER)
	Kit.big_button(sheet, "Play %s" % who, 24, 238, 342, 58, menu._accept_invite)
	Kit.big_button(sheet, "Not now", 24, 310, 342, 48, menu._decline_invite, "navy", 16)


func _ask() -> void:
	var words: Array = options.get("words", [])
	var note := str(options.get("note", ""))
	var picture: Texture2D = options.get("picture", null)
	var top := 58.0 + (150.0 if picture != null else 0.0) + (52.0 if note != "" else 0.0)
	var sheet := dim_sheet(top + words.size() * 66.0 + 14.0, str(options.get("title", "Are you sure?")), _shut)
	if picture != null:
		Kit.art(sheet, Kit.tex("ui/halo.png"), 85, 8, 220, 220).modulate = Color(0.55, 0.72, 1.0, 0.9)
		Kit.art(sheet, picture, 122, 50, 146, 146)
	if note != "":
		Kit.wrap(Kit.text(sheet, note, 28, top - 58.0, 334, 48, 14, Kit.SOFT, "bold")).vertical_alignment = VERTICAL_ALIGNMENT_TOP
	for i in words.size():
		var plate_name := "gold" if i == int(options.get("current", 0)) else "navy"
		Kit.big_button(sheet, str(words[i]), 24, top + 66.0 * i, 342, 54, menu._pick_choice.bind(i), plate_name, 18)
