extends Node
## Автопроверки. Запуск: godot --headless --fixed-fps 60 res://tests/tests.tscn
## Одну часть можно запустить отдельно: -- only=td (части: rules, td, hideout, run)

const WAVE_TIME_LIMIT := 60 * 240  ## Кадров на волну.

var _failures := 0


func _ready() -> void:
	seed(20261230)
	var only := ""
	for arg in OS.get_cmdline_user_args():
		only = arg.trim_prefix("only=")
	if only in ["", "rules"]:
		_test_numbers()
		_test_alchemy()
		_test_coins()
		_test_atlas()
		_test_tar()
		_test_save()
		_test_crafting()
		_test_craft_windows()
	if only in ["", "td"]:
		await _test_board()
		await _test_slot()
		await _test_marks()
		await _test_beat()
		await _test_cheats()
	if only in ["", "hideout"]:
		await _test_hideout()
	if only in ["", "run"]:
		await _test_full_run()
	print("Итог: ошибок нет" if _failures == 0 else "Итог: ошибок %d" % _failures)
	get_tree().quit(mini(_failures, 1))


func check(ok: bool, what: String) -> void:
	print(("  ok      " if ok else "  ОШИБКА  ") + what)
	if not ok:
		_failures += 1


func _test_numbers() -> void:
	print("Файлы с числами")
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
	var growth: float = Data.waves.growth_per_wave.hp
	check(is_equal_approx(Data.enemy_stats("orc", 3, 1).hp, Data.enemies.orc.hp * growth * growth * 1.45), "враги растут по волнам и сложности")
	check(Data.slot.warriors.keys() == Data.heroes.warriors.keys() and Data.slot.elements.keys() == Data.elements.elements.keys() and Data.slot.boosts.keys() == Data.elements.boosts.keys(), "на барабанах всё, что описано")
	var free := true
	for i in GameState.pad_count():
		free = free and Arena.path().get_closest_point(Arena.pad(i)).distance_to(Arena.pad(i)) > Arena.LANE / 2 + Tower.RADIUS
	check(free, "места для башен не на тропинке")
	var covered := true
	for along in range(100, int(Arena.path().get_baked_length()), 100):
		var here := Arena.path().sample_baked(along)
		covered = covered and Arena.pads().any(func(at: Vector2) -> bool: return at.distance_to(here) < 130)
	check(covered and GameState.pad_count() > 40, "мест %d, они есть вдоль всей тропинки" % GameState.pad_count())


func _test_alchemy() -> void:
	print("Алхимия")
	var ids: Array = Data.elements.substances.keys()
	var made := {}
	for element: String in Data.elements.elements:
		for boost: String in Data.elements.boosts:
			made[Units.substance_of(element, boost)] = true
	check(made.size() == 16, "4 стихии и 4 бафа дают 16 разных веществ")
	var names := {}
	var whole := true
	for a: String in ids:
		for b: String in ids:
			var id := Units.alloy_of(a, b)
			whole = whole and Data.elements.alloys.has(id) and id == Units.alloy_of(b, a)
			if whole:
				names[Units.info(id).name] = true
	check(whole and names.size() == 136 and Data.elements.alloys.size() == 136, "любые два вещества дают сплав, всего 136 с разными именами")
	var known := true
	for list: Dictionary in [Data.elements.substances, Data.elements.alloys]:
		for item: Dictionary in list.values():
			for trait_id: String in item.get("traits", {}):
				known = known and Data.elements.traits.has(trait_id)
	check(known, "все свойства известны игре")

	var plasma := Units.create("archer", "fire", "lightning")
	var steam := Units.create("archer", "fire", "ice")
	check(Units.stats(steam).damage < Units.stats(plasma).damage and Units.is_weak(steam.substance), "огонь со льдом слабее огня с молнией")
	check(Units.can_fuse(plasma, steam) and not Units.can_fuse(plasma, Units.create("mage", "fire", "lightning")), "сплавляются только одинаковые воины")
	var alloy := Units.fused(plasma, steam)
	check(not Units.can_fuse(alloy, plasma) and alloy.worth == 2, "третьего шага нет")
	var stone := Units.fused(steam, Units.create("archer", "earth", "lightning"))
	check(Units.is_special(stone.substance) and Units.stats(stone).damage > Units.stats(steam).damage * 3, "два слабых вещества дают редкий сильный сплав: " + Units.info(stone.substance).name)
	var up := Units.merged([plasma, plasma.duplicate(), plasma.duplicate()])
	check(up.tier == 2 and up.substance == "plasma" and Units.stats(up).damage > Units.stats(plasma).damage * 3, "тройка сильнее трёх по отдельности, вещество сохранилось")


