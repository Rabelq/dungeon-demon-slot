class_name Squad
extends Node
## Отряд: принимает героев и усиления из слота, сливает одинаковых, расставляет по ролям.
## Как герои дерутся, описано в hero.gd.

@export var arena: Arena

var _fielded: Array[Dictionary] = []  ## Кто из отряда уже выходил на поле в этой волне, павшие тоже.
var _falling: Array[Dictionary] = []  ## Кто летит на поле посреди боя: { unit, at, left }.
var _sounds := {}
var _shown_boosts := 0  ## Сколько усилений уже учтено у героев на поле.


func _ready() -> void:
	for sound: String in ["land"]:
		_sounds[sound] = SquadEffect.sound(self, sound)
	Events.run_started.connect(_deploy)
	Events.hero_rolled.connect(_on_hero_rolled)
	Events.boost_rolled.connect(_on_boost_rolled)
	Events.wave_ended.connect(_on_wave_ended)
	Events.enemy_died.connect(_on_enemy_died)
	Events.state_changed.connect(_on_state_changed)


## Даёт герою усиление из запаса до конца карты. Только между волнами.
static func give_boost(stock_index: int, unit_index: int) -> bool:
	if GameState.phase != GameState.Phase.PREP:
		return false
	if stock_index >= GameState.boost_stock.size() or unit_index >= GameState.squad.size():
		return false
	GameState.squad[unit_index].boosts.append(GameState.boost_stock.pop_at(stock_index))
	Events.state_changed.emit()
	return true


## Сколько в отряде таких же героев с тем же числом звёзд, считая самого героя.
static func copies(unit: Dictionary) -> int:
	return GameState.squad.filter(func(other: Dictionary) -> bool: return _same(unit, other)).size()


static func can_merge(unit: Dictionary) -> bool:
	return unit.stars < int(Data.heroes.scaling.max_stars)


static func _same(a: Dictionary, b: Dictionary) -> bool:
	return a.id == b.id and a.stars == b.stars


func _on_hero_rolled(id: String, stars: int, rarity: String) -> void:
	# Откуда летят фигурки при слиянии. Новичок приходит от левого края.
	var spots := _formation()
	for hero in _field():
		for i in GameState.squad.size():
			if is_same(hero.unit, GameState.squad[i]):
				spots[i] = hero.position
	spots.append(arena.cell_position(Vector2(-0.5, Data.heroes.formation.middle_row)))
	GameState.squad.append({ "id": id, "stars": stars, "rarity": rarity, "boosts": [] })
	var merged := _merge(spots)
	var left := ""
	if GameState.squad.size() > int(Data.heroes.squad_limit):
		var extra := _least_useful()
		left = Data.hero(GameState.squad[extra].id).name
		GameState.squad.remove_at(extra)
		merged.remove_at(extra)
	if GameState.phase == GameState.Phase.BATTLE:
		_reinforce(merged)
	else:
		_deploy()
		_show_merges(merged)
	if left:
		SquadEffect.popup(arena, Arena.SIZE / 2, "Отряд полон, уходит " + left, Color("f6e6c8"), 20, 2.0)
	Events.state_changed.emit()


## Бойцы отряда на поле, без главного героя.
func _field() -> Array:
	return get_tree().get_nodes_in_group("heroes").filter(func(hero: Fighter) -> bool: return hero is Hero and not hero.unit.is_empty())


## Посреди боя: слившиеся и лишние уходят, новичок падает на своё место в строю.
## Раненые дерутся дальше как есть, павшие ждут конца волны. Слияние павших возвращает их в бой одним бойцом.
func _reinforce(sources: Array[Array]) -> void:
	var stays := func(unit: Dictionary) -> bool:
		return GameState.squad.any(func(other: Dictionary) -> bool: return is_same(unit, other))
	for hero: Hero in _field():
		if not stays.call(hero.unit):
			hero.leave()
	_falling = _falling.filter(func(fall: Dictionary) -> bool: return stays.call(fall.unit))
	var spots := _formation()
	for i in GameState.squad.size():
		var unit := GameState.squad[i]
		if _fielded.any(func(other: Dictionary) -> bool: return is_same(unit, other)):
			continue
		_fielded.append(unit)
		var time: float = Data.heroes.drop.fall_time
		var stats := Data.hero(unit.id)
		var rim := Data.rarity_color(unit.rarity)
		_falling.append({ "unit": unit, "at": spots[i], "left": time })
		if not sources[i].is_empty():
			SquadEffect.gather(arena, sources[i], spots[i], stats, rim, time)
		SquadEffect.drop(arena, spots[i], stats, rim, time)


