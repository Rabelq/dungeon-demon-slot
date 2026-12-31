class_name UpgradeShop
extends GridContainer
## Прилавок NPC: улучшения за золото в две колонки. Список, уровни и цены лежат в slot/data/slot.json,
## shop там говорит, у кого что продаётся: machine Механик, squad Ювелир, drummer Коллекционер.

const ICON := 62.0
const PERCENT: Array[String] = ["clean", "lucky", "coins", "gold", "pawn", "damage", "speed", "range", "crit", "boss", "beat"]
const LESS: Array[String] = ["web", "bass", "armor"]  ## Проценты, которые что-то уменьшают.

var _buttons := {}  ## { улучшение: кнопка }
var _cards := {}
var _abouts := {}
var _pips := {}
var _buy_sound := AudioStreamPlayer.new()


func _ready() -> void:
	columns = 2
	_buy_sound.stream = load("res://slot/sounds/buy.wav")
	add_child(_buy_sound)
	for group: Dictionary in Data.slot.upgrades:
		_add_card(group)
	Events.state_changed.connect(_refresh)
	_refresh()


## Показать товар одного NPC.
func open(shop: String) -> void:
	for group: Dictionary in Data.slot.upgrades:
		_cards[group.id].visible = group.shop == shop
	_refresh()


func _add_card(group: Dictionary) -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Look.style("cell", 10))
	card.custom_minimum_size = Vector2(520, 0)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var icon := Control.new()
	icon.custom_minimum_size = Vector2.ONE * ICON
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.draw.connect(func() -> void: Art.upgrade(icon, group.id, Vector2.ONE * ICON / 2, ICON / 2))
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 1)
	var title := Label.new()
	title.text = group.name
	title.add_theme_color_override("font_color", Art.GOLD)
	title.add_theme_font_size_override("font_size", 18)
	var about := Label.new()
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about.add_theme_font_size_override("font_size", 14)
	about.add_theme_constant_override("line_spacing", 0)
	var pips := Control.new()
	pips.custom_minimum_size = Vector2(0, 13)
	pips.draw.connect(_draw_pips.bind(pips, group))
	var button := Button.new()
	button.custom_minimum_size = Vector2(112, 46)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(_buy.bind(group.id))
	for part: Control in [title, about, pips]:
		text.add_child(part)
	for part: Control in [icon, text, button]:
		row.add_child(part)
	card.add_child(row)
	add_child(card)
	_cards[group.id] = card
	_buttons[group.id] = button
	_abouts[group.id] = about
	_pips[group.id] = pips


func _buy(id: String) -> void:
	if GameState.buy_upgrade(id):
		_buy_sound.play()


func _refresh() -> void:
	for group: Dictionary in Data.slot.upgrades:
		var next := GameState.next_upgrade(group.id)
		var button: Button = _buttons[group.id]
		button.text = "Всё" if next.is_empty() else str(next.price)
		button.disabled = next.is_empty() or GameState.gold < next.price
		var now := GameState.owned_upgrades(group.type)
		var line := "" if now.is_empty() else amount(group, now.size())
		if not next.is_empty():
			line = amount(group, next.level) if now.is_empty() else "%s, станет %s" % [line, amount(group, next.level)]
		_abouts[group.id].text = "%s: %s" % [group.about, line]
		_pips[group.id].queue_redraw()


## Что даёт улучшение на этом уровне: "+15%", "×1.3", "+20".
static func amount(group: Dictionary, level: int) -> String:
	var values: Array = group.values.slice(0, level)
	var sum: float = values.reduce(func(total: float, value: float) -> float: return total + value, 0.0)
	if group.type == "hold":
		return "×%.1f" % values[-1]
	if group.type == "encore":
		return "один раз"
	if group.type in LESS:
		return "−%d%%" % roundi(sum * 100)
	return "%d%%" % roundi(sum * 100) if group.type in ["clean", "lucky"] else "+%d%%" % roundi(sum * 100) if group.type in PERCENT else "+%d" % roundi(sum)


func _draw_pips(pips: Control, group: Dictionary) -> void:
	var level := GameState.upgrade_level(group.id)
	for i in group.values.size():
		var plate := Rect2(i * 28, 5, 23, 7)
		pips.draw_rect(plate.grow(1), Art.INK)
		pips.draw_rect(plate, Art.GOLD if i < level else Color("4a2636"))
