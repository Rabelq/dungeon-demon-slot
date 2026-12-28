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
	_test_atlas()
	_test_tar()
	_test_save()
	await _test_hideout()
	await _test_cheats()
	await _test_battle_spins()
	await _test_dice()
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
	check(is_equal_approx(Data.enemy_stats("orc", 3, 1).hp, 200 * 1.16 * 1.16 * 1.45), "враги растут по волнам и сложности")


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


func _test_atlas() -> void:
	print("Атлас")
	check(Atlas.maps().filter(func(map: Dictionary) -> bool: return Atlas.is_open(map.id)).size() == 1, "сначала открыта одна карта")
	var steps_ok := true
	for map: Dictionary in Atlas.maps():
		for id: String in map.opens:
			steps_ok = steps_ok and not Atlas.map(id).is_empty() and Atlas.map(id).tier - map.tier in [0.0, 1.0]
	check(steps_ok, "карта открывает только свой или следующий тир")
	Atlas.complete("back_door")
	check(not Atlas.is_open("bar"), "т2 закрыт, пока не пройдена соседняя т1")
	check(Atlas.complete("cellar") == (["wardrobe", "bar"] as Array[String]), "вторая т1 открывает свои т2")
	check(Atlas.complete("cellar").is_empty(), "повторная победа ничего нового не открывает")
	for i in Atlas.maps().size():
		for map: Dictionary in Atlas.maps():
			if Atlas.is_open(map.id):
				Atlas.complete(map.id)
	check(GameState.maps_done.size() == Atlas.maps().size(), "до каждой карты можно дойти")
	_reset_progress()


func _test_tar() -> void:
	print("Адский дёготь")
	GameState.tar = 5
	check(not Atlas.smear("back_door"), "карты ниже т4 мазать нельзя")
	check(not Atlas.smear("vip"), "закрытую карту мазать нельзя")
	GameState.maps_done.append("poker")
	var level := Data.map_level("vip")
	var clean: Dictionary = Data.waves.difficulties[level]
	for i in 3:
		Atlas.smear("vip")
	check(GameState.tar == 2 and Atlas.mods("vip").size() == 3, "три мазка дают три разных усиления")
	check(Data.waves.difficulties[level].name.ends_with("+3"), "усиления видны в названии")
	Atlas.smear("vip")
	check(GameState.tar == 1 and Atlas.mods("vip").size() == 3, "четвёртый мазок меняет набор")
	Atlas.wash("vip")
	check(Data.waves.difficulties[level] == clean, "смытая карта снова обычная")

	var before := Data.enemy_stats("orc", 1, level)
	for mod: Dictionary in Data.atlas.mods:
		GameState.map_mods["vip"] = [mod.id]
		Atlas.refresh_levels()
		var after := Data.enemy_stats("orc", 1, level)
		var harder: bool = after.hp > before.hp or after.damage > before.damage or after.speed > before.speed or after.attack_interval < before.attack_interval or mod.has("spins")
		var richer: bool = Data.waves.difficulties[level].gold > clean.gold or Atlas.tar_for_win("vip") > 2
		check(harder and richer, "%s: труднее и выгоднее" % mod.name)
	_reset_progress()


func _test_save() -> void:
	print("Сохранение")
	var path := "user://test_save.json"
	GameState.gold = 57
	GameState.upgrades.append("spin_1")
	GameState.maps_done.append("back_door")
	GameState.tar = 4
	GameState.map_mods["vip"] = ["hide", "vein"]
	SaveFile.write(path)
	_reset_progress()
	SaveFile.read(path)
	check(GameState.tar == 4 and Atlas.mods("vip").size() == 2, "дёготь и намазанные карты вернулись")
	check(GameState.gold == 57 and GameState.upgrades == (["spin_1"] as Array[String]) and Atlas.is_open("cellar"), "золото, улучшения и атлас вернулись")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string('{"gold": 5, "upgrades": ["старое"], "maps_done": ["нет такой"], "map_mods": {"нет такой": ["hide"], "vip": ["нет такого"]}}')
	file.close()
	_reset_progress()
	SaveFile.read(path)
	check(GameState.gold == 5 and GameState.upgrades.is_empty() and GameState.maps_done.is_empty() and Atlas.mods("vip").is_empty(), "то, чего в игре больше нет, пропускается")
	DirAccess.remove_absolute(path)
	SaveFile.read(path)
	_reset_progress()


