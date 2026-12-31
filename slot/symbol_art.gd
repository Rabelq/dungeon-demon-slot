class_name SymbolArt
## Рисует символ барабана: воина, стихию или баф (с плюсом впереди, "+ice").

const GOLD := Color("f2b84b")
const DARK := Color("160b12")
const CREAM := Color("f6e6c8")


static func draw(canvas: CanvasItem, symbol: String, center: Vector2, radius: float) -> void:
	if Data.heroes.warriors.has(symbol):
		WarriorArt.draw_warrior(canvas, symbol, Color("b9a3b5"), center + Vector2(0, radius * 0.25), radius)
	elif symbol.begins_with("+"):
		WarriorArt.draw_element(canvas, symbol.trim_prefix("+"), center, radius * 0.85)
		canvas.draw_arc(center, radius * 1.05, 0, TAU, 32, color(symbol), radius * 0.14, true)
		var badge := center + Vector2(0.8, 0.75) * radius
		canvas.draw_circle(badge, radius * 0.36, DARK)
		for way: Vector2 in [Vector2.RIGHT, Vector2.DOWN]:
			canvas.draw_line(badge - way * radius * 0.22, badge + way * radius * 0.22, GOLD, radius * 0.13)
	else:
		WarriorArt.draw_element(canvas, symbol, center, radius)


static func color(symbol: String) -> Color:
	return GOLD if Data.heroes.warriors.has(symbol) else Data.element_color(symbol.trim_prefix("+"))
