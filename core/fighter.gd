class_name Fighter
extends Node2D
## Общий боец: на нём стоят и герои, и враги.
## Особые умения части делают наследником: переопределить _choose_target() или _act().
## Дальность и скорость в клетках, клетка равна Arena.CELL пикселей.

signal died(fighter: Fighter)

enum Team { HEROES, ENEMIES }

const RADIUS := 22.0
const PERSONAL_SPACE := 0.75  ## Ближе этого (в клетках) союзники расталкиваются.

var id: String
var team: Team
var stats: Dictionary
var max_hp: float
var hp: float
var damage: float
var attack_interval: float
var attack_range: float
var speed: float
var stars := 0
var rim := Color("7a2233")
var arena: Arena

var _cooldown := 0.0
var _flash := 0.0
var _lunge := 0.0
var _lunge_direction := Vector2.ZERO
var _walk := 0.0


func setup(new_id: String, new_team: Team, new_stats: Dictionary, new_arena: Arena) -> void:
	id = new_id
	team = new_team
	stats = new_stats
	arena = new_arena
	max_hp = stats.hp
	hp = max_hp
	damage = stats.damage
	attack_interval = stats.attack_interval
	attack_range = stats.range
	speed = stats.speed
	add_to_group(_group(team))


func is_alive() -> bool:
	return hp > 0


func radius() -> float:
	return RADIUS * float(stats.get("size", 1.0))


func allies() -> Array:
	return get_tree().get_nodes_in_group(_group(team))


func opponents() -> Array:
	return get_tree().get_nodes_in_group(_group(Team.ENEMIES if team == Team.HEROES else Team.HEROES))


func distance_to(other: Fighter) -> float:
	return position.distance_to(other.position) / Arena.CELL


func take_damage(amount: float, _attacker: Fighter = null) -> void:
	if not is_alive():
		return
	hp = maxf(hp - amount, 0)
	_flash = 1.0
	if hp == 0:
		_die()


func heal(amount: float) -> void:
	if is_alive():
		hp = minf(hp + amount, max_hp)


## Кого бить. По умолчанию ближайшего врага.
func _choose_target() -> Fighter:
	var nearest: Fighter = null
	for other: Fighter in opponents():
		if nearest == null or distance_to(other) < distance_to(nearest):
			nearest = other
	return nearest


## Что делать, когда цель в радиусе и удар готов. По умолчанию обычный удар.
func _act(target: Fighter) -> void:
	if attack_range > 2:
		arena.show_shot(position, target.position, Color.html(stats.color))
	target.take_damage(damage, self)


func _physics_process(delta: float) -> void:
	if not is_alive() or GameState.phase != GameState.Phase.BATTLE:
		return
	_cooldown = maxf(_cooldown - delta, 0)
	var target := _choose_target()
	if target != null:
		if distance_to(target) > attack_range:
			position = position.move_toward(target.position, speed * Arena.CELL * delta)
			_walk += delta * speed * 9
		elif _cooldown == 0:
			_cooldown = attack_interval
			_lunge = 1.0
			_lunge_direction = position.direction_to(target.position)
			_act(target)
	_keep_distance(delta)
	position = arena.clamp_to_field(position)


func _keep_distance(delta: float) -> void:
	for other: Fighter in allies():
		if other == self:
			continue
		var gap := distance_to(other)
		if gap < PERSONAL_SPACE:
			var away := other.position.direction_to(position)
			if away == Vector2.ZERO:
				away = Vector2.UP if get_index() < other.get_index() else Vector2.DOWN
			position += away * (PERSONAL_SPACE - gap) * Arena.CELL * 3 * delta


func _die() -> void:
	remove_from_group(_group(team))
	died.emit(self)
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.35)
	tween.parallel().tween_property(self, "scale", Vector2(1.2, 0.2), 0.35)
	tween.tween_callback(queue_free)


func _group(of_team: Team) -> StringName:
	return &"heroes" if of_team == Team.HEROES else &"enemies"


func _process(delta: float) -> void:
	_flash = move_toward(_flash, 0, delta * 6)
	_lunge = move_toward(_lunge, 0, delta * 5)
	queue_redraw()


func _draw() -> void:
	var size := radius()
	var lift := Vector2(0, -absf(sin(_walk)) * 5) + _lunge_direction * _lunge * 12
	Figure.draw(self, stats, Vector2.ZERO, size, rim, lift, _flash * 0.7)

	var bar := Rect2(-size, -size * 1.3 - 9, size * 2, 6)
	draw_rect(bar.grow(1), Color("160b12"))
	var fill := Color("62d06b") if team == Team.HEROES else Color("e8434d")
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * hp / max_hp, bar.size.y)), fill)

	var font := ThemeDB.fallback_font
	var label: String = stats.name
	Figure.draw_stars(self, stars, bar.get_center() - Vector2(0, 11), 5)
	var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	var at := Vector2(-width / 2, size * 1.95 + 10)
	draw_string_outline(font, at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 5, Color("160b12"))
	draw_string(font, at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("f6e6c8"))
