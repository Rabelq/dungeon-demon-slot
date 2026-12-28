class_name HideoutRoom
extends Node2D
## Комната хайдаута: рисует пол и стены, знает, где можно пройти, и ищет дорогу.

const CELL := 20
const GRID := Vector2i(64, 36)
const GOLD := Color("f2b84b")
const DARK := Color("160b12")

var _floor: Rect2
var _obstacles: Array[Dictionary] = []  ## Овалы: { at, size }.
var _grid := AStarGrid2D.new()


func _ready() -> void:
	var from := point(Data.hideout.floor.from)
	_floor = Rect2(from, point(Data.hideout.floor.to) - from)
	for item: Dictionary in Data.hideout.decor_obstacles:
		_obstacles.append({ "at": point(item.at), "size": point(item.size) })
	for spot: Dictionary in Data.hideout.spots.values():
		_obstacles.append({ "at": point(spot.at), "size": point(spot.obstacle) })
	_grid.region = Rect2i(Vector2i.ZERO, GRID)
	_grid.cell_size = Vector2(CELL, CELL)
	_grid.offset = _grid.cell_size / 2
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	for x in GRID.x:
		for y in GRID.y:
			var cell := Vector2i(x, y)
			_grid.set_point_solid(cell, not is_walkable(_grid.get_point_position(cell)))


static func point(pair: Array) -> Vector2:
	return Vector2(pair[0], pair[1])


## Мягкое пятно света.
static func glow(canvas: CanvasItem, center: Vector2, size: Vector2, color: Color) -> void:
	for i in 12:
		canvas.draw_colored_polygon(ellipse(center, size * (1.0 - i / 12.0)), Color(color, color.a / 12))


static func ellipse(center: Vector2, size: Vector2, corners := 40) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in corners:
		points.append(center + Vector2.from_angle(TAU * i / corners) * size)
	return points


func is_walkable(at: Vector2) -> bool:
	if not _floor.has_point(at):
		return false
	for item in _obstacles:
		if ((at - item.at) / item.size).length() < 1:
			return false
	return true


## Дорога в обход препятствий. Если в саму точку встать нельзя, ведёт в ближайшую свободную.
func find_path(from: Vector2, to: Vector2) -> PackedVector2Array:
	var end := to if is_walkable(to) else _grid.get_point_position(_free_cell(to))
	if _is_clear(from, end):
		return [end]
	var cells := _grid.get_point_path(_free_cell(from), _free_cell(end))
	cells.append(end)
	# Лишние повороты выкидываем: идём сразу к самой дальней точке, до которой путь прямой.
	var path := PackedVector2Array()
	var current := from
	var next := 0
	while next < cells.size():
		var farthest := next
		for i in range(next, cells.size()):
			if _is_clear(current, cells[i]):
				farthest = i
		current = cells[farthest]
		path.append(current)
		next = farthest + 1
	return path


func _is_clear(from: Vector2, to: Vector2) -> bool:
	var steps := ceili(from.distance_to(to) / 6)
	for i in range(1, steps + 1):
		if not is_walkable(from.lerp(to, float(i) / steps)):
			return false
	return true


func _free_cell(at: Vector2) -> Vector2i:
	var best := Vector2i.ZERO
	var best_distance := INF
	for x in GRID.x:
		for y in GRID.y:
			var cell := Vector2i(x, y)
			var distance := at.distance_squared_to(_grid.get_point_position(cell))
			if distance < best_distance and not _grid.is_point_solid(cell):
				best = cell
				best_distance = distance
	return best


func _draw() -> void:
	_draw_wall()
	_draw_floor()
	_draw_carpet()
	for x in [90, 440, 840, 1190]:
		_draw_lamp(Vector2(x, 112))
	_draw_card_table(point(Data.hideout.decor_obstacles[0].at))
	# Тень по краям, чтобы взгляд держался в центре.
	for i in 10:
		draw_rect(Rect2(0, 0, 1280, 720).grow(-i * 7), Color(0.03, 0.0, 0.02, 0.16 - i * 0.015), false, 7)