func _test_coins() -> void:
	print("Монеты и магазин")
	GameState.start_run(0)
	var price := GameState.spin_price()
	var spins := 0
	while GameState.use_spin():
		spins += 1
	check(spins == int(Data.slot.start_spins), "на старте монет на %d крутки" % spins)
	check(GameState.spin_price() > price, "каждая крутка дороже прошлой")
	check(GameState.spin_price(true) > GameState.spin_price(), "с закреплённым барабаном дороже")
	GameState.gold = 1000
	var prices: Array[int] = []
	for upgrade: Dictionary in Data.slot.upgrades:
		prices.append(GameState.upgrade_price())
		check(GameState.buy_upgrade(upgrade.id), "куплено: " + upgrade.name)
	check(prices == ([80, 92, 106, 122, 140] as Array[int]), "цены 80, 92, 106, 122, 140")
	check(not GameState.buy_upgrade("spin_1"), "дважды купить нельзя")
	var weak := 0
	for i in 4000:
		weak += int(Units.is_weak(SlotRules.unit(SlotRules.roll([], -1)).substance))
	check(weak > 200 and weak < 550, "«Чистые колбы»: слабых %d из 4000, без них было бы около 750" % weak)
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
		var harder: bool = after.hp > before.hp or after.bite > before.bite or after.speed > before.speed or mod.has("spins")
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


func _put_items(items: Array) -> Array:
	var places := []
	for i in items.size():
		Items.put(["stash", i], Items.create(items[i][0], items[i][1]))
		places.append(["stash", i])
	return places


