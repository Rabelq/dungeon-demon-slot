class_name Items
## Правила вещей барабанщика, без картинок. Все числа и список вещей: items/data/items.json.
##
## Вещь: { "base": "oak_sticks", "rarity": "rare", "buffs": [{ "id": "damage", "value": 0.15 }] }.
## Пустое место: {}. Вещи лежат в GameState:
##   stash  стеш, Array, места по номерам
##   bag    сумка, Array, её герой носит с собой на карту
##   worn   надетое, Dictionary { слот: вещь }
## Место вещи: [список, номер или слот], например ["stash", 3], ["bag", 0], ["worn", "mask"].
## Именные вещи (в items.json у них есть rarity) бывают только своей редкости и со своими бафами.

const RARITIES: Array[String] = ["common", "rare", "epic", "legendary", "demonic"]  ## От слабой к сильной.
const BEAT_KEYS: Array[String] = ["strength", "attack_speed", "damage", "enemy_slow", "enemy_damage"]  ## Бафы, которые работают на «тудун».


static func info(item: Dictionary) -> Dictionary:
	return Data.items.items[item.base]


static func slot(item: Dictionary) -> String:
	return info(item).slot


static func rarity(item: Dictionary) -> Dictionary:
	return Data.items.rarities[item.rarity]


static func color(item: Dictionary) -> Color:
	return Color.html(rarity(item).color)


static func price(item: Dictionary) -> int:
	return int(rarity(item).price)


## Именная вещь: легендарная или демоническая со своими бафами.
static func is_named(base: String) -> bool:
	return Data.items.items[base].has("rarity")


## Обычные основы, из них получаются вещи любой редкости. slot_id пусто: из всех слотов.
static func plain_bases(slot_id := "") -> Array:
	return Data.items.items.keys().filter(func(base: String) -> bool:
		return not is_named(base) and (slot_id == "" or Data.items.items[base].slot == slot_id))


static func named_bases(rarity_id: String) -> Array:
	return Data.items.items.keys().filter(func(base: String) -> bool:
		return Data.items.items[base].get("rarity", "") == rarity_id)


## Новая вещь со случайными бафами. У именной редкость всегда своя.
static func create(base: String, rarity_id := "common") -> Dictionary:
	var item := { "base": base, "rarity": Data.items.items[base].get("rarity", rarity_id), "buffs": [] }
	roll_buffs(item)
	return item


## Бросить бафы заново, на этом стоит перезачаровывание. Меняет саму вещь.
static func roll_buffs(item: Dictionary) -> void:
	var ids: Array = info(item).get("buffs", []).duplicate()
	if ids.is_empty():
		ids = Data.items.buffs.keys().filter(func(id: String) -> bool: return not Data.items.buffs[id].get("only_named", false))
		ids.shuffle()
		ids = ids.slice(0, int(rarity(item).buffs))
	item.buffs = ids.map(func(id: String) -> Dictionary: return { "id": id, "value": _roll_value(id, item) })


static func _roll_value(id: String, item: Dictionary) -> float:
	var rule: Dictionary = Data.items.buffs[id]
	if rule.range[0] == rule.range[1]:
		return rule.range[0]
	var value: float = randf_range(rule.range[0], rule.range[1]) * rarity(item).power
	return snappedf(value, 0.01 if rule.get("percent", false) else 1.0)


## Все свойства вещи вместе: основа и бафы. { баф: число }
static func totals(item: Dictionary) -> Dictionary:
	var sum := {}
	for id: String in info(item).main:
		var step := 0.01 if Data.items.buffs[id].get("percent", false) else 1.0
		sum[id] = snappedf(info(item).main[id] * rarity(item).power, step)
	for buff: Dictionary in item.buffs:
		sum[buff.id] = sum.get(buff.id, 0.0) + buff.value
	return sum


static func buff_text(id: String, value: float) -> String:
	var rule: Dictionary = Data.items.buffs[id]
	return rule.text % roundi(value * (100 if rule.get("percent", false) else 1))


## Сумма бафа по всей надетой одежде: "coins", "hp", "luck" и так далее.
static func bonus(id: String) -> float:
	var sum := 0.0
	for item: Dictionary in GameState.worn.values():
		if not item.is_empty():
			sum += totals(item).get(id, 0.0)
	return sum


## Демон надетой вещи: строка из demons. Пусто, если демонических вещей на герое нет.
static func demon() -> Dictionary:
	for item: Dictionary in GameState.worn.values():
		if not item.is_empty() and info(item).has("demon"):
			return Data.items.demons[info(item).demon]
	return {}


## Какой эффект из beat_effects.json даёт «тудун»: сначала демон, потом палочки. Пусто: обычный.
static func beat_effect() -> String:
	if not demon().is_empty():
		return demon().effect
	var sticks: Dictionary = GameState.worn.get("sticks", {})
	return "" if sticks.is_empty() else info(sticks).get("effect", "")


## Добавить к эффекту «тудуна» бафы надетых вещей.
static func with_worn(effect: Dictionary) -> Dictionary:
	var result := effect.duplicate()
	var rules: Dictionary = Data.items.beat_rules
	for id in BEAT_KEYS:
		var added := bonus(id)
		if added > 0:
			result[id] = result.get(id, 0.0) + added
	# Корни (1.0) остаются корнями, а простое замедление до корней не дорастает.
	if effect.get("enemy_slow", 0.0) < 1 and result.get("enemy_slow", 0.0) > 0:
		result.enemy_slow = minf(result.enemy_slow, rules.slow_max)
	if result.get("enemy_slow", 0.0) > 0:
		result.enemy_slow_time = maxf(result.get("enemy_slow_time", 0.0), rules.slow_time)
	return result


