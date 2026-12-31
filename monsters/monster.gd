class_name Monster
extends Node2D
## Враг: идёт по дорожке к главному герою. Здесь же живут следы стихий и повадки.
## Повадки включаются числами в data/enemies.json: rage_* ярость, heavy туша, web_* паутина, bets_* ставки босса.

signal died(enemy: Monster)
signal leaked(enemy: Monster)  ## Дошёл до главного героя.
signal reserve_called  ## Босс зовёт подмогу.

const RADIUS := 31.0
const DAMAGE_TEXT_PAUSE := 0.3  ## Урон за это время складывается в одну цифру.

var id := ""
var stats: Dictionary
var hp := 0.0
var max_hp := 0.0
var progress := 0.0  ## Сколько пикселей дорожки пройдено.
var angry := false
var extra_coins := 0  ## Сколько монет добавил тот, кто добил.

# Следы стихий.
var burn := 0.0  ## Урон горения в секунду.
var burn_left := 0.0
var poison := 0.0  ## Урон яда в секунду, копится с каждым ударом.
var poison_left := 0.0
var slow := 0.0
var slow_left := 0.0
var weak := 0.0  ## Насколько больше урона получает.
var weak_left := 0.0
var charge := 0.0
var charge_left := 0.0
var stun_left := 0.0

var _arena: Arena
var _stun_guard := 0.0
var _push_guard := 0.0
var _quakes := 0.0
var _shift := 0.0  ## Сдвиг поперёк дорожки, чтобы толпа не шла в одну точку.
var _special := 0.0
var _flash := 0.0
var _walk := 0.0
var _windup := 0.0
var _way := Vector2.LEFT
var _birth := 0.0
var _shown_damage := 0.0
var _damage_pause := 0.0
var _crit_shown := false


func setup(new_id: String, new_stats: Dictionary, arena: Arena) -> void:
	id = new_id
	stats = new_stats
	max_hp = stats.hp
	hp = max_hp
	_arena = arena
	_shift = 0.0 if stats.get("boss", false) else randf_range(-13, 13)
	_special = stats.get("web_every", stats.get("bets_every", 0.0)) * randf_range(0.3, 0.7)
	_place()
	add_to_group("enemies")


func is_alive() -> bool:
	return hp > 0


func radius() -> float:
	return RADIUS * float(stats.size)


## Удар башни. traits: свойства вещества из Units.traits().
func take_hit(damage: float, traits: Dictionary, coins := 0, crit := false) -> void:
	if not is_alive():
		return
	var rules: Dictionary = Data.elements.effects
	if charge > 0 and traits.charge > 0:
		damage *= 1 + charge * rules.charge
		if slow > 0:
			damage *= 1 + rules.wet_charge
	if weak_left > 0:
		damage *= 1 + weak
	if traits.burn > 0:
		burn = maxf(burn, damage * traits.burn)
		burn_left = rules.burn_time
	if traits.poison > 0:
		var dose: float = damage * traits.poison
		poison = maxf(poison if poison_left > 0 else 0.0, minf((poison if poison_left > 0 else 0.0) + dose, dose * rules.poison_hits))
		poison_left = rules.poison_time
	if traits.slow > 0:
		slow = maxf(slow, minf(traits.slow, rules.slow_max) * stats.get("heavy", 1.0))
		slow_left = rules.slow_time
	if traits.weak > 0:
		weak = maxf(weak if weak_left > 0 else 0.0, traits.weak)
		weak_left = rules.weak_time
	if traits.charge > 0:
		charge = minf(charge + traits.charge, rules.charge_max)
		charge_left = rules.charge_time
	if traits.quake > 0:
		_quakes += traits.quake
		if _quakes >= rules.stun_every:
			_quakes = 0
			stun(rules.stun_time)
	if traits.push > 0 and _push_guard <= 0:
		_push_guard = 0.5
		progress = maxf(progress - traits.push * stats.get("heavy", 1.0), 0)
		_place()
	if hp - damage < max_hp * traits.execute and not stats.get("boss", false):
		damage = hp
	take_damage(damage, coins, crit)


