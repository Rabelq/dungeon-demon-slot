class_name WarriorArt
## Рисует воинов и знаки стихий кодом, пока нет настоящих картинок.
## Тело цвета вещества, кольцо под ногами показывает стихию и баф, из которых оно вышло.

const INK := Color("160b12")
const STEEL := Color("cfd4de")
const CREAM := Color("f6e6c8")


## aim: куда смотрит, strike: только что ударил (от 1 до 0), lift: подскок в пикселях.
static func draw(canvas: CanvasItem, unit: Dictionary, center: Vector2, r: float, aim := Vector2.LEFT, strike := 0.0, lift := 0.0) -> void:
	_draw_ring(canvas, unit, center + Vector2(0, r * 0.2), r * 1.3)
	var at := center - Vector2(0, lift + r * 0.2)
	draw_warrior(canvas, unit.warrior, Units.color(unit.substance), at, r, aim, strike)
	if unit.tier > 1:
		Figure.draw_stars(canvas, unit.tier - 1, center + Vector2(0, r * 1.42), r * 0.3)


## Кольцо из стихий, которые внутри. У слабых веществ в чёрную полоску, у особых сплавов сияет.
static func _draw_ring(canvas: CanvasItem, unit: Dictionary, center: Vector2, r: float) -> void:
	canvas.draw_circle(center, r + 1.5, INK)
	canvas.draw_circle(center, r * 0.8, Color("3a1a28"))
	if Units.is_special(unit.substance):
		canvas.draw_arc(center, r + 4, 0, TAU, 40, Color("ffd76a", 0.75), 4, true)
	var inside := Units.elements(unit.substance)
	var step := TAU / inside.size()
	for i in inside.size():
		var from := -PI / 2 + i * step + 0.05
		canvas.draw_arc(center, r * 0.9, from, from + step - 0.1, 48 / inside.size(), Data.element_color(inside[i]), r * 0.2, true)
	if Units.is_weak(unit.substance):
		for mark in 12:
			var way := Vector2.from_angle(TAU * mark / 12)
			canvas.draw_line(center + way * r * 0.78, center + way * r * 1.02, INK, r * 0.1)


