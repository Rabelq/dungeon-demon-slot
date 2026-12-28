extends Control
## ЗАГЛУШКА. Показывает отряд и запас усилений. Нажатия делает задача «Отряд».

const CARD := Vector2(82, 104)
const GAP := 6.0


func _ready() -> void:
	Events.state_changed.connect(queue_redraw)


func _draw() -> void:
	var font := ThemeDB.fallback_font
	for i in int(Data.heroes.squad_limit):
		var card := Rect2(Vector2(i * (CARD.x + GAP), 0), CARD)
		var filled := i < GameState.squad.size()
		draw_rect(card, Color("160b12", 1.0 if filled else 0.45))
		if not filled:
			draw_rect(card, Color("f2b84b", 0.2), false, 1)
			continue
		var unit := GameState.squad[i]
		var stats := Data.hero(unit.id)
		var rim := Data.rarity_color(unit.rarity)
		draw_rect(card, rim, false, 2)
		Figure.draw(self, stats, card.position + Vector2(CARD.x / 2, 32), 19, rim)
		var center := HORIZONTAL_ALIGNMENT_CENTER
		draw_string(font, card.position + Vector2(0, 80), stats.name, center, CARD.x, 12, Color("f6e6c8"))
		Figure.draw_stars(self, unit.stars, card.position + Vector2(CARD.x / 2, 93), 6)
	var left := 8 * (CARD.x + GAP) + 8
	for i in int(Data.boosts.stock_limit):
		var row := Rect2(left, i * 36, size.x - left, 32)
		var filled := i < GameState.boost_stock.size()
		var color := Color.html(Data.boost(GameState.boost_stock[i]).color) if filled else Color("f2b84b", 0.2)
		var text: String = Data.boost(GameState.boost_stock[i]).name if filled else "Усиление"
		draw_rect(row, Color("160b12", 1.0 if filled else 0.45))
		draw_rect(row, color, false, 2 if filled else 1)
		draw_string(font, row.position + Vector2(0, 21), text, HORIZONTAL_ALIGNMENT_CENTER, row.size.x, 13, Color("f6e6c8", 1.0 if filled else 0.5))
