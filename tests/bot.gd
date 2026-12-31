class_name Bot
extends Node
## Играет как обычный человек: крутит, пока хватает монет, ставит, сплавляет, продаёт худших.
## Нужен прогону баланса и автопроверке целых карт.

const FIELD := 11  ## Столько воинов бот держит на поле, потом начинает сплавлять.
const PAUSE := 0.7  ## Секунд между действиями в бою.
## Что умеет воин по толпе, грубо. Только для решений бота.
const CROWD := { "archer": 1.0, "blade": 2.0, "tank": 2.4, "mage": 2.2, "trickster": 1.1 }

var main: Node
var slot: Node
var squad: Squad
var holds := false  ## Закреплять воина, если он уже есть.
var spins := 0
var fusions := 0

var _wait := 0.0
var _pads: Array = []  ## Места по убыванию того, сколько тропинки рядом с ними.


func setup(new_main: Node) -> void:
	main = new_main
	slot = main.get_node("Map/Slot")
	squad = main.get_node("Map/Squad")
	var length := Arena.path().get_baked_length()
	var worth := {}
	for i in GameState.pad_count():
		worth[i] = 0
		for along in range(0, int(length), 20):
			worth[i] += int(Arena.path().sample_baked(along).distance_to(Arena.pad(i)) < 1.8 * Arena.CELL)
	_pads = worth.keys()
	_pads.sort_custom(func(a: int, b: int) -> bool: return worth[a] > worth[b])
	_pads = _pads.slice(0, FIELD)


func play_map(difficulty: int) -> void:
	main._new_run(difficulty)
	while GameState.phase == GameState.Phase.PREP:
		while act():
			pass
		GameState.start_wave()
		while GameState.phase == GameState.Phase.BATTLE:
			_wait -= get_physics_process_delta_time()
			if _wait <= 0:
				_wait = PAUSE
				act()
			await get_tree().physics_frame


## Одно действие. false, если делать нечего.
func act() -> bool:
	return _place() or _fuse() or _spin() or _sell()


static func score(unit: Dictionary) -> float:
	var stats := Units.stats(unit)
	var traits: Dictionary = stats.traits
	var power: float = stats.damage / stats.interval * CROWD[unit.warrior]
	power *= 1 + traits.crit * 2 + traits.burn * 1.5 + traits.poison * 9 + traits.slow + traits.weak + traits.splash * 0.5 + traits.chain * 0.35 + traits.quake * 0.15 + traits.charge * 0.25 + traits.push * 0.01
	return power * (0.6 + stats.range * 0.12)


func _place() -> bool:
	var pads := GameState.pad_count()
	for i in range(pads, GameState.places.size()):
		if GameState.places[i].is_empty():
			continue
		for pad: int in _pads:
			if GameState.places[pad].is_empty():
				squad.move(i, pad)
				return true
		for pad: int in _pads:
			if score(GameState.places[pad]) * 1.1 < score(GameState.places[i]):
				squad.move(pad, i) if not Units.can_fuse(GameState.places[pad], GameState.places[i]) else squad.fuse(i, pad)
				return true
	return false


## Поле занято: сплавить пару, которая даёт самый сильный сплав.
func _fuse() -> bool:
	if _pads.any(func(i: int) -> bool: return GameState.places[i].is_empty()):
		return false
	var best := []
	var best_gain := 0.0
	for a in GameState.places.size():
		for b in a:
			if Units.can_fuse(GameState.places[a], GameState.places[b]):
				var gain := score(Units.fused(GameState.places[a], GameState.places[b])) - maxf(score(GameState.places[a]), score(GameState.places[b]))
				if gain > best_gain:
					best = [a, b]
					best_gain = gain
	if best.is_empty():
		return false
	fusions += 1
	squad.fuse(best[0], best[1])
	return true


func _spin() -> bool:
	if holds and GameState.spins_made > 0:
		var have := GameState.places.filter(func(unit: Dictionary) -> bool: return not unit.is_empty() and unit.warrior == slot.result[0] and not Units.is_alloy(unit.substance)).size()
		if (slot.held == 0) != (have == 1):
			slot.hold(0)
	if not GameState.can_spin(slot.held >= 0):
		return false
	spins += 1
	slot.spin()
	return true


## Ячейки полны: продать самого слабого из них.
func _sell() -> bool:
	if GameState.has_free_cell():
		return false
	var worst := GameState.pad_count()
	for i in range(worst, GameState.places.size()):
		if score(GameState.places[i]) < score(GameState.places[worst]):
			worst = i
	squad.sell(worst)
	return true
