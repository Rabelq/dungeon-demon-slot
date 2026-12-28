class_name Atlas
## Правила атласа: какая карта открыта, что откроет победа. Пройденные карты лежат в GameState.maps_done.


static func maps() -> Array:
	return Data.atlas.maps


static func map(id: String) -> Dictionary:
	for item: Dictionary in maps():
		if item.id == id:
			return item
	return {}


static func is_done(id: String) -> bool:
	return id in GameState.maps_done


## Первая карта доступна всегда, остальные после победы на любой соседней.
static func is_open(id: String) -> bool:
	if id == Data.atlas.start or is_done(id):
		return true
	return maps().any(func(item: Dictionary) -> bool: return id in item.opens and is_done(item.id))


## Засчитать победу. Возвращает карты, которые открылись именно сейчас.
static func complete(id: String) -> Array[String]:
	var opened: Array[String] = []
	if is_done(id):
		return opened
	var before := maps().filter(func(item: Dictionary) -> bool: return is_open(item.id))
	GameState.maps_done.append(id)
	for item: Dictionary in maps():
		if is_open(item.id) and item not in before:
			opened.append(item.id)
	return opened


## Усиления, которыми карта намазана сейчас.
static func mods(id: String) -> Array:
	var ids: Array = GameState.map_mods.get(id, [])
	return Data.atlas.mods.filter(func(mod: Dictionary) -> bool: return mod.id in ids)


static func can_smear(id: String) -> bool:
	return is_open(id) and map(id).tier >= Data.atlas.tar.from_tier and GameState.tar >= Data.atlas.tar.price


## Намазать карту: добавляет случайное усиление. Если места больше нет, выпадает новый набор.
static func smear(id: String) -> bool:
	if not can_smear(id):
		return false
	var limit := int(Data.atlas.tar.max_mods)
	var ids: Array = GameState.map_mods.get(id, []).duplicate()
	var amount := 1
	if ids.size() >= limit:
		ids.clear()
		amount = limit
	for i in amount:
		var free: Array = Data.atlas.mods.filter(func(mod: Dictionary) -> bool: return mod.id not in ids)
		ids.append(free.pick_random().id)
	GameState.map_mods[id] = ids
	GameState.tar -= int(Data.atlas.tar.price)
	refresh_levels()
	Events.state_changed.emit()
	return true


static func wash(id: String) -> void:
	GameState.map_mods.erase(id)
	refresh_levels()
	Events.state_changed.emit()


## Сколько дёгтя даст победа на карте вместе с её усилениями.
static func tar_for_win(id: String) -> int:
	return int(Data.atlas.tar.per_win[map(id).tier - 1]) + int(Data.waves.difficulties[Data.map_level(id)].tar)


static func refresh_levels() -> void:
	for item: Dictionary in maps():
		Data.set_map_level(item.id, GameState.map_mods.get(item.id, []))


static func color(tier: int) -> Color:
	return Color(Data.atlas.tier_colors[tier - 1])
