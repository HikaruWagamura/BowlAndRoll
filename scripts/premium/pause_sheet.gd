extends RefCounted

## The one pause sheet both games open.

const Kit := preload("res://scripts/premium/premium_kit.gd")


## rows: [caption, plate, what it does]. Fills layer from scratch.
static func fill(layer: Control, rows: Array) -> void:
	for child in layer.get_children():
		layer.remove_child(child)
		child.queue_free()
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.01, 0.02, 0.07, 0.78)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(dim)
	var hold := CenterContainer.new()
	hold.set_anchors_preset(Control.PRESET_FULL_RECT)
	hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(hold)
	var tall := 96.0 + float(rows.size()) * 72.0
	var card := Control.new()
	card.custom_minimum_size = Vector2(326, tall) * Kit.S
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	hold.add_child(card)
	Kit.plate(card, "card", 0, 0, 326, tall)
	Kit.text(card, "Paused", 0, 20, 326, 42, 30, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
	for i in rows.size():
		var row: Array = rows[i]
		Kit.big_button(card, str(row[0]), 18, 76.0 + float(i) * 72.0, 290, 58, row[2], str(row[1]), 19)
