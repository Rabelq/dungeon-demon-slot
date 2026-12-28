extends TestBench
## Монстры против манекенов. Можно сразу запустить любую волну.

const DUMMY := {
	"name": "Манекен", "shape": "square", "color": "#c9a27a",
	"hp": 1500.0, "damage": 60.0, "attack_interval": 1.0, "range": 1.5, "speed": 1.0,
}

@onready var arena: Arena = $Arena


func _ready() -> void:
	super()
	for wave in GameState.last_wave():
		add_action("Волна %d" % (wave + 1), start_wave.bind(wave + 1))
	Events.run_started.connect(_place_dummies)
	GameState.start_run(0)


func start_wave(wave: int) -> void:
	GameState.start_run(GameState.difficulty)
	GameState.wave = wave
	GameState.start_wave()


func _place_dummies() -> void:
	for dummy in get_tree().get_nodes_in_group("heroes"):
		dummy.remove_from_group("heroes")
		dummy.queue_free()
	for row in 4:
		var dummy := Fighter.new()
		dummy.setup("dummy", Fighter.Team.HEROES, DUMMY, arena)
		dummy.position = arena.cell_position(Vector2(3, 0.5 + 1.7 * row))
		arena.fighters.add_child(dummy)
