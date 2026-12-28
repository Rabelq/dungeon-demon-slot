class_name Arena
extends Node2D
## Поле боя: размеры, места для бойцов, эффекты выстрелов.

const CELL := 60.0
const SIZE := Vector2(872, 488)
const MARGIN := Vector2(40, 60)

@onready var fighters: Node2D = $Fighters
@onready var effects: Node2D = $Effects
@onready var _home := position

var _shake: Tween


## Клетки поля в координаты: (0, 0) левый верхний угол игровой зоны.
func cell_position(cell: Vector2) -> Vector2:
	return MARGIN + cell * CELL


## Случайная точка у правого края, откуда приходят враги.
func enemy_entry() -> Vector2:
	return Vector2(SIZE.x - MARGIN.x, randf_range(MARGIN.y, SIZE.y - MARGIN.y))


## Толчок поля при сильном ударе, power в пикселях.
func shake(power: float) -> void:
	if _shake != null:
		_shake.kill()
	_shake = create_tween()
	for i in 6:
		_shake.tween_property(self, "position", _home + Vector2.from_angle(randf() * TAU) * power * (1 - i / 6.0), 0.035)
	_shake.tween_property(self, "position", _home, 0.035)


func clamp_to_field(point: Vector2) -> Vector2:
	return point.clamp(MARGIN, SIZE - MARGIN)


func show_shot(from: Vector2, to: Vector2, color: Color) -> void:
	var shot := Line2D.new()
	shot.width = 5
	shot.default_color = color
	shot.points = [Vector2.ZERO, from.direction_to(to) * -16]
	shot.position = from
	effects.add_child(shot)
	var tween := shot.create_tween()
	tween.tween_property(shot, "position", to, 0.12)
	tween.tween_callback(shot.queue_free)


func _draw() -> void:
	var field := Rect2(Vector2.ZERO, SIZE)
	draw_rect(field, Color("3a0f1c"))
	draw_rect(field.grow(-14), Color("4a1424"))
	draw_rect(field.grow(-14), Color("f2b84b", 0.55), false, 2)
	draw_arc(SIZE / 2, 120, 0, TAU, 64, Color("f2b84b", 0.18), 3, true)
	draw_arc(SIZE / 2, 104, 0, TAU, 64, Color("f2b84b", 0.1), 2, true)
	draw_dashed_line(Vector2(SIZE.x * 0.42, 14), Vector2(SIZE.x * 0.42, SIZE.y - 14), Color("f2b84b", 0.22), 2, 12)
	for i in 5:
		draw_rect(Rect2(SIZE.x - 14 - i * 9, 14, 9, SIZE.y - 28), Color("ff4636", 0.22 - i * 0.04))
