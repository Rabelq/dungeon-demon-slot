class_name SaveFile
extends Node
## Сохраняет то, что копится между картами: золото, улучшения, атлас, дёготь.

const PATH := "user://save.json"
const DELAY := 0.5  ## Секунд между записями, чтобы не писать файл на каждого убитого врага.

var _changed := false
var _wait := 0.0


func _ready() -> void:
	read(PATH)
	Events.state_changed.connect(func() -> void: _changed = true)


func _process(delta: float) -> void:
	_wait -= delta
	if _changed and _wait <= 0:
		_changed = false
		_wait = DELAY
		write(PATH)


func _exit_tree() -> void:
	if _changed:
		write(PATH)


static func write(path: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_warning("Не удалось сохранить игру: " + error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify({
		"gold": GameState.gold, "upgrades": GameState.upgrades, "maps_done": GameState.maps_done,
		"tar": GameState.tar, "map_mods": GameState.map_mods,
	}))


static func read(path: String) -> void:
	if not FileAccess.file_exists(path):
		return
	var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not saved is Dictionary:
		push_warning("Сохранение повреждено, игра начинается сначала")
		return
	GameState.gold = int(saved.get("gold", 0))
	# Чего в игре больше нет, то пропускаем.
	# До версии 0.10 у улучшений был один уровень: "coins", теперь "coins_1".
	var bought: Array = saved.get("upgrades", []).map(func(id: Variant) -> String:
		return "%s_1" % id if Data.slot.upgrades.any(func(group: Dictionary) -> bool: return group.id == id) else str(id))
	GameState.upgrades.assign(_known(bought, Data.upgrades))
	GameState.maps_done.assign(_known(saved.get("maps_done", []), Data.atlas.maps))
	GameState.tar = int(saved.get("tar", 0))
	GameState.map_mods.clear()
	var smeared: Dictionary = saved.get("map_mods", {})
	for id: String in _known(smeared.keys(), Data.atlas.maps):
		GameState.map_mods[id] = _known(smeared[id], Data.atlas.mods)


static func _known(ids: Array, items: Array) -> Array:
	return ids.filter(func(id: Variant) -> bool:
		return items.any(func(item: Dictionary) -> bool: return item.id == id))
