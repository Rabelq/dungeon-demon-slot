class_name Monster
extends Fighter
## Общее для всех врагов: вид, замах перед сильным ударом, цифры урона.
## Повадки каждого врага лежат в его файле, числа в data/enemies.json.

const DAMAGE_TEXT_PAUSE := 0.25  ## Урон за это время складывается в одну цифру.

var facing := -1.0  ## -1 смотрит влево, на отряд.
var angry := false

var _cast_time := 0.0
var _cast_left := 0.0
var _cast_action: Callable
var _marks: Array[Node] = []
var _shown_damage := 0.0
var _damage_pause := 0.0
var _birth := 0.0


static func create(id: String) -> Monster:
	match id:
		"beetle":
			return Beetle.new()
		"spider":
			return Spider.new()
		"orc":
			return Orc.new()
		"ogre":
			return Ogre.new()
		"croupier":
			return Croupier.new()
	push_error("Нет такого врага: " + id)
	return Monster.new()


func is_casting() -> bool:
	return _cast_left > 0


## Замах: враг стоит time секунд, потом выполняется action. Смерть отменяет удар.
func cast(time: float, action: Callable) -> void:
	_cast_time = time
	_cast_left = time
	_cast_action = action


## Красный круг на полу: сюда придётся удар.
func mark_ground(at: Vector2, cells: float, time: float) -> void:
	var mark := HitMark.new()
	mark.setup(at, cells * Arena.CELL, time)
	arena.effects.add_child(mark)
	_marks.append(mark)


## Все живые бойцы отряда в круге.
func heroes_near(at: Vector2, cells: float) -> Array:
	return opponents().filter(func(hero: Fighter) -> bool: return hero.position.distance_to(at) <= cells * Arena.CELL)


func take_damage(amount: float, attacker: Fighter = null) -> void:
	var before := hp
	super(amount, attacker)
	if _shown_damage == 0:
		_damage_pause = DAMAGE_TEXT_PAUSE
	_shown_damage += before - hp
	if before > 0 and not is_alive():
		_show_damage()


func _physics_process(delta: float) -> void:
	if not is_alive() or GameState.phase != GameState.Phase.BATTLE:
		return
	if is_casting():
		_cooldown = maxf(_cooldown - delta, 0)
		_cast_left -= delta
		if _cast_left <= 0:
			_marks.clear()
			_cast_action.call()
		return
	var before := position
	super(delta)
	if absf(position.x - before.x) > 0.2:
		facing = signf(position.x - before.x)


## Крупные враги занимают больше места.
func _keep_distance(delta: float) -> void:
	for other: Fighter in allies():
		if other == self:
			continue
		var space: float = PERSONAL_SPACE * (stats.size + other.stats.get("size", 1.0)) / 2
		var gap := distance_to(other)
		if gap < space:
			var away := other.position.direction_to(position)
			if away == Vector2.ZERO:
				away = Vector2.UP if get_index() < other.get_index() else Vector2.DOWN
			position += away * (space - gap) * Arena.CELL * 3 * delta


func _die() -> void:
	for mark in _marks:
		if is_instance_valid(mark):
			mark.queue_free()
	_marks.clear()
	super()


func _show_damage() -> void:
	if _shown_damage >= 1:
		FloatingText.show_at(arena, position - Vector2(0, radius() * 1.5), str(roundi(_shown_damage)), Color("f6e6c8"), 15)
	_shown_damage = 0


func _process(delta: float) -> void:
	_birth = move_toward(_birth, 1, delta * 3)
	if _shown_damage > 0:
		_damage_pause -= delta
		if _damage_pause <= 0:
			_show_damage()
	super(delta)


func _draw() -> void:
	var size := radius() * lerpf(0.3, 1.0, _birth)
	Figure._draw_chip(self, Vector2(0, size * 0.95), size * 1.05, rim)
	var pose := MonsterArt.Pose.new()
	pose.walk = _walk
	pose.flash = _flash * 0.7
	pose.angry = angry
	pose.windup = 1.0 - _cast_left / _cast_time if is_casting() else 0.0
	pose.strike = _lunge
	var lift := Vector2(0, -absf(sin(_walk)) * 4) + _lunge_direction * _lunge * 12
	draw_set_transform(lift, 0, Vector2(-facing, 1))
	MonsterArt.draw(self, id, Vector2.ZERO, size, pose)
	draw_set_transform(Vector2.ZERO)
	# У целых врагов полоски нет, чтобы толпа не превращалась в кашу. У босса она вверху поля.
	if hp < max_hp and not stats.get("boss", false):
		var bar := Rect2(-size, -size * 1.4 - 9, size * 2, 5)
		draw_rect(bar.grow(1), Color("160b12"))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * hp / max_hp, bar.size.y)), Color("e8434d"))
