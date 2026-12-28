class_name AtlasView
extends Control
## Рисует сетку карт и ловит клики по ней.

signal picked(id: String)

const RADIUS := 25.0
const GOLD := Color("f2b84b")

var selected := ""
var fresh: Array[String] = []  ## Только что открытые карты, они пульсируют.

var _splash_at := ""  ## Карта, на которую только что лёг дёготь.
var _splash := 0.0
var _hovered := ""
var _time := 0.0


func map_at(at: Vector2) -> String:
	for map: Dictionary in Atlas.maps():
		if at.distance_to(HideoutRoom.point(map.at)) < RADIUS + 8:
			return map.id
	return ""


func splash(id: String) -> void:
	_splash_at = id
	_splash = 1.0


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_time += delta
		_splash = move_toward(_splash, 0, delta * 2)
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_hovered = map_at(event.position)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var id := map_at(event.position)
		if id != "":
			picked.emit(id)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("12070e"))
	HideoutRoom.glow(self, HideoutRoom.point(Atlas.map(Data.atlas.start).at), Vector2(360, 230), Color(0.75, 0.12, 0.2, 0.45))
	for map: Dictionary in Atlas.maps():
		for other: String in map.opens:
			_draw_path(map, Atlas.map(other))
	for map: Dictionary in Atlas.maps():
		_draw_map(map)
	draw_rect(Rect2(Vector2.ZERO, size), Color(GOLD, 0.4), false, 2)


func _draw_path(from: Dictionary, to: Dictionary) -> void:
	var a := HideoutRoom.point(from.at)
	var b := HideoutRoom.point(to.at)
	if Atlas.is_done(from.id):
		draw_line(a, b, Color(GOLD, 0.25), 9, true)
		draw_line(a, b, GOLD, 3, true)
	else:
		draw_dashed_line(a, b, Color(0.6, 0.45, 0.5, 0.55), 2, 7)


func _draw_map(map: Dictionary) -> void:
	var at := HideoutRoom.point(map.at)
	var open := Atlas.is_open(map.id)
	var done := Atlas.is_done(map.id)
	var color := Atlas.color(int(map.tier))
	if open and not done:
		var pulse := 0.5 + 0.5 * sin(_time * (5.0 if map.id in fresh else 2.5))
		HideoutRoom.glow(self, at, Vector2.ONE * (44 + pulse * 10), Color(color, 0.6))
	# Фишка казино: ободок с насечками цвета тира.
	draw_circle(at, RADIUS, color if open else Color("4a3540"), true, -1, true)
	for i in 8:
		var angle := TAU * i / 8
		draw_line(at + Vector2.from_angle(angle) * (RADIUS - 6), at + Vector2.from_angle(angle) * (RADIUS - 1), Color("160b12"), 5)
	draw_circle(at, RADIUS - 7, Color("5a1626") if open else Color("21131b"), true, -1, true)
	var mods := Atlas.mods(map.id).size()
	if mods > 0:
		_draw_tar(at, mods)
	if map.id == _splash_at and _splash > 0:
		draw_arc(at, RADIUS + 34 * (1 - _splash), 0, TAU, 40, Color(0.75, 0.4, 1.0, _splash), 6, true)
	if map.id == selected or map.id == _hovered:
		draw_arc(at, RADIUS + 4, 0, TAU, 40, Color.WHITE if map.id == selected else Color(1, 1, 1, 0.5), 3, true)
	_text(at + Vector2(0, 6), "Т%d" % map.tier, 16, Color.WHITE if open else Color("9c8791"))
	if done:
		var mark := at + Vector2(19, -19)
		draw_circle(mark, 10, Color("2f8f4e"), true, -1, true)
		draw_polyline([mark + Vector2(-5, 0), mark + Vector2(-1, 4), mark + Vector2(5, -4)], Color.WHITE, 2.5, true)
	_text(at + Vector2(0, RADIUS + 19), map.name, 14, Color("f6e6c8") if open else Color("9c8791"))


## Дёготь стекает по фишке. Потёков столько, сколько усилений.
func _draw_tar(at: Vector2, mods: int) -> void:
	HideoutRoom.glow(self, at, Vector2.ONE * 46, Color(0.6, 0.2, 1.0, 0.7))
	draw_circle(at, RADIUS, Color("12061c"), true, -1, true)
	draw_arc(at, RADIUS - 1, 0, TAU, 40, Color("b06cf0"), 2.5, true)
	for i in mods:
		var x := (i - (mods - 1) / 2.0) * 14
		var drop := at + Vector2(x, RADIUS + 3 + 3 * sin(_time * 1.6 + i * 2))
		draw_line(at + Vector2(x, 12), drop, Color("12061c"), 8)
		draw_circle(drop, 5.5, Color("12061c"), true, -1, true)
		draw_circle(drop + Vector2(-1.5, -1), 1.6, Color("d9a8ff"))


func _text(at: Vector2, text: String, font_size: int, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var start := at - Vector2(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x / 2, 0)
	draw_string_outline(font, start, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 6, Color("160b12"))
	draw_string(font, start, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
