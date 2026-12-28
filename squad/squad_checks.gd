extends Node
## Автопроверки отряда. Запуск: godot --headless --fixed-fps 60 res://squad/squad_checks.tscn

const DUMMY := {
	"name": "Манекен", "shape": "hexagon", "color": "#8d8177",
	"hp": 1000.0, "damage": 0.0, "attack_interval": 1.0, "range": 1.0, "speed": 0.0,
}

var _failures := 0
var _bench: Control
var _arena: Arena


func _ready() -> void:
	seed(20261228)
	_bench = load("res://squad/squad_test.tscn").instantiate()
	add_child(_bench)
	_arena = _bench.arena
	_test_merge()
	_test_full_squad()
	await _test_boosts()
	_test_skills()
	_test_guard()
	await _test_main_hero()
	await _test_waves()
	print("Итог: ошибок нет" if _failures == 0 else "Итог: ошибок %d" % _failures)
	get_tree().quit(mini(_failures, 1))


func check(ok: bool, what: String) -> void:
	print(("  ok      " if ok else "  ОШИБКА  ") + what)
	if not ok:
		_failures += 1


func _roll(id: String, count := 1, stars := 1, rarity := "common") -> void:
	for i in count:
		Events.hero_rolled.emit(id, stars, rarity)


func _heroes(id: String) -> Array:
	return get_tree().get_nodes_in_group("heroes").filter(func(hero: Hero) -> bool: return hero.id == id)


func _test_merge() -> void:
	print("Слияние")
	GameState.start_run(0)
	_roll("bouncer", 2)
	check(GameState.squad.size() == 2, "два одинаковых не сливаются")
	_roll("cardsharp")
	_roll("bouncer", 1, 1, "epic")
	check(GameState.squad.size() == 2 and GameState.squad[0].stars == 2, "три Вышибалы с одной звездой стали одним с двумя")
	check(GameState.squad[0].rarity == "epic", "редкость взята лучшая из трёх")
	check(_heroes("bouncer").size() == 1 and _heroes("bouncer")[0].stars == 2, "на поле тоже один Вышибала с двумя звёздами")
	_roll("bouncer", 6)
	check(GameState.squad[0].stars == 3 and GameState.squad.size() == 2, "три с двумя звёздами сразу стали одним с тремя")
	GameState.start_run(0)
	_roll("trickster", 3, 4)
	check(GameState.squad.size() == 3, "четыре звезды больше не сливаются")
	GameState.start_run(0)
	_roll("bartender", 2)
	for i in 2:
		Events.boost_rolled.emit("attack")
		Squad.give_boost(0, i)
	_roll("bartender")
	check(GameState.squad[0].boosts == ["attack", "attack"], "усиления после слияния не пропадают")


func _test_full_squad() -> void:
	print("Полный отряд")
	GameState.start_run(0)
	for id: String in ["bouncer", "cardsharp", "pyromancer"]:
		_roll(id, 2)
	_roll("executioner")
	_roll("bartender", 1, 2)
	check(GameState.squad.size() == 8, "восемь мест заняты")
	_roll("cardsharp")
	check(GameState.squad.size() == 7 and GameState.squad.any(func(unit: Dictionary) -> bool: return unit.id == "cardsharp" and unit.stars == 2), "в полном отряде девятый герой сначала сливается")
	_roll("trickster", 1, 2)
	_roll("cardsharp", 1, 3)
	check(GameState.squad.size() == 8 and not GameState.squad.any(func(unit: Dictionary) -> bool: return unit.id == "executioner"), "лишним уходит слабый герой без пары")


