class_name CrafterWindow
extends CraftFrame
## Окно крафтера: слева стеш и сумка, справа горн на три вещи.
## Вещи до самого крафта лежат на своих местах, горн помнит только места.

const COLUMNS := 8

var forge: Array = []  ## Места выбранных вещей.
var cells: Array[CraftCell] = []
var slots: Array[CraftCell] = []
var craft_button := Button.new()
var enchant_button := Button.new()
var outcome := label("", 17)  ## Что получится или что получилось.

var _gold := label("", 18, GOLD)
var _message := ""  ## Итог последнего крафта, виден до следующего выбора.
var _message_color := Color.WHITE
var _armed := false  ## Крафт вслепую срабатывает со второго нажатия.


func _init() -> void:
	super(Data.hideout.spots.crafter.title, Data.hideout.spots.crafter.line, 1060)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 26)
	body.add_child(columns)
	var left := VBoxContainer.new()
	columns.add_child(left)
	left.add_child(label("Стеш", 19, GOLD))
	left.add_child(_grid("stash", int(Data.items.stash_size)))
	left.add_child(label("Сумка", 19, GOLD))
	left.add_child(_grid("bag", int(Data.items.bag_size)))

	var right := VBoxContainer.new()
	right.size_flags_horizontal = SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 12)
	columns.add_child(right)
	right.add_child(label("Горн", 19, GOLD))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	right.add_child(row)
	for i in int(Data.recipes.slots):
		var cell := CraftCell.new()
		cell.custom_minimum_size = Vector2(92, 92)
		cell.pressed.connect(func() -> void: toggle(forge[i]))
		slots.append(cell)
		row.add_child(cell)
	outcome.custom_minimum_size.y = 190
	outcome.size_flags_vertical = SIZE_EXPAND_FILL
	right.add_child(outcome)
	right.add_child(_gold)
	for button: Button in [craft_button, enchant_button]:
		button.focus_mode = FOCUS_NONE
		button.custom_minimum_size.y = 48
		right.add_child(button)
	craft_button.pressed.connect(_on_craft)
	enchant_button.pressed.connect(_on_enchant)


func open() -> void:
	forge.clear()
	_message = ""
	_armed = false
	super()


## Положить вещь в горн или вынуть обратно.
func toggle(place: Array) -> void:
	_message = ""
	_armed = false
	if place in forge:
		forge.erase(place)
	elif forge.size() < slots.size():
		forge.append(place)
	refresh()


func refresh() -> void:
	forge = forge.filter(func(place: Array) -> bool: return not Items.at(place).is_empty())
	for cell in cells:
		cell.show_item(Items.at(cell.place), cell.place in forge)
	for i in slots.size():
		slots[i].show_item(Items.at(forge[i]) if i < forge.size() else {})
	_gold.text = "Золото: %d" % GameState.gold
	craft_button.disabled = not Crafting.can_craft(forge)
	craft_button.text = "Объединить"
	if _is_blind():
		craft_button.text = "Точно? Вещи могут сгореть" if _armed else "Рискнуть"
	enchant_button.text = "Перезачаровать за %d" % Crafting.enchant_price()
	enchant_button.disabled = forge.size() != 1 or not Crafting.can_enchant(Items.at(forge[0]))
	outcome.text = _message if _message != "" else _forecast()
	outcome.add_theme_color_override("font_color", _message_color if _message != "" else Color("f6e6c8"))


## Игрок не знает, что выйдет. Есть такой рецепт или нет, окно не выдаёт.
func _is_blind() -> bool:
	if not Crafting.can_craft(forge):
		return false
	var items := _items()
	var found := Crafting.recipe_for(items)
	return Crafting.merged_rarity(items) == "" and (found.is_empty() or not Crafting.is_known(found.id))


func _items() -> Array:
	return forge.map(func(place: Array) -> Dictionary: return Items.at(place))


func _forecast() -> String:
	if forge.is_empty():
		return "Нажми на вещь, чтобы положить её в горн.\n\nТри вещи одного слота и одной редкости сливаются в вещь получше. Другие сочетания работают только по рецептам.\n\nОдну эпическую вещь можно перезачаровать: оба бафа выпадут заново."
	if forge.size() == 1:
		return CraftCell.describe(Items.at(forge[0]))
	if forge.size() < slots.size():
		return "Нужна ещё одна вещь."
	if _is_blind():
		return "Такого рецепта ты не знаешь.\n\nЕсли он существует, ты получишь вещь и изучишь рецепт. Если нет, все три вещи сгорят."
	var items := _items()
	var rarity := Crafting.merged_rarity(items)
	if rarity != "":
		return "Получится: %s вещь, слот «%s». Основа останется от одной из трёх." % [Data.items.rarities[rarity].name.to_lower(), Data.items.slots[Items.slot(items[0])].name]
	var made: Dictionary = Data.items.items[Crafting.recipe_for(items).id]
	return "Получится: %s\n%s\n\n%s" % [made.name, Data.items.rarities[made.rarity].name, made.about]


func _on_craft() -> void:
	if _is_blind() and not _armed:
		_armed = true
		refresh()
		return
	_armed = false
	var places := forge.duplicate()
	forge.clear()
	var done := Crafting.craft(places)
	match done.result:
		Crafting.Result.BURNED:
			_say("Вещи сгорели. Такого рецепта нет.", Color("ff6a5a"))
		Crafting.Result.MERGED, Crafting.Result.MADE:
			var text := "Готово!\n" + CraftCell.describe(done.item)
			if done.learned:
				text += "\n\nРецепт изучен, он теперь в книге."
			_say(text, Items.color(done.item).lightened(0.3))
	refresh()


func _on_enchant() -> void:
	if Crafting.enchant(forge[0]):
		_say("Новые бафы:\n" + CraftCell.describe(Items.at(forge[0])), Items.color(Items.at(forge[0])).lightened(0.3))
	refresh()


func _say(text: String, text_color: Color) -> void:
	_message = text
	_message_color = text_color


func _grid(list: String, count: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	for i in count:
		var cell := CraftCell.new([list, i])
		cell.pressed.connect(func() -> void: toggle(cell.place))
		cells.append(cell)
		grid.add_child(cell)
	return grid
