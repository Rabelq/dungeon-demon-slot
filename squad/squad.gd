class_name Squad
extends Node
## Отряд: принимает воинов из слота, сливает одинаковых, держит башни на поле.
## Все изменения мест идут через move(), fuse(), sell() и сигнал unit_rolled.

@export var arena: Arena

## Баф под бит от главного героя: 0.6 значит, что все башни бьют на 60% чаще и на 60% сильнее.
var beat := 0.0
var beat_speed := 0.0  ## Добавки от вещей героя сверх бафа, действуют, пока он идёт.
var beat_damage := 0.0

var _towers := {}  ## Место на поле: башня.
var hero := MainHero.new()

var _land := AudioStreamPlayer.new()
var _merge := AudioStreamPlayer.new()


func _ready() -> void:
	_land.stream = load("res://squad/sounds/land.wav")
	_merge.stream = load("res://slot/sounds/boost.wav")
	for player: AudioStreamPlayer in [_land, _merge]:
		player.volume_db = -6
		add_child(player)
	hero.position = Data.point(Data.field.hero)
	arena.fighters.add_child(hero)
	Events.run_started.connect(_reset)
	Events.hideout_entered.connect(_reset)
	Events.unit_rolled.connect(_on_unit_rolled)
	Events.beat_dropped.connect(func(effect: Dictionary) -> void:
		beat_speed = effect.get("attack_speed", 0.0)
		beat_damage = effect.get("damage", 0.0))
	Events.beat_buff_started.connect(func(strength: float, _duration: float) -> void: _set_beat(strength + GameState.bonus("beat")))
	Events.beat_buff_ended.connect(_set_beat.bind(0.0))


## Пока идёт волна, тех, кто уже стоит на поле, не трогают. Новых из ячеек ставить можно.
func is_locked(place: int) -> bool:
	return GameState.phase == GameState.Phase.BATTLE and place < GameState.pad_count()


## Можно ли перенести воина. Обмен сдвинул бы и того, кто стоит на поле.
func can_move(from: int, to: int) -> bool:
	return from != to and not GameState.places[from].is_empty() and not is_locked(from) \
		and (GameState.places[to].is_empty() or not is_locked(to))


func can_fuse(from: int, to: int) -> bool:
	return not is_locked(from) and Units.can_fuse(GameState.places[from], GameState.places[to])


## Сплавить двух воинов в одного на месте второго. Дальше он может сразу слиться в тройку.
func fuse(from: int, to: int) -> void:
	if not can_fuse(from, to):
		return
	var unit := Units.fused(GameState.places[from], GameState.places[to])
	GameState.places[from] = {}
	GameState.places[to] = unit
	var at := place_position(to)
	SquadEffect.merge(arena, [place_position(from), at], at, Units.color(unit.substance))
	SquadEffect.popup(arena, at, Units.info(unit.substance).name + "!", Color("ffd76a") if Units.is_special(unit.substance) else Color("f6e6c8"), 26, 2.0)
	_play(_merge)
	_merge_all()
	_sync()
	Events.state_changed.emit()


## Переставить воина. Если место занято, воины меняются местами.
func move(from: int, to: int) -> void:
	if not can_move(from, to):
		return
	var unit := GameState.places[from]
	GameState.places[from] = GameState.places[to]
	GameState.places[to] = unit
	_sync()
	_play(_land)
	Events.state_changed.emit()


func sell(from: int) -> void:
	var unit := GameState.places[from]
	if unit.is_empty() or is_locked(from):
		return
	GameState.places[from] = {}
	_sync()
	GameState.add_coins(Units.sell_price(unit))


func _on_unit_rolled(warrior: String, element: String, boost: String) -> void:
	var unit := Units.create(warrior, element, boost)
	var lucky := randf() < GameState.bonus("lucky")
	if lucky:
		unit.tier = 2
	var place := _free_place()
	if place < 0:
		# Пока крутились барабаны, ячейки заняли: воин сразу продан.
		GameState.add_coins(Units.sell_price(unit))
		SquadEffect.popup(arena, arena.to_field(Vector2(Arena.VIEW.x / 2, 440)), "Мест нет, воин продан", Color("f6e6c8"), 20, 2.0)
		return
	GameState.places[place] = unit
	if lucky:
		SquadEffect.popup(arena, arena.to_field(Vector2(Arena.VIEW.x / 2, 400)), "Меченая лента: сразу тир 2!", Color("ffd76a"), 24, 2.0)
	_merge_all()
	_sync()
	Events.state_changed.emit()


## Сначала ячейки, потом поле.
func _free_place() -> int:
	var pads := GameState.pad_count()
	for i in range(pads, GameState.places.size()) + range(pads):
		if GameState.places[i].is_empty():
			return i
	return -1


func _merge_all() -> void:
	var group := Units.find_merge()
	while not group.is_empty():
		var unit := Units.merged(group.map(func(i: int) -> Dictionary: return GameState.places[i]))
		var spots := group.map(place_position)
		for i in group:
			GameState.places[i] = {}
		GameState.places[group[0]] = unit
		SquadEffect.merge(arena, spots, spots[0], Units.color(unit.substance))
		SquadEffect.popup(arena, spots[0], "%s: тир %d" % [Data.warrior(unit.warrior).name, unit.tier], Color("ffd76a"), 22, 1.8)
		_play(_merge)
		group = Units.find_merge()


## Середина места в координатах поля, ячейки лежат под полем.
func place_position(index: int) -> Vector2:
	if index < GameState.pad_count():
		return Arena.pad(index)
	return arena.to_field(SquadBoard.cell_rect(index - GameState.pad_count()).get_center())


## Башни на поле приводятся к тому, что записано в местах.
func _sync() -> void:
	for i in GameState.pad_count():
		var unit: Dictionary = GameState.places[i] if i < GameState.places.size() else {}
		var tower: Tower = _towers.get(i)
		if tower != null and is_same(tower.unit, unit):
			continue
		if tower != null:
			tower.queue_free()
			_towers.erase(i)
		if not unit.is_empty():
			tower = Tower.new()
			tower.setup(unit, arena, self)
			tower.position = Arena.pad(i)
			arena.fighters.add_child(tower)
			_towers[i] = tower


func _reset() -> void:
	beat = 0
	for tower: Tower in _towers.values():
		tower.queue_free()
	_towers.clear()
	_sync()


func _set_beat(strength: float) -> void:
	beat = strength
	if strength > 0:
		for tower: Tower in _towers.values():
			tower.volley()
	if strength == 0:
		beat_speed = 0
		beat_damage = 0


func _play(player: AudioStreamPlayer) -> void:
	if arena.is_visible_in_tree():
		player.play()
