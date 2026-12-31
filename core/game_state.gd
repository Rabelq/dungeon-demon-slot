extends Node
## Состояние игры и ход карты: хайдаут, подготовка, волна, итог.

enum Phase { PREP, BATTLE, RESULT, HIDEOUT }

var phase := Phase.PREP
var difficulty := 0
var wave := 1  ## Волна, которая идёт или начнётся следующей.
var coins := 0  ## Монеты с монстров, на них крутят слот. Только на этой карте.
var spins_made := 0  ## Сколько раз крутили на этой карте, от этого растёт цена.
var hero_hp := 0  ## Здоровье главного героя, между волнами не восстанавливается.
var run_gold := 0  ## Золото, заработанное на этой карте.
var victory := false
var slot_busy := false  ## Барабаны крутятся или ещё не отдал воина. Меняет только слот.

# Копится между картами.
var gold := 0
var upgrades: Array[String] = []
var maps_done: Array[String] = []  ## Пройденные карты атласа.
var tar := 0  ## Адский дёготь, им мажут карты.
var map_mods: Dictionary = {}  ## Намазанные карты: { карта: [усиления] }.

# Вещи барабанщика, менять через Items.
var stash: Array[Dictionary] = []
var bag: Array[Dictionary] = []
var worn: Dictionary = {}
var run_items: Array[Dictionary] = []  ## Что нашли на этой карте, для итога.

# Меняет только отряд. Сначала места на поле, затем ячейки внизу. Пустое место: {}.
# Воин: { warrior, substance, tier, worth }, правила в squad/units.gd.
var places: Array[Dictionary] = []


func _ready() -> void:
	Items.clear()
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
	Items.clear()
	Events.state_changed.emit()


func start_run(new_difficulty: int) -> void:
	difficulty = new_difficulty
	phase = Phase.PREP
	wave = 1
	run_gold = 0
	run_items.clear()
	victory = false
	slot_busy = false
	hero_hp = hero_max_hp()
	places.clear()
	for i in pad_count() + int(Data.field.bench):
		places.append({})
	spins_made = 0
	var start_spins := int(Data.slot.start_spins)
	for upgrade in owned_upgrades("spins"):
		start_spins += int(upgrade.value)
	start_spins += int(Items.bonus("spins"))
	start_spins += int(Data.waves.difficulties[difficulty].get("spins", 0))
	coins = 0
	for i in maxi(start_spins, 1):
		coins += _price_after(i)
	Events.run_started.emit()
	Events.state_changed.emit()


func hero_max_hp() -> int:
	return int(Data.heroes.main_hero.hp + Items.bonus("hp"))


func start_wave() -> void:
	if phase != Phase.PREP:
		return
	phase = Phase.BATTLE
	Events.wave_started.emit(wave)
	Events.state_changed.emit()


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


func upgrade_price() -> int:
	var price: Dictionary = Data.slot.upgrade_price
	return roundi(price.first * pow(price.growth, upgrades.size()))


func buy_upgrade(id: String) -> bool:
	var price := upgrade_price()
	if id in upgrades or gold < price:
		return false
	gold -= price
	upgrades.append(id)
	Events.state_changed.emit()
	return true


func owned_upgrades(type: String) -> Array:
	return Data.slot.upgrades.filter(
		func(upgrade: Dictionary) -> bool: return upgrade.type == type and upgrade.id in upgrades
	)


## Сумма купленных надбавок одного вида: "clean" или "coins".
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
	hero_hp = maxi(hero_hp - bite, 0)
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
	coins += int(Data.slot.wave_coins)
	Events.wave_ended.emit(cleared)
	Events.state_changed.emit()


func _finish(won: bool) -> void:
	phase = Phase.RESULT
	victory = won
	Events.wave_ended.emit(wave)
	Events.run_ended.emit(won)
	Events.state_changed.emit()
