class_name WebTrap
extends Node2D
## Паутина поверх опутанного бойца.

var _left := 0.0


static func wrap(target: Fighter, time: float) -> void:
	for child in target.get_children():
		if child is WebTrap:
			child._left = time
			return
	var web := WebTrap.new()
	web._left = time
	target.add_child(web)


func _physics_process(delta: float) -> void:
	_left -= delta
	modulate.a = clampf(_left * 3, 0, 1)
	if _left <= 0:
		queue_free()


func _draw() -> void:
	var color := Color("f2eeff", 0.85)
	for i in 8:
		draw_line(Vector2.ZERO, Vector2.from_angle(TAU * i / 8) * 26, color, 1.5, true)
	for ring in [10, 18, 25]:
		var points := PackedVector2Array()
		for i in 9:
			points.append(Vector2.from_angle(TAU * i / 8) * ring)
		draw_polyline(points, color, 1.5, true)
