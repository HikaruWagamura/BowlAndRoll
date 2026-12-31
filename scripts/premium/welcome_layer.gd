extends "res://scripts/premium/screen.gd"

## Your name and your picture. The first page a new player fills in.

var _face: Control


func attach(owner_menu) -> void:
	super(owner_menu)
	kept = [menu.identity_edit]
	dress_edit(menu.identity_edit, true)


func build() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	var first: bool = menu.identity_first
	var k := W / 390.0
	# Everything you touch stays in the top half, clear of the keyboard.
	var ring := T + clampf(H * 0.265, 142.0, 226.0)
	var top := ring - 206.0 * k
	if top > 0.0:
		# Tall phones: grow the hall until it reaches the top.
		k = ring / 206.0
		top = 0.0
	Kit.art(self, Kit.tex("scenes/hall.webp"), (W - 390.0 * k) * 0.5, top, 390.0 * k, 500.0 * k, "cover")
	ring = top + 206.0 * k
	Kit.fade(self, 0, 0, W, T + 90.0, Color(0.02, 0.04, 0.125, 0.86), Color(0.02, 0.04, 0.125, 0))
	Kit.fade(self, 0, ring + 60.0, W, 200, Color(Kit.NIGHT, 0), Kit.NIGHT)
	var under := ColorRect.new()
	under.color = Kit.NIGHT
	under.mouse_filter = MOUSE_FILTER_IGNORE
	Kit.put(self, under, 0, ring + 258.0, W, H)
	column()
	_face = Kit.area(col, 127, ring - 72.0, 136, 136)
	letter()
	var snap := Kit.button(col, "", 127, ring - 72.0, 136, 136, menu._pick_face_photo, "Add a photo")
	var tag_w := 116.0
	Kit.plate(snap.face, "navy", 10, 112, tag_w, 34)
	Kit.text(snap.face, "Add a photo", 10, 112, tag_w, 34, 13.5, Kit.WHITE, "extra", HORIZONTAL_ALIGNMENT_CENTER)
	var y := ring + 88.0
	Kit.foil(Kit.text(col, "Welcome to the club" if first else "Your name", 8, y, 374, 44, 32, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER), "steel")
	Kit.text(col, "Pick a name nobody else has. Friends find you by it." if first else "Friends find you by this name.", 8, y + 43.0, 374, 24, 14, Kit.SOFT, "bold", HORIZONTAL_ALIGNMENT_CENTER)
	Kit.put(col, menu.identity_edit, 24, y + 80.0, 342, 60)
	menu.identity_edit.placeholder_text = "Your name"
	Kit.big_button(col, "Enter the club" if first else "Save name", 24, y + 156.0, 342, 60, menu._submit_identity_name, "gold", 22)
	if not first:
		Kit.big_button(col, "Not now", 24, y + 228.0, 342, 48, menu._skip_identity, "navy", 16)


## Your picture, or the first letter of whatever you have typed so far.
func letter() -> void:
	if _face == null or not is_instance_valid(_face):
		return
	for child in _face.get_children():
		_face.remove_child(child)
		child.queue_free()
	var typed: String = menu.identity_edit.text.strip_edges()
	menu.face_badge(_face, 0, 0, 136, Kit.GOLD, typed.left(1).to_upper() if typed != "" else "?")
