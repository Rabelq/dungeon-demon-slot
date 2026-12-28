extends Node
## Загружает файлы с числами. Сами числа лежат в папках частей, в data/*.json.

var heroes: Dictionary
var boosts: Dictionary
var enemies: Dictionary
var waves: Dictionary
var slot: Dictionary
var hideout: Dictionary


func _ready() -> void:
	heroes = _load("res://squad/data/heroes.json")
	boosts = _load("res://squad/data/boosts.json")
	enemies = _load("res://monsters/data/enemies.json")
	waves = _load("res://monsters/data/waves.json")
	slot = _load("res://slot/data/slot.json")
	hideout = _load("res://hideout/data/hideout.json")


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


func rarity_color(rarity: String) -> Color:
	return Color.html(slot.rarity[rarity].color)


func _load(path: String) -> Dictionary:
	var json := JSON.new()
	var error := json.parse(FileAccess.get_file_as_string(path))
	if error != OK:
		push_error("%s, строка %d: %s" % [path, json.get_error_line(), json.get_error_message()])
		return {}
	return json.data