func _test_hideout() -> void:
	print("Хайдаут")
	var main: Node = load("res://core/main.tscn").instantiate()
	add_child(main)
	var hideout: Hideout = main.hideout
	check(hideout.visible and not main.map_screen.visible, "игра начинается в хайдауте")
	for spot in hideout.spots:
		if spot == hideout.portal or spot == hideout.device:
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
	hideout.go_to(hideout.device)
	await _walk(hideout)
	check(hideout.atlas.visible and hideout.atlas.view.selected == "back_door", "мап-девайс открыл атлас на первой карте")
	var view := hideout.atlas.view
	await _click(view.global_position + HideoutRoom.point(Atlas.map("cellar").at))
	check(view.selected == "cellar" and hideout.atlas.open_button.disabled, "закрытую карту видно, но войти нельзя")
	await _click(view.global_position + HideoutRoom.point(Atlas.map("back_door").at))
	hideout.atlas.open_button.pressed.emit()
	hideout.go_to(hideout.portal)
	await _walk(hideout)
	check(GameState.phase == GameState.Phase.PREP and Data.map_id(GameState.difficulty) == "back_door", "портал ведёт на выбранную карту")
	check(main.map_screen.visible and not hideout.visible, "на карте хайдаут скрыт")
	check(GameState.spins == 3, "купленная крутка работает на карте")

	main.speed_button.button_pressed = true
	GameState.start_wave()
	await get_tree().physics_frame
	check(Engine.time_scale == 2.0, "на карте скорость ×2")
	GameState.enter_hideout()
	check(hideout.visible and Engine.time_scale == 1.0 and not hideout.portal.visible, "из боя можно уйти в хайдаут")
	main.speed_button.button_pressed = false

	main._new_run(Data.map_level("back_door"))
	for id: String in Data.heroes.heroes:
		for i in 2:
			Events.hero_rolled.emit(id, 4, "epic")
	await _play(main, false)
	check(GameState.victory and GameState.run_gold >= 100, "первая карта пройдена, не меньше 100 золота")
	GameState.enter_hideout()
	check(GameState.tar == 0, "на т1 дёготь не падает")
	hideout.go_to(hideout.device)
	await _walk(hideout)
	check(view.fresh.size() == 3 and view.fresh.all(func(id: String) -> bool: return Atlas.map(id).tier == 1), "после победы открылись три соседние карты т1")
	hideout.atlas.hide()

	GameState.maps_done.append("poker")
	GameState.map_mods["vip"] = ["stingy", "vein"]
	Atlas.refresh_levels()
	main._new_run(Data.map_level("back_door"))
	var usual := GameState.spins
	hideout.choose_map("vip")
	hideout.open(hideout.portal)
	check(GameState.spins == usual - 1, "«Жадный автомат» забирает крутку")
	main._new_run(Data.map_level("vip"))
	for id: String in Data.heroes.heroes:
		for i in 2:
			Events.hero_rolled.emit(id, 4, "epic")
	await _play(main, false)
	check(GameState.victory and GameState.tar == 4 and Atlas.mods("vip").is_empty(), "победа на намазанной т4: дёготь 2 + 2, карта чистая")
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
	press.call("Дёготь: +10")
	press.call("Атлас: Открыть т4")
	check(Atlas.smear("vip") and GameState.tar == 9, "твикер открывает т4 и выдаёт дёготь")
	press.call("Атлас: Закрыть всё")
	check(not Atlas.is_open("cellar"), "твикер закрывает атлас")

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


func _field(id: String) -> Array:
	return get_tree().get_nodes_in_group("heroes").filter(func(hero: Hero) -> bool: return hero.id == id)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _battle() -> Node:
	var main: Node = load("res://core/main.tscn").instantiate()
	add_child(main)
	main._new_run(0)
	return main


