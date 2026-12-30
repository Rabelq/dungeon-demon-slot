class_name DrummerTestTarget
extends Node2D
## Мишень для полигона: ходит по кругу, падает и возвращается.

const PATH_SIZE := Vector2(400, 232)
const MAX_HP := 200.0
const LOOK := { "shape": "square", "color": "#8a9a4b" }

var hp := MAX_HP
var place := 0.0  ## Место на дорожке, от 0 до 1.

var _flash := 0.0
var _rest := 0.0
var _slow := 0.0
var _slow_left := 0.0


static func point(at: float) -> Vector2:
	return Vector2.from_angle(at * TAU) * PATH_SIZE


func _ready() -> void:
	Events.beat_dropped.connect(func(effect: Dictionary) -> void:
		_slow = effect.get("enemy_slow", 0.0)
		_slow_left = effect.get("enemy_slow_time", 0.0))


func hurt(amount: float) -> void:
	if hp <= 0:
		return
	hp -= amount
	_flash = 1
	if hp <= 0:
		_rest = 0.7


func _process(delta: float) -> void:
	_slow_left = maxf(_slow_left - delta, 0)
	place = fposmod(place + delta * 0.025 * (1 - _slow if _slow_left > 0 else 1.0), 1)
	position = point(place)
	_flash = move_toward(_flash, 0, delta * 7)
	if hp <= 0:
		_rest -= delta
		scale = Vector2(1.2, 0.3)
		modulate.a = maxf(_rest / 0.7, 0)
		if _rest <= 0:
			hp = MAX_HP
	else:
		scale = scale.move_toward(Vector2.ONE, delta * 5)
		modulate.a = move_toward(modulate.a, 1, delta * 4)
	queue_redraw()


func _draw() -> void:
	Figure.draw(self, LOOK, Vector2.ZERO, 17, Color("3c4a22"), Vector2(0, -absf(sin(place * 500)) * 4), _flash * 0.8)
	if _slow_left > 0:
		for i in 5:
			var root := Vector2((i - 2) * 9, 22)
			draw_polyline([root, root + Vector2(4, -13), root + Vector2(-3, -24)], Color("7be08a"), 4, true)
	draw_rect(Rect2(-18, -32, 36, 6), Drummer.DARK)
	draw_rect(Rect2(-17, -31, 34 * maxf(hp, 0) / MAX_HP, 4), Color("e8434d"))
