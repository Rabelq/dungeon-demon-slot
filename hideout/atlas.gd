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


static func color(tier: int) -> Color:
	return Color(Data.atlas.tier_colors[tier - 1])