func _test_battle_spins() -> void:
	print("Крутка в бою")
	var main := _battle()
	var slot: Node = main.get_node("Map/Slot")
	GameState.spins = 0
	GameState.start_wave()
	main.get_node("Map/Monsters")._clear()
	for i in 4:
		check(GameState.spins == 0, "убийств %d, крутки ещё нет" % i)
		Events.enemy_died.emit("beetle", 0)
	check(GameState.spins == 1 and GameState.charge == 0 and GameState.charge_need() == 7, "4 убийства дали крутку, на следующую нужно 7")

	await _press(KEY_SPACE, 1)
	check(slot.state == slot.State.SPINNING and GameState.phase == GameState.Phase.BATTLE, "пробел крутит слот прямо в бою")
	await _press(KEY_SPACE, 1)
	check(slot.state != slot.State.SPINNING, "второй пробел останавливает барабаны")
	if slot.state == slot.State.CHOOSING:
		slot.choose(slot.result.leaders[0])
	await _frames(60)
	check(get_tree().get_nodes_in_group("heroes").size() == 1 + GameState.squad.size() and not GameState.squad.is_empty(), "выпавший герой уже на поле")

	# Равенство в бою: время на выбор кончается, герой приходит сам.
	main._new_run(0)
	Events.hero_rolled.emit("cardsharp", 1, "common")
	GameState.start_wave()
	main.get_node("Map/Monsters")._clear()
	slot.result = { "lines": [], "leaders": ["bouncer", "cardsharp"], "counts": { "bouncer": 2, "cardsharp": 2 }, "boosts": 0 }
	GameState.slot_busy = true
	slot._ask()
	await _frames(60 * 4)
	check(slot.state == slot.State.CHOOSING, "четыре секунды можно думать")
	await _frames(90)
	check(slot.state == slot.State.IDLE and Squad.copies(GameState.squad[0]) == 2, "время вышло, пришёл тот, кого в отряде больше")

	# Слияние в бою: раненые и павшие становятся одним целым бойцом, остальных оно не лечит.
	main._new_run(0)
	for id: String in ["bouncer", "bouncer", "trickster"]:
		Events.hero_rolled.emit(id, 1, "common")
	GameState.start_wave()
	main.get_node("Map/Monsters")._clear()
	_field("trickster")[0].hp = 30
	_field("bouncer")[0].take_damage(100000)
	await _frames(30)
	check(_field("bouncer").size() == 1 and GameState.squad[0].has("fallen"), "один Вышибала пал, это видно на карточке")
	Events.hero_rolled.emit("pyromancer", 1, "common")
	await _frames(60)
	check(_field("bouncer").size() == 1 and _field("pyromancer").size() == 1, "новичок упал, павший сам не встаёт")
	Events.hero_rolled.emit("bouncer", 1, "common")
	await _frames(60)
	var merged := _field("bouncer")
	check(merged.size() == 1 and merged[0].stars == 2 and merged[0].hp == merged[0].max_hp and not GameState.squad.any(func(unit: Dictionary) -> bool: return unit.has("fallen")), "слияние с павшим вернуло одного целого Вышибалу с двумя звёздами")
	check(_field("trickster")[0].hp == 30, "остальные дерутся с тем же здоровьем")

	# Падение бьёт и расталкивает врагов.
	var enemy := Monster.create("orc")
	enemy.setup("orc", Fighter.Team.ENEMIES, Data.enemy_stats("orc", 1, 0), main.get_node("Map/Arena"))
	enemy.position = merged[0].position + Vector2(40, 0)
	main.get_node("Map/Arena").fighters.add_child(enemy)
	var before := enemy.position.x
	merged[0].land(Data.heroes.drop)
	check(enemy.hp < enemy.max_hp and enemy.position.x > before, "падение ранит и отталкивает врага")

	# Волна кончилась, пока герой летит.
	Events.hero_rolled.emit("executioner", 1, "common")
	enemy.take_damage(100000)
	Events.wave_cleared.emit(1)
	await _frames(90)
	check(GameState.phase == GameState.Phase.PREP and _field("executioner").size() == 1, "волна кончилась в полёте, герой на месте и не двоится")
	main.free()
	_reset_progress()


func _test_dice() -> void:
	print("Бросок костей")
	var main := _battle()
	var dice: DiceThrow = main.get_node("%Dice")
	check(not dice.throw_at(Vector2(400, 200)), "до боя бросать нельзя")
	GameState.start_wave()
	main.get_node("Map/Monsters")._clear()
	var add := func(at: Vector2) -> Fighter:
		var enemy := Monster.create("ogre")
		enemy.setup("ogre", Fighter.Team.ENEMIES, Data.enemy_stats("ogre", 1, 0), main.get_node("Map/Arena"))
		enemy.position = at
		main.get_node("Map/Arena").fighters.add_child(enemy)
		return enemy
	var crowd: Array[Fighter] = [add.call(Vector2(600, 200)), add.call(Vector2(640, 240)), add.call(Vector2(600, 260))]
	var far: Fighter = add.call(Vector2(800, 420))
	await _press(KEY_Q, 1)
	check(dice.pips.size() == 2 and dice.cooldown > 0, "Q бросает кости")
	await _frames(40)
	var damage := dice.damage_of(dice.pips[0] + dice.pips[1])
	check(crowd.all(func(enemy: Fighter) -> bool: return is_equal_approx(enemy.max_hp - enemy.hp, damage)) and far.hp == far.max_hp, "выпало %s, толпа получила по %d, дальний цел" % [dice.pips, damage])
	check(dice.damage_of(12) == 6 * dice.damage_of(2), "двенадцать бьёт в шесть раз сильнее двойки")
	var right := true
	var doubles := 0
	for i in 60:
		dice.cooldown = 0
		dice._flying = false
		dice.throw_at(Vector2(100, 60))
		dice._hit()
		var double := dice.pips[0] == dice.pips[1]
		doubles += int(double)
		right = right and dice.can_throw() == double
	check(right and doubles > 0, "дубль (%d из 60) даёт бросить сразу, иначе перезарядка" % doubles)
	dice.cooldown = 0
	await _click(Vector2(392 + 800, 72 + 400))
	check(dice._flying and dice._to.distance_to(Vector2(800, 400)) < 1, "нажатие на поле бросает туда")
	main.free()
	_reset_progress()


func _walk(hideout: Hideout) -> void:
	for i in 600:
		if hideout.has_window() or not hideout.visible:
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
	check(GameState.charged_spins > 5 and GameState.spins == 2 + 9 + GameState.charged_spins, "круток за карту: 2 на старте, 9 за волны и %d за убийства" % GameState.charged_spins)

	main._new_run(Data.map_level("back_door"))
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
	GameState.maps_done.clear()
	GameState.tar = 0
	GameState.map_mods.clear()
	Atlas.refresh_levels()