func _draw_wall() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color("12070e"))
	draw_rect(Rect2(40, 0, 1200, 176), Color("35101f"))
	for i in 30:
		draw_rect(Rect2(40 + i * 40, 0, 20, 176), Color("3f1426"))
	draw_rect(Rect2(40, 136, 1200, 40), Color("26101a"))
	for i in 15:
		draw_rect(Rect2(48 + i * 80, 143, 64, 26), Color("3a1a26"), false, 2)
	draw_rect(Rect2(40, 134, 1200, 4), Color(GOLD, 0.7))
	# Занавес за порталом.
	for i in 11:
		var x := 530.0 + i * 20
		var drop := 150.0 + sin(i * 1.9) * 5
		draw_rect(Rect2(x, 0, 20, drop), Color("8c1c2e") if i % 2 == 0 else Color("6d1424"))
		draw_circle(Vector2(x + 10, drop), 10, Color("8c1c2e") if i % 2 == 0 else Color("6d1424"))
	for i in 7:
		draw_circle(Vector2(550 + i * 30, 52), 19, Color("a8263a"))
	draw_rect(Rect2(520, 40, 240, 9), GOLD)


func _draw_floor() -> void:
	var area := Rect2(40, 176, 1200, 500)
	draw_rect(area, Color("2b1420"))
	var tile := Vector2(60, 40)
	for x in 20:
		for y in 13:
			if (x + y) % 2 == 0:
				draw_rect(Rect2(area.position + Vector2(x, y) * tile, tile).intersection(area), Color("331926"))
	draw_rect(Rect2(40, 176, 1200, 14), Color(0, 0, 0, 0.35))
	draw_rect(area, Color(GOLD, 0.5), false, 3)


func _draw_carpet() -> void:
	var center := Vector2(640, 430)
	draw_colored_polygon(ellipse(center, Vector2(330, 212), 72), Color("4a1020"))
	draw_colored_polygon(ellipse(center, Vector2(314, 200), 72), Color("6b1629"))
	for size: Vector2 in [Vector2(314, 200), Vector2(262, 164)]:
		var line := ellipse(center, size, 72)
		line.append(line[0])
		draw_polyline(line, Color(GOLD, 0.55), 2, true)
	for i in 16:
		var at := center + Vector2.from_angle(TAU * i / 16) * Vector2(288, 182)
		_draw_diamond(at, 9, Color(GOLD, 0.6) if i % 2 == 0 else Color("2b0a14"))
	glow(self, center, Vector2(360, 240), Color(1.0, 0.45, 0.25, 0.3))


func _draw_diamond(at: Vector2, size: float, color: Color) -> void:
	draw_colored_polygon([at + Vector2(0, -size), at + Vector2(size * 0.7, 0), at + Vector2(0, size), at + Vector2(-size * 0.7, 0)], color)


func _draw_lamp(at: Vector2) -> void:
	glow(self, at + Vector2(0, -14), Vector2(120, 100), Color(1.0, 0.6, 0.25, 0.5))
	draw_rect(Rect2(at.x - 3, at.y - 4, 6, 26), GOLD.darkened(0.3))
	draw_colored_polygon([at + Vector2(-16, 0), at + Vector2(16, 0), at + Vector2(10, -28), at + Vector2(-10, -28)], Color("ffcf7a"))
	draw_colored_polygon([at + Vector2(-16, 0), at + Vector2(16, 0), at + Vector2(14, -7), at + Vector2(-14, -7)], Color("ff8a4a"))


func _draw_card_table(at: Vector2) -> void:
	draw_colored_polygon(ellipse(at + Vector2(0, 26), Vector2(108, 52)), Color(0, 0, 0, 0.4))
	draw_colored_polygon(ellipse(at + Vector2(0, 10), Vector2(100, 48)), Color("3b1a14"))
	draw_colored_polygon(ellipse(at + Vector2(0, -6), Vector2(100, 48)), Color("7a3b22"))
	draw_colored_polygon(ellipse(at + Vector2(0, -6), Vector2(88, 40)), Color("1f5a43"))
	for i in 4:
		var card := at + Vector2(-44 + i * 22, -10 + absf(i - 1.5) * 4)
		draw_rect(Rect2(card, Vector2(16, 22)), Color("f6e6c8"))
		_draw_diamond(card + Vector2(8, 11), 6, Color("b82733") if i % 2 == 0 else DARK)
	for i in 5:
		draw_colored_polygon(ellipse(at + Vector2(58, 4 - i * 5), Vector2(11, 5), 20), Color("b82733") if i % 2 == 0 else GOLD)