# Места.

static func at(place: Array) -> Dictionary:
	if place[0] == "worn":
		return GameState.worn.get(place[1], {})
	return _list(place)[place[1]]


## Положить без проверок. Вещь, которая там лежала, пропадёт: для обмена есть move().
static func put(place: Array, item: Dictionary) -> void:
	if place[0] == "worn":
		GameState.worn[place[1]] = item
	else:
		_list(place)[place[1]] = item


## Забрать вещь с места, место становится пустым.
static func take(place: Array) -> Dictionary:
	var item := at(place)
	put(place, {})
	Events.state_changed.emit()
	return item


## Почему вещи нельзя поменять местами. Пусто, если можно.
static func why_not(from: Array, to: Array) -> String:
	if GameState.phase == GameState.Phase.BATTLE and "worn" in [from[0], to[0]]:
		return "Во время волны не переодеться"
	if GameState.phase != GameState.Phase.HIDEOUT and "stash" in [from[0], to[0]]:
		return "Стеш остался в хайдауте"
	for pair: Array in [[from, to], [to, from]]:
		var item := at(pair[0])
		if pair[1][0] != "worn" or item.is_empty():
			continue
		if slot(item) != pair[1][1]:
			return "Эта вещь сюда не надевается"
		if info(item).has("demon"):
			for other: String in GameState.worn:
				var worn: Dictionary = GameState.worn[other]
				if other != pair[1][1] and not worn.is_empty() and info(worn).has("demon"):
					return "Два демона в одном барабанщике не уживутся"
	return ""


## Переложить вещь, а если место занято, поменять местами. Так же надевают и снимают.
static func move(from: Array, to: Array) -> bool:
	if from == to or at(from).is_empty() or why_not(from, to) != "":
		return false
	var item := at(from)
	put(from, at(to))
	put(to, item)
	if GameState.phase != GameState.Phase.HIDEOUT:
		# Снял на карте одежду со здоровьем: лишнее здоровье не остаётся.
		GameState.hero_hp = mini(GameState.hero_hp, GameState.hero_max_hp())
	Events.state_changed.emit()
	return true


## Первое пустое место в "stash" или "bag". Пусто, если мест нет.
static func free_place(list: String) -> Array:
	var i: int = GameState.get(list).find({})
	return [] if i < 0 else [list, i]


## Дать игроку вещь: в стеш, потом в сумку. Мест нет: вещь продаётся. Возвращает место или пустой список.
static func give(item: Dictionary) -> Array:
	var place := free_place("stash")
	if place.is_empty():
		place = free_place("bag")
	if place.is_empty():
		GameState.add_gold(price(item))
		return []
	put(place, item)
	Events.state_changed.emit()
	return place


static func sell(place: Array) -> void:
	var item := at(place)
	if item.is_empty():
		return
	put(place, {})
	GameState.gold += price(item)
	Events.state_changed.emit()


static func _list(place: Array) -> Array:
	return GameState.stash if place[0] == "stash" else GameState.bag


# Выпадение.

## Что выпало с убитого врага. Пусто, если ничего.
static func roll_drop(enemy_id: String, difficulty: int) -> Dictionary:
	var rules: Dictionary = Data.items.drops
	var boss: bool = Data.enemies[enemy_id].get("boss", false)
	var chances: Dictionary = rules.boss if boss else rules.monster
	var luck: float = (1 + bonus("luck")) * pow(rules.tier_growth, _tier(difficulty) - 1)
	for i in range(RARITIES.size() - 1, -1, -1):
		var id := RARITIES[i]
		if randf() >= chances.get(id, 0.0) * luck:
			continue
		var bases := plain_bases()
		if id in ["legendary", "demonic"]:
			bases = named_bases(id).filter(func(base: String) -> bool: return enemy_id in Data.items.items[base].get("bosses", []))
		if not bases.is_empty():
			return create(bases.pick_random(), id)
	return {}


static func _tier(difficulty: int) -> int:
	var map := Data.map_id(difficulty)
	return 1 if map == "" else int(Atlas.map(map).tier)


# Сохранение.

static func clear() -> void:
	GameState.stash = _empty(Data.items.stash_size)
	GameState.bag = _empty(Data.items.bag_size)
	GameState.worn = {}
	for id: String in Data.items.slots:
		GameState.worn[id] = {}


static func to_save() -> Dictionary:
	return { "stash": GameState.stash, "bag": GameState.bag, "worn": GameState.worn }


## Прочитать из сохранения. Чего в игре больше нет, то пропускается.
static func from_save(saved: Dictionary) -> void:
	clear()
	for list: String in ["stash", "bag"]:
		var items: Array = saved.get(list, [])
		for i in mini(items.size(), GameState.get(list).size()):
			put([list, i], _known(items[i]))
	var worn: Dictionary = saved.get("worn", {})
	for id: String in GameState.worn:
		var item := _known(worn.get(id, {}))
		if not item.is_empty() and slot(item) == id:
			GameState.worn[id] = item


static func _known(item: Variant) -> Dictionary:
	if not item is Dictionary or not Data.items.items.has(item.get("base", "")) or not Data.items.rarities.has(item.get("rarity", "")):
		return {}
	var buffs: Array = item.get("buffs", []).filter(func(buff: Dictionary) -> bool: return Data.items.buffs.has(buff.get("id", "")))
	return { "base": item.base, "rarity": item.rarity, "buffs": buffs }


static func _empty(size: int) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for i in size:
		list.append({})
	return list