static func draw_warrior(canvas: CanvasItem, id: String, color: Color, at: Vector2, r: float, aim := Vector2.LEFT, strike := 0.0) -> void:
	var side := -1.0 if aim.x <= 0 else 1.0
	var dark := color.darkened(0.45)
	var wide := 0.72 if id == "tank" else 0.55
	# Рога, плащ, голова.
	for horn: float in [-1.0, 1.0]:
		_shape(canvas, at, r, [[horn * 0.2, -0.75], [horn * 0.48, -0.62], [horn * 0.62, -1.15]], CREAM)
	_shape(canvas, at, r, [[-0.32, -0.35], [0.32, -0.35], [wide, 0.75], [-wide, 0.75]], dark)
	_shape(canvas, at, r, [[-0.2, -0.3], [0.2, -0.3], [wide * 0.55, 0.75], [-wide * 0.55, 0.75]], color)
	canvas.draw_circle(at + Vector2(0, -0.48) * r, r * 0.46, INK)
	canvas.draw_circle(at + Vector2(0, -0.48) * r, r * 0.4, color.lightened(0.15))
	for eye: float in [-0.17, 0.13]:
		canvas.draw_circle(at + Vector2(eye * side * -1 + side * 0.08, -0.48) * r, maxf(r * 0.085, 1.2), INK)
	match id:
		"archer":
			var way := aim if aim != Vector2.ZERO else Vector2.LEFT
			var hand := at + way * r * 0.55
			canvas.draw_arc(hand - way * r * 0.35, r * 0.72, way.angle() - 1.15, way.angle() + 1.15, 16, INK, r * 0.22, true)
			canvas.draw_arc(hand - way * r * 0.35, r * 0.72, way.angle() - 1.15, way.angle() + 1.15, 16, Color("d9a05a"), r * 0.12, true)
			var ends: Array[Vector2] = [hand - way * r * 0.35 + way.rotated(-1.15) * r * 0.72, hand - way * r * 0.35 + way.rotated(1.15) * r * 0.72]
			var pull := hand - way * r * (0.55 * (1 - strike))
			canvas.draw_polyline([ends[0], pull, ends[1]], CREAM, maxf(r * 0.05, 1), true)
			if strike < 0.3:
				canvas.draw_line(pull, hand + way * r * 0.55, CREAM, maxf(r * 0.09, 1.2), true)
		"blade":
			var turn := lerpf(0.5, 2.3, strike) * side
			for hand: float in [-1.0, 1.0]:
				var from := at + Vector2(hand * 0.5, 0.15) * r
				var tip := from + Vector2.UP.rotated(turn * (1.0 if hand == side else -0.6)) * r * 1.15
				canvas.draw_line(from, tip, INK, r * 0.26)
				canvas.draw_line(from, tip, STEEL, r * 0.15)
				canvas.draw_circle(from, r * 0.14, Color("d9a05a"))
		"tank":
			var shield := at + Vector2(side * 0.35, 0.3 + strike * 0.25) * r
			_shape(canvas, shield, r, [[-0.62, -0.62], [0.62, -0.62], [0.62, 0.15], [0, 0.75], [-0.62, 0.15]], INK)
			_shape(canvas, shield, r, [[-0.52, -0.52], [0.52, -0.52], [0.52, 0.1], [0, 0.61], [-0.52, 0.1]], STEEL)
			_shape(canvas, shield, r, [[-0.1, -0.52], [0.1, -0.52], [0.1, 0.5], [0, 0.61], [-0.1, 0.5]], color)
			_shape(canvas, shield, r, [[-0.52, -0.2], [0.52, -0.2], [0.52, 0.0], [-0.52, 0.0]], color)
		"mage":
			_shape(canvas, at, r, [[-0.62, -0.68], [0.62, -0.68], [0.12, -0.95], [side * -0.25, -1.65], [-0.12, -0.95]], dark)
			var staff := at + Vector2(side * 0.68, 0) * r
			canvas.draw_line(staff + Vector2(0, 0.75) * r, staff - Vector2(0, 0.6) * r, Color("8a5a32"), r * 0.13)
			canvas.draw_circle(staff - Vector2(0, 0.75) * r, r * (0.27 + strike * 0.2), Color(color.lightened(0.4), 0.5))
			canvas.draw_circle(staff - Vector2(0, 0.75) * r, r * 0.2, color.lightened(0.5))
		"trickster":
			_shape(canvas, at, r, [[-0.6, -0.72], [0.6, -0.72], [0.6, -0.84], [-0.6, -0.84]], INK)
			_shape(canvas, at, r, [[-0.36, -0.8], [0.36, -0.8], [0.36, -1.35], [-0.36, -1.35]], INK)
			_shape(canvas, at, r, [[-0.36, -0.86], [0.36, -0.86], [0.36, -1.0], [-0.36, -1.0]], Color("d8202c"))
			for i in 3:
				var turn := (i - 1) * 0.45 + side * (0.3 + strike)
				var card := PackedVector2Array()
				for corner in [[-0.17, -0.7], [0.17, -0.7], [0.17, -0.12], [-0.17, -0.12]]:
					card.append(at + Vector2(side * 0.5, 0.35) * r + Vector2(corner[0], corner[1]).rotated(turn) * r)
				canvas.draw_colored_polygon(card, Color("f6f0e4"))
				card.append(card[0])
				canvas.draw_polyline(card, INK, maxf(r * 0.05, 1), true)


