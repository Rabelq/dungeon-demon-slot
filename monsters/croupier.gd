class_name Croupier
extends Monster
## Босс Крупье. Вблизи бьёт лопаткой, а по очереди с этим раздаёт карты и делает ставки:
## красные круги под бойцами, которые взрываются. На половине здоровья зовёт резерв жуков и ускоряется.

signal reserve_called

var _special_left := 0.0
var _next_is_bets := false


func setup(new_id: String, new_team: Team, new_stats: Dictionary, new_arena: Arena) -> void:
	super(new_id, new_team, new_stats, new_arena)
	_special_left = stats.special_interval / 2


func _physics_process(delta: float) -> void:
	if is_alive() and GameState.phase == GameState.Phase.BATTLE and not is_casting():
		_special_left -= delta
		if _special_left <= 0 and not opponents().is_empty():
			_special_left = stats.special_interval * (stats.rage_interval if angry else 1.0)
			if _next_is_bets:
				_place_bets()
			else:
				_deal_cards()
			_next_is_bets = not _next_is_bets
			return
	super(delta)


func take_damage(amount: float, attacker: Fighter = null) -> void:
	super(amount, attacker)
	if not angry and hp < max_hp * stats.rage_below_hp:
		angry = true
		attack_interval *= stats.rage_interval
		if is_alive():
			_say("Ставки повышены!")
		reserve_called.emit()


func _act(target: Fighter) -> void:
	Shockwave.burst(arena, target.position, 26, Color("ff4636"))
	super(target)


func _deal_cards() -> void:
	_say("Раздаю!")
	cast(stats.cards_windup, func() -> void:
		for hero: Fighter in _pick(stats.cards_targets):
			Missile.launch(arena, self, hero, "card", func() -> void: hero.take_damage(damage * stats.cards_share, self)))


func _place_bets() -> void:
	_say("Ставки сделаны!")
	var places: Array[Vector2] = []
	for hero: Fighter in _pick(stats.bets_targets):
		places.append(hero.position)
		mark_ground(hero.position, stats.bets_radius, stats.bets_windup)
	cast(stats.bets_windup, func() -> void:
		var hit := {}  # Круги могут пересечься, но боец получает урон один раз.
		for at in places:
			Shockwave.burst(arena, at, stats.bets_radius * Arena.CELL, Color("ff4636"))
			for hero: Fighter in heroes_near(at, stats.bets_radius):
				hit[hero] = true
		for hero: Fighter in hit:
			hero.take_damage(damage * stats.bets_share, self))


func _pick(count: int) -> Array:
	var heroes := opponents()
	heroes.shuffle()
	return heroes.slice(0, count)


func _say(text: String) -> void:
	FloatingText.show_at(arena, position - Vector2(0, radius() * 1.9), text, Color("ffd76a"), 20, 1.3)
