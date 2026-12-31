extends Node
## Загружает файлы с числами. Сами числа лежат в папках частей, в data/*.json.

var heroes: Dictionary
var elements: Dictionary  ## Стихии, бафы, вещества и сплавы.
var field: Dictionary  ## Дорожка, места для башен, ячейки.
var enemies: Dictionary
var waves: Dictionary
var slot: Dictionary
var upgrades: Array[Dictionary] = []  ## Все уровни улучшений из slot.json подряд: { id, group, level, type, value, price }.
var hideout: Dictionary
var atlas: Dictionary

var _first_map_level := 0


func _ready() -> void:
	heroes = _load("res://squad/data/heroes.json")
	elements = _load("res://squad/data/elements.json")
	field = _load("res://squad/data/field.json")
	enemies = _load("res://monsters/data/enemies.json")
	waves = _load("res://monsters/data/waves.json")
	slot = _load("res://slot/data/slot.json")
	_add_upgrades()
	hideout = _load("res://hideout/data/hideout.json")
	atlas = _load("res://hideout/data/atlas.json")
	_add_map_levels()


## Улучшение из нескольких уровней: первый "coins_1", второй "coins_2". Следующий продаётся после прошлого.
func _add_upgrades() -> void:
	for group: Dictionary in slot.upgrades:
		for i in group.values.size():
			upgrades.append({ "id": "%s_%d" % [group.id, i + 1], "group": group.id, "level": i + 1, "type": group.type, "value": group.values[i], "price": int(group.prices[i]) })


func warrior(id: String) -> Dictionary:
	return heroes.warriors[id]


## Стихия или баф: у них разные списки, но имена не повторяются.
func element(id: String) -> Dictionary:
	return elements.elements[id] if elements.elements.has(id) else elements.boosts[id]


func element_color(id: String) -> Color:
	return Color.html(element(id).color)


## Точка поля из [x, y].
func point(pair: Array) -> Vector2:
	return Vector2(pair[0], pair[1])


## Числа врага с учётом волны и сложности. Босс от номера волны не растёт.
## bite: сколько здоровья теряет главный герой, если враг до него дошёл.
func enemy_stats(id: String, wave: int, difficulty: int) -> Dictionary:
	var stats: Dictionary = enemies[id].duplicate()
	var level: Dictionary = waves.difficulties[difficulty]
	stats.hp *= level.hp
	if not stats.get("boss", false):
		stats.hp *= pow(waves.growth_per_wave.hp, wave - 1)
	stats.bite *= level.damage
	stats.speed *= level.get("speed", 1.0)
	for key in ["web_every", "bets_every"]:
		if stats.has(key):
			stats[key] /= level.get("attack_speed", 1.0)
	return stats


## Номер сложности для карты атласа.
func map_level(id: String) -> int:
	for i in atlas.maps.size():
		if atlas.maps[i].id == id:
			return _first_map_level + i
	return 0


## Карта атласа по номеру сложности. Пусто, если это обычная сложность из waves.json.
func map_id(difficulty: int) -> String:
	return "" if difficulty < _first_map_level else atlas.maps[difficulty - _first_map_level].id


## Пересчитать карту атласа: тир, её собственные надбавки и усиления из дёгтя.
func set_map_level(id: String, mods: Array) -> void:
	var map: Dictionary = atlas.maps[map_level(id) - _first_map_level]
	var level := { "name": "%s, тир %d" % [map.name, map.tier], "speed": 1.0, "attack_speed": 1.0, "spins": 0, "tar": 0 }
	if not mods.is_empty():
		level.name += " +%d" % mods.size()
	for key: String in atlas.growth_per_tier:
		level[key] = pow(atlas.growth_per_tier[key], map.tier - 1) * map.get(key, 1.0)
	var active: Array = atlas.mods.filter(func(mod: Dictionary) -> bool: return mod.id in mods)
	# Проценты разных усилений складываются: +25% и +25% дают +50%.
	for key in ["hp", "damage", "gold", "speed", "attack_speed"]:
		var bonus := 0.0
		for mod: Dictionary in active:
			bonus += mod.get(key, 1.0) - 1
		level[key] *= 1 + bonus
	for mod: Dictionary in active:
		for key in ["spins", "tar"]:
			level[key] += int(mod.get(key, 0))
	waves.difficulties[map_level(id)] = level


## Карты атласа встают в конец списка сложностей, поэтому монстрам и волнам не нужно о них знать.
func _add_map_levels() -> void:
	_first_map_level = waves.difficulties.size()
	waves.difficulties.resize(_first_map_level + atlas.maps.size())
	for map: Dictionary in atlas.maps:
		set_map_level(map.id, [])


func _load(path: String) -> Dictionary:
	var json := JSON.new()
	var error := json.parse(FileAccess.get_file_as_string(path))
	if error != OK:
		push_error("%s, строка %d: %s" % [path, json.get_error_line(), json.get_error_message()])
		return {}
	return json.data
