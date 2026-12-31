class_name Figure
## Рисует фигурку на фишке. Временная замена картинкам героев и врагов.


static func draw(canvas: CanvasItem, stats: Dictionary, center: Vector2, radius: float, rim: Color, lift := Vector2.ZERO, flash := 0.0) -> void:
	var color := Color.html(stats.color).lerp(Color.WHITE, flash)
	_draw_chip(canvas, center + Vector2(0, radius * 0.95), radius * 1.05, rim)
	var points := _shape(stats.shape, center + lift, radius)
	canvas.draw_colored_polygon(points, color)
	points.append(points[0])
	canvas.draw_polyline(points, color.darkened(0.55), 2.5, true)
	var eye := Vector2(radius * 0.28, -radius * 0.05)
	for side in [-1, 1]:
		canvas.draw_circle(center + lift + Vector2(eye.x * side, eye.y), maxf(radius * 0.11, 1.5), Color("160b12"))


## Ряд звёзд, center указывает на середину ряда.
static func draw_stars(canvas: CanvasItem, count: int, center: Vector2, radius: float, color := Color("ffc84a")) -> void:
	for i in count:
		var middle := center + Vector2((i - (count - 1) / 2.0) * radius * 2.3, 0)
		var points := PackedVector2Array()
		for corner in 10:
			points.append(middle + Vector2.from_angle(TAU * corner / 10 - PI / 2) * radius * (1.0 if corner % 2 == 0 else 0.45))
		canvas.draw_colored_polygon(points, color)


static func _draw_chip(canvas: CanvasItem, center: Vector2, radius: float, rim: Color) -> void:
	var flat := Vector2(1, 0.38)
	canvas.draw_colored_polygon(_ellipse(center + Vector2(0, radius * 0.22), radius * flat), rim.darkened(0.55))
	canvas.draw_colored_polygon(_ellipse(center, radius * flat), rim)
	canvas.draw_colored_polygon(_ellipse(center, radius * 0.72 * flat), rim.darkened(0.35))


static func _ellipse(center: Vector2, size: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 24:
		points.append(center + Vector2.from_angle(TAU * i / 24) * size)
	return points


static func _shape(shape: String, center: Vector2, radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	match shape:
		"crown":
			for point in [[-0.8, 0.8], [-0.95, -0.7], [-0.45, -0.25], [0, -1], [0.45, -0.25], [0.95, -0.7], [0.8, 0.8]]:
				points.append(center + Vector2(point[0], point[1]) * radius)
		"star":
			for i in 16:
				points.append(center + Vector2.from_angle(TAU * i / 16 - PI / 2) * radius * (1.0 if i % 2 == 0 else 0.68))
		_:
			var corners: int = { "triangle": 3, "square": 4, "diamond": 4, "hexagon": 6 }.get(shape, 28)
			var turn := PI / 4 if shape == "square" else -PI / 2
			for i in corners:
				points.append(center + Vector2.from_angle(TAU * i / corners + turn) * radius)
	return points
