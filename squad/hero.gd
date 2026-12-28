class_name Hero
extends Fighter
## Боец отряда: место в строю, умение по роли, усиления. Числа умений в heroes.json и boosts.json.

const FRONT_ROLES := ["tank", "finisher"]  ## Первая линия, остальные держатся за ней.

## Кто наносит удар прямо сейчас. По нему отряд узнаёт, чьё это убийство.
static var striking: Hero = null

var unit: Dictionary = {}  ## Запись этого бойца в GameState.squad, у главного героя пусто.
var boosts: Array = []
var lifesteal := 0.0
var shield := 0.0
var max_shield := 0.0

var _arrival := 0.0  ## Кольцо под тем, кто только что упал в бой.
var _post: Vector2  ## Место в строю.
var _target: Fighter = null
var _offender: Fighter = null  ## Последний, кто ударил этого героя.
var _focus: Fighter = null  ## Цель, которую Картёжник добивает.


func setup_hero(new_id: String, new_stats: Dictionary, new_arena: Arena, new_boosts: Array, post: Vector2) -> void:
	setup(new_id, Team.HEROES, new_stats, new_arena)
	_post = post
	position = post
	boosts = new_boosts
	for boost_id: String in boosts:
		var boost := Data.boost(boost_id)
		var multiplier: float = boost.get("damage_multiplier", 1.0)
		damage *= multiplier
		if stats.has("heal"):
			stats.heal *= multiplier
		lifesteal += boost.get("lifesteal", 0.0)
		max_shield += max_hp * boost.get("shield_hp_share", 0.0)
	shield = max_shield


## Упал в бой: бьёт и расталкивает всех вокруг.
func land(drop: Dictionary) -> void:
	_arrival = 1.0
	for enemy: Fighter in opponents().filter(func(enemy: Fighter) -> bool: return distance_to(enemy) <= drop.radius):
		push(enemy, position, drop.push)
		_strike(enemy, max_hp * drop.hp_share)


## Отбросить врага от точки, cells в клетках. Чем враг больше, тем слабее, босс не двигается.
func push(enemy: Fighter, from: Vector2, cells: float) -> void:
	if not enemy.stats.get("boss", false):
		enemy.position = arena.clamp_to_field(enemy.position + from.direction_to(enemy.position) * cells * Arena.CELL / float(enemy.stats.get("size", 1.0)))


## Ушёл с поля посреди боя: слился с другими или уступил место.
func leave() -> void:
	hp = 0
	remove_from_group(_group(team))
	queue_free()


func is_front() -> bool:
	return stats.role in FRONT_ROLES


func take_damage(amount: float, attacker: Fighter = null) -> void:
	if not is_alive():
		return
	_offender = attacker
	var guard := _find_guard()
	if guard != null:
		var share: float = amount * guard.stats.guard_share
		amount -= share
		SquadEffect.guard(arena, position, guard.position)
		guard._soak(share, attacker)
	_soak(amount, attacker)


## Сначала урон снимает щит, остаток идёт в здоровье.
func _soak(amount: float, attacker: Fighter) -> void:
	var blocked := minf(shield, amount)
	shield -= blocked
	if amount > blocked:
		super.take_damage(amount - blocked, attacker)


## Вышибала рядом забирает часть урона. Вышибалы друг друга не прикрывают.
func _find_guard() -> Hero:
	if stats.has("guard_share"):
		return null
	var best: Hero = null
	for ally: Hero in allies():
		if ally.stats.has("guard_share") and distance_to(ally) <= ally.stats.guard_radius:
			if best == null or distance_to(ally) < distance_to(best):
				best = ally
	return best


func _physics_process(delta: float) -> void:
	_target = null
	super(delta)
	# Главный герой, отогнав врагов, возвращается на своё место.
	if _target == null and stats.role == "main" and is_alive() and GameState.phase == GameState.Phase.BATTLE:
		if position.distance_to(_post) > 4:
			position = position.move_toward(_post, speed * Arena.CELL * delta)
			_walk += delta * speed * 9


func _choose_target() -> Fighter:
	match stats.role:
		"main":
			_target = _main_target()
		"support":
			_target = _most_wounded()
		"mage":
			_target = _stay_behind(_densest())
		"finisher":
			_target = _finishable()
		"ranged":
			_target = _stay_behind(_same_target())
		"loot":
			_target = _stay_behind(super())
		_:
			_target = super()
	return _target


## Главный герой не бежит вперёд: бьёт тех, кто подошёл к его месту или сам его ударил.
func _main_target() -> Fighter:
	var nearest := super._choose_target()
	if nearest == null:
		return null
	if distance_to(nearest) <= attack_range or nearest.position.distance_to(_post) / Arena.CELL <= stats.hold_radius:
		return nearest
	return _living_offender()


## Стрелки не обгоняют первую линию. Если её нет, ждут врага на месте.
func _stay_behind(target: Fighter) -> Fighter:
	if target == null or distance_to(target) <= attack_range:
		return target
	var front := _post.x
	for ally: Hero in allies():
		if ally.is_front():
			front = maxf(front, ally.position.x - Arena.CELL)
	return target if position.x < front else _living_offender()


