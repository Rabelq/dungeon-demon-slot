extends TestBench
## Хайдаут без карт: можно ходить, покупать и открывать портал. Вход в портал только пишется в журнал.


func _ready() -> void:
	super()
	add_action("+100 золота", GameState.add_gold.bind(100))
	Events.map_entered.connect(func(difficulty: int) -> void: write("Вход на карту, сложность %d" % (difficulty + 1)))
	GameState.enter_hideout()
