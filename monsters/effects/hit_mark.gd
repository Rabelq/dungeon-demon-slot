class_name HitMark
extends Node2D
## Круг на полу, который заполняется к моменту удара.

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
	draw_circle(Vector2.ZERO, _radius, Color("ff3030", 0.13))
	draw_circle(Vector2.ZERO, _radius * part, Color("ff3030", 0.24))
	draw_arc(Vector2.ZERO, _radius, 0, TAU, 48, Color("ff6a4a", 0.6 + part * 0.4), 3, true)
