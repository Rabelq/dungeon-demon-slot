class_name Spider
extends Monster
## Паук. Держится вдалеке, каждый третий плевок опутывает цель, от подошедших отпрыгивает.

const LEAP_TIME := 0.25

var _shots := 0
var _leap_pause := 0.0


func _physics_process(delta: float) -> void:
	_leap_pause = maxf(_leap_pause - delta, 0)
	if is_alive() and GameState.phase == GameState.Phase.BATTLE and _leap_pause == 0:
		var near := _choose_target()
		if near != null and distance_to(near) < stats.leap_when_closer:
			_leap_from(near)
			return
	super(delta)


func _act(target: Fighter) -> void:
	_shots += 1
	var web := _shots % int(stats.web_every) == 0
	Missile.launch(arena, self, target, "web" if web else "venom", func() -> void:
		target.take_damage(damage, self)
		if web and target.is_alive():
			# Опутанный пропускает удар.
			target._cooldown = maxf(target._cooldown, stats.web_time)
			WebTrap.wrap(target, stats.web_time))


func _leap_from(hero: Fighter) -> void:
	_leap_pause = stats.leap_interval
	var away := hero.position.direction_to(position)
	# Прижатый к краю паук прыгает вдоль стены.
	var goal := arena.clamp_to_field(position + away * stats.leap_distance * Arena.CELL)
	if goal.distance_to(position) < Arena.CELL:
		goal = arena.clamp_to_field(position + Vector2(0, -signf(position.y - Arena.SIZE.y / 2)) * stats.leap_distance * Arena.CELL)
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(self, "position", goal, LEAP_TIME).set_trans(Tween.TRANS_QUAD)
	cast(LEAP_TIME, func() -> void: pass)
