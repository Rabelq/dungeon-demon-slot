class_name Units
## Правила воинов без картинок: алхимия стихий, числа башни, слияние.
## Воин: { warrior, substance, tier, worth }. substance это вещество ("plasma") или сплав двух ("plasma+mud"),
## worth сколько выпавших воинов в него вложено. Рецепты и свойства лежат в elements.json.


## Стихия и баф дают вещество.
static func substance_of(element: String, boost: String) -> String:
	for id: String in Data.elements.substances:
		if Data.elements.substances[id].from == [element, boost]:
			return id
	push_error("Нет вещества из %s и %s" % [element, boost])
	return "steam"


static func create(warrior: String, element: String, boost: String) -> Dictionary:
	return { "warrior": warrior, "substance": substance_of(element, boost), "tier": 1, "worth": 1 }


static func is_alloy(id: String) -> bool:
	return "+" in id


## Из каких веществ состоит: одно или два.
static func parts(id: String) -> PackedStringArray:
	return id.split("+")


## Имя сплава двух веществ. В таблице каждая пара записана один раз, порядок не важен.
static func alloy_of(a: String, b: String) -> String:
	var id := a + "+" + b
	return id if Data.elements.alloys.has(id) else b + "+" + a


static func info(id: String) -> Dictionary:
	return Data.elements.alloys[id] if is_alloy(id) else Data.elements.substances[id]


static func is_weak(id: String) -> bool:
	return info(id).get("weak", false)


## Сплав с собственным сильным свойством.
static func is_special(id: String) -> bool:
	return is_alloy(id) and info(id).has("traits")


static func color(id: String) -> Color:
	var from := parts(id)
	var first := Color.html(Data.elements.substances[from[0]].color)
	return first if from.size() == 1 else first.lerp(Color.html(Data.elements.substances[from[1]].color), 0.5).lightened(0.1)


## Стихии и бафы внутри: два у вещества, четыре у сплава.
static func elements(id: String) -> Array:
	var all := []
	for part in parts(id):
		all.append_array(Data.elements.substances[part].from)
	return all


## Свойства удара. Сплав берёт часть свойств каждого вещества, особый добавляет своё.
static func traits(id: String) -> Dictionary:
	var sum := {}
	for trait_id: String in Data.elements.traits:
		sum[trait_id] = 0.0
	for part in parts(id):
		var from: Dictionary = Data.elements.substances[part].traits
		for trait_id: String in from:
			sum[trait_id] += from[trait_id] * (Data.elements.alloy.share if is_alloy(id) else 1.0)
	if is_special(id):
		var own: Dictionary = info(id).traits
		for trait_id: String in own:
			sum[trait_id] += own[trait_id]
	return sum


## Итоговые числа башни вместе со свойствами вещества.
static func stats(unit: Dictionary) -> Dictionary:
	var scaling: Dictionary = Data.heroes.scaling
	var result := Data.warrior(unit.warrior).duplicate()
	result.traits = traits(unit.substance)
	result.damage *= pow(scaling.tier_damage, unit.tier - 1) * (1 + result.traits.damage)
	if is_alloy(unit.substance):
		result.damage *= Data.elements.alloy.damage
	result.interval /= 1 + result.traits.speed
	result.range *= 1 + result.traits.range + scaling.tier_range * (unit.tier - 1)
	# Улучшения из хайдаута действуют на всех одинаково.
	result.damage *= 1 + GameState.bonus("damage")
	result.interval /= 1 + GameState.bonus("speed")
	result.range *= 1 + GameState.bonus("range")
	result.traits.crit += GameState.bonus("crit")
	return result


static func title(unit: Dictionary) -> String:
	return "%s, %s" % [Data.warrior(unit.warrior).name, info(unit.substance).name.to_lower()]


static func about(id: String) -> String:
	var from := info(id)
	if from.has("about"):
		return from.about
	return "Свойства обоих веществ"


## "Огонь + Молния" или "Плазма + Кислота".
static func recipe(id: String) -> String:
	var names: Array[String] = []
	if is_alloy(id):
		for part in parts(id):
			names.append(Data.elements.substances[part].name)
	else:
		for element: String in elements(id):
			names.append(Data.element(element).name)
	return " + ".join(names)


## Свойства словами: "урон +35%, замедление +22%".
static func traits_text(id: String) -> String:
	var lines: Array[String] = []
	var sum := traits(id)
	for trait_id: String in sum:
		var value: float = sum[trait_id]
		if absf(value) < 0.001:
			continue
		var rules: Dictionary = Data.elements.traits[trait_id]
		lines.append("%s %+d%%" % [rules.name, roundi(value * 100)] if rules.has("percent") else "%s %s" % [rules.name, String.num(value, 1)])
	return ", ".join(lines)


## Сливаются сами: три одинаковых воина одной стихии и тира, бафы могут быть разными. У сплавов совпасть должен весь сплав.
static func same(a: Dictionary, b: Dictionary) -> bool:
	return not a.is_empty() and not b.is_empty() and a.tier < int(Data.heroes.scaling.max_tier) \
		and a.warrior == b.warrior and a.tier == b.tier and _merge_key(a.substance) == _merge_key(b.substance)


static func _merge_key(id: String) -> String:
	return id if is_alloy(id) else elements(id)[0]


## Сплавляются вручную: два одинаковых воина одного тира, ещё не сплавленные. Вещества любые.
static func can_fuse(a: Dictionary, b: Dictionary) -> bool:
	return not a.is_empty() and not b.is_empty() and not is_same(a, b) and a.warrior == b.warrior and a.tier == b.tier \
		and not is_alloy(a.substance) and not is_alloy(b.substance)


static func fused(a: Dictionary, b: Dictionary) -> Dictionary:
	return { "warrior": a.warrior, "substance": alloy_of(a.substance, b.substance), "tier": a.tier, "worth": a.worth + b.worth }


## Сколько на поле и в ячейках таких же, считая самого воина.
static func copies(unit: Dictionary) -> int:
	return GameState.places.filter(func(other: Dictionary) -> bool: return same(unit, other)).size()


## Места трёх одинаковых воинов или пусто. Места на поле идут первыми.
static func find_merge() -> Array[int]:
	for unit in GameState.places:
		var group: Array[int] = []
		for i in GameState.places.size():
			if same(unit, GameState.places[i]):
				group.append(i)
				if group.size() == int(Data.heroes.scaling.merge_count):
					return group
	return []


## Один воин на тир выше. Вещество то, которого среди троих больше.
## Все разные: первое не слабое, а первыми идут те, кто стоял на поле.
static func merged(units: Array) -> Dictionary:
	var result: Dictionary = units[0].duplicate()
	result.tier += 1
	var best := -1
	for unit: Dictionary in units:
		var count := units.filter(func(other: Dictionary) -> bool: return other.substance == unit.substance).size()
		var value := count * 2 + int(not is_weak(unit.substance))
		# Двое одинаковых всегда важнее одного, даже если они слабые.
		if value > best:
			best = value
			result.substance = unit.substance
	result.worth = units.reduce(func(sum: int, unit: Dictionary) -> int: return sum + unit.worth, 0)
	return result


## Монеты за продажу: доля цены первой крутки за каждого вложенного воина.
static func sell_price(unit: Dictionary) -> int:
	return maxi(floori(Data.slot.price.first * (Data.heroes.scaling.sell_share + GameState.bonus("pawn")) * unit.worth), 1)
