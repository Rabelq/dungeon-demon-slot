extends Control
## Карточки отряда и запас усилений. Усиление выбирают нажатием, затем нажимают на героя.

const CARD := Vector2(82, 104)
const GAP := 6.0
const ROW := Vector2(0, 36)
const TEXT := Color("f6e6c8")

var _selected := -1  ## Какое усиление из запаса сейчас в руке.


func _ready() -> void:
	Events.state_changed.connect(_refresh)
	mouse_exited.connect(queue_redraw)


func _refresh() -> void:
	if GameState.phase != GameState.Phase.PREP or _selected >= GameState.boost_stock.size():
		_selected = -1
	queue_redraw()


func card_rect(index: int) -> Rect2:
	return Rect2(Vector2(index * (CARD.x + GAP), 0), CARD)


func boost_rect(index: int) -> Rect2:
	var left := int(Data.heroes.squad_limit) * (CARD.x + GAP) + 8
	return Rect2(left, index * ROW.y, size.x - left, ROW.y - 4)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		mouse_default_cursor_shape = CURSOR_POINTING_HAND if _is_active(event.position) else CURSOR_ARROW
		queue_redraw()
	if not (event is InputEventMouseButton and event.pressed):
		return
	if event.button_index == MOUSE_BUTTON_RIGHT:
		_selected = -1
	elif event.button_index == MOUSE_BUTTON_LEFT and GameState.phase == GameState.Phase.PREP:
		var boost := _boost_at(event.position)
		var unit := _unit_at(event.position)
		if boost >= 0:
			_selected = -1 if boost == _selected else boost
		elif unit >= 0 and _selected >= 0:
			var chosen := _selected
			_selected = -1
			Squad.give_boost(chosen, unit)
	queue_redraw()


func _is_active(at: Vector2) -> bool:
	return GameState.phase == GameState.Phase.PREP and (_boost_at(at) >= 0 or (_selected >= 0 and _unit_at(at) >= 0))


func _unit_at(at: Vector2) -> int:
	for i in GameState.squad.size():
		if card_rect(i).has_point(at):
			return i
	return -1


func _boost_at(at: Vector2) -> int:
	for i in GameState.boost_stock.size():
		if boost_rect(i).has_point(at):
			return i
	return -1


func _get_tooltip(at: Vector2) -> String:
	var boost_index := _boost_at(at)
	if boost_index >= 0:
		var boost := Data.boost(GameState.boost_stock[boost_index])
		return "%s: %s\nДействует до конца карты.\nНажми сюда, затем на карточку героя." % [boost.name, boost.about]
	var unit_index := _unit_at(at)
	if unit_index < 0:
		return ""
	var unit := GameState.squad[unit_index]
	var stats := Data.hero_stats(unit.id, unit.stars, unit.rarity)
	var power := "Лечение: %d" % stats.heal if stats.has("heal") else "Урон: %d" % stats.damage
	var lines: Array[String] = [
		"%s, %s" % [stats.name, Data.slot.rarity[unit.rarity].name.to_lower()],
		stats.about,
		"Здоровье: %d   %s" % [stats.hp, power],
	]
	for id: String in unit.boosts:
		lines.append("%s: %s" % [Data.boost(id).name, Data.boost(id).about])
	if Squad.can_merge(unit):
		lines.append("Для слияния: %d из %d" % [Squad.copies(unit), Data.heroes.scaling.merge_count])
	return "\n".join(lines)


func _draw() -> void:
	for i in int(Data.heroes.squad_limit):
		_draw_card(i)
	for i in int(Data.boosts.stock_limit):
		_draw_boost_row(i)


func _draw_card(index: int) -> void:
	var font := ThemeDB.fallback_font
	var center := HORIZONTAL_ALIGNMENT_CENTER
	var card := card_rect(index)
	if index >= GameState.squad.size():
		draw_rect(card, Color("160b12", 0.45))
		draw_rect(card, Color("f2b84b", 0.2), false, 1)
		return
	var unit := GameState.squad[index]
	var stats := Data.hero(unit.id)
	var rim := Data.rarity_color(unit.rarity)
	draw_rect(card, Color("160b12"))
	if _selected >= 0:
		var glow := Color.html(Data.boost(GameState.boost_stock[_selected]).color)
		draw_rect(card, Color(glow, 0.4 if card.has_point(get_local_mouse_position()) else 0.18))
		draw_rect(card.grow(2), glow, false, 2)
	draw_rect(card, rim, false, 2)
	Figure.draw(self, stats, card.position + Vector2(CARD.x / 2, 32), 19, rim)
	draw_string(font, card.position + Vector2(0, 80), stats.name, center, CARD.x, 12, TEXT)
	Figure.draw_stars(self, unit.stars, card.position + Vector2(CARD.x / 2, 93), 6)
	var copies := Squad.copies(unit)
	if copies > 1 and Squad.can_merge(unit):
		draw_string(font, card.position + Vector2(6, 16), "%d/%d" % [copies, Data.heroes.scaling.merge_count], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("f2b84b"))
	if unit.has("fallen"):
		draw_rect(card, Color("160b12", 0.65))
		draw_string(font, card.position + Vector2(0, 50), "Пал", center, CARD.x, 18, Color("ff6a5a"))
	for i in unit.boosts.size():
		Hero.draw_boost(self, unit.boosts[i], card.position + Vector2(CARD.x - 11, 12 + i * 16), 6)


func _draw_boost_row(index: int) -> void:
	var font := ThemeDB.fallback_font
	var row := boost_rect(index)
	var baseline := row.position + Vector2(0, 21)
	if index >= GameState.boost_stock.size():
		draw_rect(row, Color("160b12", 0.45))
		draw_rect(row, Color("f2b84b", 0.2), false, 1)
		draw_string(font, baseline, "Усиление", HORIZONTAL_ALIGNMENT_CENTER, row.size.x, 13, Color(TEXT, 0.5))
		return
	var id := GameState.boost_stock[index]
	var color := Color.html(Data.boost(id).color)
	var picked := index == _selected
	draw_rect(row, Color(color, 0.45) if picked else Color("160b12"))
	draw_rect(row, color, false, 3 if picked else 2)
	Hero.draw_boost(self, id, row.position + Vector2(17, row.size.y / 2), 7)
	draw_string(font, baseline + Vector2(30, 0), "Кому?" if picked else Data.boost(id).name, HORIZONTAL_ALIGNMENT_LEFT, row.size.x - 32, 13, TEXT)
