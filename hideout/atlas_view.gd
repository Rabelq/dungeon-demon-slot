class_name AtlasView
extends Control
## Рисует сетку карт и ловит клики по ней.

signal picked(id: String)

const RADIUS := 25.0
const GOLD := Color("f2b84b")

var selected := ""
var fresh: Array[String] = []  ## Только что открытые карты, они пульсируют.

var _hovered := ""
var _time := 0.0


func map_at(at: Vector2) -> String:
	for map: Dictionary in Atlas.maps():
		if at.distance_to(HideoutRoom.point(map.at)) < RADIUS + 8:
			return map.id
	return ""


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_time += delta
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
	if map.id == selected or map.id == _hovered:
		draw_arc(at, RADIUS + 4, 0, TAU, 40, Color.WHITE if map.id == selected else Color(1, 1, 1, 0.5), 3, true)
	_text(at + Vector2(0, 6), "Т%d" % map.tier, 16, Color.WHITE if open else Color("9c8791"))
	if done:
		var mark := at + Vector2(19, -19)
		draw_circle(mark, 10, Color("2f8f4e"), true, -1, true)
		draw_polyline([mark + Vector2(-5, 0), mark + Vector2(-1, 4), mark + Vector2(5, -4)], Color.WHITE, 2.5, true)
	_text(at + Vector2(0, RADIUS + 19), map.name, 14, Color("f6e6c8") if open else Color("9c8791"))


func _text(at: Vector2, text: String, font_size: int, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var start := at - Vector2(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x / 2, 0)
	draw_string_outline(font, start, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 6, Color("160b12"))
	draw_string(font, start, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
