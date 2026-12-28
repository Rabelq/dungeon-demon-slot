extends Node
## Состояние игры и ход карты: хайдаут, подготовка, волна, итог.

enum Phase { PREP, BATTLE, RESULT, HIDEOUT }

var phase := Phase.PREP
var difficulty := 0
var wave := 1  ## Волна, которая идёт или начнётся следующей.
var spins := 0
var charge := 0  ## Убийств с последней заряженной крутки.
var charged_spins := 0  ## Сколько круток на этой карте дали убийства.
var run_gold := 0  ## Золото, заработанное на этой карте.
var victory := false
var slot_busy := false  ## Барабаны крутятся или игрок выбирает героя. Меняет только слот.

# Копится между картами.
var gold := 0
var upgrades: Array[String] = []
var maps_done: Array[String] = []  ## Пройденные карты атласа.
var tar := 0  ## Адский дёготь, им мажут карты.
var map_mods: Dictionary = {}  ## Намазанные карты: { карта: [усиления] }.

# Меняет только отряд. Боец: { id, stars, rarity, boosts }, павший в этой волне ещё и fallen.
var squad: Array[Dictionary] = []
var boost_stock: Array[String] = []


func _ready() -> void:
	Events.enemy_died.connect(_on_enemy_died)
	Events.wave_cleared.connect(_on_wave_cleared)
	Events.main_hero_died.connect(_on_main_hero_died)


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
	charge = 0
	charged_spins = 0
	victory = false
	slot_busy = false
	squad.clear()
	boost_stock.clear()
	spins = int(Data.slot.start_spins)
	for upgrade in owned_upgrades("spins"):
		spins += int(upgrade.value)
	spins = maxi(spins + int(Data.waves.difficulties[difficulty].get("spins", 0)), 1)
	Events.run_started.emit()
	Events.state_changed.emit()


func start_wave() -> void:
	if phase != Phase.PREP or slot_busy:
		return
	phase = Phase.BATTLE
	Events.wave_started.emit(wave)
	Events.state_changed.emit()


func can_spin() -> bool:
	return phase in [Phase.PREP, Phase.BATTLE] and spins > 0 and not slot_busy


## Сколько убийств нужно на следующую крутку. С каждой заряженной круткой больше.
func charge_need() -> int:
	return int(Data.slot.charge.first) + charged_spins * int(Data.slot.charge.growth)


## Слот вызывает это перед каждой круткой. false значит, что крутить нельзя.
func use_spin() -> bool:
	if not can_spin():
		return false
	spins -= 1
	Events.state_changed.emit()
	return true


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


## Набор символов слота с учётом купленных замен: { символ: сколько штук }.
func slot_symbols() -> Dictionary:
	var symbols: Dictionary = Data.slot.symbols.duplicate()
	for upgrade in owned_upgrades("swap"):
		symbols[upgrade.from] -= 1
		symbols[upgrade.to] += 1
	return symbols


## Шансы рамки с учётом улучшения: { редкость: вес }.
func frame_weights() -> Dictionary:
	var better := owned_upgrades("frame")
	return Data.slot.frame if better.is_empty() else better.back().value


func _on_enemy_died(_enemy_id: String, amount: int) -> void:
	if phase != Phase.BATTLE:
		return
	charge += 1
	var charged := charge >= charge_need()
	if charged:
		charge = 0
		charged_spins += 1
		spins += 1
	add_gold(amount)
	if charged:
		Events.spin_charged.emit()


func _on_wave_cleared(cleared: int) -> void:
	if phase != Phase.BATTLE or cleared != wave:
		return
	if wave == last_wave():
		_finish(true)
		return
	phase = Phase.PREP
	wave += 1
	spins += int(Data.slot.spins_per_wave)
	Events.wave_ended.emit(cleared)
	Events.state_changed.emit()


func _on_main_hero_died() -> void:
	if phase == Phase.BATTLE:
		_finish(false)


func _finish(won: bool) -> void:
	phase = Phase.RESULT
	victory = won
	Events.wave_ended.emit(wave)
	Events.run_ended.emit(won)
	Events.state_changed.emit()
