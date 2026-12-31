class_name BagWindow
extends CanvasLayer
## Инвентарь под рукой: надетое и сумка. Клавиша I или кнопка на карте, работает и в хайдауте.

const KEY := KEY_I

var window := ItemsWindow.new()
var button := Button.new()


func _ready() -> void:
	layer = 20
	button.text = "Вещи (I)"
	button.focus_mode = Control.FOCUS_NONE
	button.position = Vector2(400, 80)
	button.modulate.a = 0.85
	button.add_theme_font_size_override("font_size", 14)
	button.pressed.connect(_toggle)
	add_child(button)
	window.title = "Вещи барабанщика"
	window.line = "Между волнами можно переодеться в то, что лежит в сумке."
	window.with_stash = false
	window.hide()
	add_child(window)
	Events.state_changed.connect(_refresh)
	Events.run_ended.connect(func(_victory: bool) -> void: window.hide())
	_refresh()


func _refresh() -> void:
	button.visible = GameState.phase in [GameState.Phase.PREP, GameState.Phase.BATTLE]


func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and not event.echo and event.physical_keycode == KEY and GameState.phase != GameState.Phase.RESULT:
		_toggle()


func _toggle() -> void:
	if window.visible:
		window.hide()
	else:
		window.open()
