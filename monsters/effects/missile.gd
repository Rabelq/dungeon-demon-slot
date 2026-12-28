class_name Missile
extends Node2D
## Летящий снаряд: яд, паутина или карта. Урон наносит, когда долетит.

const SPEED := 620.0

var _source: Fighter
var _target: Fighter
var _kind := ""
var _on_hit: Callable


static func launch(arena: Arena, source: Fighter, target: Fighter, kind: String, on_hit: Callable) -> void:
	var missile := Missile.new()
	missile.position = source.position - Vector2(0, source.radius() * 0.3)
	missile._source = source
	missile._target = target
	missile._kind = kind
	missile._on_hit = on_hit
	arena.effects.add_child(missile)


func _physics_process(delta: float) -> void:
	# Стрелок мог погибнуть, пока снаряд летит: тогда снаряд пропадает вместе с ним.
	if not is_instance_valid(_source) or not is_instance_valid(_target) or not _target.is_alive() or GameState.phase != GameState.Phase.BATTLE:
		queue_free()
		return
	rotation = position.angle_to_point(_target.position) if _kind != "card" else rotation + delta * 18
	position = position.move_toward(_target.position, SPEED * delta)
	if position.distance_to(_target.position) < 6:
		_on_hit.call()
		queue_free()


func _draw() -> void:
	match _kind:
		"card":
			draw_rect(Rect2(-8, -11, 16, 22), Color("160b12"))
			draw_rect(Rect2(-7, -10, 14, 20), Color("f6f0e4"))
			draw_colored_polygon([Vector2(0, -5), Vector2(4, 0), Vector2(0, 5), Vector2(-4, 0)], Color("d8202c"))
		"web":
			draw_line(Vector2(-22, 0), Vector2.ZERO, Color("f2eeff", 0.6), 2)
			draw_circle(Vector2.ZERO, 8, Color("f2eeff"))
			draw_arc(Vector2.ZERO, 4, 0, TAU, 12, Color("8b6bd6"), 1.5)
		_:
			draw_line(Vector2(-14, 0), Vector2.ZERO, Color("a6e84a", 0.5), 4)
			draw_circle(Vector2.ZERO, 5, Color("a6e84a"))
