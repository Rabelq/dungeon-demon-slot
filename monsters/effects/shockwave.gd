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
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, WarriorArt.SQUASH))
	Art.dot(self, Art.Dot.GLOW, Vector2.ZERO, Vector2.ONE * _radius * 3 * sqrt(part), Color(_color, 1 - part))
	SquadEffect.ring(self, _radius * sqrt(part), _radius * 0.35 * (1 - part), Color(_color.lightened(0.3), 1 - part))
