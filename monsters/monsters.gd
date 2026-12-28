class_name Monsters
extends Node
## Выпускает врагов волны группами, делит между ними золото и сообщает, когда пали все.

## Отряд пока заглушка: без слияния, умений и усилений полный Крупье непобедим.
## Число из enemies.json не тронуто. Убрать, когда отряд станет настоящим.
const STUB_BOSS_STRENGTH := 0.4

@export var arena: Arena
@export var boss_strength := STUB_BOSS_STRENGTH

var _queue: Array[Dictionary] = []  ## Кто ещё выйдет: { id, at, y }. at в секундах от начала волны.
var _reserve: Array[Dictionary] = []  ## Ждут, пока их позовёт босс.
var _time := 0.0
var _alive := 0
var _wave_hp := 0.0
var _fallen_hp := 0.0
var _paid := 0
var _hud := WaveHud.new()


func _ready() -> void:
	arena.add_child(_hud)
	Events.wave_started.connect(_on_wave_started)
	Events.run_started.connect(_clear)
	Events.run_ended.connect(func(_victory: bool) -> void: _queue.clear())


func _on_wave_started(wave: int) -> void:
	_clear()
	for group: Array in Data.waves.waves[wave - 1].enemies:
		var stats := _stats(group[0])
		var middle := randf_range(0.3, 0.7)
		for i in int(group[1]):
			# Группа выходит строем: места по высоте поровну, от верхнего края к нижнему.
			var place := (i + 0.5) / float(group[1]) - 0.5
			_queue.append({
				"id": group[0],
				"at": group[2] + i * stats.spawn_interval,
				"y": Arena.SIZE.y * middle + place * stats.spawn_spread * Arena.CELL,
			})
			_wave_hp += stats.hp
			if stats.get("boss", false):
				_queue.back().y = Arena.SIZE.y / 2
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
	var enemy := Monster.create(unit.id)
	enemy.setup(unit.id, Fighter.Team.ENEMIES, _stats(unit.id), arena)
	enemy.position = arena.clamp_to_field(Vector2(Arena.SIZE.x, unit.y + randf_range(-10, 10)))
	enemy.died.connect(_on_enemy_died)
	arena.fighters.add_child(enemy)
	_alive += 1
	if enemy is Croupier:
		enemy.reserve_called.connect(_call_reserve)
		_hud.track_boss(enemy)


func _call_reserve() -> void:
	for i in _reserve.size():
		_reserve[i].at = _time + i * 0.2
	_queue.append_array(_reserve)
	_reserve.clear()


func _stats(id: String) -> Dictionary:
	var stats := Data.enemy_stats(id, GameState.wave, GameState.difficulty)
	if stats.get("boss", false):
		stats.hp *= boss_strength
		stats.damage *= boss_strength
	return stats


func _on_enemy_died(enemy: Fighter) -> void:
	_alive -= 1
	_fallen_hp += enemy.max_hp
	var last := _alive == 0 and _queue.is_empty() and _reserve.is_empty()
	# Золото волны делится по здоровью врагов: за огра больше, чем за жука. Сумма всегда ровно по таблице.
	var wave := GameState.wave
	var total := roundi(Data.waves.waves[wave - 1].gold * Data.waves.difficulties[GameState.difficulty].gold)
	var earned := total if last else mini(floori(total * _fallen_hp / _wave_hp), total)
	var gold := earned - _paid
	_paid = earned
	if gold > 0:
		FloatingText.show_at(arena, enemy.position, "+%d" % gold, Color("f2b84b"), 20, 0.9)
	Events.enemy_died.emit(enemy.id, gold)
	if last:
		Events.wave_cleared.emit(wave)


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
