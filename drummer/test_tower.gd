class_name DrummerTestTower
extends Node2D
## Башня-заглушка для полигона. Показывает, как настоящей башне слушать баф.

signal fired(tower: DrummerTestTower, target: DrummerTestTarget, damage: float)

const DAMAGE := 14.0
const REACH := 250.0

var look: Dictionary
var interval := 0.7
var targets: Node2D

var _speed := 0.0
var _damage := 0.0
var _color := Drummer.GOLD
var _buffed := false
var _cooldown := randf()
var _kick := 0.0
var _glow := 0.0


func _ready() -> void:
	Events.beat_dropped.connect(_on_beat_dropped)
	Events.beat_buff_started.connect(_on_buff_started)
	Events.beat_buff_ended.connect(_on_buff_ended)


func _on_beat_dropped(effect: Dictionary) -> void:
	_speed = effect.get("attack_speed", 0.0)
	_damage = effect.get("damage", 0.0)
	_color = Color.html(effect.color)


func _on_buff_started(strength: float, _duration: float) -> void:
	_buffed = true
	_speed += strength
	_damage += strength
	_cooldown = 0  # Общий залп ровно на «дун».


func _on_buff_ended() -> void:
	_buffed = false
	_speed = 0
	_damage = 0
	_cooldown = interval * randf()  # Без бита каждый снова стреляет вразнобой.


func _process(delta: float) -> void:
	_kick = move_toward(_kick, 0, delta * 6)
	_glow = move_toward(_glow, 1.0 if _buffed else 0.0, delta * (12 if _buffed else 2))
	_cooldown -= delta
	if _cooldown <= 0:
		var target := _nearest()
		if target != null:
			_cooldown = maxf(_cooldown, -delta) + interval / (1 + _speed)
			_kick = 1
			fired.emit(self, target, DAMAGE * (1 + _damage))
	queue_redraw()


func _nearest() -> DrummerTestTarget:
	var best: DrummerTestTarget = null
	for target: DrummerTestTarget in targets.get_children():
		var gap := position.distance_to(target.position)
		if target.hp > 0 and gap < REACH and (best == null or gap < position.distance_to(best.position)):
			best = target
	return best


func _draw() -> void:
	var color := Color.html(look.color)
	if _glow > 0:
		var wide := 38 + 7 * _kick
		draw_circle(Vector2(0, 6), wide, Color(_color, 0.3 * _glow))
		draw_arc(Vector2(0, 6), wide, 0, TAU, 40, Color(_color, _glow), 3, true)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE * (1 + 0.18 * _glow + 0.12 * _kick * _glow))
	Figure.draw(self, look, Vector2.ZERO, 20, color.darkened(0.5), Vector2(0, -7 * _kick), _kick * 0.5)
	draw_set_transform(Vector2.ZERO)
