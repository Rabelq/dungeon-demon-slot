class_name ChargeBar
extends Control
## Полоса над автоматом: сколько убийств осталось до крутки.

var _flash := 0.0
var _shown := 0.0


func _ready() -> void:
	tooltip_text = "Убийства заряжают слот. Крутить можно прямо в бою, герой упадёт на поле."


func flash() -> void:
	_flash = 1.0
	_shown = 0.0


func _process(delta: float) -> void:
	_flash = move_toward(_flash, 0, delta)
	_shown = move_toward(_shown, share(), delta * 3)
	queue_redraw()


static func share() -> float:
	return float(GameState.charge) / GameState.charge_need()


func _draw() -> void:
	var body := Rect2(Vector2.ZERO, size)
	draw_rect(body, SymbolArt.DARK)
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * _shown, size.y)), Color("b3261e"))
	draw_rect(body, Color(SymbolArt.GOLD, 0.9 * _flash))
	draw_rect(body, SymbolArt.GOLD, false, 2)
	var font := get_theme_default_font()
	var text := "Заряд слота: %d из %d убийств" % [GameState.charge, GameState.charge_need()]
	draw_string(font, Vector2(0, 20), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, SymbolArt.CREAM.lerp(SymbolArt.DARK, _flash))
