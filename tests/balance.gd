extends Node
## Прогон баланса: бот проходит карту много раз настоящим слотом, башнями и монстрами.
## godot --headless --fixed-fps 60 res://tests/balance.tscn -- runs=10 difficulty=0 seed=1 bought=0 hold=0
## career=1: бот копит золото и после каждой карты покупает улучшения, первая победа кончает прогон.
## Подменить числа: hp (здоровье всех), growth (рост за волну), boss (здоровье босса), coins (монеты с врагов).

## bought=N: первые N уровней, bought=-1 все сразу.
var _args := { "runs": 10, "difficulty": 0, "seed": 1, "bought": 0, "career": 0, "hold": 0 }


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		var pair := arg.split("=")
		_args[pair[0]] = pair[1].to_float()
	for enemy: Dictionary in Data.enemies.values():
		enemy.hp *= _args.get("hp", 1.0)
		enemy.coins *= _args.get("coins", 1.0)
	Data.enemies.croupier.hp *= _args.get("boss", 1.0)
	Data.waves.growth_per_wave.hp = _args.get("growth", Data.waves.growth_per_wave.hp)
	seed(int(_args.seed))
	for i in (Data.upgrades.size() if _args.bought < 0 else int(_args.bought)):
		GameState.upgrades.append(Data.upgrades[i].id)
	var main: Node = load("res://core/main.tscn").instantiate()
	add_child(main)
	main.hide()  # Без рисования прогон быстрее.
	var bot := Bot.new()
	add_child(bot)
	bot.setup(main)
	bot.holds = _args.hold > 0
	var wins := 0
	var gold := 0
	for run in int(_args.runs):
		var hp: Array[int] = []
		var watch := func(_wave: int) -> void: hp.append(GameState.hero_hp)
		Events.wave_ended.connect(watch)
		await bot.play_map(int(_args.difficulty))
		Events.wave_ended.disconnect(watch)
		wins += int(GameState.victory)
		gold += GameState.run_gold
		var end := "победа" if GameState.victory else "волна %d" % GameState.wave
		if _args.career:
			for upgrade: Dictionary in Data.slot.upgrades:
				GameState.buy_upgrade(upgrade.id)  # По уровню каждого за проход, пока хватает золота.
		print("ИТОГ карта %d: %s, золота %d, здоровье по волнам %s, круток %d, улучшений %d" % [run + 1, end, GameState.run_gold, hp, GameState.spins_made, GameState.upgrades.size()])
		if _args.career and GameState.victory:
			break
	print("ИТОГ побед %d из %d, золота %.0f, круток %.0f, сплавов %.0f" % [wins, _args.runs, gold / float(_args.runs), bot.spins / float(_args.runs), bot.fusions / float(_args.runs)])
	get_tree().quit()