func _test_crafting() -> void:
	print("Крафт и рецепты")
	GameState.phase = GameState.Phase.HIDEOUT
	_reset_progress()
	var whole := true
	var seen := {}
	for one: Dictionary in Crafting.recipes():
		whole = whole and Items.is_named(one.id) and one.parts.size() == int(Data.recipes.slots)
		var parts := []
		for part: Array in one.parts:
			whole = whole and Data.items.items.has(part[0]) and Data.items.rarities.has(part[1])
			parts.append(Items.create(part[0], part[1]))
			whole = whole and parts[-1].rarity == part[1]
		whole = whole and Crafting.recipe_for(parts).id == one.id and Crafting.merged_rarity(parts) == ""
		seen[one.id] = true
	var named := Items.named_bases("legendary") + Items.named_bases("demonic")
	check(whole and named.all(func(id: String) -> bool: return seen.has(id)), "у каждой легендарной и демонической вещи есть свой рецепт")

	var made := Crafting.craft(_put_items([["oak_sticks", "common"], ["oak_sticks", "common"], ["oak_sticks", "common"]]))
	check(made.result == Crafting.Result.MERGED and made.item.base == "oak_sticks" and made.item.rarity == "rare" and made.item.buffs.size() == 1, "три обычные вещи сливаются в редкую")
	check(Items.at(["stash", 0]) == made.item and Items.at(["stash", 1]).is_empty() and Items.at(["stash", 2]).is_empty(), "новая вещь в стеше, старых нет")
	made = Crafting.craft(_put_items([["oak_sticks", "rare"], ["bone_sticks", "rare"], ["iron_mallets", "rare"]]))
	check(made.item.rarity == "epic" and Items.slot(made.item) == "sticks" and made.item.buffs.size() == 2, "три редкие дают эпическую того же слота")

	made = Crafting.craft(_put_items([["goat_mask", "epic"], ["oak_sticks", "epic"], ["skin_drums", "epic"]]))
	check(made.result == Crafting.Result.MADE and made.item.base == "root_sticks" and made.learned and Crafting.is_known("root_sticks"), "угаданный рецепт даёт вещь и изучается")
	made = Crafting.craft(_put_items([["oak_sticks", "epic"], ["skin_drums", "epic"], ["goat_mask", "epic"]]))
	check(made.result == Crafting.Result.MADE and not made.learned and GameState.recipes.size() == 1, "второй раз тот же рецепт просто работает")
	made = Crafting.craft(_put_items([["oak_sticks", "epic"], ["oak_sticks", "epic"], ["goat_mask", "epic"]]))
	check(made.result == Crafting.Result.BURNED and range(3).all(func(i: int) -> bool: return Items.at(["stash", i]).is_empty()), "без рецепта вещи сгорают")
	var places := _put_items([["oak_sticks", "epic"], ["oak_sticks", "rare"], ["oak_sticks", "rare"]])
	check(not Crafting.can_craft(places.slice(0, 2)) and not Crafting.can_craft([places[0], places[0], places[1]]) and not Crafting.can_craft([places[0], places[1], ["stash", 9]]), "нужны три разные вещи")

	GameState.gold = Crafting.enchant_price()
	var before: Dictionary = Items.at(places[0]).duplicate(true)
	check(not Crafting.enchant(places[1]) and GameState.gold == Crafting.enchant_price(), "редкую вещь не перезачаровать")
	check(Crafting.enchant(places[0]) and GameState.gold == 0 and Items.at(places[0]).buffs != before.buffs and Items.at(places[0]).buffs.size() == 2 and Items.at(places[0]).base == before.base, "у эпической меняются оба бафа за золото")
	check(not Crafting.enchant(places[0]), "без золота не перезачаровать")

	var path := "user://test_recipes.json"
	SaveFile.write(path)
	_reset_progress()
	SaveFile.read(path)
	check(GameState.recipes == (["root_sticks"] as Array[String]), "изученные рецепты сохраняются")
	DirAccess.remove_absolute(path)
	_reset_progress()

	var chances: Dictionary = Data.recipes.drops.duplicate()
	Data.recipes.drops.demonic = 0.0
	Data.recipes.drops.legendary = 1.0
	var drops := RecipeDrops.new()
	add_child(drops)
	GameState.phase = GameState.Phase.BATTLE
	for i in 5:
		Events.enemy_died.emit("orc", 0, 0)
	check(GameState.recipes.size() == 3 and drops.note.visible, "рецепты падают с врагов, одинаковые не повторяются")
	check(chances.demonic < chances.legendary and chances.legendary <= 0.001, "шанс рецепта очень маленький")
	drops.free()
	Data.recipes.drops = chances
	GameState.phase = GameState.Phase.HIDEOUT
	_reset_progress()


func _test_craft_windows() -> void:
	print("Окна крафтера и рецептов")
	GameState.gold = 100
	_put_items([["oak_sticks", "epic"], ["skin_drums", "epic"], ["goat_mask", "epic"], ["oak_sticks", "epic"]])
	var window: CrafterWindow = load("res://crafting/crafter_window.tscn").instantiate()
	add_child(window)
	window.open()
	window.cells[0].pressed.emit()
	check(window.forge == [["stash", 0]] and window.craft_button.disabled and not window.enchant_button.disabled, "одну эпическую можно только перезачаровать")
	window.enchant_button.pressed.emit()
	check(GameState.gold == 100 - Crafting.enchant_price(), "кнопка перезачаровала")
	for i in [1, 2, 3]:
		window.cells[i].pressed.emit()
	check(window.forge.size() == 3, "в горн входит три вещи")
	window.craft_button.pressed.emit()
	check(not Items.at(["stash", 2]).is_empty() and window.outcome.text.contains("сгорят"), "крафт вслепую сначала переспрашивает")
	window.craft_button.pressed.emit()
	check(Items.at(["stash", 0]).get("base", "") == "root_sticks" and Items.at(["stash", 1]).is_empty(), "со второго нажатия вещь готова")
	var book: RecipesWindow = load("res://crafting/recipes_window.tscn").instantiate()
	add_child(book)
	book.open()
	check(book.cards.get_child_count() == Crafting.recipes().size() and book._progress.text.contains("1 из"), "в книге видно изученные и неизученные рецепты")
	window.free()
	book.free()
	var main: Node = load("res://core/main.tscn").instantiate()
	add_child(main)
	for spot: HideoutSpot in main.hideout.spots:
		if spot.id in ["crafter", "recipes"]:
			main.hideout.open(spot)
			check(main.hideout.find_children("*", "ColorRect", true, false).any(func(shown: Control) -> bool: return shown is CraftFrame and shown.visible), "в хайдауте открывается окно: " + spot.info.title)
			main.hideout.close_windows()
	main.free()
	_reset_progress()


