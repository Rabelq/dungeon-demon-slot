class_name Cheats
extends CanvasLayer
## Твикер для проверки игры: золото, монеты, воины, баф под бит, волна. Открывается кнопкой или клавишей T.
## Игра о нём не знает: Main подключает этот файл, только если он есть. Как убрать из релиза, написано в CLAUDE.md.
## Новая валюта: строка в data/cheats.json с именем поля GameState. Если такого поля нет, строка не видна.

const DATA := "res://cheats/data/cheats.json"
const KEY := KEY_T
const SWEEP := 1e9

var panel := PanelContainer.new()
var warrior := OptionButton.new()
var element := OptionButton.new()
var boost := OptionButton.new()
var wave := OptionButton.new()
var recipe := OptionButton.new()
var buttons := {}  ## Кнопки по надписи "строка: кнопка", для тестов.

var _rows := VBoxContainer.new()
var _values := {}  ## Поле GameState: надпись с его значением.
var _only_map: Array[Button] = []
var _only_prep: Array[Button] = []
var _only_battle: Array[Button] = []
var _sweeping := false


func _ready() -> void:
	layer = 50
	var toggle := _button("Твикер (T)", _toggle)
	toggle.position = Vector2(470, 12)
	toggle.size = Vector2(120, 36)
	toggle.modulate.a = 0.75
	add_child(toggle)
	panel.position = Vector2(330, 62)
	panel.custom_minimum_size.x = 620
	panel.hide()
	add_child(panel)
	_rows.add_theme_constant_override("separation", 10)
	panel.add_child(_rows)

	var counters: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	for counter: Dictionary in counters.counters:
		if counter.field in GameState:
			_add_counter(counter)
	_add_atlas()
	_add_upgrades()
	_add_recipes()
	_add_warriors()
	_add_beat()
	_add_waves()
	var note := Label.new()
	note.text = "Монеты, воины, баф и волны работают только на карте."
	note.add_theme_font_size_override("font_size", 13)
	_rows.add_child(note)
	Events.state_changed.connect(_refresh)
	Events.wave_ended.connect(func(_wave: int) -> void: _sweeping = false)
	Events.hideout_entered.connect(func() -> void: _sweeping = false)
	Events.run_started.connect(func() -> void: _sweeping = false)
	_refresh()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and not event.echo and event.physical_keycode == KEY:
		_toggle()


## Враги выходят группами, поэтому «Победить волну» добивает их, пока волна не кончится.
func _physics_process(_delta: float) -> void:
	if _sweeping:
		for enemy: Monster in get_tree().get_nodes_in_group("enemies"):
			enemy.take_damage(SWEEP)


func _toggle() -> void:
	panel.visible = not panel.visible
	_refresh()


func _add_counter(counter: Dictionary) -> void:
	var row := _row(counter.name)
	var value := Label.new()
	value.custom_minimum_size.x = 80
	row.add_child(value)
	_values[counter.field] = value
	var added: Array[Button] = []
	for amount: float in counter.add:
		added.append(_add(row, counter.name, "+%d" % amount, _change.bind(counter.field, int(amount))))
	added.append(_add(row, counter.name, "Обнулить", _change.bind(counter.field, 0)))
	if counter.get("on_map", false):
		_only_map.append_array(added)


func _change(field: String, amount: int) -> void:
	GameState.set(field, GameState.get(field) + amount if amount else 0)
	Events.state_changed.emit()


func _add_atlas() -> void:
	var row := _row("Атлас")
	_add(row, "Атлас", "Открыть т4", _pass_maps.bind(3))
	_add(row, "Атлас", "Пройти всё", _pass_maps.bind(99))
	_add(row, "Атлас", "Закрыть всё", _pass_maps.bind(0))


## Засчитать карты до этого тира включительно, остальные закрыть.
func _pass_maps(tier: int) -> void:
	GameState.maps_done.clear()
	for map: Dictionary in Data.atlas.maps:
		if map.tier <= tier:
			GameState.maps_done.append(map.id)
	Events.state_changed.emit()