func _living_offender() -> Fighter:
	if is_instance_valid(_offender) and _offender.is_alive():
		return _offender
	return null


func _most_wounded() -> Fighter:
	var worst: Fighter = null
	for ally: Fighter in allies():
		if ally.hp < ally.max_hp and (worst == null or ally.hp / ally.max_hp < worst.hp / worst.max_hp):
			worst = ally
	return worst


## Картёжник не меняет цель, пока она жива и достаётся.
func _same_target() -> Fighter:
	if not is_instance_valid(_focus) or not _focus.is_alive() or distance_to(_focus) > attack_range:
		_focus = super._choose_target()
	return _focus


## Пиромант целится туда, где враги стоят гуще.
func _densest() -> Fighter:
	var best: Fighter = null
	var best_count := 0
	for enemy: Fighter in opponents():
		if distance_to(enemy) <= attack_range:
			var count := _splash_targets(enemy).size()
			if count > best_count:
				best = enemy
				best_count = count
	return best if best != null else super._choose_target()


func _splash_targets(center: Fighter) -> Array:
	return opponents().filter(func(enemy: Fighter) -> bool: return center.distance_to(enemy) <= stats.splash_radius)


## Палач сначала добивает раненых поблизости.
func _finishable() -> Fighter:
	var best: Fighter = null
	for enemy: Fighter in opponents():
		if _is_wounded(enemy) and distance_to(enemy) <= stats.execute_seek_radius:
			if best == null or distance_to(enemy) < distance_to(best):
				best = enemy
	return best if best != null else super._choose_target()


func _is_wounded(enemy: Fighter) -> bool:
	return enemy.hp < enemy.max_hp * stats.execute_below_hp


func _act(target: Fighter) -> void:
	match stats.role:
		"support":
			_pour(target)
		"mage":
			SquadEffect.fire(arena, position, target.position, stats.splash_radius * Arena.CELL)
			for enemy: Fighter in _splash_targets(target):
				_strike(enemy, damage)
		"finisher":
			var strong: bool = _is_wounded(target) or target.stats.get("boss", false)
			if strong:
				SquadEffect.slash(arena, target.position)
				SquadEffect.popup(arena, target.position, "×%d" % stats.execute_multiplier, Color("ff6a5a"))
			_strike(target, damage * (stats.execute_multiplier if strong else 1.0))
		"ranged":
			SquadEffect.card(arena, position, target.position)
			_strike(target, damage)
		"loot":
			arena.show_shot(position, target.position, Color("f2b84b"))
			_strike(target, damage)
		_:
			_strike(target, damage)


func _strike(target: Fighter, amount: float) -> void:
	var before := target.hp
	striking = self
	target.take_damage(amount, self)
	striking = null
	_drink(before - target.hp)


func _pour(ally: Fighter) -> void:
	var before := ally.hp
	ally.heal(stats.heal)
	SquadEffect.potion(arena, position, ally.position)
	SquadEffect.popup(arena, ally.position, "+%d" % ceili(ally.hp - before), Color("7af0a0"))
	_drink(ally.hp - before)


## Вампиризм возвращает часть сделанного.
func _drink(amount: float) -> void:
	if lifesteal > 0 and amount > 0:
		heal(amount * lifesteal)


func _process(delta: float) -> void:
	_arrival = move_toward(_arrival, 0, delta / 2.5)
	super(delta)


func _draw() -> void:
	var size := radius()
	if _arrival > 0:
		draw_circle(Vector2(0, size * 0.5), size * 2, Color(rim.lightened(0.3), 0.35 * _arrival))
		draw_arc(Vector2(0, size * 0.5), size * 2, 0, TAU, 40, Color(rim.lightened(0.4), _arrival), 4, true)
	super()
	if shield > 0:
		var color := Color.html(Data.boost("shield").color)
		draw_circle(Vector2.ZERO, size * 1.35, Color(color, 0.14))
		draw_arc(Vector2.ZERO, size * 1.35, -PI / 2, -PI / 2 + TAU * shield / max_shield, 32, color, 3, true)
	for i in boosts.size():
		draw_boost(self, boosts[i], Vector2(size + 9, -size + i * 15), 6)


## Значок усиления, один и тот же на поле, на карточке и в запасе.
static func draw_boost(canvas: CanvasItem, boost_id: String, center: Vector2, size: float) -> void:
	var color := Color.html(Data.boost(boost_id).color)
	canvas.draw_circle(center, size + 2, Color("160b12"))
	canvas.draw_circle(center, size, color)
	var ink := Color("160b12")
	match boost_id:
		"attack":
			canvas.draw_colored_polygon([center + Vector2(0, -size * 0.7), center + Vector2(size * 0.6, size * 0.45), center + Vector2(-size * 0.6, size * 0.45)], ink)
		"shield":
			canvas.draw_rect(Rect2(center - Vector2.ONE * size * 0.45, Vector2.ONE * size * 0.9), ink)
		_:
			canvas.draw_circle(center, size * 0.45, ink)
