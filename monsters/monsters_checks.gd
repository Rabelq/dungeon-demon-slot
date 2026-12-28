extends Node
## Проверки монстров. Запуск: godot --headless --fixed-fps 60 res://monsters/monsters_checks.tscn

const DUMMY := {
	"name": "Манекен", "shape": "square", "color": "#c9a27a", "size": 1.0,
	"hp": 100000.0, "damage": 0.0, "attack_interval": 1.0, "range": 1.0, "speed": 0.0,
}
const WAVE_TIME_LIMIT := 60 * 120

@onready var arena: Arena = $Arena

var _failures := 0
var _fallen: Array[String] = []
var _gold := 0


func _ready() -> void:
	seed(20261228)
	Events.enemy_died.connect(func(id: String, gold: int) -> void:
		_fallen.append(id)
		_gold += gold)
	await _test_waves()
	await _test_beetles()
	await _test_spider()
	await _test_orc()
	await _test_ogre()
	await _test_croupier()
	print("Итог: ошибок нет" if _failures == 0 else "Итог: ошибок %d" % _failures)
	get_tree().quit(mini(_failures, 1))


func check(ok: bool, what: String) -> void:
	print(("  ok      " if ok else "  ОШИБКА  ") + what)
	if not ok:
		_failures += 1


func _test_waves() -> void:
	print("Волны")
	for difficulty in Data.waves.difficulties.size():
		for wave in range(1, GameState.last_wave() + 1):
			_begin(wave, difficulty, 5000)
			var cleared := [0]
			var count := func(_wave: int) -> void: cleared[0] += 1
			Events.wave_cleared.connect(count)
			for i in WAVE_TIME_LIMIT:
				if GameState.phase != GameState.Phase.BATTLE:
					break
				await get_tree().physics_frame
			Events.wave_cleared.disconnect(count)
			var expected := 0
			var data: Dictionary = Data.waves.waves[wave - 1]
			for group: Array in data.enemies:
				expected += int(group[1])
			var gold := roundi(data.gold * Data.waves.difficulties[difficulty].gold)
			check(cleared[0] == 1 and _fallen.size() == expected and _gold == gold,
				"сложность %d, волна %d: пало %d из %d, золота %d из %d" % [difficulty + 1, wave, _fallen.size(), expected, _gold, gold])


func _test_beetles() -> void:
	print("Жук")
	_begin(1, 0, 0)
	for i in 3:
		_dummy(Vector2(6, 1 + i * 2))
	for i in 6:
		_enemy("beetle", Vector2(9, 3))
	await _wait(3)
	var bitten := get_tree().get_nodes_in_group("heroes").filter(func(hero: Fighter) -> bool: return hero.hp < hero.max_hp)
	check(bitten.size() == 3, "шесть жуков грызут всех троих, а не одного")


func _test_spider() -> void:
	print("Паук")
	_begin(1, 0, 0)
	var hero := _dummy(Vector2(6, 3))
	var spider := _enemy("spider", Vector2(9, 3))
	await _wait(0.1)
	check(hero.hp == hero.max_hp, "урон только когда плевок долетел")
	var longest := 0.0
	for i in 60 * 5:
		longest = maxf(longest, hero._cooldown)
		await get_tree().physics_frame
	check(hero.hp < hero.max_hp, "плевок ранит")
	check(longest > 1.0 and spider.distance_to(hero) > 2.5, "паутина задерживает удар, паук стоит вдалеке")
	hero.position = spider.position + Vector2(-60, 0)
	await _wait(0.5)
	check(spider.distance_to(hero) > 2.5, "от подошедшего отпрыгнул")


func _test_orc() -> void:
	print("Орк")
	_begin(1, 0, 0)
	_dummy(Vector2(6, 3))
	var orc := _enemy("orc", Vector2(9, 3))
	orc.take_damage(orc.max_hp * 0.4)
	check(not orc.angry, "выше половины здоровья спокоен")
	orc.take_damage(orc.max_hp * 0.2)
	check(orc.angry and orc.attack_interval < 1 and orc.speed > 1, "ниже половины быстрее и бьёт чаще")
	orc.take_damage(1)
	check(is_equal_approx(orc.attack_interval, orc.stats.attack_interval * orc.stats.rage_interval), "ярость включается один раз")


