class_name SymbolArt
## Рисует символ слота: фигурку героя или молнию усиления.

const GOLD := Color("f2b84b")
const DARK := Color("160b12")
const CREAM := Color("f6e6c8")


static func draw(canvas: CanvasItem, symbol: String, center: Vector2, radius: float, rim := Color("7a2233")) -> void:
	if symbol == SlotRules.BOOST:
		_draw_boost(canvas, center, radius)
	else:
		Figure.draw(canvas, Data.hero(symbol), center - Vector2(0, radius * 0.2), radius, rim)


static func color(symbol: String) -> Color:
	return GOLD if symbol == SlotRules.BOOST else Color.html(Data.hero(symbol).color)


static func name_of(symbol: String) -> String:
	return "Усиление" if symbol == SlotRules.BOOST else Data.hero(symbol).name


static func _draw_boost(canvas: CanvasItem, center: Vector2, radius: float) -> void:
	canvas.draw_circle(center, radius * 1.12, GOLD.darkened(0.35))
	canvas.draw_circle(center, radius * 0.98, Color("5a1430"))
	canvas.draw_arc(center, radius * 1.12, 0, TAU, 32, GOLD, maxf(radius * 0.1, 1.0), true)
	var bolt := PackedVector2Array()
	for point: Array in [[0.18, -0.8], [-0.5, 0.12], [-0.06, 0.12], [-0.2, 0.8], [0.5, -0.16], [0.06, -0.16]]:
		bolt.append(center + Vector2(point[0], point[1]) * radius)
	canvas.draw_colored_polygon(bolt, Color("ffe08a"))
