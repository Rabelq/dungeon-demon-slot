extends TestBench
## Отряд против манекенов или настоящих волн по списку из waves.json (враги без повадок).
## Любого героя и усиление можно выдать кнопкой.

const DUMMY := {
	"name": "Манекен", "shape": "hexagon", "color": "#8d8177",
	"hp": 600.0, "damage": 25.0, "attack_interval": 1.0, "range": 1.0, "speed": 1.0,
}
const DUMMY_COUNT := 4

var real_waves := false

@onready var arena: Arena = $Arena


func _ready() -> void:
	super()
	add_action("Бой с манекенами", _fight.bind(false))
	add_action("Бой с волной по списку", _fight.bind(true))
	for id: String in Data.heroes.heroes:
		add_action(Data.hero(id).name, Events.hero_rolled.emit.bind(id, 1, "common"))
	for id: String in Data.boosts.boosts:
		add_action("Усиление: " + Data.boost(id).name, Events.boost_rolled.emit.bind(id))
	Events.run_started.connect(_clear_dummies)
	Events.wave_started.connect(_place_enemies)
	GameState.start_run(0)


func _fight(with_real_wave: bool) -> void:
	real_waves = with_real_wave
	GameState.start_wave()


func _place_enemies(wave: int) -> void:
	if not real_waves:
		for row in DUMMY_COUNT:
			_place("dummy", DUMMY, arena.cell_position(Vector2(11, 0.5 + 1.7 * row)), 1, wave)
		return
	var wave_data: Dictionary = Data.waves.waves[wave - 1]
	for group: Array in wave_data.enemies:
		for i in int(group[1]):
			_place(group[0], Data.enemy_stats(group[0], wave, GameState.difficulty), arena.enemy_entry(), 0, wave)


func _place(id: String, stats: Dictionary, at: Vector2, gold: int, wave: int) -> void:
	var enemy := Fighter.new()
	enemy.setup(id, Fighter.Team.ENEMIES, stats, arena)
	enemy.position = at
	enemy.died.connect(_on_enemy_died.bind(gold, wave))
	arena.fighters.add_child(enemy)


func _on_enemy_died(enemy: Fighter, gold: int, wave: int) -> void:
	Events.enemy_died.emit(enemy.id, gold)
	if get_tree().get_nodes_in_group("enemies").is_empty():
		Events.wave_cleared.emit(wave)


func _clear_dummies() -> void:
	for dummy in get_tree().get_nodes_in_group("enemies"):
		dummy.remove_from_group("enemies")
		dummy.queue_free()
