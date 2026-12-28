extends TestBench
## Полигон: любая волна по кнопке против пробного отряда. Отряд стоит на обычном ударе,
## без умений и слияния, звёзды растут вместе с волной, силу можно поменять.

## Кто стоит на поле: герой и клетка.
const TEAM := [
	["bouncer", Vector2(4.2, 1.8)], ["bouncer", Vector2(4.2, 4.2)], ["executioner", Vector2(4.4, 3)],
	["cardsharp", Vector2(2.4, 0.6)], ["cardsharp", Vector2(2.4, 5.4)],
	["pyromancer", Vector2(2.2, 2)], ["trickster", Vector2(2.2, 4)],
]
const POWER_STEP := 1.25

@onready var arena: Arena = $Arena

var _power := 1.0
var _shown := Label.new()


func _ready() -> void:
	super()
	_shown.position = Vector2(20, 24)
	_shown.add_theme_font_size_override("font_size", 20)
	add_child(_shown)
	for wave in GameState.last_wave():
		add_action("Волна %d: %s" % [wave + 1, _wave_text(wave + 1)], start_wave.bind(wave + 1))
	add_action("Отряд сильнее", _change_power.bind(POWER_STEP))
	add_action("Отряд слабее", _change_power.bind(1 / POWER_STEP))
	Events.run_started.connect(_place_team)
	Events.state_changed.connect(_refresh)
	GameState.start_run(0)


func start_wave(wave: int) -> void:
	GameState.start_run(GameState.difficulty)
	GameState.wave = wave
	_place_team()
	GameState.start_wave()


func _change_power(factor: float) -> void:
	_power *= factor
	_refresh()
	write("Отряд ×%.2f, со следующей волны" % _power)


func _refresh() -> void:
	_shown.text = "Полигон монстров   Волна %d   %s   Отряд ×%.2f" % [GameState.wave, Data.waves.difficulties[GameState.difficulty].name, _power]


func _wave_text(wave: int) -> String:
	var counts := {}
	for group: Array in Data.waves.waves[wave - 1].enemies:
		counts[group[0]] = counts.get(group[0], 0) + int(group[1])
	var parts := PackedStringArray()
	for id: String in counts:
		parts.append("%s ×%d" % [Data.enemies[id].name, counts[id]])
	return ", ".join(parts)


func _place_team() -> void:
	for hero in get_tree().get_nodes_in_group("heroes"):
		hero.remove_from_group("heroes")
		hero.queue_free()
	# Плавный рост вместо звёзд: на 10 волне отряд почти впятеро сильнее, чем на первой.
	var growth := _power * pow(1.19, GameState.wave - 1)
	var main := _place("main_hero", Data.heroes.main_hero, Vector2(1, 3), growth)
	main.rim = Color("f2b84b")
	main.died.connect(func(_hero: Fighter) -> void: Events.main_hero_died.emit())
	for unit: Array in TEAM:
		_place(unit[0], Data.hero_stats(unit[0], 1, "common"), unit[1], growth)


func _place(id: String, stats: Dictionary, cell: Vector2, growth: float) -> Fighter:
	stats = stats.duplicate()
	stats.hp *= growth
	stats.damage *= growth
	var hero := Fighter.new()
	hero.setup(id, Fighter.Team.HEROES, stats, arena)
	hero.position = arena.cell_position(cell)
	arena.fighters.add_child(hero)
	return hero
