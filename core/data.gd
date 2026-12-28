extends Node
## Загружает файлы с числами. Сами числа лежат в папках частей, в data/*.json.

var heroes: Dictionary
var boosts: Dictionary
var enemies: Dictionary
var waves: Dictionary
var slot: Dictionary
var hideout: Dictionary
var atlas: Dictionary

var _first_map_level := 0


func _ready() -> void:
	heroes = _load("res://squad/data/heroes.json")
	boosts = _load("res://squad/data/boosts.json")
	enemies = _load("res://monsters/data/enemies.json")
	waves = _load("res://monsters/data/waves.json")
	slot = _load("res://slot/data/slot.json")
	hideout = _load("res://hideout/data/hideout.json")
	atlas = _load("res://hideout/data/atlas.json")
	_add_map_levels()


func hero(id: String) -> Dictionary:
	return heroes.heroes[id]


func boost(id: String) -> Dictionary:
	return boosts.boosts[id]


## Числа героя с учётом звёзд и редкости.
func hero_stats(id: String, stars: int, rarity: String) -> Dictionary:
	var stats := hero(id).duplicate()
	var scaling: Dictionary = heroes.scaling
	var factor: float = pow(scaling.star_multiplier, stars - 1) * scaling.rarity_multiplier[rarity]
	for key in ["hp", "damage", "heal"]:
		if stats.has(key):
			stats[key] = stats[key] * factor
	return stats


## Числа врага с учётом волны и сложности. Босс от номера волны не растёт.
func enemy_stats(id: String, wave: int, difficulty: int) -> Dictionary:
	var stats: Dictionary = enemies[id].duplicate()
	var level: Dictionary = waves.difficulties[difficulty]
	for key in ["hp", "damage"]:
		stats[key] = stats[key] * level[key]
		if not stats.get("boss", false):
			stats[key] = stats[key] * pow(waves.growth_per_wave[key], wave - 1)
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


## Карты атласа встают в конец списка сложностей, поэтому монстрам и волнам не нужно о них знать.
func _add_map_levels() -> void:
	_first_map_level = waves.difficulties.size()
	for map: Dictionary in atlas.maps:
		var level := { "name": "%s, тир %d" % [map.name, map.tier] }
		for key: String in atlas.growth_per_tier:
			level[key] = pow(atlas.growth_per_tier[key], map.tier - 1) * map.get(key, 1.0)
		waves.difficulties.append(level)


func rarity_color(rarity: String) -> Color:
	return Color.html(slot.rarity[rarity].color)


func _load(path: String) -> Dictionary:
	var json := JSON.new()
	var error := json.parse(FileAccess.get_file_as_string(path))
	if error != OK:
		push_error("%s, строка %d: %s" % [path, json.get_error_line(), json.get_error_message()])
		return {}
	return json.data
