class_name Shot
extends Node2D
## Летящий снаряд башни. Если цель погибла, долетает до места, где она была.

const SPEED := 950.0

var _target: Monster
var _goal: Vector2
var _kind := ""
var _color := Color.WHITE
var _tower: Tower


static func launch(arena: Arena, tower: Tower, from: Vector2, target: Monster, kind: String, color: Color) -> void:
	var shot := Shot.new()
	shot.position = from
	shot.scale = Vector2.ONE * 1.6
	shot._target = target
	shot._goal = target.position
	shot._kind = kind
	shot._color = color
	shot._tower = tower
	arena.effects.add_child(shot)


func _physics_process(delta: float) -> void:
	if GameState.phase != GameState.Phase.BATTLE:
		queue_free()
		return
	var alive := is_instance_valid(_target) and _target.is_alive()
	if alive:
		_goal = _target.position
	rotation = rotation + delta * 18 if _kind == "card" else position.angle_to_point(_goal)
	position = position.move_toward(_goal, SPEED * delta)
	if position.distance_to(_goal) < 6:
		# Башню могли убрать, пока снаряд летел.
		if is_instance_valid(_tower):
			_tower.land(position, _target if alive else null)
		queue_free()


func _draw() -> void:
	match _kind:
		"card":
			draw_rect(Rect2(-7, -10, 14, 20), Color("160b12"))
			draw_rect(Rect2(-6, -9, 12, 18), Color("f6f0e4"))
			draw_circle(Vector2.ZERO, 4, _color)
		"orb":
			draw_circle(Vector2(-8, 0), 5, Color(_color, 0.4))
			draw_circle(Vector2.ZERO, 8, _color)
			draw_circle(Vector2(2, -2), 3, Color("fff6dd"))
		_:
			draw_line(Vector2(-26, 0), Vector2(-4, 0), Color(_color, 0.35), 7, true)
			draw_line(Vector2(-16, 0), Vector2(4, 0), Color("fff6dd"), 2.5, true)
			draw_colored_polygon([Vector2(10, 0), Vector2(1, -5), Vector2(1, 5)], _color)
