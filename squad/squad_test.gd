extends TestBench
## Отряд против манекенов. Любого героя и усиление можно выдать кнопкой.

const DUMMY := {
	"name": "Манекен", "shape": "hexagon", "color": "#8d8177",
	"hp": 600.0, "damage": 25.0, "attack_interval": 1.0, "range": 1.0, "speed": 1.0,
}
const DUMMY_COUNT := 4

@onready var arena: Arena = $Arena


func _ready() -> void:
	super()
	add_action("Бой с манекенами", GameState.start_wave)
	for id: String in Data.heroes.heroes:
		add_action(Data.hero(id).name, Events.hero_rolled.emit.bind(id, 1, "common"))
	for id: String in Data.boosts.boosts:
		add_action("Усиление: " + Data.boost(id).name, Events.boost_rolled.emit.bind(id))
	Events.run_started.connect(_clear_dummies)
	Events.wave_started.connect(_place_dummies)
	GameState.start_run(0)


func _place_dummies(wave: int) -> void:
	for row in DUMMY_COUNT:
		var dummy := Fighter.new()
		dummy.setup("dummy", Fighter.Team.ENEMIES, DUMMY, arena)
		dummy.position = arena.cell_position(Vector2(11, 0.5 + 1.7 * row))
		dummy.died.connect(_on_dummy_died.bind(wave))
		arena.fighters.add_child(dummy)


func _on_dummy_died(dummy: Fighter, wave: int) -> void:
	Events.enemy_died.emit(dummy.id, 1)
	if get_tree().get_nodes_in_group("enemies").is_empty():
		Events.wave_cleared.emit(wave)


func _clear_dummies() -> void:
	for dummy in get_tree().get_nodes_in_group("enemies"):
		dummy.remove_from_group("enemies")
		dummy.queue_free()