func _battle() -> Node:
	var main: Node = load("res://core/main.tscn").instantiate()
	add_child(main)
	main._new_run(0)
	return main


func _place_screen(place: int) -> Vector2:
	var pads := GameState.pad_count()
	var arena: Arena = get_tree().root.find_child("Arena", true, false)
	return Vector2(392, 72) + (arena.to_view(Arena.pad(place)) if place < pads else SquadBoard.cell_rect(place - pads).get_center())


func _test_board() -> void:
	print("Ячейки и поле")
	var main := _battle()
	var pads := GameState.pad_count()
	var squad: Squad = main.get_node("Map/Squad")
	Events.unit_rolled.emit("archer", "fire", "lightning")
	check(GameState.places[pads].get("warrior", "") == "archer", "воин упал в первую ячейку")
	await _drag(_place_screen(pads), _place_screen(0))
	check(GameState.places[0].get("warrior", "") == "archer" and get_tree().get_nodes_in_group("towers").size() == 1, "перетащили на поле, башня стоит")
	Events.unit_rolled.emit("tank", "earth", "ice")
	await _click(_place_screen(pads))
	await _click(_place_screen(0))
	check(GameState.places[0].warrior == "tank" and GameState.places[pads].warrior == "archer", "двумя нажатиями воины поменялись местами")

	Events.unit_rolled.emit("archer", "water", "poison")
	await _drag(_place_screen(pads), _place_screen(pads + 1))
	check(GameState.places[pads].is_empty() and GameState.places[pads + 1].substance == "plasma+acid", "лучник на лучника: сплав " + Units.info("plasma+acid").name)

	for i in 3:
		Events.unit_rolled.emit("mage", "air", "ice")
		if i == 0:
			squad.move(pads, 3)
	check(GameState.places[3].get("tier", 0) == 2 and GameState.places.filter(func(unit: Dictionary) -> bool: return unit.get("warrior", "") == "mage").size() == 1, "три одинаковых слились на поле в тир 2")

	# Все трое уже стоят на поле, бафы разные.
	for i in 3:
		Events.unit_rolled.emit("trickster", "water", ["lightning", "ice", "poison"][i])
		if not GameState.places[pads].is_empty():
			squad.move(pads, 10 + i)
	check(GameState.places[10].get("tier", 0) == 2 and GameState.places[11].is_empty() and GameState.places[12].is_empty(), "три Шулера воды с разными бафами слились прямо на поле")
	squad.sell(10)

	# Во время волны стоящих на поле не трогают, новых ставить можно.
	Events.unit_rolled.emit("blade", "fire", "dark")
	Events.unit_rolled.emit("tank", "fire", "dark")
	GameState.start_wave()
	await _drag(_place_screen(3), _place_screen(8))
	check(GameState.places[3].get("warrior", "") == "mage" and GameState.places[8].is_empty(), "во время волны с места на место не переставить")
	await _drag(_place_screen(pads), _place_screen(3))
	check(GameState.places[3].warrior == "mage", "и заменить стоящего нельзя")
	squad.sell(3)
	check(not GameState.places[3].is_empty(), "и продать стоящего нельзя")
	var newcomer: String = GameState.places[pads].warrior
	await _drag(_place_screen(pads), _place_screen(8))
	check(GameState.places[8].get("warrior", "") == newcomer, "новый воин из ячейки на пустое место встаёт")
	GameState.phase = GameState.Phase.PREP
	main.get_node("Map/Monsters")._clear()
	await _drag(_place_screen(8), _place_screen(9))
	check(GameState.places[9].get("warrior", "") == newcomer, "после волны переставлять снова можно")

	var coins := GameState.coins
	await _drag(_place_screen(3), Vector2(392, 72) + SquadBoard.SELL.get_center())
	check(GameState.places[3].is_empty() and GameState.coins == coins + 15, "мага из трёх продали за 15 монет")

	for i in 30:
		if GameState.has_free_cell():
			Events.unit_rolled.emit("blade", Data.elements.elements.keys()[i % 4], Data.elements.boosts.keys()[i / 4 % 4])
	GameState.coins = 1000
	check(not GameState.can_spin(), "ячейки полны, крутить нельзя")
	squad.sell(pads + 2)
	check(GameState.can_spin(), "продали одного, снова можно")
	var arena: Arena = squad.arena
	arena.zoom_by(2.0, Vector2(100, 100))
	var seen := arena.to_field(Vector2(400, 200))
	await _drag(Vector2(392 + 400, 72 + 200), Vector2(392 + 340, 72 + 160))
	check(arena.to_field(Vector2(400, 200)).distance_to(seen) > 30, "поле приближается и сдвигается мышью")
	arena.show_all()
	check(arena.to_view(Arena.size()).distance_to(Arena.VIEW) < 5, "вся карта помещается в окно")
	main.free()
	_reset_progress()


