class_name Shockwave
extends Node2D
## Расходящееся кольцо в месте удара.

const TIME := 0.35

var _radius := 0.0
var _color := Color.WHITE
var _passed := 0.0


static func burst(arena: Arena, at: Vector2, new_radius: float, color: Color) -> void:
	var wave := Shockwave.new()
	wave.position = at
	wave._radius = new_radius
	wave._color = color
	arena.effects.add_child(wave)


func _process(delta: float) -> void:
	_passed += delta
	queue_redraw()
	if _passed >= TIME:
		queue_free()


func _draw() -> void:
	var part := clampf(_passed / TIME, 0, 1)
	var fade := Color(_color, 1 - part)
	draw_circle(Vector2.ZERO, _radius * sqrt(part), Color(_color, (1 - part) * 0.3))
	draw_arc(Vector2.ZERO, _radius * sqrt(part), 0, TAU, 40, fade, 5 * (1 - part) + 1, true)
	for i in 8:
		var way := Vector2.from_angle(TAU * i / 8 + 0.3)
		draw_line(way * _radius * part, way * _radius * (part + 0.18), fade, 3)
