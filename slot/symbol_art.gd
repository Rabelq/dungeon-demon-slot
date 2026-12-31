class_name SymbolArt
## Рисует символ барабана: воина, стихию или баф (с плюсом впереди, "+ice").

const GOLD := Color("f2b84b")
const DARK := Color("160b12")
const CREAM := Color("f6e6c8")


static func draw(canvas: CanvasItem, symbol: String, center: Vector2, radius: float) -> void:
	if Data.heroes.warriors.has(symbol):
		WarriorArt.draw_warrior(canvas, symbol, Color("d8323f"), center + Vector2(0, radius * 0.25), radius * 1.05, Vector2(0.4, 0.9))
	else:
		Art.icon(canvas, symbol.trim_prefix("+"), center, radius * 1.32)


static func color(symbol: String) -> Color:
	return GOLD if Data.heroes.warriors.has(symbol) else Data.element_color(symbol.trim_prefix("+"))