## over_time: горение и яд, от них враг не вспыхивает.
func take_damage(amount: float, coins := 0, crit := false, over_time := false) -> void:
	if not is_alive():
		return
	if not over_time:
		_flash = 1
	if _shown_damage == 0:
		_damage_pause = DAMAGE_TEXT_PAUSE
	_shown_damage += minf(amount, hp)
	_crit_shown = _crit_shown or crit
	hp = maxf(hp - amount, 0)
	if not angry and hp < max_hp * stats.get("rage_below_hp", 0.0):
		angry = true
		if stats.get("boss", false) and hp > 0:
			_say("Ставки повышены!")
		reserve_called.emit()
	if hp == 0:
		extra_coins = coins
		_show_damage()
		_leave()
		died.emit(self)


## Корни и замедление от бита главного героя.
func beat_slow(share: float, time: float) -> void:
	if share >= 1:
		stun_left = maxf(stun_left, time * stats.get("heavy", 1.0))
	else:
		slow = maxf(slow, share * stats.get("heavy", 1.0))
		slow_left = maxf(slow_left, time)


## Остановить. Сразу после остановки враг на миг невосприимчив, иначе он не сдвинулся бы никогда.
func stun(time: float) -> void:
	if _stun_guard > 0:
		return
	stun_left = time * stats.get("heavy", 1.0)
	_stun_guard = stun_left + Data.elements.effects.stun_guard


func _physics_process(delta: float) -> void:
	if not is_alive() or GameState.phase != GameState.Phase.BATTLE:
		return
	_fade_marks(delta)
	if burn_left > 0 or poison_left > 0:
		take_damage(((burn if burn_left > 0 else 0.0) + (poison if poison_left > 0 else 0.0)) * delta, 0, false, true)
		if not is_alive():
			return
	burn_left -= delta
	poison_left -= delta
	if burn_left <= 0:
		burn = 0
	if stun_left > 0:
		stun_left -= delta
		return
	if _windup > 0:
		_windup = maxf(_windup - delta, 0)
		return
	_use_special(delta)
	var step: float = stats.speed * Arena.CELL * delta * (1 - slow)
	if angry:
		step *= stats.rage_speed
	progress += step
	_walk += step * 0.12
	_place()
	if progress >= Arena.path().get_baked_length():
		hp = 0
		_leave()
		leaked.emit(self)


func _fade_marks(delta: float) -> void:
	_stun_guard -= delta
	_push_guard -= delta
	weak_left -= delta
	slow_left -= delta
	if slow_left <= 0:
		slow = 0
	charge_left -= delta
	if charge_left <= 0:
		charge = 0


func _place() -> void:
	var path := Arena.path()
	var here := path.sample_baked(progress)
	var way := here.direction_to(path.sample_baked(progress + 3))
	if way != Vector2.ZERO:
		_way = _way.slerp(way, 0.12) if _way.dot(way) > -0.9 else way
	position = here + way.orthogonal() * _shift


func _use_special(delta: float) -> void:
	_special -= delta
	if _special > 0:
		return
	if stats.has("web_every"):
		_special = stats.web_every
		var near := _towers().filter(func(tower: Tower) -> bool: return tower.disabled <= 0 and tower.position.distance_to(position) <= stats.web_range * Arena.CELL)
		if not near.is_empty():
			var tower: Tower = near.pick_random()
			_arena.show_shot(position, tower.position, Color("f2eeff"))
			tower.disable(stats.web_time)
	elif stats.has("bets_every"):
		_special = stats.bets_every
		_place_bets()


## Красные круги под башнями. Когда круг заполнится, башня замолчит.
func _place_bets() -> void:
	var towers := _towers()
	if towers.is_empty():
		return
	towers.shuffle()
	_say("Ставки сделаны!")
	_windup = stats.bets_windup
	for tower: Tower in towers.slice(0, int(stats.bets_targets)):
		var mark := HitMark.new()
		mark.setup(tower.position, 52, stats.bets_windup, self, func() -> void:
			if is_instance_valid(tower):
				Shockwave.burst(_arena, mark.position, 56, Color("ff4636"))
				tower.disable(stats.bets_time))
		_arena.effects.add_child(mark)


