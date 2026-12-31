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


## След: светящаяся пыль цвета вещества.
func _process(_delta: float) -> void:
	var arena: Arena = get_parent().get_parent()
	Fx.of(arena).puff(Art.Dot.GLOW, position, 1, Color(_color, 0.8), 20 if _kind == "orb" else 13, 12, 0.24, true)


func _draw() -> void:
	match _kind:
		"card":
			Art.dot(self, Art.Dot.GLOW, Vector2.ZERO, Vector2.ONE * 46, Color(_color, 0.8))
			draw_texture_rect_region(Art.SHOTS, Rect2(-15, -15, 30, 30), Rect2(128, 0, 128, 128))
		"orb":
			Art.dot(self, Art.Dot.GLOW, Vector2.ZERO, Vector2.ONE * 58, _color)
			Art.dot(self, Art.Dot.SWIRL, Vector2.ZERO, Vector2.ONE * 30, _color.lightened(0.5))
			Art.dot(self, Art.Dot.GLOW, Vector2.ZERO, Vector2.ONE * 24, Color.WHITE)
		_:
			Art.dot(self, Art.Dot.GLOW, Vector2(6, 0), Vector2(52, 26), Color(_color, 0.9))
			draw_texture_rect_region(Art.SHOTS, Rect2(-20, -20, 40, 40), Rect2(0, 0, 128, 128))