func _test_boosts() -> void:
	print("Усиления")
	GameState.start_run(0)
	_roll("bouncer")
	_roll("cardsharp")
	for id: String in ["shield", "attack", "vampirism", "attack"]:
		Events.boost_rolled.emit(id)
	check(GameState.boost_stock.size() == 3, "в запасе не больше трёх")
	var panel: Control = _bench.get_node("SquadPanel")
	await _click(panel, panel.boost_rect(0).get_center())
	await _click(panel, panel.card_rect(0).get_center())
	check(GameState.squad[0].boosts == ["shield"] and GameState.boost_stock.size() == 2, "щит отдан Вышибале нажатиями мыши")
	await _click(panel, panel.card_rect(1).get_center())
	check(GameState.squad[1].boosts.is_empty(), "без выбранного усиления нажатие на героя ничего не даёт")
	Squad.give_boost(0, 1)
	Squad.give_boost(0, 1)
	_bench.real_waves = false
	GameState.start_wave()
	check(not Squad.give_boost(0, 0), "во время боя усиления не раздаются")
	var tank: Hero = _heroes("bouncer")[0]
	tank.take_damage(100)
	check(is_equal_approx(tank.shield, 30) and tank.hp == tank.max_hp, "щит в половину здоровья берёт урон на себя")
	tank.take_damage(50)
	check(is_equal_approx(tank.hp, 240), "остаток урона проходит в здоровье")
	var shooter: Hero = _heroes("cardsharp")[0]
	check(is_equal_approx(shooter.damage, 24), "ярость даёт +50% атаки")
	shooter.hp = 10
	shooter._act(_dummy(Vector2(8, 3)))
	check(is_equal_approx(shooter.hp, 16), "вампиризм лечит на четверть урона")
	GameState.start_run(0)


func _click(panel: Control, at: Vector2) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = panel.global_position + at
		event.global_position = event.position
		get_viewport().push_input(event, true)
		await get_tree().process_frame


func _dummy(cell: Vector2, changes := {}) -> Fighter:
	var dummy := Fighter.new()
	dummy.setup("dummy", Fighter.Team.ENEMIES, DUMMY.merged(changes, true), _arena)
	dummy.position = _arena.cell_position(cell)
	_arena.fighters.add_child(dummy)
	return dummy


func _test_skills() -> void:
	print("Умения")
	GameState.start_run(0)
	for id: String in Data.heroes.heroes:
		_roll(id)
	GameState.phase = GameState.Phase.BATTLE
	var near := _dummy(Vector2(7, 1))
	var crowd := [_dummy(Vector2(7, 4)), _dummy(Vector2(8, 4)), _dummy(Vector2(7.5, 5))]

	var mage: Hero = _heroes("pyromancer")[0]
	mage.position = _arena.cell_position(Vector2(4, 3))
	var target := mage._choose_target()
	check(target in crowd, "Пиромант целится в толпу")
	mage._act(target)
	check(crowd.all(func(enemy: Fighter) -> bool: return enemy.hp == 988) and near.hp == 1000, "огонь задевает всю толпу и не задевает дальнего")

	var shooter: Hero = _heroes("cardsharp")[0]
	shooter.position = _arena.cell_position(Vector2(4, 1))
	check(shooter._choose_target() == near, "Картёжник берёт ближнего")
	crowd[0].position = _arena.cell_position(Vector2(5, 1))
	check(shooter._choose_target() == near, "Картёжник не бросает начатую цель")

	var killer: Hero = _heroes("executioner")[0]
	killer.position = _arena.cell_position(Vector2(6, 1))
	killer._act(near)
	check(near.hp == 966, "Палач бьёт здорового обычным ударом")
	near.hp = 400
	killer._act(near)
	check(near.hp == 332, "Палач бьёт раненого вдвое сильнее")
	var boss := _dummy(Vector2(10, 5), { "boss": true })
	killer._act(boss)
	check(boss.hp == 932, "Палач бьёт босса вдвое сильнее")

	var healer: Hero = _heroes("bartender")[0]
	check(healer._choose_target() == null, "Бармен ждёт, пока все целы")
	shooter.hp = 70
	mage.hp = 20
	target = healer._choose_target()
	check(target == mage, "Бармен выбирает самого раненого")
	healer._act(target)
	check(mage.hp == 34, "Бармен лечит на 14")

	var gold := GameState.run_gold
	var victim := _dummy(Vector2(9, 1), { "hp": 5.0 })
	victim.died.connect(func(_fighter: Fighter) -> void: Events.enemy_died.emit("dummy", 0))
	_heroes("trickster")[0]._act(victim)
	check(GameState.run_gold == gold + 1, "Шулер получил золото за добитого")
	victim = _dummy(Vector2(9, 1), { "hp": 5.0 })
	victim.died.connect(func(_fighter: Fighter) -> void: Events.enemy_died.emit("dummy", 0))
	shooter._act(victim)
	check(GameState.run_gold == gold + 1, "за чужое убийство Шулер золота не получает")
	GameState.start_run(0)


