class_name Monsters
extends Node
## Выпускает врагов волны на дорожку, считает золото и монеты и сообщает, когда не осталось никого.

const BASS_TIME := 1.0  ## Секунд держится замедление от «Адского баса».

@export var arena: Arena

var _queue: Array[Dictionary] = []  ## Кто ещё выйдет: { id, at }. at в секундах от начала волны.
var _reserve: Array[Dictionary] = []  ## Ждут, пока их позовёт босс.
var _time := 0.0
var _alive := 0
var _wave_hp := 0.0
var _fallen_hp := 0.0
var _paid := 0
var _coin_change := 0.0  ## Дробный остаток надбавки к монетам.
var _hud := WaveHud.new()


func _ready() -> void:
	arena.get_parent().add_child.call_deferred(_hud)
	Events.wave_started.connect(_on_wave_started)
	Events.run_started.connect(_clear)
	Events.beat_dropped.connect(func(effect: Dictionary) -> void:
		var slows := [[effect.get("enemy_slow", 0.0), effect.get("enemy_slow_time", 0.0)], [GameState.bonus("bass"), BASS_TIME]]
		for slow: Array in slows.filter(func(pair: Array) -> bool: return pair[0] > 0):
			for enemy: Monster in get_tree().get_nodes_in_group("enemies"):
				enemy.beat_slow(slow[0], slow[1]))
	Events.hideout_entered.connect(_clear)
	Events.run_ended.connect(func(_victory: bool) -> void: _queue.clear())


func _on_wave_started(wave: int) -> void:
	_clear()
	for group: Array in Data.waves.waves[wave - 1].enemies:
		var stats := _stats(group[0])
		for i in int(group[1]):
			_queue.append({ "id": group[0], "at": group[2] + i * stats.spawn_interval })
			_wave_hp += stats.hp
	_queue.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at < b.at)
	for unit in _queue:
		var held := int(Data.enemies[unit.id].get("rage_reserve", 0))
		if held > 0:
			_reserve = _queue.slice(-held)
			_queue = _queue.slice(0, -held)
			break
	_hud.announce(wave)


func _physics_process(delta: float) -> void:
	if GameState.phase != GameState.Phase.BATTLE:
		return
	_time += delta
	while not _queue.is_empty() and _queue[0].at <= _time:
		_spawn(_queue.pop_front())


func _spawn(unit: Dictionary) -> void:
	var enemy := Monster.new()
	enemy.setup(unit.id, _stats(unit.id), arena)
	enemy.died.connect(_on_enemy_died)
	enemy.leaked.connect(_on_enemy_leaked)
	arena.fighters.add_child(enemy)
	_alive += 1
	if enemy.stats.get("boss", false):
		enemy.reserve_called.connect(_call_reserve)
		_hud.track_boss(enemy)


func _call_reserve() -> void:
	for i in _reserve.size():
		_reserve[i].at = _time + i * 0.35
	_queue.append_array(_reserve)
	_queue.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at < b.at)
	_reserve.clear()


func _stats(id: String) -> Dictionary:
	return Data.enemy_stats(id, GameState.wave, GameState.difficulty)


func _on_enemy_died(enemy: Monster) -> void:
	_alive -= 1
	_fallen_hp += enemy.max_hp
	# Золото волны делится по здоровью врагов. Если никто не прошёл, сумма ровно по таблице.
	var total := roundi(Data.waves.waves[GameState.wave - 1].gold * Data.waves.difficulties[GameState.difficulty].gold * (1 + GameState.bonus("gold")))
	var earned := mini(floori(total * _fallen_hp / _wave_hp + 0.001), total)
	var gold := earned - _paid
	_paid = earned
	_coin_change += enemy.stats.coins * (1 + GameState.bonus("coins"))
	var coins := floori(_coin_change + 0.001)
	_coin_change -= coins
	coins += enemy.extra_coins
	CoinFly.launch(arena, enemy.position, coins)
	Events.enemy_died.emit(enemy.id, gold, coins)
	_check_end()


func _on_enemy_leaked(enemy: Monster) -> void:
	_alive -= 1
	Events.enemy_leaked.emit(enemy.id, maxi(roundi(enemy.stats.bite), 1))
	_check_end()


func _check_end() -> void:
	# Босс ушёл с поля, не позвав подмогу: она выходит сама.
	if _alive == 0 and _queue.is_empty() and not _reserve.is_empty():
		_call_reserve()
	if _alive == 0 and _queue.is_empty():
		Events.wave_cleared.emit(GameState.wave)


func _clear() -> void:
	_queue.clear()
	_reserve.clear()
	_time = 0
	_alive = 0
	_wave_hp = 0
	_fallen_hp = 0
	_paid = 0
	for enemy in get_tree().get_nodes_in_group("enemies"):
		enemy.remove_from_group("enemies")
		enemy.queue_free()