func _test_slot() -> void:
	print("Автомат")
	var main := _battle()
	var slot: Node = main.get_node("Map/Slot")
	GameState.coins = 1000
	GameState.start_wave()
	await _press(KEY_SPACE, 1)
	check(slot.spinning, "пробел крутит слот прямо в бою")
	await _press(KEY_SPACE, 1)
	check(not slot.spinning and GameState.places.any(func(unit: Dictionary) -> bool: return not unit.is_empty()), "второй пробел останавливает, воин в ячейке")
	slot.hold(0)
	var warrior: String = slot.result[0]
	var before := GameState.coins
	var price := GameState.spin_price(true)
	var kept := true
	for i in 6:
		slot.spin()
		kept = kept and slot.result[0] == warrior
	check(kept and GameState.coins < before - price * 5, "закреплённый барабан не меняется, крутка дороже")
	slot.hold(0)
	slot.start_spin()
	GameState.enter_hideout()
	await _frames(120)
	check(not slot.spinning and not GameState.slot_busy, "уход в хайдаут обрывает крутку")
	main.free()
	_reset_progress()


func _enemy(main: Node, id: String, progress: float) -> Monster:
	main.get_node("Map/Monsters")._spawn({ "id": id })
	var enemy: Monster = get_tree().get_nodes_in_group("enemies").back()
	enemy.progress = progress
	enemy._place()
	return enemy


func _hit(enemy: Monster, id: String, damage := 1.0) -> void:
	enemy.take_hit(damage, Units.traits(id))


func _test_marks() -> void:
	print("Следы веществ и повадки врагов")
	var main := _battle()
	GameState.start_wave()
	main.get_node("Map/Monsters")._clear()
	var ogres: Array[Monster] = []
	for i in 6:
		ogres.append(_enemy(main, "ogre", 200))
	_hit(ogres[0], "hellfire", 50)
	for i in 5:
		_hit(ogres[1], "acid", 10)
	_hit(ogres[2], "glacier")
	for i in 3:
		_hit(ogres[3], "frost")
	var start := ogres[4].hp
	_hit(ogres[4], "storm", 10)
	var first := start - ogres[4].hp
	_hit(ogres[4], "storm", 10)
	check(start - ogres[4].hp > first * 2, "заряд копится: вторая молния больнее")
	check(ogres[1].weak_left > 0 and ogres[1].poison > 0, "кислота травит и разъедает")
	check(ogres[3].stun_left > 0, "третий удар мерзлоты оглушает")
	var burning := ogres[0].hp
	await _frames(60)
	check(ogres[0].hp < burning, "огонь жжёт и после удара")
	check(ogres[2].progress < ogres[5].progress and ogres[3].progress < ogres[5].progress, "лёд и оглушение задерживают")
	var at := ogres[5].progress
	_hit(ogres[5], "gas+abyss")
	check(ogres[5].progress < at, "Адский гейзер отбрасывает назад")

	var health := GameState.hero_hp
	var orc := _enemy(main, "orc", Arena.path().get_baked_length() - 2)
	await _frames(10)
	check(GameState.hero_hp == health - 10 and (not is_instance_valid(orc) or not orc.is_alive()), "орк дошёл до героя: минус 10 здоровья")

	Events.unit_rolled.emit("archer", "air", "lightning")
	main.get_node("Map/Squad").move(GameState.pad_count(), 0)
	var tower: Tower = get_tree().get_nodes_in_group("towers")[0]
	var spider := _enemy(main, "spider", Arena.path().get_closest_offset(Arena.pad(0)))
	spider._special = 0
	await _frames(2)
	check(tower.disabled > 0, "паук опутал башню")
	var boss := _enemy(main, "croupier", 100)
	boss._special = 0
	tower.disabled = 0
	spider.take_damage(100000)
	await _frames(100)
	check(tower.disabled > 0, "ставка Крупье выключила башню")
	main.free()
	_reset_progress()


