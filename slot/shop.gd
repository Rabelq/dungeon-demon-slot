extends VBoxContainer
## Пять улучшений слота за золото. Список и цены лежат в slot/data/slot.json.

const ICON := Vector2(118, 54)

var _buttons: Dictionary = {}
var _buy_sound := AudioStreamPlayer.new()


func _ready() -> void:
	_buy_sound.stream = load("res://slot/sounds/buy.wav")
	add_child(_buy_sound)
	var caption := Label.new()
	caption.text = "Набор символов сейчас"
	caption.add_theme_font_size_override("font_size", 13)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(caption)
	add_child(SymbolPool.new())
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


## Что изменится: символ на символ, лишняя крутка или шансы рамки до и после.
func _draw_icon(icon: Control, upgrade: Dictionary) -> void:
	icon.draw_rect(Rect2(Vector2.ZERO, ICON), SymbolArt.DARK)
	var middle := ICON / 2
	match upgrade.type:
		"swap":
			SymbolArt.draw(icon, upgrade.from, Vector2(26, middle.y), 14)
			SymbolArt.draw(icon, upgrade.to, Vector2(ICON.x - 26, middle.y), 14)
			icon.draw_line(middle - Vector2(9, 0), middle + Vector2(5, 0), SymbolArt.GOLD, 3)
			icon.draw_colored_polygon([middle + Vector2(3, -7), middle + Vector2(12, 0), middle + Vector2(3, 7)], SymbolArt.GOLD)
		"spins":
			icon.draw_arc(Vector2(34, middle.y), 14, -0.6, 4.4, 24, SymbolArt.GOLD, 4, true)
			icon.draw_colored_polygon([Vector2(38, middle.y - 18), Vector2(52, middle.y - 9), Vector2(39, middle.y - 2)], SymbolArt.GOLD)
			icon.draw_string(get_theme_default_font(), Vector2(62, middle.y + 9), "+%d" % upgrade.value, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, SymbolArt.CREAM)
		"frame":
			_draw_chances(icon, Data.slot.frame, 12)
			_draw_chances(icon, upgrade.value, 32)


func _draw_chances(icon: Control, weights: Dictionary, top: float) -> void:
	var total: float = weights.values().reduce(func(sum: float, x: float) -> float: return sum + x, 0.0)
	var left := 9.0
	for rarity: String in weights:
		var width: float = (ICON.x - 18) * weights[rarity] / total
		icon.draw_rect(Rect2(left, top, width - 1, 11), Data.rarity_color(rarity))
		left += width
