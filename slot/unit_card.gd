class_name UnitCard
extends Control
## Описание воина под автоматом: того, на кого смотрят, а иначе последнего выпавшего.

var _new: Dictionary = {}
var _looked: Dictionary = {}


func show_new(unit: Dictionary) -> void:
	_new = unit
	queue_redraw()


func inspect(unit: Dictionary) -> void:
	_looked = unit
	queue_redraw()


func _draw() -> void:
	var font := get_theme_default_font()
	draw_rect(Rect2(Vector2.ZERO, size), SymbolArt.DARK)
	var unit := _new if _looked.is_empty() else _looked
	if unit.is_empty():
		var help := "Стихия и баф дают вещество: огонь и молния это плазма, вода и яд это кислота.\n\nПеретащи воина на такого же воина: их вещества сплавятся в новое. Плохие тоже: из двух слабых выходит редкость.\n\nТри одинаковых воина одной стихии сами сливаются в тир выше, и на поле тоже."
		draw_multiline_string(font, Vector2(10, 22), help, HORIZONTAL_ALIGNMENT_LEFT, size.x - 20, 13, -1, SymbolArt.CREAM)
		return
	var stats := Units.stats(unit)
	WarriorArt.draw(self, unit, Vector2(42, 46), 25)
	var color := Units.color(unit.substance).lightened(0.3)
	draw_string(font, Vector2(88, 22), Units.title(unit) + (", тир %d" % unit.tier if unit.tier > 1 else ""), HORIZONTAL_ALIGNMENT_LEFT, size.x - 92, 15, color)
	draw_string(font, Vector2(88, 41), Units.recipe(unit.substance), HORIZONTAL_ALIGNMENT_LEFT, size.x - 92, 13, Color(SymbolArt.CREAM, 0.7))
	draw_string(font, Vector2(88, 60), "Урон %d   раз в %.1f с" % [roundi(stats.damage), stats.interval], HORIZONTAL_ALIGNMENT_LEFT, size.x - 92, 13, SymbolArt.CREAM)
	draw_string(font, Vector2(88, 78), "Дальность %.1f" % stats.range, HORIZONTAL_ALIGNMENT_LEFT, size.x - 92, 13, SymbolArt.CREAM)
	var top := 104.0
	for line: Array in [[Units.about(unit.substance), SymbolArt.GOLD], [stats.about, SymbolArt.CREAM], [Units.traits_text(unit.substance), Color(SymbolArt.CREAM, 0.7)]]:
		draw_multiline_string(font, Vector2(10, top), line[0], HORIZONTAL_ALIGNMENT_LEFT, size.x - 20, 12, 3, line[1])
		top += font.get_multiline_string_size(line[0], HORIZONTAL_ALIGNMENT_LEFT, size.x - 20, 12, 3).y + 3
