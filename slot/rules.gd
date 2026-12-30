class_name SlotRules
## Правила барабанов без картинок. Крутка: [воин, стихия, баф], у бафа плюс впереди: "+ice".


## Что лежит на барабане: { символ: вес }. Сюда же потом встанет блокировка плохих сочетаний.
static func pool(reel: int) -> Dictionary:
	if reel == 0:
		return Data.slot.warriors
	if reel == 1:
		return Data.slot.elements
	var boosts := {}
	for id: String in Data.slot.boosts:
		boosts["+" + id] = Data.slot.boosts[id]
	return boosts


## Случайный ключ с учётом веса: { ключ: вес }.
static func pick(weights: Dictionary) -> String:
	var total := 0.0
	for key: String in weights:
		total += weights[key]
	var roll := randf() * total
	var last := ""
	for key: String in weights:
		if weights[key] <= 0:
			continue
		last = key
		roll -= weights[key]
		if roll < 0:
			break
	return last


## held: закреплённый барабан или -1, на нём остаётся прошлый символ.
static func roll(last: Array[String], held: int) -> Array[String]:
	var result: Array[String] = []
	for reel in 3:
		result.append(last[reel] if reel == held else pick(pool(reel)))
	# Улучшение: слабое вещество с таким шансом перекручивается.
	while held != 2 and Units.is_weak(unit(result).substance) and randf() < GameState.bonus("clean"):
		result[2] = pick(pool(2))
	return result


static func unit(result: Array[String]) -> Dictionary:
	return Units.create(result[0], result[1], result[2].trim_prefix("+"))
