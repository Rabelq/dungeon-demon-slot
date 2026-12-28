extends Node
## Автопроверки. Запуск: godot --headless --fixed-fps 60 res://tests/tests.tscn

const WAVE_TIME_LIMIT := 60 * 180  ## Кадров на волну, три минуты игрового времени.

var _failures := 0


func _ready() -> void:
	seed(20261228)
	_test_numbers()
	_test_slot_rules()
	await _test_test_scenes()
	await _test_full_runs()
	print("Итог: ошибок нет" if _failures == 0 else "Итог: ошибок %d" % _failures)
	get_tree().quit(mini(_failures, 1))


func check(ok: bool, what: String) -> void:
	print(("  ok      " if ok else "  ОШИБКА  ") + what)
	if not ok:
		_failures += 1


func _test_numbers() -> void:
	print("Файлы с числами")
	check(Data.heroes.heroes.size() == 6, "шесть героев")
	check(GameState.last_wave() == 10, "десять волн")
	var gold := 0
	var known := true
	for wave: Dictionary in Data.waves.waves:
		gold += int(wave.gold)
		for group: Array in wave.enemies:
			known = known and Data.enemies.has(group[0])
	check(known, "все враги из волн описаны")
	check(gold == 100, "победа на первой сложности даёт 100 золота")
	for symbol: String in Data.slot.symbols:
		check(symbol == "boost" or Data.heroes.heroes.has(symbol), "символ %s есть среди героев" % symbol)
	check(is_equal_approx(Data.hero_stats("bouncer", 2, "epic").hp, 260 * 2.4 * 2), "звезда и редкость умножают здоровье")
	check(is_equal_approx(Data.enemy_stats("croupier", 10, 0).hp, 5600), "у Крупье 5600 здоровья на 10 волне")
	check(is_equal_approx(Data.enemy_stats("orc", 3, 1).hp, 200 * 1.13 * 1.13 * 1.45), "враги растут по волнам и сложности")


func _test_slot_rules() -> void:
	print("Крутки и магазин")
	GameState.start_run(0)
	check(GameState.spins == 6, "на старте 6 круток")
	for i in 6:
		GameState.use_spin()
	check(not GameState.use_spin(), "без круток крутить нельзя")
	check(not GameState.buy_upgrade("spin_1"), "без золота купить нельзя")
	GameState.gold = 1000
	var prices: Array[int] = []
	for upgrade: Dictionary in Data.slot.upgrades:
		prices.append(GameState.upgrade_price())
		check(GameState.buy_upgrade(upgrade.id), "куплено: " + upgrade.name)
	check(prices == ([80, 92, 106, 122, 140] as Array[int]), "цены 80, 92, 106, 122, 140")
	check(not GameState.buy_upgrade("spin_1"), "дважды купить нельзя")
	GameState.start_run(0)
	check(GameState.spins == 8, "две лишние крутки работают")
	var symbols := GameState.slot_symbols()
	check(symbols.cardsharp == 3 and symbols.bartender == 0, "Бармен заменён Картёжником")
	check(symbols.executioner == 2 and symbols.trickster == 0, "Шулер заменён Палачом")
	check(GameState.frame_weights().epic == 13, "рамка улучшена")
	_reset_progress()


func _test_test_scenes() -> void:
	print("Тестовые сцены")
	for path in ["res://slot/slot_test.tscn", "res://monsters/monsters_test.tscn", "res://squad/squad_test.tscn"]:
		var scene: Node = load(path).instantiate()
		add_child(scene)
		if scene.has_node("Slot"):
			scene.get_node("Slot").spin()
			check(GameState.spins == 5, path + ": крутка работает")
		else:
			GameState.start_wave()
			await _wait_for_wave()
			check(GameState.phase != GameState.Phase.BATTLE, path + ": бой доходит до конца")
		scene.free()
	_reset_progress()


func _test_full_runs() -> void:
	print("Карта целиком")
	var main: Node = load("res://core/main.tscn").instantiate()
	add_child(main)
	for difficulty in 2:
		main._new_run(difficulty)
		await _play(main, true)
		print("  сложность %d: победа %s, волна %d, золото %d" % [difficulty + 1, GameState.victory, GameState.wave, GameState.run_gold])
		check(GameState.phase == GameState.Phase.RESULT, "карта с крутками доходит до итога")
		check(GameState.squad.size() <= 8, "в отряде не больше восьми")
		check(main.result_screen.visible, "виден итог")

	# Заведомо сильный отряд, чтобы победа не зависела от везения.
	main._new_run(0)
	for id: String in Data.heroes.heroes:
		Events.hero_rolled.emit(id, 4, "epic")
	await _play(main, false)
	check(GameState.victory and GameState.wave == 10, "сильный отряд проходит все 10 волн")
	check(GameState.run_gold == 100, "за победу начислено 100 золота")
	check(GameState.spins == 15, "за карту выдано 15 круток")

	main._new_run(1)
	await _play(main, false)
	check(GameState.phase == GameState.Phase.RESULT and not GameState.victory, "без круток карта проиграна")
	check(GameState.run_gold > 0, "после поражения часть золота осталась")
	main._show_shop()
	main._new_run(0)
	await get_tree().process_frame
	check(GameState.wave == 1 and GameState.squad.is_empty() and not main.shop_screen.visible, "новая карта начинается с чистого листа")
	check(get_tree().get_nodes_in_group("heroes").size() == 1, "на поле один главный герой")

	GameState.start_wave()
	for i in 30:
		await get_tree().physics_frame
	main._new_run(0)
	check(get_tree().get_nodes_in_group("enemies").is_empty(), "«Начать заново» посреди боя убирает врагов")
	main.free()


func _play(main: Node, with_spins: bool) -> void:
	while GameState.phase == GameState.Phase.PREP:
		while with_spins and GameState.can_spin():
			main.get_node("Slot").spin()
		GameState.start_wave()
		await _wait_for_wave()
		if GameState.phase == GameState.Phase.BATTLE:
			return


func _wait_for_wave() -> void:
	for i in WAVE_TIME_LIMIT:
		if GameState.phase != GameState.Phase.BATTLE:
			return
		await get_tree().physics_frame


func _reset_progress() -> void:
	GameState.gold = 0
	GameState.upgrades.clear()