## Знак стихии или бафа в круге.
static func draw_element(canvas: CanvasItem, id: String, at: Vector2, r: float) -> void:
	var color := Data.element_color(id)
	canvas.draw_circle(at, r, INK)
	canvas.draw_circle(at, r * 0.92, color.darkened(0.6))
	match id:
		"fire":
			_shape(canvas, at, r, [[0.0, -0.75], [0.3, -0.3], [0.42, -0.42], [0.55, 0.15], [0.3, 0.62], [-0.3, 0.62], [-0.55, 0.15], [-0.35, -0.25], [-0.2, -0.1]], color)
			_shape(canvas, at, r, [[0.02, -0.1], [0.26, 0.28], [0.12, 0.58], [-0.14, 0.58], [-0.26, 0.28]], Color("ffe08a"))
		"water":
			canvas.draw_circle(at + Vector2(0, 0.2) * r, r * 0.45, color)
			_shape(canvas, at, r, [[0, -0.75], [0.42, 0.04], [-0.42, 0.04]], color)
			canvas.draw_circle(at + Vector2(-0.16, 0.28) * r, r * 0.13, Color("d8f1ff"))
		"air":
			for row in 3:
				var width := [0.5, 0.65, 0.4][row] as float
				var y := (row - 1) * 0.36
				canvas.draw_line(at + Vector2(-0.62, y) * r, at + Vector2(width * 0.6, y) * r, color, r * 0.13, true)
				canvas.draw_arc(at + Vector2(width * 0.6, y - 0.14) * r, r * 0.14, -2.4, PI / 2, 10, color, r * 0.12, true)
		"poison":
			canvas.draw_circle(at + Vector2(0, -0.12) * r, r * 0.5, color)
			canvas.draw_rect(Rect2(at + Vector2(-0.27, 0.2) * r, Vector2(0.54, 0.4) * r), color)
			for eye: float in [-0.2, 0.2]:
				canvas.draw_circle(at + Vector2(eye, -0.1) * r, r * 0.14, INK)
				canvas.draw_line(at + Vector2(eye * 0.45, 0.38) * r, at + Vector2(eye * 0.45, 0.6) * r, INK, r * 0.07)
		"ice":
			for i in 3:
				var way := Vector2.from_angle(PI / 3 * i + PI / 6)
				canvas.draw_line(at - way * r * 0.72, at + way * r * 0.72, color, r * 0.12, true)
				for end: float in [-1.0, 1.0]:
					for side: float in [-0.8, 0.8]:
						canvas.draw_line(at + way * end * r * 0.42, at + way * end * r * 0.42 + (way * end).rotated(side) * r * 0.26, color, r * 0.09, true)
		"dark":
			canvas.draw_circle(at, r * 0.62, color)
			canvas.draw_circle(at + Vector2(0.24, -0.14) * r, r * 0.5, color.darkened(0.75))
			canvas.draw_circle(at + Vector2(0.3, -0.12) * r, r * 0.1, CREAM)
		"lightning":
			_shape(canvas, at, r, [[0.2, -0.78], [-0.45, 0.12], [-0.02, 0.12], [-0.2, 0.78], [0.45, -0.16], [0.03, -0.16]], color)
		"earth":
			_shape(canvas, at, r, [[-0.65, 0.45], [-0.3, -0.35], [-0.05, 0.0], [0.2, -0.6], [0.68, 0.45]], color.lightened(0.1))
			_shape(canvas, at, r, [[0.2, -0.6], [0.36, -0.24], [0.16, -0.16], [0.05, -0.27]], CREAM)
			canvas.draw_line(at + Vector2(-0.65, 0.5) * r, at + Vector2(0.68, 0.5) * r, color.darkened(0.25), r * 0.14)


static func _shape(canvas: CanvasItem, at: Vector2, r: float, raw: Array, color: Color) -> void:
	var points := PackedVector2Array()
	for point: Array in raw:
		points.append(at + Vector2(point[0], point[1]) * r)
	canvas.draw_colored_polygon(points, color)
