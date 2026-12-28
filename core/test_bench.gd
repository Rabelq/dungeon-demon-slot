class_name TestBench
extends Control
## Основа тестовых сцен: кнопки справа и журнал событий, чтобы запускать часть без остальных.

var _log := RichTextLabel.new()
var _buttons := VBoxContainer.new()


func _ready() -> void:
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	column.offset_left = -330
	column.offset_top = 12
	column.offset_right = -12
	column.offset_bottom = -12
	add_child(column)
	column.add_child(_buttons)
	_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log.scroll_following = true
	column.add_child(_log)

	Events.hero_rolled.connect(func(id: String, stars: int, rarity: String) -> void: write("Выпал герой: %s, звёзд %d, %s" % [id, stars, rarity]))
	Events.boost_rolled.connect(func(id: String) -> void: write("Выпало усиление: " + id))
	Events.wave_started.connect(func(wave: int) -> void: write("Волна %d началась" % wave))
	Events.wave_ended.connect(func(wave: int) -> void: write("Волна %d закончилась" % wave))
	Events.enemy_died.connect(func(id: String, gold: int) -> void: write("Погиб враг: %s, золота %d" % [id, gold]))
	Events.main_hero_died.connect(func() -> void: write("Главный герой погиб"))
	Events.run_ended.connect(func(victory: bool) -> void: write("Карта закончена: " + ("победа" if victory else "поражение")))
	add_action("Новая карта, сложность 1", GameState.start_run.bind(0))
	add_action("Новая карта, сложность 2", GameState.start_run.bind(1))


func add_action(text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.pressed.connect(action)
	_buttons.add_child(button)


func write(line: String) -> void:
	_log.append_text(line + "\n")