func _towers() -> Array:
	return get_tree().get_nodes_in_group("towers")


func _say(text: String) -> void:
	FloatingText.show_at(_arena, position - Vector2(0, radius() * 1.9), text, Color("ffd76a"), 20, 1.3)


func _leave() -> void:
	var fx := Fx.of(_arena)
	fx.puff(Art.Dot.SMOKE, position, 7, Color("2a1420", 0.8), radius() * 1.5, 70, 0.7)
	fx.puff(Art.Dot.GLOW, position, 9, Color("ff8a3a"), radius() * 0.5, 170, 0.55, true, -160)
	remove_from_group("enemies")
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.3)
	tween.parallel().tween_property(self, "scale", Vector2(1.2, 0.2), 0.3)
	tween.tween_callback(queue_free)


func _show_damage() -> void:
	if _shown_damage >= 1:
		var color := Color("ffb04a") if _crit_shown else Color("f6e6c8")
		FloatingText.show_at(_arena, position - Vector2(0, radius() * 1.5), str(roundi(_shown_damage)), color, 21 if _crit_shown else 14)
	_shown_damage = 0
	_crit_shown = false


func _process(delta: float) -> void:
	_birth = move_toward(_birth, 1, delta * 3)
	_flash = move_toward(_flash, 0, delta * 6)
	if _shown_damage > 0:
		_damage_pause -= delta
		if _damage_pause <= 0:
			_show_damage()
	_shed(delta)
	queue_redraw()


func _draw() -> void:
	var size := radius() * lerpf(0.3, 1.0, _birth)
	Art.shadow(self, Vector2(0, size * 0.78), size)
	var pose := MonsterArt.Pose.new()
	pose.way = _way
	pose.walk = _walk
	pose.flash = _flash * 0.5
	pose.angry = angry
	pose.cold = minf(slow * 1.2, 0.7) if slow > 0 else 0.0
	pose.windup = 1.0 - _windup / stats.bets_windup if _windup > 0 else 0.0
	MonsterArt.draw(self, id, Vector2.ZERO, size, pose)
	_draw_marks(size)
	# У целых врагов полоски нет, чтобы толпа не превращалась в кашу. У босса она внизу поля.
	if hp < max_hp and not stats.get("boss", false):
		var bar := Rect2(-size, -size * 1.9 - 8, size * 2, 6)
		draw_rect(bar.grow(2), Color("160b12"))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * hp / max_hp, bar.size.y)), Color("e8434d"))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * hp / max_hp, 2)), Color("ff9a8a"))


## С врага сыплется то, чем его достали: огонь, яд, иней, искры, проклятие.
func _shed(delta: float) -> void:
	if not is_alive():
		return
	var fx := Fx.of(_arena)
	var at := position - Vector2(0, radius() * 0.3)
	for mark: Array in [[burn_left > 0, "fire", 9.0], [poison_left > 0, "poison", 6.0], [slow > 0, "ice", 2.5], [weak_left > 0, "dark", 3.0], [charge > 0, "lightning", 1.0 + charge]]:
		if mark[0] and randf() < delta * mark[2]:
			fx.burst(mark[1], at + Vector2.from_angle(randf() * TAU) * radius() * 0.6, 1, 0.55)


## Метки, которые должны быть видны всегда: заряд и оглушение.
func _draw_marks(size: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	for i in mini(floori(charge), 8):
		Art.dot(self, Art.Dot.STAR, Vector2.from_angle(TAU * i / 8 + now * 3) * Vector2(size * 1.2, size * 0.8), Vector2.ONE * 16, Color("fff08a"))
	if stun_left > 0:
		for i in 3:
			var at := Vector2.from_angle(TAU * i / 3 + now * 5) * Vector2(size * 0.8, size * 0.25) - Vector2(0, size * 1.6)
			Figure.draw_stars(self, 1, at, 7)
