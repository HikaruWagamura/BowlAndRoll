extends RefCounted

## The road a bowl takes to the jack, drawn small. Used on every button that
## is about how much, or which way, a bowl bends.


static func draw(on: CanvasItem, from: Vector2, to: Vector2, bulge: float, thick: float, tint: Color, jack: float) -> void:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var steps := 26
	var spots := PackedVector2Array()
	for i in steps + 1:
		var t := float(i) / float(steps)
		# Runs nearly straight, then turns in late, as a bowl does.
		var out := sin(PI * pow(t, 1.35)) * bulge
		spots.append(from.lerp(to, t) + Vector2(out, 0.0))
	for i in steps + 1:
		var along := (spots[mini(i + 1, steps)] - spots[maxi(i - 1, 0)]).normalized()
		var t := float(i) / float(steps)
		var half := thick * 0.5 * lerpf(1.0, 0.42, t)
		left.append(spots[i] + along.orthogonal() * half)
		right.append(spots[i] - along.orthogonal() * half)
	# One shape with one outline, so there are no joins to see.
	var shades := PackedColorArray()
	for i in steps + 1:
		shades.append(Color(tint, tint.a * lerpf(0.12, 1.0, smoothstep(0.0, 0.5, float(i) / float(steps)))))
	var shape := left.duplicate()
	var paint := shades.duplicate()
	for i in range(steps, -1, -1):
		shape.append(right[i])
		paint.append(shades[i])
	on.draw_polygon(shape, paint)
	on.draw_polyline_colors(left, shades, 0.9, true)
	on.draw_polyline_colors(right, shades, 0.9, true)
	on.draw_circle(to + Vector2(0.0, jack * 0.35), jack * 1.05, Color(0, 0, 0, 0.35), true, -1.0, true)
	on.draw_circle(to, jack, Color(0.80, 0.83, 0.90), true, -1.0, true)
	on.draw_circle(to - Vector2(jack, jack) * 0.16, jack * 0.78, Color.WHITE, true, -1.0, true)


## A raised key, lit when it is the one you are using.
static func plate(on: CanvasItem, size: Vector2, chosen: bool, box: StyleBox, spill: float) -> void:
	on.draw_set_transform(Vector2.ZERO, 0.0, Vector2(0.5, 0.5))
	var edge := Vector2(spill, spill) * 2.0
	on.draw_style_box(preload("res://scripts/premium/premium_kit.gd").box("key_on") if chosen else box, Rect2(-edge, size * 2.0 + edge * 2.0))
	on.draw_set_transform(Vector2.ZERO)