func _test_guard() -> void:
	print("Прикрытие Вышибалы")
	GameState.start_run(0)
	_roll("bouncer")
	_roll("cardsharp")
	var tank: Hero = _heroes("bouncer")[0]
	var shooter: Hero = _heroes("cardsharp")[0]
	shooter.position = tank.position + Vector2(-60, 0)
	shooter.take_damage(50)
	check(is_equal_approx(shooter.hp, 50) and is_equal_approx(tank.hp, 240), "сосед получает 60% урона, Вышибала 40%")
	shooter.position = tank.position + Vector2(-240, 0)
	shooter.take_damage(10)
	check(is_equal_approx(shooter.hp, 40), "далёкого Вышибала не прикрывает")


## Max: главный герой не должен рваться в бой первым.
func _test_main_hero() -> void:
	print("Главный герой")
	for squad: Array in [["bouncer", "cardsharp"], ["cardsharp", "pyromancer"], ["bartender"], []]:
		GameState.start_run(0)
		for id: String in squad:
			_roll(id)
		_bench.real_waves = true
		GameState.start_wave()
		var main: Hero = _heroes("main_hero")[0]
		var post := main.position
		var first := false
		var farthest := 0.0
		for i in 60 * 180:
			if GameState.phase != GameState.Phase.BATTLE:
				break
			await get_tree().physics_frame
			if not is_instance_valid(main) or not main.is_alive():
				continue
			var others := get_tree().get_nodes_in_group("heroes").filter(func(hero: Hero) -> bool: return hero.id != "main_hero")
			var untouched := get_tree().get_nodes_in_group("heroes").all(func(hero: Hero) -> bool: return hero.hp == hero.max_hp)
			farthest = maxf(farthest, main.position.distance_to(post) / Arena.CELL)
			if untouched and not others.is_empty():
				var main_x := main.position.x
				first = first or others.all(func(hero: Hero) -> bool: return hero.position.x < main_x)
		var who := ", ".join(squad) if squad else "один"
		check(not first and farthest <= 5, "не обгоняет отряд и далеко не уходит: %s (отошёл на %.1f клетки)" % [who, farthest])
		check(GameState.phase != GameState.Phase.BATTLE, "бой не зависает: " + who)


## Полные волны без повадок монстров: бой всегда заканчивается, видна примерная сила отряда.
func _test_waves() -> void:
	print("Полные волны, случайные герои")
	_bench.real_waves = true
	var runs := 6
	for difficulty in 2:
		var wins := 0
		var reached := 0
		for run in runs:
			GameState.start_run(difficulty)
			while GameState.phase == GameState.Phase.PREP:
				_spin_all()
				GameState.start_wave()
				for i in 60 * 180:
					if GameState.phase != GameState.Phase.BATTLE:
						break
					await get_tree().physics_frame
				if GameState.phase == GameState.Phase.BATTLE:
					check(false, "волна %d зависла" % GameState.wave)
					return
			wins += int(GameState.victory)
			reached += GameState.wave
		print("  сложность %d: побед %d из %d, в среднем до волны %.1f" % [difficulty + 1, wins, runs, float(reached) / runs])
	check(true, "ни один бой не завис")


## Как у настоящего слота: набор символов и рамка, линии по шансу.
func _spin_all() -> void:
	while GameState.use_spin():
		var symbols: Array[String] = []
		for symbol: String in GameState.slot_symbols():
			for i in int(GameState.slot_symbols()[symbol]):
				symbols.append(symbol)
		var symbol: String = symbols.pick_random()
		if symbol == "boost":
			Events.boost_rolled.emit(Data.boosts.boosts.keys().pick_random())
			symbol = "cardsharp"
		# На поле 3×3 линия выпадает примерно в одной крутке из пяти.
		var stars := int(Data.slot.line_stars) if randf() < 0.2 else 1
		var roll := randf() * 100
		var rarity := "epic" if roll < 10 else ("rare" if roll < 30 else "common")
		_roll(symbol, 1, stars, rarity)
	var best := 0
	for i in GameState.squad.size():
		if GameState.squad[i].stars > GameState.squad[best].stars:
			best = i
	while Squad.give_boost(0, best):
		pass