## Сколько раз башня ударит за 5 секунд.
func _count_hits(main: Node) -> float:
	var ogre := _enemy(main, "ogre", Arena.path().get_closest_offset(Arena.pad(0)))
	ogre.max_hp = 1e9
	ogre.hp = 1e9
	ogre.stats.speed = 0.0
	await _frames(300)
	var lost := 1e9 - ogre.hp
	ogre.take_damage(1e12)
	return lost


func _test_beat() -> void:
	print("Баф под бит")
	var main := _battle()
	var squad: Squad = main.get_node("Map/Squad")
	var drummer: Drummer = squad.hero.drummer
	check(drummer.clock.is_running() and squad.beat == 0, "музыка играет с начала карты")
	drummer.start(drummer.chart.phase_start("buff") - 1)
	await _frames(40)
	check(squad.beat == 0.6, "«тудун» барабанщика усиливает башни")
	await _frames(int(drummer.chart.to_seconds(9) * 60))
	check(squad.beat == 0, "бит стих, баф пропал")
	drummer.start(drummer.chart.phase_start("buff") + 1)
	await _frames(5)
	GameState.enter_hideout()
	check(not drummer.clock.is_running() and squad.beat == 0, "в хайдауте музыки и бафа нет")
	main._new_run(0)
	drummer.stop()  # Дальше баф включает сам тест.
	GameState.start_wave()
	main.get_node("Map/Monsters")._clear()
	_enemy(main, "ogre", 0).stats.speed = 0.0  # Чтобы волна не кончилась.
	Events.unit_rolled.emit("archer", "earth", "lightning")
	main.get_node("Map/Squad").move(GameState.pad_count(), 0)
	await _frames(60)
	var usual := await _count_hits(main)
	Events.beat_dropped.emit({ "damage": 0.5 })
	Events.beat_buff_started.emit(0.6, 3.0)
	var loud := await _count_hits(main)
	Events.beat_buff_ended.emit()
	var after := await _count_hits(main)
	check(loud > usual * 2.0 and absf(after - usual) < usual * 0.25, "бит с добавкой урона: урон за 5 секунд %d, %d, потом снова %d" % [usual, loud, after])
	var orc := _enemy(main, "orc", 1500)
	Events.beat_dropped.emit({ "enemy_slow": 1.0, "enemy_slow_time": 1.0 })
	var at := orc.progress
	await _frames(50)
	check(orc.progress == at, "корни от вещи героя держат врагов")
	main.free()
	_reset_progress()


func _test_cheats() -> void:
	print("Твикер")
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
	press.call("Улучшения: Все")
	check(GameState.upgrades.size() == Data.slot.upgrades.size(), "выданы все улучшения")
	press.call("Улучшения: Снять все")
	press.call("Дёготь: +10")
	press.call("Атлас: Открыть т4")
	check(Atlas.smear("vip") and GameState.tar == 9, "твикер открывает т4 и выдаёт дёготь")
	press.call("Атлас: Закрыть всё")
	main._new_run(0)
	var coins := GameState.coins
	press.call("Монеты: +100")
	check(GameState.coins == coins + 100, "выдано 100 монет")
	press.call("Воин: ×3")
	check(GameState.places.any(func(unit: Dictionary) -> bool: return unit.get("tier", 0) == 2), "три выданных воина слились")
	press.call("Баф героя: Тудун на 3 секунды")
	check(main.get_node("Map/Squad").beat > 0, "баф героя включается")
	cheats.wave.select(9)
	press.call("Волна: Перейти")
	GameState.start_wave()
	press.call("Волна: Победить волну")
	await _wait_for_wave()
	check(GameState.victory, "«Победить волну» добивает и босса, и тех, кто ещё не вышел")
	check(main.get_node("%ResultText").text.contains("Механика"), "в итоге видно, сколько осталось до улучшения")
	main.free()
	_reset_progress()


