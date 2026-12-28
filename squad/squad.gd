class_name Squad
extends Node
## ЗАГЛУШКА. Принимает героев из слота, ставит их на поле, бьют они обычным ударом.
## Умения, слияние, усиления и расстановку по ролям делает задача «Отряд».

@export var arena: Arena


func _ready() -> void:
	Events.run_started.connect(_deploy)
	Events.hero_rolled.connect(_on_hero_rolled)
	Events.boost_rolled.connect(_on_boost_rolled)
	Events.wave_ended.connect(_on_wave_ended)


func _on_hero_rolled(id: String, stars: int, rarity: String) -> void:
	if GameState.squad.size() >= int(Data.heroes.squad_limit):
		_remove_weakest()
	GameState.squad.append({ "id": id, "stars": stars, "rarity": rarity, "boosts": [] })
	_deploy()
	Events.state_changed.emit()


func _on_boost_rolled(id: String) -> void:
	if GameState.boost_stock.size() < int(Data.boosts.stock_limit):
		GameState.boost_stock.append(id)
		Events.state_changed.emit()


## После волны отряд возвращается на места, павшие встают, здоровье полное.
func _on_wave_ended(_wave: int) -> void:
	if GameState.phase == GameState.Phase.PREP:
		_deploy()


## Пока нет слияния, новичок занимает место самого слабого (при равенстве самого старого).
func _remove_weakest() -> void:
	var weakest := 0
	for i in GameState.squad.size():
		if _power(GameState.squad[i]) < _power(GameState.squad[weakest]):
			weakest = i
	GameState.squad.remove_at(weakest)


func _power(unit: Dictionary) -> float:
	var scaling: Dictionary = Data.heroes.scaling
	return pow(scaling.star_multiplier, unit.stars - 1) * scaling.rarity_multiplier[unit.rarity]


func _deploy() -> void:
	for hero in get_tree().get_nodes_in_group("heroes"):
		hero.remove_from_group("heroes")
		hero.queue_free()
	var main := _place("main_hero", Data.heroes.main_hero, Vector2(1, 3))
	main.rim = Color("f2b84b")
	main.died.connect(func(_hero: Fighter) -> void: Events.main_hero_died.emit())
	for i in GameState.squad.size():
		var unit := GameState.squad[i]
		var cell := Vector2(2.5 + 1.6 * floori(i / 4.0), 0.5 + 1.7 * (i % 4))
		var hero := _place(unit.id, Data.hero_stats(unit.id, unit.stars, unit.rarity), cell)
		hero.stars = unit.stars
		hero.rim = Data.rarity_color(unit.rarity)


func _place(id: String, stats: Dictionary, cell: Vector2) -> Fighter:
	var hero := Fighter.new()
	hero.setup(id, Fighter.Team.HEROES, stats, arena)
	hero.position = arena.cell_position(cell)
	arena.fighters.add_child(hero)
	return hero
