extends TestBench
## Слот без боя: крутки и магазин. Кнопками можно добавить круток и золота.


func _ready() -> void:
	super()
	add_action("+10 круток", _add_spins)
	add_action("+100 золота", GameState.add_gold.bind(100))
	GameState.start_run(0)


func _add_spins() -> void:
	GameState.spins += 10
	Events.state_changed.emit()
