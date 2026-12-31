class_name CoinFly
extends Node2D
## Монеты с убитого врага летят к автомату.

const GOAL := Vector2(-20, 24)  ## Точка окна у счётчика монет, он слева от поля.
const TIME := 0.6
const MOST := 6

var _arena: Arena
var _from: Vector2
var _hop: Vector2
var _passed := 0.0


static func launch(arena: Arena, at: Vector2, count: int) -> void:
	for i in mini(count, MOST):
		var coin := CoinFly.new()
		coin._arena = arena
		coin.scale = arena.text_scale()
		coin._from = at
		coin._hop = Vector2(randf_range(-34, 34), randf_range(-50, -15))
		coin._passed = -i * 0.05
		coin.position = at
		arena.effects.add_child(coin)


func _process(delta: float) -> void:
	_passed += delta
	var t := clampf(_passed / TIME, 0, 1)
	position = _from.lerp(_arena.to_field(GOAL), t * t * t) + _hop * sin(t * PI) * scale.x
	queue_redraw()
	if t == 1:
		queue_free()


func _draw() -> void:
	var turn := absf(cos(_passed * 14)) * 0.7 + 0.3
	draw_set_transform(Vector2.ZERO, 0, Vector2(turn, 1))
	draw_circle(Vector2.ZERO, 7, Color("8a5a14"))
	draw_circle(Vector2.ZERO, 5.5, Color("ffd15c"))