func _physics_process(delta: float) -> void:
	for fall: Dictionary in _falling.duplicate():
		# Удар при падении мог закончить волну, тогда весь отряд уже расставлен заново.
		if GameState.phase != GameState.Phase.BATTLE:
			return
		fall.left -= delta
		if fall.left <= 0:
			_falling.erase(fall)
			_land(fall.unit, fall.at)


func _land(unit: Dictionary, at: Vector2) -> void:
	var drop: Dictionary = Data.heroes.drop
	var hero := _place_unit(unit, at)
	SquadEffect.landing(arena, at, drop.radius * Arena.CELL, hero.rim)
	var stars := ", звёзд %d" % unit.stars if unit.stars > 1 else ""
	SquadEffect.popup(arena, at, "%s в бою%s!" % [hero.stats.name, stars], hero.rim.lerp(Color("fff0bd"), 0.6), 26, 1.6)
	if arena.is_visible_in_tree():
		_sounds.land.play()
	arena.shake(4)
	hero.land(drop)


## Три одинаковых с равными звёздами становятся одним, у него на звезду больше.
## Редкость берётся лучшая из трёх, усиления складываются.
## Возвращает по каждому герою отряда точки, откуда он слился (пусто, если не сливался).
func _merge(spots: Array[Vector2]) -> Array[Array]:
	var sources: Array[Array] = []
	for unit in GameState.squad:
		sources.append([])
	var group := _find_group()
	while not group.is_empty():
		var first := group[0]
		var result: Dictionary = GameState.squad[first].duplicate(true)
		result.stars += 1
		result.erase("fallen")
		var from: Array = [spots[first]]
		for i in range(group.size() - 1, 0, -1):
			var other := group[i]
			var unit := GameState.squad[other]
			if _rarity_power(unit) > _rarity_power(result):
				result.rarity = unit.rarity
			result.boosts.append_array(unit.boosts)
			from.append(spots[other])
			GameState.squad.remove_at(other)
			spots.remove_at(other)
			sources.remove_at(other)
		GameState.squad[first] = result
		sources[first] = from
		group = _find_group()
	return sources


func _find_group() -> Array[int]:
	for unit in GameState.squad:
		if not can_merge(unit):
			continue
		var group: Array[int] = []
		for i in GameState.squad.size():
			if _same(unit, GameState.squad[i]):
				group.append(i)
			if group.size() == int(Data.heroes.scaling.merge_count):
				return group
	return []


## Кому уйти из полного отряда: самому слабому. Герои с усилениями и те,
## кому до слияния не хватает одного, уходят в последнюю очередь.
func _least_useful() -> int:
	var worst := 0
	for i in GameState.squad.size():
		if _usefulness(GameState.squad[i]) < _usefulness(GameState.squad[worst]):
			worst = i
	return worst


func _usefulness(unit: Dictionary) -> Array:
	var near_merge := can_merge(unit) and copies(unit) > 1
	return [int(not unit.boosts.is_empty()), unit.stars, int(near_merge), _rarity_power(unit)]


func _rarity_power(unit: Dictionary) -> float:
	return Data.heroes.scaling.rarity_multiplier[unit.rarity]


func _show_merges(sources: Array[Array]) -> void:
	for i in sources.size():
		if sources[i].is_empty():
			continue
		var unit := GameState.squad[i]
		var stats := Data.hero(unit.id)
		var to := _formation()[i]
		SquadEffect.merge(arena, sources[i], to, stats, Data.rarity_color(unit.rarity))
		SquadEffect.popup(arena, to, "%s: звёзд %d" % [stats.name, unit.stars], Color("f2b84b"), 20, 1.8)


