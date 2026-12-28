class_name Monsters
extends Node
## ЗАГЛУШКА. На каждой волне приходит один враг: первый из списка волны.
## Полные волны и повадки врагов делает задача «Монстры».

## Без слияния, умений и усилений полный Крупье непобедим, поэтому в базе он слабее.
## Число из enemies.json не тронуто. Убрать, когда отряд и монстры станут настоящими.
const STUB_BOSS_STRENGTH := 0.4

@export var arena: Arena


func _ready() -> void:
	Events.wave_started.connect(_on_wave_started)
	Events.run_started.connect(_clear)


func _on_wave_started(wave: int) -> void:
	_clear()
	var wave_data: Dictionary = Data.waves.waves[wave - 1]
	var id: String = wave_data.enemies[0][0]
	var stats := Data.enemy_stats(id, wave, GameState.difficulty)
	if stats.get("boss", false):
		stats.hp *= STUB_BOSS_STRENGTH
		stats.damage *= STUB_BOSS_STRENGTH
	var enemy := Fighter.new()
	enemy.setup(id, Fighter.Team.ENEMIES, stats, arena)
	enemy.position = arena.enemy_entry()
	enemy.died.connect(_on_enemy_died.bind(wave))
	arena.fighters.add_child(enemy)


func _on_enemy_died(enemy: Fighter, wave: int) -> void:
	# Золото волны делится на всех её врагов, поэтому победа на карте даёт ровно 100.
	var level: Dictionary = Data.waves.difficulties[GameState.difficulty]
	Events.enemy_died.emit(enemy.id, roundi(Data.waves.waves[wave - 1].gold * level.gold))
	Events.wave_cleared.emit(wave)


func _clear() -> void:
	for enemy in get_tree().get_nodes_in_group("enemies"):
		enemy.remove_from_group("enemies")
		enemy.queue_free()
