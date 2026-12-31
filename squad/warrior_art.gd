class_name WarriorArt
## Рисует воинов из отрендеренных листов. Одежда цвета вещества.
## Кольцо на подставке показывает стихии и бафы внутри, сама подставка тир.

const INK := Color("160b12")
const SQUASH := 0.743  ## Насколько круг на подставке сплющен.


## aim: куда смотрит, strike: только что ударил (от 1 до 0), -1 замах. lift: подскок в пикселях.
static func draw(canvas: CanvasItem, unit: Dictionary, center: Vector2, r: float, aim := Vector2(-0.5, 0.8), strike := 0.0, lift := 0.0) -> void:
	var ground := center + Vector2(0, r * 0.62)
	var wide := r * 1.2
	Art.shadow(canvas, ground + Vector2(0, r * 0.25), wide)
	if Units.is_special(unit.substance):
		Art.dot(canvas, Art.Dot.GLOW, ground, Vector2(wide * 4.2, wide * 3.2), Color("ffd76a", 0.85))
	Art.pad(canvas, clampi(unit.tier, 1, 4), ground, wide)
	var top := ground - Vector2(0, wide * 0.16)
	_draw_ring(canvas, unit, top, wide * 0.77)
	Art.shadow(canvas, top, r * 0.5, 0.6)
	_draw_body(canvas, unit.warrior, Units.color(unit.substance), top - Vector2(0, lift - r * 0.08), r * (1.22 + 0.06 * unit.tier), aim, strike)
	if unit.tier > 1:
		var row := ground + Vector2(0, wide * 0.98)
		Figure.draw_stars(canvas, unit.tier - 1, row, r * 0.36, INK)
		Figure.draw_stars(canvas, unit.tier - 1, row, r * 0.27)


## Кольцо из стихий, которые внутри. У слабых веществ в чёрную полоску.
static func _draw_ring(canvas: CanvasItem, unit: Dictionary, center: Vector2, r: float) -> void:
	var inside := Units.elements(unit.substance)
	var step := TAU / inside.size()
	for i in inside.size():
		var from := -PI / 2 + i * step + 0.05
		var color := Data.element_color(inside[i])
		_arc(canvas, center, r, from, from + step - 0.1, color.darkened(0.45), r * 0.3)
		_arc(canvas, center, r, from, from + step - 0.1, color.lightened(0.15), r * 0.17)
	if Units.is_weak(unit.substance):
		for mark in 12:
			var way := Vector2.from_angle(TAU * mark / 12) * Vector2(1, SQUASH)
			canvas.draw_line(center + way * r * 0.85, center + way * r * 1.15, INK, r * 0.13)


static func _arc(canvas: CanvasItem, center: Vector2, r: float, from: float, to: float, color: Color, width: float) -> void:
	var points := PackedVector2Array()
	for i in 17:
		points.append(center + Vector2.from_angle(lerpf(from, to, i / 16.0)) * Vector2(1, SQUASH) * r)
	canvas.draw_polyline(points, color, width, true)


static func draw_warrior(canvas: CanvasItem, id: String, color: Color, at: Vector2, r: float, aim := Vector2(-0.5, 0.8), strike := 0.0) -> void:
	_draw_body(canvas, id, color, at + Vector2(0, r * 1.05), r * 1.15, aim, strike)


static func _draw_body(canvas: CanvasItem, id: String, color: Color, feet: Vector2, unit: float, aim: Vector2, strike: float) -> void:
	var frame := 1 if strike < 0 else (2 if strike > 0.55 else (3 if strike > 0.1 else 0))
	var squash := 1.0 + (0.06 * strike if strike > 0 else 0.0)
	Art.figure(canvas, id, feet, unit, aim, frame, Color.WHITE, squash)
	# Чуть светлее вещества, иначе тёмные цвета теряются на ковре.
	Art.figure_color(canvas, id, feet, unit, aim, frame, color.lightened(0.12), squash)


## Знак стихии или бафа.
static func draw_element(canvas: CanvasItem, id: String, at: Vector2, r: float) -> void:
	Art.icon(canvas, id, at, r * 1.1)