func _add_upgrades() -> void:
	var row := _row("Улучшения")
	_add(row, "Улучшения", "Все", _set_upgrades.bind(true))
	_add(row, "Улучшения", "Снять все", _set_upgrades.bind(false))


func _set_upgrades(owned: bool) -> void:
	GameState.upgrades.clear()
	if owned:
		for upgrade: Dictionary in Data.slot.upgrades:
			GameState.upgrades.append(upgrade.id)
	Events.state_changed.emit()


func _add_recipes() -> void:
	var row := _row("Крафт")
	for one: Dictionary in Crafting.recipes():
		_option(recipe, Data.items.items[one.id].name, one.id)
	row.add_child(recipe)
	_add(row, "Крафт", "Дать вещи", _give_parts)
	_add(row, "Крафт", "Все рецепты", func() -> void:
		for one: Dictionary in Crafting.recipes():
			Crafting.learn(one.id))
	_add(row, "Крафт", "Забыть", func() -> void:
		GameState.recipes.clear()
		Events.state_changed.emit())


## Всё, что нужно для выбранного рецепта, сразу в стеш.
func _give_parts() -> void:
	for part: Array in Crafting.recipe(recipe.get_selected_metadata()).parts:
		Items.give(Items.create(part[0], part[1]))


func _add_warriors() -> void:
	var row := _row("Воин")
	for id: String in Data.heroes.warriors:
		_option(warrior, Data.warrior(id).name, id)
	for id: String in Data.elements.elements:
		_option(element, Data.element(id).name, id)
	for id: String in Data.elements.boosts:
		_option(boost, "+ " + Data.element(id).name, id)
	for list: OptionButton in [warrior, element, boost]:
		row.add_child(list)
	_only_map.append(_add(row, "Воин", "Дать", _give_warriors.bind(1)))
	_only_map.append(_add(row, "Воин", "×3", _give_warriors.bind(3)))


func _give_warriors(count: int) -> void:
	for i in count:
		Events.unit_rolled.emit(warrior.get_selected_metadata(), element.get_selected_metadata(), boost.get_selected_metadata())


func _add_beat() -> void:
	var row := _row("Баф героя")
	_only_map.append(_add(row, "Баф героя", "Тудун на 3 секунды", func() -> void:
		Events.beat_buff_started.emit(0.6, 3.0)
		get_tree().create_timer(3.0).timeout.connect(func() -> void: Events.beat_buff_ended.emit())))


func _add_waves() -> void:
	var row := _row("Волна")
	for number in range(1, GameState.last_wave() + 1):
		_option(wave, "Волна %d" % number, number)
	row.add_child(wave)
	_only_prep.append(_add(row, "Волна", "Перейти", _go_to_wave))
	_only_battle.append(_add(row, "Волна", "Победить волну", func() -> void: _sweeping = true))


func _go_to_wave() -> void:
	GameState.wave = wave.get_selected_metadata()
	Events.state_changed.emit()


func _refresh() -> void:
	for field: String in _values:
		_values[field].text = str(GameState.get(field))
	var phase := GameState.phase
	var prep := phase == GameState.Phase.PREP
	var battle := phase == GameState.Phase.BATTLE
	for button in _only_map:
		button.disabled = not (prep or battle)
	for button in _only_prep:
		button.disabled = not prep or GameState.slot_busy
	for button in _only_battle:
		button.disabled = not battle


func _row(title: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var label := Label.new()
	label.text = title
	label.custom_minimum_size.x = 96
	row.add_child(label)
	_rows.add_child(row)
	return row


func _add(row: Control, title: String, text: String, action: Callable) -> Button:
	var button := _button(text, action)
	row.add_child(button)
	buttons["%s: %s" % [title, text]] = button
	return button


func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	return button


func _option(list: OptionButton, text: String, value: Variant) -> void:
	list.focus_mode = Control.FOCUS_NONE
	list.add_item(text)
	list.set_item_metadata(list.item_count - 1, value)
