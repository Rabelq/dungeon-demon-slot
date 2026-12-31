@tool
class_name LacquerBox
extends StyleBox
## Лакированная панель с золотой фаской: тень, металл, тёмный паз, перелив от верха к низу и блик.
## Рисуется кодом, поэтому чёткая на любом экране.

@export var top := Color("5a1428")
@export var bottom := Color("2a0a16")
@export var metal := Color("f2b84b")
@export var radius := 10.0
@export var rim := 3.0
@export var gloss := 0.12
@export var shadow := 6.0
@export var hollow := false  ## Только рамка, без середины.


func _draw(to: RID, rect: Rect2) -> void:
	for i in 4:
		if shadow > 0 and not hollow:
			_fill(to, Rect2(rect.position + Vector2(0, shadow * 0.5), rect.size).grow(shadow * (1 - i / 4.0)), radius + shadow, Color(0, 0, 0, 0.13), Color(0, 0, 0, 0.13))
	if hollow:
		for ring: Array in [[-2.0, metal.darkened(0.7), 4.0], [0.0, metal.darkened(0.35), rim + 1], [-0.5, metal.lightened(0.25), 1.2]]:
			_line(to, rect.grow(ring[0]), radius, ring[1], ring[2])
		return
	_fill(to, rect, radius, metal.lightened(0.35), metal.darkened(0.55))
	_line(to, rect, radius, metal.darkened(0.15), 1.0)
	_fill(to, rect.grow(-rim), radius - rim * 0.7, bottom.darkened(0.6), top.darkened(0.3))
	var body := rect.grow(-rim - 1.5)
	_fill(to, body, radius - rim, top, bottom)
	if gloss > 0:
		var shine := Rect2(body.position + Vector2(2, 1.5), Vector2(body.size.x - 4, minf(body.size.y * 0.45, 26)))
		_fill(to, shine, radius - rim - 1, Color(1, 1, 1, gloss), Color(1, 1, 1, gloss * 0.15))


func _shape(rect: Rect2, corner: float) -> PackedVector2Array:
	var r := clampf(corner, 0.5, minf(rect.size.x, rect.size.y) / 2)
	var points := PackedVector2Array()
	for side in 4:
		var middle := Vector2(rect.end.x - r if side in [0, 1] else rect.position.x + r, rect.end.y - r if side in [1, 2] else rect.position.y + r)
		for i in 7:
			points.append(middle + Vector2.from_angle(-PI / 2 + side * PI / 2 + i * PI / 12) * r)
	return points


func _fill(to: RID, rect: Rect2, corner: float, from: Color, into: Color) -> void:
	if rect.size.x < 2 or rect.size.y < 2:
		return
	var points := _shape(rect, corner)
	var colors := PackedColorArray()
	for point in points:
		colors.append(from.lerp(into, (point.y - rect.position.y) / rect.size.y))
	RenderingServer.canvas_item_add_polygon(to, points, colors)


func _line(to: RID, rect: Rect2, corner: float, color: Color, width: float) -> void:
	var points := _shape(rect, corner)
	points.append(points[0])
	RenderingServer.canvas_item_add_polyline(to, points, [color], width, true)
