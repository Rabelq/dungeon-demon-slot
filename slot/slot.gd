extends Control
## ЗАГЛУШКА. Кнопка выдаёт случайного героя из набора символов.
## Поле 3×3, линии, рамку с гарантией, анимацию и звук делает задача «Слот».

@onready var result: Control = %Result
@onready var message: Label = %Message
@onready var spin_button: Button = %SpinButton

var _shown: Dictionary = {}
var _rim := Color("7a2233")


func _ready() -> void:
	spin_button.pressed.connect(spin)
	result.draw.connect(_draw_result)
	Events.state_changed.connect(_refresh)
	Events.run_started.connect(_clear)
	_refresh()


func spin() -> void:
	if not GameState.use_spin():
		return
	var symbols := GameState.slot_symbols()
	var symbol := _pick(symbols)
	if symbol == "boost":
		Events.boost_rolled.emit(Data.boosts.boosts.keys().pick_random())
		symbols.erase("boost")
		symbol = _pick(symbols)
	var rarity := _pick(GameState.frame_weights())
	_shown = Data.hero(symbol)
	_rim = Data.rarity_color(rarity)
	message.text = "%s\n%s" % [_shown.name, Data.slot.rarity[rarity].name]
	result.queue_redraw()
	Events.hero_rolled.emit(symbol, 1, rarity)


func _pick(weights: Dictionary) -> String:
	var roll: float = randf() * weights.values().reduce(func(sum: float, x: float) -> float: return sum + x, 0.0)
	for key: String in weights:
		roll -= weights[key]
		if roll < 0:
			return key
	return weights.keys().back()


func _clear() -> void:
	_shown = {}
	message.text = "Крути, чтобы собрать отряд"
	result.queue_redraw()


func _refresh() -> void:
	spin_button.text = "Крутить (осталось %d)" % GameState.spins
	spin_button.disabled = not GameState.can_spin()


func _draw_result() -> void:
	var cell := Vector2(result.size.x, result.size.y) / 3
	for i in 9:
		var rect := Rect2(Vector2(i % 3, floori(i / 3.0)) * cell, cell).grow(-5)
		var middle := i == 4
		result.draw_rect(rect, Color("160b12") if middle else Color("160b12", 0.45))
		result.draw_rect(rect, _rim if middle and _shown else Color("f2b84b", 0.2), false, 3 if middle else 1)
	if _shown:
		Figure.draw(result, _shown, result.size / 2 - Vector2(0, 8), 27, _rim)
