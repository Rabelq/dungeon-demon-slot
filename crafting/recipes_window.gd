class_name RecipesWindow
extends CraftFrame
## Книга рецептов: изученные видно целиком, у остальных только редкость, слот и намёк.

var cards := GridContainer.new()

var _progress := label("", 18, GOLD)


func _init() -> void:
	super(Data.hideout.spots.recipes.title, Data.hideout.spots.recipes.line, 1060)
	body.add_child(_progress)
	cards.columns = 2
	cards.add_theme_constant_override("h_separation", 14)
	cards.add_theme_constant_override("v_separation", 12)
	body.add_child(cards)
	body.add_child(label("Без рецепта: три вещи одного слота и одной редкости сливаются в вещь получше, от обычных до эпических.\nРецепты очень редко падают с врагов. Можно и угадать сочетание у Кузнеца, но ошибка сожжёт вещи.", 16, QUIET))


func refresh() -> void:
	_progress.text = "Изучено рецептов: %d из %d" % [GameState.recipes.size(), Crafting.recipes().size()]
	for card in cards.get_children():
		cards.remove_child(card)
		card.queue_free()
	for one: Dictionary in Crafting.recipes():
		cards.add_child(_card(one))


func _card(one: Dictionary) -> Control:
	var known := Crafting.is_known(one.id)
	var made: Dictionary = Data.items.items[one.id]
	var rarity: Dictionary = Data.items.rarities[made.rarity]
	var card := HBoxContainer.new()
	card.custom_minimum_size = Vector2(505, 112)
	card.add_theme_constant_override("separation", 12)
	var icon := Control.new()
	icon.custom_minimum_size = Vector2(74, 74)
	icon.draw.connect(func() -> void:
		var rect := Rect2(0, 4, 74, 74)
		Look.box(icon, "cell", rect)
		icon.draw_rect(rect.grow(-5), Color(Color.html(rarity.color), 1.0 if known else 0.4), false, 2)
		icon.draw_set_transform(rect.get_center(), 0, Vector2.ONE * 1.2)
		CraftCell.draw_slot_icon(icon, made.slot, Color.html(rarity.color) if known else Color("4a2a3a")))
	card.add_child(icon)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 2)
	card.add_child(text)
	text.add_child(label(made.name if known else "Рецепт не открыт", 19, Color.html(rarity.color)))
	text.add_child(label("%s, слот «%s»" % [rarity.name, Data.items.slots[made.slot].name], 15, QUIET))
	text.add_child(label(" + ".join(one.parts.map(part_text)) if known else "Намёк: " + one.hint, 16))
	return card


## Часть рецепта словами: «Козлиная маска (эпическая)».
static func part_text(part: Array) -> String:
	return "%s (%s)" % [Data.items.items[part[0]].name, Data.items.rarities[part[1]].name.to_lower()]
