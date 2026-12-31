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


## A raised navy plate, with a gold edge when it is the one you are using.
static func plate(on: CanvasItem, size: Vector2, chosen: bool, box: StyleBox, spill: float) -> void:
	on.draw_set_transform(Vector2.ZERO, 0.0, Vector2(0.5, 0.5))
	var edge := Vector2(spill, spill) * 2.0
	on.draw_style_box(box, Rect2(-edge, size * 2.0 + edge * 2.0))
	on.draw_set_transform(Vector2.ZERO)
	if chosen:
		var ring := StyleBoxFlat.new()
		ring.draw_center = false
		ring.border_color = Color("#FFD767")
		ring.set_border_width_all(3)
		ring.set_corner_radius_all(20)
		ring.anti_aliasing_size = 1.0
		on.draw_style_box(ring, Rect2(Vector2(-1, -1), size + Vector2(2, 2)))
