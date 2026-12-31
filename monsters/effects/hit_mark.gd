class_name HitMark
extends Node2D
## Круг на полу, который заполняется к моменту удара.

const INK := Color("160b12")

var _radius := 0.0
var _time := 1.0
var _passed := 0.0
var _source: Monster
var _on_full: Callable


func setup(at: Vector2, new_radius: float, time: float, source: Monster, on_full: Callable) -> void:
	_source = source
	_on_full = on_full
	position = at
	_radius = new_radius
	_time = time


func _physics_process(delta: float) -> void:
	_passed += delta
	queue_redraw()
	if GameState.phase != GameState.Phase.BATTLE or not is_instance_valid(_source) or not _source.is_alive():
		queue_free()
	elif _passed >= _time:
		_on_full.call()
		queue_free()


func _draw() -> void:
	var part := clampf(_passed / _time, 0, 1)
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, WarriorArt.SQUASH))
	Art.dot(self, Art.Dot.GLOW, Vector2.ZERO, Vector2.ONE * _radius * 3.4 * part, Color("ff2a1a", 0.8))
	draw_arc(Vector2.ZERO, _radius, 0, TAU, 48, INK, 8, true)
	draw_arc(Vector2.ZERO, _radius, -PI / 2, -PI / 2 + TAU * part, 48, Color("ff4a30"), 6, true)
	Art.dot(self, Art.Dot.SWIRL, Vector2.ZERO, Vector2.ONE * _radius * 1.8, Color("ff6a4a", 0.35 + 0.5 * part))
