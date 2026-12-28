extends RefCounted
## Проверки слота. Запускает tests/tests.gd, check это его функция.


func run(tests: Node, check: Callable) -> void:
	print("Поле 3×3")
	_check_rules(check)
	_check_chances(check)
	await _check_machine(tests, check)


func _check_rules(check: Callable) -> void:
	var row := _read("bouncer bouncer bouncer cardsharp pyromancer cardsharp bartender trickster executioner")
	check.call(row.lines == [[0, 1, 2]] and row.leaders.is_empty(), "ряд это линия")
	var diagonal := _read("bouncer cardsharp pyromancer cardsharp bouncer cardsharp pyromancer cardsharp bouncer")
	check.call(diagonal.lines == [[0, 4, 8]], "диагональ это линия, даже если других символов больше")
	var two := _read("bouncer trickster cardsharp bouncer executioner cardsharp bouncer bartender cardsharp")
	check.call(two.lines.size() == 2, "два столбца дают две линии")
	var most := _read("bouncer trickster bouncer cardsharp bouncer cardsharp pyromancer bouncer executioner")
	check.call(most.lines.is_empty() and most.leaders == ["bouncer"], "без линии приходит тот, чьих символов больше")
	var tie := _read("bouncer cardsharp bouncer cardsharp trickster executioner pyromancer bartender boost")
	check.call(tie.leaders == ["bouncer", "cardsharp"] and tie.boosts == 0, "при равенстве есть из кого выбирать, один символ усиления не считается")
	var boosts := _read("boost boost boost cardsharp trickster cardsharp pyromancer bartender bouncer")
	check.call(boosts.lines.is_empty() and boosts.boosts == 1, "ряд усилений не линия героя, но даёт усиление")
	check.call(SlotRules.suspense_cells(_board("bouncer trickster boost cardsharp bouncer boost pyromancer boost boost")) == [0, 4], "диагональ из двух клеток создаёт напряжение")
	check.call(SlotRules.suspense_cells(_board("bouncer trickster trickster bouncer cardsharp boost bouncer pyromancer pyromancer")).is_empty(), "готовый столбец напряжения не создаёт")


func _check_chances(check: Callable) -> void:
	var lines := 0
	for i in 20000:
		if SlotRules.read(SlotRules.roll_board(Data.slot.symbols)).lines:
			lines += 1
	var share := lines / 20000.0
	check.call(share > 0.17 and share < 0.21, "линия в 19%% круток, как в дизайне (вышло %.1f%%)" % (share * 100))
	var worst := 0
	var dry := 0
	for i in 5000:
		dry = 0 if SlotRules.roll_rarity(Data.slot.frame, dry) == "epic" else dry + 1
		worst = maxi(worst, dry)
	check.call(worst == 9, "эпическая рамка не позже 10 крутки")


func _check_machine(tests: Node, check: Callable) -> void:
	var slot: Control = load("res://slot/slot.tscn").instantiate()
	tests.add_child(slot)
	var heroes: Array[Array] = []
	var remember := func(id: String, stars: int, rarity: String) -> void: heroes.append([id, stars, rarity])
	Events.hero_rolled.connect(remember)
	GameState.start_run(0)
	GameState.spins = 40
	var right := true
	var choices := 0
	while GameState.can_spin():
		heroes.clear()
		slot.spin_button.pressed.emit()
		if GameState.spins == 39:
			GameState.start_wave()
			check.call(GameState.phase == GameState.Phase.PREP, "пока барабаны крутятся, волну не начать")
		for frame in 600:
			if slot.state != slot.State.SPINNING:
				break
			await tests.get_tree().process_frame
		if slot.state == slot.State.CHOOSING:
			choices += 1
			right = right and heroes.is_empty() and GameState.slot_busy
			slot.cards.get_child(-1).pressed.emit()
			right = right and heroes[0][0] == slot.result.leaders[-1]
		var stars := 2 if slot.result.lines else 1
		right = right and heroes.size() == maxi(1, slot.result.lines.size())
		right = right and heroes.all(func(hero: Array) -> bool: return hero[1] == stars and hero[2] == slot.rarity)
		right = right and not GameState.slot_busy and _shown(slot) == slot.board
	check.call(right and choices > 0, "40 круток с анимацией: каждая дала героя, поле совпало с расчётом, выбор работает (%d раз)" % choices)

	GameState.start_run(0)
	heroes.clear()
	slot.start_spin()
	slot.start_spin()
	check.call(GameState.spins == 1, "двойной вызов тратит одну крутку")
	GameState.start_run(0)
	for frame in 200:
		await tests.get_tree().process_frame
	check.call(heroes.is_empty() and GameState.can_spin(), "новая карта посреди крутки ничего не выдаёт и не блокирует слот")
	Events.hero_rolled.disconnect(remember)
	slot.free()


func _shown(slot: Control) -> Array[String]:
	var board: Array[String] = []
	for row in 3:
		for reel: SlotReel in slot.machine.reels:
			board.append(reel._strip[row + 1])
	return board


func _board(text: String) -> Array[String]:
	var board: Array[String] = []
	board.assign(text.split(" "))
	return board


func _read(text: String) -> Dictionary:
	return SlotRules.read(_board(text))
