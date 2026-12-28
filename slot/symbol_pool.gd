class_name SymbolPool
extends Control
## Набор символов автомата: каждая клетка поля берёт один из них наугад.

const ICON := 11.0


func _init() -> void:
	custom_minimum_size = Vector2(300, 32)


func _ready() -> void:
	Events.state_changed.connect(queue_redraw)


func symbols() -> Array[String]:
	var list: Array[String] = []
	var counts := GameState.slot_symbols()
	for symbol: String in counts:
		for i in int(counts[symbol]):
			list.append(symbol)
	return list


func _draw() -> void:
	var list := symbols()
	var step := minf(size.x / list.size(), 40)
	var left := (size.x - step * list.size()) / 2
	for i in list.size():
		SymbolArt.draw(self, list[i], Vector2(left + step * (i + 0.5), size.y / 2 - 1), ICON)


func _get_tooltip(_at: Vector2) -> String:
	var lines: Array[String] = []
	var counts := GameState.slot_symbols()
	for symbol: String in counts:
		if counts[symbol] > 0:
			lines.append("%s: %d из %d" % [SymbolArt.name_of(symbol), counts[symbol], symbols().size()])
	return "\n".join(lines)
