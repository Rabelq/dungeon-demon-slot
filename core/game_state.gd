extends Node
## Состояние игры и ход карты: хайдаут, подготовка, волна, итог.

enum Phase { PREP, BATTLE, RESULT, HIDEOUT }

var phase := Phase.PREP
var difficulty := 0
var wave := 1  ## Волна, которая идёт или начнётся следующей.
var coins := 0  ## Монеты с монстров, на них крутят слот. Только на этой карте.
var spins_made := 0  ## Сколько раз крутили на этой карте, от этого растёт цена.
var hero_hp := 0  ## Здоровье главного героя, между волнами не восстанавливается.
var encore_used := false  ## Барабанщик уже вставал на этой карте.
var run_gold := 0  ## Золото, заработанное на этой карте.
var victory := false
var slot_busy := false  ## Барабаны крутятся или ещё не отдал воина. Меняет только слот.

# Копится между картами.
var gold := 0
var upgrades: Array[String] = []
var maps_done: Array[String] = []  ## Пройденные карты атласа.
var tar := 0  ## Адский дёготь, им мажут карты.
var map_mods: Dictionary = {}  ## Намазанные карты: { карта: [усиления] }.

# Меняет только отряд. Сначала места на поле, затем ячейки внизу. Пустое место: {}.
# Воин: { warrior, substance, tier, worth }, правила в squad/units.gd.
var places: Array[Dictionary] = []


func _ready() -> void:
	Events.enemy_died.connect(_on_enemy_died)
	Events.wave_cleared.connect(_on_wave_cleared)
	Events.enemy_leaked.connect(_on_enemy_leaked)


func last_wave() -> int:
	return Data.waves.waves.size()


## Возврат в хайдаут. Если карта ещё шла, она брошена, а заработанное золото остаётся.
func enter_hideout() -> void:
	phase = Phase.HIDEOUT
	Events.hideout_entered.emit()
	Events.state_changed.emit()


func reset_progress() -> void:
	gold = 0
	upgrades.clear()
	maps_done.clear()
	tar = 0
	map_mods.clear()
	Events.state_changed.emit()


func start_run(new_difficulty: int) -> void:
	difficulty = new_difficulty
	phase = Phase.PREP
	wave = 1
	run_gold = 0
	victory = false
	slot_busy = false
	hero_hp = hero_max()
	encore_used = false
	places.clear()
	for i in pad_count() + int(Data.field.bench):
		places.append({})
	spins_made = 0
	var start_spins := int(Data.slot.start_spins)
	for upgrade in owned_upgrades("spins"):
		start_spins += int(upgrade.value)
	start_spins += int(Data.waves.difficulties[difficulty].get("spins", 0))
	coins = 0
	for i in maxi(start_spins, 1):
		coins += _price_after(i)
	Events.run_started.emit()
	Events.state_changed.emit()


func start_wave() -> void:
	if phase != Phase.PREP:
		return
	phase = Phase.BATTLE
	Events.wave_started.emit(wave)
	Events.state_changed.emit()


func hero_max() -> int:
	return int(Data.heroes.main_hero.hp + bonus("hp"))


## Сколько мест на поле. В places они идут первыми, за ними ячейки.
func pad_count() -> int:
	return Arena.pads().size()


func has_free_cell() -> bool:
	return places.slice(pad_count()).any(func(unit: Dictionary) -> bool: return unit.is_empty())


## Цена следующей крутки. Закреплённый барабан дороже.
func spin_price(holding := false) -> int:
	var factor: float = Data.slot.price.hold
	for upgrade in owned_upgrades("hold"):
		factor = upgrade.value
	return ceili(_price_after(spins_made) * (factor if holding else 1.0))


func _price_after(spins: int) -> int:
	return floori(Data.slot.price.first + Data.slot.price.growth * spins)


func can_spin(holding := false) -> bool:
	return phase in [Phase.PREP, Phase.BATTLE] and not slot_busy and coins >= spin_price(holding) and has_free_cell()


## Слот вызывает это перед каждой круткой. false значит, что крутить нельзя.
func use_spin(holding := false) -> bool:
	if not can_spin(holding):
		return false
	coins -= spin_price(holding)
	spins_made += 1
	Events.state_changed.emit()
	return true


func add_coins(amount: int) -> void:
	coins += amount
	Events.state_changed.emit()


func add_gold(amount: int) -> void:
	gold += amount
	run_gold += amount
	Events.state_changed.emit()


## Сколько уровней улучшения куплено.
func upgrade_level(group: String) -> int:
	return Data.upgrades.filter(func(upgrade: Dictionary) -> bool: return upgrade.group == group and upgrade.id in upgrades).size()


## Следующий уровень или пусто, если куплено всё.
func next_upgrade(group: String) -> Dictionary:
	for upgrade in Data.upgrades:
		if upgrade.group == group and upgrade.id not in upgrades:
			return upgrade
	return {}


## Самая низкая цена среди того, что ещё можно купить. 0, если куплено всё.
func cheapest_upgrade() -> int:
	var prices := []
	for group: Dictionary in Data.slot.upgrades:
		if not next_upgrade(group.id).is_empty():
			prices.append(next_upgrade(group.id).price)
	return 0 if prices.is_empty() else prices.min()


## Купить следующий уровень улучшения.
func buy_upgrade(group: String) -> bool:
	var upgrade := next_upgrade(group)
	if upgrade.is_empty() or gold < upgrade.price:
		return false
	gold -= upgrade.price
	upgrades.append(upgrade.id)
	Events.state_changed.emit()
	return true


func owned_upgrades(type: String) -> Array:
	return Data.upgrades.filter(
		func(upgrade: Dictionary) -> bool: return upgrade.type == type and upgrade.id in upgrades
	)


## Сумма купленных надбавок одного вида: type из slot.json.
func bonus(type: String) -> float:
	return owned_upgrades(type).reduce(func(sum: float, upgrade: Dictionary) -> float: return sum + upgrade.value, 0.0)


func _on_enemy_died(_enemy_id: String, new_gold: int, new_coins: int) -> void:
	if phase != Phase.BATTLE:
		return
	coins += new_coins
	add_gold(new_gold)


func _on_enemy_leaked(_enemy_id: String, bite: int) -> void:
	if phase != Phase.BATTLE:
		return
	hero_hp = maxi(hero_hp - maxi(roundi(bite * (1 - bonus("armor"))), 1), 0)
	if hero_hp == 0 and not encore_used and bonus("encore") > 0:
		encore_used = true
		hero_hp = ceili(hero_max() * bonus("encore"))
	Events.state_changed.emit()
	if hero_hp == 0:
		_finish(false)


func _on_wave_cleared(cleared: int) -> void:
	if phase != Phase.BATTLE or cleared != wave:
		return
	if wave == last_wave():
		_finish(true)
		return
	phase = Phase.PREP
	wave += 1
	coins += int(Data.slot.wave_coins + bonus("tips"))
	hero_hp = mini(hero_hp + int(bonus("heal")), hero_max())
	Events.wave_ended.emit(cleared)
	Events.state_changed.emit()


func _finish(won: bool) -> void:
	phase = Phase.RESULT
	victory = won
	Events.wave_ended.emit(wave)
	Events.run_ended.emit(won)
	Events.state_changed.emit()
