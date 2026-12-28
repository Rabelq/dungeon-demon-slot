extends Button
## Кнопка крутки прямо на поле, видна только в бою. Пока круток нет, показывает заряд.

@export var slot: Control

var _time := 0.0


func _ready() -> void:
	pressed.connect(slot.press_spin)
	Events.state_changed.connect(_refresh)  # Скрытая кнопка кадров не получает.
	_refresh()


func _refresh() -> void:
	visible = GameState.phase == GameState.Phase.BATTLE
	disabled = slot.state == slot.State.CHOOSING or (slot.state == slot.State.IDLE and not GameState.can_spin())
	if slot.state == slot.State.CHOOSING:
		text = "Выбери героя слева"
	elif slot.state == slot.State.SPINNING:
		text = "Остановить (пробел)"
	elif GameState.spins > 0:
		text = "Крутить ×%d (пробел)" % GameState.spins
	else:
		text = "До крутки убить: %d" % (GameState.charge_need() - GameState.charge)


func _process(delta: float) -> void:
	_time += delta
	_refresh()
	queue_redraw()


func _draw() -> void:
	if not disabled and slot.state == slot.State.IDLE:
		var pulse := 0.5 + 0.5 * sin(_time * 8)
		for i in 3:
			draw_rect(Rect2(Vector2.ZERO, size).grow(2 + i * 3), Color(SymbolArt.GOLD, (0.4 + 0.6 * pulse) * (1 - i * 0.3)), false, 3)
	elif disabled and slot.state == slot.State.IDLE:
		draw_rect(Rect2(8, size.y - 9, (size.x - 16) * ChargeBar.share(), 4), SymbolArt.GOLD)
