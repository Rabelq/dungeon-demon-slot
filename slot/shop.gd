extends VBoxContainer
## Пять улучшений слота за золото. Список и цены лежат в slot/data/slot.json.

var _buttons: Dictionary = {}


func _ready() -> void:
	for upgrade: Dictionary in Data.slot.upgrades:
		var row := HBoxContainer.new()
		var text := Label.new()
		text.text = "%s\n%s" % [upgrade.name, upgrade.about]
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var button := Button.new()
		button.custom_minimum_size = Vector2(190, 50)
		button.pressed.connect(GameState.buy_upgrade.bind(upgrade.id))
		row.add_child(text)
		row.add_child(button)
		add_child(row)
		_buttons[upgrade.id] = button
	Events.state_changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	var price := GameState.upgrade_price()
	for id: String in _buttons:
		var owned := id in GameState.upgrades
		_buttons[id].text = "Куплено" if owned else "Купить за %d" % price
		_buttons[id].disabled = owned or GameState.gold < price
