extends Node
## Автопроверки. Запуск: godot --headless --fixed-fps 60 res://tests/tests.tscn

const WAVE_TIME_LIMIT := 60 * 180  ## Кадров на волну, три минуты игрового времени.

var _failures := 0


func _ready() -> void:
	seed(20261228)
	_test_numbers()
	_test_slot_rules()
	await load("res://slot/slot_checks.gd").new().run(self, check)
	_reset_progress()
	await _test_test_scenes()
	await _test_hideout()
	await _test_cheats()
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
	var sizes: Array = Data.waves.waves.map(func(wave: Dictionary) -> int:
		return wave.enemies.reduce(func(sum: int, group: Array) -> int: return sum + int(group[1]), 0))
	check(range(1, sizes.size()).all(func(i: int) -> bool: return sizes[i] > sizes[i - 1]), "в каждой волне врагов больше, чем в прошлой: %s" % [sizes])
	check(gold == 100, "победа на первой сложности даёт 100 золота")
	for symbol: String in Data.slot.symbols:
		check(symbol == "boost" or Data.heroes.heroes.has(symbol), "символ %s есть среди героев" % symbol)
	check(is_equal_approx(Data.hero_stats("bouncer", 2, "epic").hp, 260 * 2.4 * 2), "звезда и редкость умножают здоровье")
	check(is_equal_approx(Data.enemy_stats("croupier", 10, 0).hp, 5600), "у Крупье 5600 здоровья на 10 волне")
	check(is_equal_approx(Data.enemy_stats("orc", 3, 1).hp, 200 * 1.13 * 1.13 * 1.45), "враги растут по волнам и сложности")


func _test_slot_rules() -> void:
	print("Крутки и магазин")
	GameState.start_run(0)
	check(GameState.spins == 2, "на старте 2 крутки")
	for i in 2:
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
	check(GameState.spins == 4, "две лишние крутки работают")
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
			check(GameState.spins == 1, path + ": крутка работает")
		else:
			GameState.start_wave()
			await _wait_for_wave()
			check(GameState.phase != GameState.Phase.BATTLE, path + ": бой доходит до конца")
		scene.free()
	_reset_progress()


func _test_hideout() -> void:
	print("Хайдаут")
	var main: Node = load("res://core/main.tscn").instantiate()
	add_child(main)
	var hideout: Hideout = main.hideout
	check(hideout.visible and not main.map_screen.visible, "игра начинается в хайдауте")
	for spot in hideout.spots:
		if spot == hideout.portal:
			continue
		hideout.go_to(spot)
		await _walk(hideout)
		check(hideout.window.visible and hideout.get_node("%WindowTitle").text == spot.info.title, "герой дошёл, открылось окно: " + spot.info.title)
		hideout.window.hide()

	await _click(hideout.spots[1].position + Vector2(0, -20))
	await _walk(hideout)
	check(hideout.window.visible and hideout.get_node("%WindowTitle").text == "Механик", "клик мышью ведёт к Механику")
	await _click(Vector2(20, 20))
	check(not hideout.window.visible, "клик мимо закрывает окно")

	# Из любой точки дорога не проходит сквозь предметы.
	var clear := true
	for i in 300:
		var at := Vector2(randf_range(0, 1280), randf_range(0, 720))
		hideout.hero.walk_to(at)
		while hideout.hero.is_walking():
			hideout.hero._process(1.0 / 60)
			clear = clear and _near_walkable(hideout.room, hideout.hero.position)
	check(clear, "герой обходит препятствия")

	await _press(KEY_D, 400)
	check(hideout.room.is_walkable(hideout.hero.position) and hideout.hero.position.x > 1150, "WASD доводит до стены и не дальше")

	GameState.gold = 100
	Events.state_changed.emit()
	hideout.open(hideout.spots[1])
	hideout.get_node("%Shop")._buttons["spin_1"].pressed.emit()
	check(GameState.gold == 20 and "spin_1" in GameState.upgrades, "у Механика куплено улучшение за 80")
	hideout.window.hide()

	check(not hideout.portal.visible, "до выбора карты портала нет")
	hideout.choose_map(1)
	hideout.go_to(hideout.portal)
	await _walk(hideout)
	check(GameState.phase == GameState.Phase.PREP and GameState.difficulty == 1, "портал ведёт на выбранную карту")
	check(main.map_screen.visible and not hideout.visible, "на карте хайдаут скрыт")
	check(GameState.spins == 3, "купленная крутка работает на карте")

	main.speed_button.button_pressed = true
	GameState.start_wave()
	await get_tree().physics_frame
	check(Engine.time_scale == 2.0, "на карте скорость ×2")
	GameState.enter_hideout()
	check(hideout.visible and Engine.time_scale == 1.0 and not hideout.portal.visible, "из боя можно уйти в хайдаут")
	main.speed_button.button_pressed = false
	main.free()
	_reset_progress()


