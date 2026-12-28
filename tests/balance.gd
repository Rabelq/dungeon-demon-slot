extends Node
## Прогон баланса: бот проходит карту много раз настоящим слотом, отрядом и монстрами.
## godot --headless --fixed-fps 60 res://tests/balance.tscn -- runs=20 difficulty=0 seed=1 bought=0
## career=1: бот копит золото и после каждой карты покупает улучшения, первая победа кончает прогон.
## Любое число из слота можно подменить: start_spins=2 spins_per_wave=2,
## а ещё charge_first, charge_growth (крутки за убийства), hp_growth, damage_growth (рост врагов), dice (урон костей)

const BOT_SPIN_DELAY := 2.5  ## Секунд на нажатие и вращение барабанов.
const BOT_THROW_DELAY := 1.0

var _args := { "runs": 20, "difficulty": 0, "seed": 1, "bought": 0, "career": 0 }
var _merges := 0
var _charged := 0  ## Круток за убийства.
var _throws := 0
var _throw_pause := 0.0
var _spin_pause := 0.0
var _merge_waves: Array[int] = []


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		var pair := arg.split("=")
		_args[pair[0]] = pair[1].to_float()
	for key: String in _args:
		if Data.slot.has(key):
			Data.slot[key] = _args[key]
	for path: Array in [["charge_first", Data.slot.charge, "first"], ["charge_growth", Data.slot.charge, "growth"],
			["hp_growth", Data.waves.growth_per_wave, "hp"], ["damage_growth", Data.waves.growth_per_wave, "damage"],
			["dice", Data.heroes.main_hero.dice, "damage_per_pip"]]:
		if _args.has(path[0]):
			path[1][path[2]] = _args[path[0]]
	seed(int(_args.seed))
	for i in int(_args.bought):
		GameState.upgrades.append(Data.slot.upgrades[i].id)
	var main: Node = load("res://core/main.tscn").instantiate()
	add_child(main)
	var slot: Node = main.get_node("Map/Slot")
	var wins := 0
	var ends := {}
	var gold := 0
	for run in int(_args.runs):
		main._new_run(int(_args.difficulty))
		var before := _merges
		while GameState.phase == GameState.Phase.PREP:
			while GameState.can_spin():
				_spin(slot, before)
			_give_boosts()
			GameState.start_wave()
			while GameState.phase == GameState.Phase.BATTLE:
				_fight(slot, main.get_node("%Dice"), before)
				await get_tree().physics_frame
		_charged += GameState.charged_spins
		wins += int(GameState.victory)
		gold += GameState.run_gold
		var end := "победа" if GameState.victory else str(GameState.wave)
		ends[end] = ends.get(end, 0) + 1
		print("карта %d: %s" % [run + 1, end])
		if _args.career:
			for upgrade: Dictionary in Data.slot.upgrades:
				GameState.buy_upgrade(upgrade.id)
			print("ИТОГ карта %d: %s, золота %d, улучшений %d" % [run + 1, end, GameState.run_gold, GameState.upgrades.size()])
			if GameState.victory:
				break
	var with_merge := _merge_waves.size()
	var first := 0.0
	for wave in _merge_waves:
		first += wave
	print("ИТОГ побед %d из %d, концы %s, золота %.0f, карт со слиянием %d, первое слияние в среднем перед волной %.1f, слияний %d, круток за убийства %.1f, бросков %.1f" % [
		wins, _args.runs, ends, gold / float(_args.runs), with_merge, first / maxi(with_merge, 1), _merges,
		_charged / float(_args.runs), _throws / float(_args.runs)])
	get_tree().quit()


func _spin(slot: Node, before: int) -> void:
	var units := GameState.squad.size()
	var full := units == int(Data.heroes.squad_limit)
	slot.spin()
	var came := maxi(1, slot.result.lines.size())
	if GameState.squad.size() < units + came and not full:
		_merges += 1
		if _merges == before + 1:
			_merge_waves.append(GameState.wave)


## В бою бот крутит и бросает кости в толпу, но не мгновенно, а как человек.
func _fight(slot: Node, dice: DiceThrow, before: int) -> void:
	var delta := get_physics_process_delta_time()
	_spin_pause = _spin_pause - delta if GameState.can_spin() else BOT_SPIN_DELAY
	if _spin_pause <= 0:
		_spin_pause = BOT_SPIN_DELAY
		_spin(slot, before)
	_throw_pause = _throw_pause - delta if dice.can_throw() else BOT_THROW_DELAY
	if _throw_pause <= 0 and get_tree().get_nodes_in_group("enemies").size() >= 3 or _throw_pause <= -5:
		_throws += 1
		dice.throw_at_crowd()


## Как обычный игрок: усиление самому звёздному бойцу.
func _give_boosts() -> void:
	var best := 0
	for i in GameState.squad.size():
		if GameState.squad[i].stars > GameState.squad[best].stars:
			best = i
	while Squad.give_boost(0, best):
		pass