## Заведомо сильный отряд, чтобы победа не зависела от везения.
func _give_strong(main: Node) -> void:
	for pad in range(20, 32):
		GameState.places[pad] = { "warrior": ["archer", "mage", "blade"][pad % 3], "substance": "hellfire+storm", "tier": 4, "worth": 1 }
	main.get_node("Map/Squad")._sync()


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
		# У места бывает своё окно (ключ window), тогда общее закрыто.
		var own: Control = hideout._panels.get(spot.id)
		var opened: bool = own.visible if own != null else hideout.window.visible and hideout.get_node("%WindowTitle").text == spot.info.title
		check(opened, "герой дошёл, открылось окно: " + spot.info.title)
		hideout.close_windows()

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
	check(GameState.coins == 10 + 10 + 11 + 12 + 12, "купленная крутка работает на карте: монет %d" % GameState.coins)

	main.speed_button.button_pressed = true
	GameState.start_wave()
	await get_tree().physics_frame
	check(Engine.time_scale == 2.0, "на карте скорость ×2")
	GameState.enter_hideout()
	check(hideout.visible and Engine.time_scale == 1.0 and not hideout.portal.visible, "из боя можно уйти в хайдаут")
	main.speed_button.button_pressed = false

	main._new_run(Data.map_level("back_door"))
	_give_strong(main)
	await _play()
	check(GameState.victory and GameState.run_gold == 100, "первая карта пройдена, ровно 100 золота")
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
	var usual := GameState.coins
	hideout.choose_map("vip")
	hideout.open(hideout.portal)
	check(GameState.coins < usual, "«Жадный автомат» забирает крутку")
	main._new_run(Data.map_level("vip"))
	_give_strong(main)
	await _play()
	check(GameState.victory and GameState.tar == 4 and Atlas.mods("vip").is_empty(), "победа на намазанной т4: дёготь 2 + 2, карта чистая")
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


func _drag(from: Vector2, to: Vector2) -> void:
	for step in 6:
		if step in [0, 5]:
			var press := InputEventMouseButton.new()
			press.button_index = MOUSE_BUTTON_LEFT
			press.pressed = step == 0
			press.position = from if step == 0 else to
			press.global_position = press.position
			get_viewport().push_input(press, true)
		else:
			var move := InputEventMouseMotion.new()
			move.position = from.lerp(to, step / 4.0)
			move.global_position = move.position
			move.relative = (to - from) / 4
			move.button_mask = MOUSE_BUTTON_MASK_LEFT
			get_viewport().push_input(move, true)
		await get_tree().process_frame


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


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


func _test_full_run() -> void:
	print("Карта целиком")
	var main: Node = load("res://core/main.tscn").instantiate()
	add_child(main)
	main._new_run(0)
	await _play()
	check(GameState.phase == GameState.Phase.RESULT and not GameState.victory and main.result_screen.visible, "без башен карта проиграна на волне %d, виден итог" % GameState.wave)

	var bot := Bot.new()
	add_child(bot)
	bot.setup(main)
	await bot.play_map(1)
	print("  бот на второй сложности: волна %d, круток %d, сплавов %d" % [GameState.wave, bot.spins, bot.fusions])
	check(GameState.phase == GameState.Phase.RESULT and bot.spins > 8, "карта с крутками доходит до итога")
	check(GameState.run_gold > 0, "после карты золото осталось")
	GameState.enter_hideout()
	main._new_run(0)
	await get_tree().process_frame
	check(GameState.wave == 1 and get_tree().get_nodes_in_group("towers").is_empty() and GameState.hero_hp == 100, "новая карта начинается с чистого листа")
	GameState.start_wave()
	await _frames(30)
	main._new_run(0)
	check(get_tree().get_nodes_in_group("enemies").is_empty(), "«Начать заново» посреди боя убирает врагов")
	main.free()


func _play() -> void:
	while GameState.phase == GameState.Phase.PREP:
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
	Items.clear()
	GameState.recipes.clear()
	Atlas.refresh_levels()
