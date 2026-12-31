class_name Tower
extends Node2D
## Воин на поле: сам выбирает цель и бьёт. Числа считает Units.stats().

const RADIUS := 32.0
const FRONT := Vector2(-0.5, 0.8)  ## Между волнами смотрит на игрока.

var unit: Dictionary
var stats: Dictionary
var disabled := 0.0  ## Секунд, пока башня молчит: паутина или ставка Крупье.

var _arena: Arena
var _squad: Squad
var _cooldown := 0.0
var _strike := 0.0
var _aim := FRONT
var _time := randf() * 10


func setup(new_unit: Dictionary, arena: Arena, squad: Squad) -> void:
	unit = new_unit
	stats = Units.stats(unit)
	_arena = arena
	_squad = squad
	_cooldown = Data.heroes.scaling.deploy_time
	add_to_group("towers")


func disable(time: float) -> void:
	disabled = maxf(disabled, time * (1 - GameState.bonus("web")))


## Общий залп на «тудун»: удар готов сразу.
func volley() -> void:
	_cooldown = minf(_cooldown, 0)


func reach() -> float:
	return stats.range * Arena.CELL


func _physics_process(delta: float) -> void:
	if GameState.phase != GameState.Phase.BATTLE:
		disabled = 0
		_aim = FRONT
		return
	disabled = maxf(disabled - delta, 0)
	if disabled > 0:
		return
	_cooldown -= delta * (1 + _squad.beat + _squad.beat_speed)
	if _cooldown > 0:
		return
	var near := _enemies_near(position, reach())
	if near.is_empty():
		_cooldown = 0
		return
	_cooldown += stats.interval
	_attack(near)


func _attack(near: Array) -> void:
	_strike = 1
	var target := _densest(near) if stats.has("splash") else _first(near)
	_aim = position.direction_to(target.position)
	if not stats.has("shot"):
		if stats.has("stun"):
			SquadEffect.stomp(_arena, position, reach(), _color())
		else:
			SquadEffect.slash(_arena, position, reach(), _color())
		for enemy: Monster in near:
			_hit(enemy)
			if stats.has("stun"):
				enemy.stun(stats.stun)
		return
	Shot.launch(_arena, self, position - Vector2(0, 16), target, stats.shot, _color())


## Снаряд долетел. enemy пусто, если цель погибла раньше.
func land(at: Vector2, enemy: Monster) -> void:
	if stats.has("splash"):
		SquadEffect.blast(_arena, at, stats.splash * Arena.CELL, _color())
		for other: Monster in _enemies_near(at, stats.splash * Arena.CELL):
			_hit(other)
	elif enemy != null:
		_hit(enemy)


## Удар и всё, что добавляет вещество: взрыв вокруг цели и скачки на соседей.
func _hit(enemy: Monster) -> void:
	var rules: Dictionary = Data.elements.effects
	var traits: Dictionary = stats.traits
	var crit: bool = randf() < traits.crit
	var damage: float = stats.damage * (rules.crit if crit else 1.0) * (1 + _squad.beat + _squad.beat_damage)
	if enemy.stats.get("boss", false):
		damage *= 1 + GameState.bonus("boss")
	var at := enemy.position
	Fx.hit(_arena, at, unit.substance, 1.4 if crit else 0.8)
	var coins := int(stats.get("coins_per_kill", 0)) + int(traits.coins)
	if traits.splash > 0:
		SquadEffect.blast(_arena, at, traits.splash * Arena.CELL, _color())
		for other: Monster in _enemies_near(at, traits.splash * Arena.CELL):
			if other != enemy:
				other.take_hit(damage * rules.splash_share, traits, coins)
	if traits.chain > 0:
		var near := _enemies_near(at, rules.chain_range * Arena.CELL).filter(func(other: Monster) -> bool: return other != enemy)
		near.shuffle()
		var points: Array[Vector2] = [at]
		for other: Monster in near.slice(0, floori(traits.chain + 0.3)):
			points.append(other.position)
			other.take_hit(damage * rules.chain_share, traits, coins)
		if points.size() > 1:
			SquadEffect.bolt(_arena, points, _color())
	enemy.take_hit(damage, traits, coins, crit)


func _enemies_near(at: Vector2, distance: float) -> Array:
	return get_tree().get_nodes_in_group("enemies").filter(func(enemy: Monster) -> bool: return enemy.is_alive() and enemy.position.distance_to(at) <= distance + enemy.radius() * 0.5)


## Тот, кто ближе всех к главному герою.
func _first(near: Array) -> Monster:
	return near.reduce(func(best: Monster, enemy: Monster) -> Monster: return enemy if enemy.progress > best.progress else best)


func _densest(near: Array) -> Monster:
	var best: Monster = null
	var best_count := 0
	for enemy: Monster in near:
		var count := near.filter(func(other: Monster) -> bool: return other.position.distance_to(enemy.position) <= stats.splash * Arena.CELL).size()
		if count > best_count or count == best_count and enemy.progress > best.progress:
			best = enemy
			best_count = count
	return best


func _color() -> Color:
	return Units.color(unit.substance)


func _process(delta: float) -> void:
	_time += delta
	_strike = move_toward(_strike, 0, delta * 5)
	queue_redraw()


func _draw() -> void:
	if _squad.beat > 0:
		var pulse := 0.5 + 0.5 * sin(_time * 14)
		Art.dot(self, Art.Dot.GLOW, Vector2(0, 14), Vector2(RADIUS * (5.0 + 0.5 * pulse), RADIUS * (3.9 + 0.4 * pulse)), Color("ffc23a", 0.95))
		draw_set_transform(Vector2(0, 14), 0, Vector2(1, WarriorArt.SQUASH))
		draw_arc(Vector2.ZERO, RADIUS * (1.45 + 0.12 * pulse), 0, TAU, 40, Color("ffe9a0", 0.9), 3, true)
		draw_set_transform(Vector2.ZERO)
	var bounce := absf(sin(_time * 7)) * 7 if _squad.beat > 0 else sin(_time * 2.2) * 1.2
	# Замах виден перед самым ударом.
	var ready_to_hit := _strike == 0 and _cooldown > 0 and _cooldown < 0.16 and GameState.phase == GameState.Phase.BATTLE
	WarriorArt.draw(self, unit, Vector2.ZERO, RADIUS, _aim, -1.0 if ready_to_hit else _strike, bounce)
	if disabled > 0:
		for i in 6:
			draw_line(Vector2.ZERO, Vector2.from_angle(TAU * i / 6) * 40, Color("f2eeff", 0.8), 2.5, true)
		for ring in [16, 29, 40]:
			draw_arc(Vector2.ZERO, ring, 0, TAU, 6, Color("f2eeff", 0.8), 2.5, true)
