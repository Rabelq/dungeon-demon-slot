extends VBoxContainer
## Пять улучшений слота за золото. Список и цены лежат в slot/data/slot.json.

const ICON := Vector2(118, 54)

var _buttons: Dictionary = {}
var _buy_sound := AudioStreamPlayer.new()


func _ready() -> void:
	_buy_sound.stream = load("res://slot/sounds/buy.wav")
	add_child(_buy_sound)
	for upgrade: Dictionary in Data.slot.upgrades:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var icon := Control.new()
		icon.custom_minimum_size = ICON
		icon.draw.connect(_draw_icon.bind(icon, upgrade))
		var text := Label.new()
		text.text = "%s\n%s" % [upgrade.name, upgrade.about]
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var button := Button.new()
		button.custom_minimum_size = Vector2(190, 50)
		button.pressed.connect(_buy.bind(upgrade.id))
		row.add_child(icon)
		row.add_child(text)
		row.add_child(button)
		add_child(row)
		_buttons[upgrade.id] = button
	Events.state_changed.connect(_refresh)
	_refresh()


func _buy(id: String) -> void:
	if GameState.buy_upgrade(id):
		_buy_sound.play()


func _refresh() -> void:
	var price := GameState.upgrade_price()
	for id: String in _buttons:
		var owned := id in GameState.upgrades
		_buttons[id].text = "Куплено" if owned else "Купить за %d" % price
		_buttons[id].disabled = owned or GameState.gold < price


## Лишняя крутка, совпавшие стихии, закреплённый барабан или монеты.
func _draw_icon(icon: Control, upgrade: Dictionary) -> void:
	icon.draw_rect(Rect2(Vector2.ZERO, ICON), SymbolArt.DARK)
	var middle := ICON / 2
	var note := "+%d%%" % roundi(upgrade.value * 100)
	match upgrade.type:
		"clean":
			SymbolArt.draw(icon, "fire", Vector2(24, middle.y), 12)
			SymbolArt.draw(icon, "+ice", Vector2(52, middle.y), 12)
			note = "−%d%%" % roundi(upgrade.value * 100)
		"spins":
			icon.draw_arc(Vector2(34, middle.y), 14, -0.6, 4.4, 24, SymbolArt.GOLD, 4, true)
			icon.draw_colored_polygon([Vector2(38, middle.y - 18), Vector2(52, middle.y - 9), Vector2(39, middle.y - 2)], SymbolArt.GOLD)
			note = "+%d" % upgrade.value
		"hold":
			icon.draw_rect(Rect2(18, middle.y - 18, 34, 36), Color("7fd0ff"), false, 4)
			SymbolArt.draw(icon, "archer", Vector2(35, middle.y), 11)
			note = "×%.1f" % upgrade.value
		"coins":
			for i in 3:
				icon.draw_circle(Vector2(22 + i * 13, middle.y + 7 - i * 7), 10, SymbolArt.GOLD.darkened(0.4))
				icon.draw_circle(Vector2(22 + i * 13, middle.y + 7 - i * 7), 8, SymbolArt.GOLD)
	icon.draw_string(get_theme_default_font(), Vector2(70, middle.y + 6), note, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, SymbolArt.CREAM)