func _on_boost_rolled(id: String) -> void:
	if GameState.boost_stock.size() < int(Data.boosts.stock_limit):
		GameState.boost_stock.append(id)
		Events.state_changed.emit()
	else:
		SquadEffect.popup(arena, Arena.SIZE / 2, "Запас усилений полон", Color("f6e6c8"), 20, 2.0)


## Отданное усиление сразу видно на поле.
func _on_state_changed() -> void:
	if GameState.phase == GameState.Phase.PREP and _count_boosts() != _shown_boosts:
		_deploy()


func _count_boosts() -> int:
	return GameState.squad.reduce(func(sum: int, unit: Dictionary) -> int: return sum + unit.boosts.size(), 0)


## Шулер получает золото за тех, кого добил сам.
func _on_enemy_died(_id: String, _gold: int) -> void:
	var killer := Hero.striking
	if killer == null or GameState.phase != GameState.Phase.BATTLE or not killer.stats.has("gold_per_kill"):
		return
	GameState.add_gold(int(killer.stats.gold_per_kill))
	SquadEffect.popup(arena, killer.position, "+%d золото" % killer.stats.gold_per_kill, Color("f2b84b"))


## После волны отряд возвращается на места, павшие встают, здоровье полное.
func _on_wave_ended(_wave: int) -> void:
	if GameState.phase == GameState.Phase.PREP:
		_deploy()


func _deploy() -> void:
	for hero in get_tree().get_nodes_in_group("heroes"):
		hero.remove_from_group("heroes")
		hero.queue_free()
	_shown_boosts = _count_boosts()
	_falling.clear()
	_fielded = GameState.squad.duplicate()
	var formation: Dictionary = Data.heroes.formation
	var main := _place("main_hero", Data.heroes.main_hero.duplicate(), [], arena.cell_position(Vector2(formation.columns.main, formation.middle_row)))
	main.rim = Color("f2b84b")
	main.died.connect(func(_hero: Fighter) -> void: Events.main_hero_died.emit())
	var spots := _formation()
	for i in GameState.squad.size():
		GameState.squad[i].erase("fallen")
		_place_unit(GameState.squad[i], spots[i])


func _place_unit(unit: Dictionary, at: Vector2) -> Hero:
	var hero := _place(unit.id, Data.hero_stats(unit.id, unit.stars, unit.rarity), unit.boosts, at)
	hero.unit = unit
	hero.died.connect(func(_hero: Fighter) -> void:
		unit.fallen = true
		Events.state_changed.emit())
	hero.stars = unit.stars
	hero.rim = Data.rarity_color(unit.rarity)
	return hero


## Места в строю: столбец по роли, внутри столбца ровно по высоте.
func _formation() -> Array[Vector2]:
	var formation: Dictionary = Data.heroes.formation
	var rows := {}
	for i in GameState.squad.size():
		var column: float = formation.columns[Data.hero(GameState.squad[i].id).role]
		if not rows.has(column):
			rows[column] = []
		rows[column].append(i)
	var spots: Array[Vector2] = []
	spots.resize(GameState.squad.size())
	for column: float in rows:
		var row: Array = rows[column]
		var step := minf(formation.row_step, formation.rows / maxi(row.size() - 1, 1))
		for place in row.size():
			var shift: float = formation.stagger * (1 if place % 2 == 1 else -1) if row.size() > 1 else 0.0
			var y: float = formation.middle_row + (place - (row.size() - 1) / 2.0) * step
			spots[row[place]] = arena.cell_position(Vector2(column + shift, y))
	return spots


func _place(id: String, stats: Dictionary, boosts: Array, at: Vector2) -> Hero:
	var hero := Hero.new()
	hero.setup_hero(id, stats, arena, boosts, at)
	arena.fighters.add_child(hero)
	return hero