## Настоящий слот и отряд вместе, твикер, итог.
func _test_cheats() -> void:
	print("Твикер и слияние на карте")
	var main: Node = load("res://core/main.tscn").instantiate()
	add_child(main)
	var cheats: Cheats = main.get_children().filter(func(node: Node) -> bool: return node is Cheats)[0]
	await _press(KEY_T, 1)
	check(cheats.panel.visible, "клавиша T открывает твикер")
	var press := func(name: String) -> void:
		if not cheats.buttons[name].disabled:
			cheats.buttons[name].pressed.emit()
	press.call("Золото: +1000")
	check(GameState.gold == 1000, "выдано 1000 золота")
	press.call("Крутки: +5")
	check(GameState.spins != 5, "в хайдауте крутки не выдаются")
	press.call("Улучшения: Все")
	check(GameState.upgrades.size() == Data.slot.upgrades.size(), "выданы все улучшения")
	press.call("Улучшения: Снять все")

	main._new_run(0)
	press.call("Крутки: +20")
	check(GameState.spins == 22, "выдано 20 круток")
	var slot: Node = main.get_node("Map/Slot")
	var merged := false
	var right := true
	while GameState.can_spin():
		var before := GameState.squad.size()
		slot.spin()
		merged = merged or GameState.squad.size() < before
		for unit in GameState.squad:
			right = right and (Squad.copies(unit) < 3 or not Squad.can_merge(unit))
	check(merged and right, "22 крутки настоящего слота: тройки сливаются, на столе их не остаётся")

	main._new_run(0)
	press.call("Герой: ×3")
	check(GameState.squad.size() == 1 and GameState.squad[0].stars == 2, "три выданных героя слились в одного с двумя звёздами")
	press.call("Усиление: Щит")
	check(GameState.boost_stock == (["shield"] as Array[String]), "усиление в запасе")
	cheats.wave.select(9)
	press.call("Волна: Перейти")
	check(GameState.wave == 10, "переход на 10 волну")
	GameState.start_wave()
	press.call("Волна: Победить волну")
	await _wait_for_wave()
	check(GameState.victory, "«Победить волну» добивает и босса, и тех, кто ещё не вышел")
	check(main.get_node("%ResultText").text.contains("Механика"), "в итоге видно, сколько осталось до улучшения")
	main.free()
	_reset_progress()


func _walk(hideout: Hideout) -> void:
	for i in 600:
		if hideout.window.visible or not hideout.visible:
			return
		await get_tree().process_frame


func _click(at: Vector2) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = at
		event.global_position = at
		get_viewport().push_input(event, true)
		await get_tree().process_frame


func _press(key: Key, frames: int) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = true
	Input.parse_input_event(event)
	for i in frames:
		await get_tree().process_frame
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	await get_tree().process_frame


## Между соседними клетками дорога может чуть срезать угол, это не считается.
func _near_walkable(room: HideoutRoom, at: Vector2) -> bool:
	for shift: Vector2 in [Vector2.ZERO, Vector2(8, 0), Vector2(-8, 0), Vector2(0, 8), Vector2(0, -8)]:
		if room.is_walkable(at + shift):
			return true
	return false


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
	check(GameState.run_gold >= 100, "за победу начислено не меньше 100 золота, Шулер мог добавить")
	check(GameState.spins == 20, "за карту выдано 20 круток")

	main._new_run(1)
	await _play(main, false)
	check(GameState.phase == GameState.Phase.RESULT and not GameState.victory, "без круток карта проиграна")
	check(GameState.run_gold > 0, "после поражения часть золота осталась")
	GameState.enter_hideout()
	main._new_run(0)
	await get_tree().process_frame
	check(GameState.wave == 1 and GameState.squad.is_empty() and not main.hideout.visible, "новая карта начинается с чистого листа")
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
			main.get_node("Map/Slot").spin()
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