func _test_ogre() -> void:
	print("Огр")
	_begin(1, 0, 0)
	var heroes := [_dummy(Vector2(6, 3)), _dummy(Vector2(6, 4)), _dummy(Vector2(2, 0))]
	var ogre := _enemy("ogre", Vector2(6.9, 3))
	await _wait(0.5)
	check(ogre.is_casting() and heroes[0].hp == heroes[0].max_hp, "сначала замах")
	await _wait(0.6)
	check(is_equal_approx(heroes[0].max_hp - heroes[0].hp, 45), "цель получила полный удар")
	check(is_equal_approx(heroes[1].max_hp - heroes[1].hp, 22.5), "сосед получил половину")
	check(heroes[2].hp == heroes[2].max_hp, "дальний цел")
	while not ogre.is_casting():
		await get_tree().physics_frame
	var before: float = heroes[0].hp
	ogre.take_damage(100000)
	await _wait(1.5)
	check(heroes[0].hp == before, "убитый во время замаха не бьёт")

	# Цель умирает, пока огр замахивается.
	ogre = _enemy("ogre", Vector2(6.9, 3))
	while not ogre.is_casting():
		await get_tree().physics_frame
	heroes[0].take_damage(1000000)
	before = heroes[1].hp
	await _wait(1.2)
	check(heroes[1].hp < before, "цель погибла во время замаха, удар всё равно пришёлся по кругу")


func _test_croupier() -> void:
	print("Крупье")
	var total := 0
	for group: Array in Data.waves.waves[9].enemies:
		total += int(group[1])
	var reserve := int(Data.enemies.croupier.rage_reserve)
	for overkill in [false, true]:
		_begin(10, 0, 0)
		for i in 4:
			_dummy(Vector2(2, i * 2))
		await _wait(32)
		var alive := get_tree().get_nodes_in_group("enemies")
		var bosses := alive.filter(func(enemy: Fighter) -> bool: return enemy is Croupier)
		check(bosses.size() == 1 and alive.size() == total - reserve, "вышли все, кроме резерва")
		var boss: Fighter = bosses[0]
		if overkill:
			boss.take_damage(1000000)
			await _wait(2)
			check(get_tree().get_nodes_in_group("enemies").size() == total - 1, "убит одним ударом, резерв всё равно вышел")
		else:
			boss.take_damage(boss.max_hp * 0.6)
			await _wait(2)
			check(boss.angry and get_tree().get_nodes_in_group("enemies").size() == total, "на половине здоровья ускорился и позвал резерв")
			var unhurt := get_tree().get_nodes_in_group("heroes").filter(func(hero: Fighter) -> bool: return hero.hp == hero.max_hp)
			check(unhurt.is_empty(), "карты и ставки достают весь отряд")
		for enemy: Fighter in get_tree().get_nodes_in_group("enemies"):
			enemy.take_damage(1000000)
		check(GameState.phase == GameState.Phase.RESULT and GameState.victory, "все пали, карта пройдена")
	_begin(10, 0, 0)
	_dummy(Vector2(2, 3))
	await _wait(3)
	GameState.start_run(0)
	await _wait(1)
	check(get_tree().get_nodes_in_group("enemies").is_empty() and arena.get_node("Effects").get_children().all(func(node: Node) -> bool: return not node is HitMark and not node is Missile), "новая карта посреди боя чистит поле")


## Начать волну. strength больше нуля ставит бойцов, которые её точно пройдут.
func _begin(wave: int, difficulty: int, strength: float) -> void:
	for hero in get_tree().get_nodes_in_group("heroes"):
		hero.remove_from_group("heroes")
		hero.queue_free()
	GameState.start_run(difficulty)
	GameState.wave = wave
	_fallen.clear()
	_gold = 0
	if strength > 0:
		for i in 4:
			var hero := _dummy(Vector2(4, i * 2))
			hero.damage = strength
			hero.speed = 2.0
	GameState.start_wave()
	if strength == 0 and wave < GameState.last_wave():
		$Monsters._clear()


func _dummy(cell: Vector2) -> Fighter:
	return _place(Fighter.new(), "dummy", Fighter.Team.HEROES, DUMMY, cell)


func _enemy(id: String, cell: Vector2) -> Fighter:
	return _place(Monster.create(id), id, Fighter.Team.ENEMIES, Data.enemy_stats(id, 1, 0), cell)


func _place(fighter: Fighter, id: String, team: Fighter.Team, stats: Dictionary, cell: Vector2) -> Fighter:
	fighter.setup(id, team, stats, arena)
	fighter.position = arena.cell_position(cell)
	arena.fighters.add_child(fighter)
	return fighter


func _wait(seconds: float) -> void:
	for i in int(seconds * 60):
		await get_tree().physics_frame
