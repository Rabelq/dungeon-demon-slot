class_name Crafting
## Правила крафта, без картинок. Числа и рецепты: crafting/data/recipes.json.
##
## В горн кладут ровно три вещи. Что получится:
##   1. Рецепт: точный набор вещей даёт именную вещь. Изучен он или нет, неважно.
##   2. Слияние: три вещи одного слота и одной редкости дают вещь редкостью выше.
##   3. Ничего из этого: вещи сгорают.
## Рецепт изучается, когда выпал с врага или удался вслепую. Изученные: GameState.recipes.

enum Result { NONE, MERGED, MADE, BURNED }


static func recipes() -> Array:
	return Data.recipes.recipes


static func recipe(id: String) -> Dictionary:
	for one: Dictionary in recipes():
		if one.id == id:
			return one
	return {}


static func is_known(id: String) -> bool:
	return id in GameState.recipes


## Изучить рецепт. false, если он уже изучен.
static func learn(id: String) -> bool:
	if is_known(id):
		return false
	GameState.recipes.append(id)
	Events.state_changed.emit()
	return true


## Рецепт, которому точно подходят эти вещи, в любом порядке. Пусто, если такого нет.
static func recipe_for(items: Array) -> Dictionary:
	var have := items.map(func(item: Dictionary) -> String: return "%s/%s" % [item.base, item.rarity])
	have.sort()
	for one: Dictionary in recipes():
		var need: Array = one.parts.map(func(part: Array) -> String: return "%s/%s" % part)
		need.sort()
		if need == have:
			return one
	return {}


## Редкость после слияния. Пусто, если эти вещи не сливаются.
static func merged_rarity(items: Array) -> String:
	if items.size() != int(Data.recipes.slots):
		return ""
	var first: Dictionary = items[0]
	for item: Dictionary in items:
		if Items.is_named(item.base) or item.rarity != first.rarity or Items.slot(item) != Items.slot(first):
			return ""
	return Data.recipes.merge.get(first.rarity, "")


## Скрафтить из вещей на этих местах. Новая вещь встаёт на первое из них.
## Возвращает { result, item, recipe, learned }.
static func craft(places: Array) -> Dictionary:
	var done := { "result": Result.NONE, "item": {}, "recipe": "", "learned": false }
	if not can_craft(places):
		return done
	var items := places.map(func(place: Array) -> Dictionary: return Items.at(place))
	var found := recipe_for(items)
	var rarity := merged_rarity(items)
	if not found.is_empty():
		done.result = Result.MADE
		done.recipe = found.id
		done.item = Items.create(found.id)
		done.learned = not is_known(found.id)
	elif rarity != "":
		done.result = Result.MERGED
		# Основа одной из трёх: три одинаковые вещи дают такую же, только лучше.
		done.item = Items.create(items.pick_random().base, rarity)
	else:
		done.result = Result.BURNED
	for place: Array in places:
		Items.put(place, {})
	if not done.item.is_empty():
		Items.put(places[0], done.item)
	if done.learned:
		GameState.recipes.append(found.id)
	Events.state_changed.emit()
	return done


## Три разных места в стеше или сумке, и на каждом вещь. Надетое в горн не идёт.
static func can_craft(places: Array) -> bool:
	if GameState.phase != GameState.Phase.HIDEOUT or places.size() != int(Data.recipes.slots):
		return false
	for i in places.size():
		if places[i][0] == "worn" or places.find(places[i]) != i or Items.at(places[i]).is_empty():
			return false
	return true


static func enchant_price() -> int:
	return int(Data.recipes.enchant.price)


static func can_enchant(item: Dictionary) -> bool:
	return GameState.phase == GameState.Phase.HIDEOUT and not item.is_empty() \
		and item.rarity == Data.recipes.enchant.rarity and GameState.gold >= enchant_price()


## Заменить бафы эпической вещи новыми. Редкость и основа остаются.
static func enchant(place: Array) -> bool:
	var item := Items.at(place)
	if not can_enchant(item):
		return false
	GameState.gold -= enchant_price()
	Items.roll_buffs(item)
	Events.state_changed.emit()
	return true


## Какой рецепт выпал с врага. Пусто, если никакой. Изученные второй раз не падают.
static func roll_drop(difficulty: int) -> String:
	var map := Data.map_id(difficulty)
	var tier := 1 if map == "" else int(Atlas.map(map).tier)
	var luck: float = (1 + Items.bonus("luck")) * pow(Data.items.drops.tier_growth, tier - 1)
	for rarity: String in ["demonic", "legendary"]:
		if randf() >= Data.recipes.drops[rarity] * luck:
			continue
		var fresh := recipes().filter(func(one: Dictionary) -> bool:
			return Data.items.items[one.id].rarity == rarity and not is_known(one.id))
		if not fresh.is_empty():
			return fresh.pick_random().id
	return ""
