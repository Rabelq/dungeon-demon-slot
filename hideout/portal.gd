class_name HideoutPortal
extends HideoutSpot
## Портал на выбранную карту. Герой входит, просто дойдя до него.

const SIZE := Vector2(46, 74)

var difficulty := 0
var _open := 0.0


func click_area() -> Rect2:
	return Rect2(-60, -160, 120, 170)


func open(new_difficulty: int) -> void:
	difficulty = new_difficulty
	_open = 0.0
	show()


func _process(delta: float) -> void:
	_open = move_toward(_open, 1.0, delta * 2.5)
	super(delta)


func _draw() -> void:
	var size := SIZE * Vector2(ease(_open, 0.4), ease(_open, 0.25))
	var center := Vector2(0, -SIZE.y - 2)
	if size.x < 1:
		return
	HideoutRoom.glow(self, Vector2.ZERO, Vector2(110, 40), Color(0.7, 0.4, 1.0, 0.6))
	HideoutRoom.glow(self, center, size * 1.9, Color(0.7, 0.35, 1.0, 0.7))
	draw_colored_polygon(HideoutRoom.ellipse(center, size), Color("d9a8ff") if highlighted else Color("b06cf0"))
	draw_colored_polygon(HideoutRoom.ellipse(center, size * 0.88), Color("3a1266"))
	draw_colored_polygon(HideoutRoom.ellipse(center, size * 0.5), Color("1a0630"))
	for arm in 5:
		var line := PackedVector2Array()
		for i in 14:
			var part := i / 13.0
			line.append(center + Vector2.from_angle(TAU * arm / 5 + part * 2.6 - time * 2.4) * size * (0.12 + part * 0.74))
		draw_polyline(line, Color(0.85, 0.6, 1.0, 0.75), 3, true)
	draw_circle(center, 6 * _open, Color("ffe9ff"))
	draw_title(Vector2(0, -SIZE.y * 2 - 18), "Портал: " + Data.waves.difficulties[difficulty].name)
