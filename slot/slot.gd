extends Control
## Автомат: крутка заполняет поле 3×3 и всегда даёт героя.
## Линия даёт героя с двумя звёздами, без линии приходит тот, чьих символов больше.

enum State { IDLE, SPINNING, CHOOSING }

@onready var machine: SlotMachine = %Machine
@onready var message: Label = %Message
@onready var cards: HBoxContainer = %Cards
@onready var spin_button: Button = %SpinButton
@onready var charge_bar: ChargeBar = %ChargeBar
@onready var pool_note: Label = %PoolNote
@onready var sounds: SlotSounds = %Sounds

var state := State.IDLE
var board: Array[String] = []
var rarity := "common"
var result: Dictionary = {}

var _choice_left := 0.0  ## Секунд на выбор героя, пока идёт бой.
var _dry_spins := 0  ## Сколько круток подряд не было эпической рамки.


func _ready() -> void:
	spin_button.pressed.connect(press_spin)
	machine.landed.connect(_on_landed)
	machine.reel_stopped.connect(_on_reel_stopped)
	machine.cell_clicked.connect(_on_cell_clicked)
	for reel in machine.reels:
		reel.ticked.connect(sounds.tick)
	Events.state_changed.connect(_refresh)
	Events.run_started.connect(_reset)
	Events.hideout_entered.connect(_reset)
	Events.run_ended.connect(func(_victory: bool) -> void: _reset())
	Events.spin_charged.connect(_on_spin_charged)
	_reset()
	_refresh()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and not event.echo and event.physical_keycode == KEY_SPACE and is_visible_in_tree():
		press_spin()


## В бою выбирать вечно нельзя: время вышло, приходит тот, кого в отряде больше.
func _process(delta: float) -> void:
	if state != State.CHOOSING or GameState.phase != GameState.Phase.BATTLE:
		return
	_choice_left -= delta / Engine.time_scale  # Скорость ×2 не отнимает время на выбор.
	message.text = "Поровну. Выбери героя: %d" % ceili(_choice_left)
	if _choice_left <= 0:
		choose(_favourite())


## Крутка с анимацией.
func start_spin() -> void:
	if not _roll():
		return
	state = State.SPINNING
	GameState.slot_busy = true
	_clear_cards()
	message.text = "%s рамка" % _rarity_word()
	machine.spin_to(board, GameState.slot_symbols(), Data.rarity_color(rarity))
	sounds.play("start")
	if rarity != "common":
		sounds.play("frame_" + rarity)
	Events.state_changed.emit()


## Крутка целиком за один вызов, без анимации. При равенстве берёт того, кого в отряде больше.
func spin() -> void:
	if not _roll():
		return
	machine.clear_marks()
	machine.rim = Data.rarity_color(rarity)
	machine.show_board(board, GameState.slot_symbols())
	if result.lines:
		_give_lines()
	else:
		_give_single(_favourite())


func choose(id: String) -> void:
	if state != State.CHOOSING or id not in result.leaders:
		return
	sounds.play("choose")
	_give_single(id)


func _roll() -> bool:
	if state != State.IDLE or not GameState.use_spin():
		return false
	board = SlotRules.roll_board(GameState.slot_symbols())
	rarity = SlotRules.roll_rarity(GameState.frame_weights(), _dry_spins)
	_dry_spins = 0 if rarity == "epic" else _dry_spins + 1
	result = SlotRules.read(board)
	return true


## Из равных тот, кого в отряде больше: так ближе слияние.
func _favourite() -> String:
	var favourite: String = result.leaders[0]
	for id: String in result.leaders:
		if _in_squad(id) > _in_squad(favourite):
			favourite = id
	return favourite


func _on_spin_charged() -> void:
	charge_bar.flash()
	if is_visible_in_tree():
		sounds.play("charged")


## Кнопка слота, кнопка на поле и пробел: крутить, а на ходу остановить барабаны.
func press_spin() -> void:
	if state == State.SPINNING:
		machine.finish()
	else:
		start_spin()


func _on_reel_stopped(reel: int) -> void:
	sounds.play("stop", 1.0 + reel * 0.12)
	var pairs := SlotRules.suspense_cells(board)
	if reel == 1 and machine.reels[2].spinning and pairs:
		machine.mark(pairs)
		machine.suspense = true
		message.text = "Почти линия..."
		sounds.play("suspense")


func _on_landed() -> void:
	sounds.stop("suspense")
	if result.lines:
		_give_lines()
		sounds.play("line")
		machine.celebrate(90 if rarity == "epic" else 45)
	elif result.leaders.size() == 1:
		_give_single(result.leaders[0])
		sounds.play("win")
		if rarity == "epic":
			machine.celebrate(30)
	else:
		_ask()


func _ask() -> void:
	state = State.CHOOSING
	_choice_left = Data.slot.battle_choice_time
	message.text = "Поровну. Выбери героя"
	var cells: Array[int] = []
	for id: String in result.leaders:
		cells.append_array(SlotRules.cells_with(board, id))
		var card := SlotCard.hero(id, 1, Data.rarity_color(rarity), "в отряде: %d" % _in_squad(id))
		cards.add_child(card.choosable(choose.bind(id)))
	machine.mark(cells, [], true)
	sounds.play("ask")
	_refresh()


func _on_cell_clicked(cell: int) -> void:
	if state == State.CHOOSING:
		choose(board[cell])


func _give_lines() -> void:
	var cells: Array[int] = []
	var heroes: Array[String] = []
	for line: Array in result.lines:
		heroes.append(board[line[0]])
		for cell: int in line:
			if cell not in cells:
				cells.append(cell)
	machine.mark(cells + _boost_cells(), result.lines)
	var text := "Линия! Сразу две звезды" if heroes.size() == 1 else "Линий: %d, героев тоже %d" % [heroes.size(), heroes.size()]
	_give(heroes, int(Data.slot.line_stars), text)


func _give_single(id: String) -> void:
	machine.mark(SlotRules.cells_with(board, id) + _boost_cells())
	var count: int = result.counts[id]
	var why := "Твой выбор" if result.leaders.size() > 1 else "На поле больше всех: %d из 9" % count
	_give([id], 1, why)


## Отдать всё, что выпало, отряду. Автомат уже свободен, когда уходят сигналы.
func _give(heroes: Array[String], stars: int, text: String) -> void:
	state = State.IDLE
	GameState.slot_busy = false
	message.text = text
	_clear_cards()
	for id in heroes:
		cards.add_child(SlotCard.hero(id, stars, Data.rarity_color(rarity), Data.slot.rarity[rarity].name))
	for i in int(result.boosts):
		var boost: String = Data.boosts.boosts.keys().pick_random()
		var full := GameState.boost_stock.size() >= int(Data.boosts.stock_limit)
		cards.add_child(SlotCard.boost(boost, "запас полон" if full else "в запас"))
		Events.boost_rolled.emit(boost)
	if result.boosts > 0 and machine.is_visible_in_tree():
		sounds.play("boost")
	for id in heroes:
		Events.hero_rolled.emit(id, stars, rarity)
	Events.state_changed.emit()


## Новая карта или уход в хайдаут: незаконченная крутка пропадает вместе с картой.
func _reset() -> void:
	state = State.IDLE
	GameState.slot_busy = false
	_dry_spins = 0
	result = {}
	sounds.stop_all()
	machine.clear_marks()
	machine.rim = SlotMachine.IDLE_RIM
	board = SlotRules.roll_board(GameState.slot_symbols())
	machine.show_board(board, GameState.slot_symbols())
	message.text = "Крути, чтобы собрать отряд"
	_clear_cards()


func _clear_cards() -> void:
	for card in cards.get_children():
		cards.remove_child(card)
		card.queue_free()


func _refresh() -> void:
	match state:
		State.SPINNING:
			spin_button.text = "Остановить"
			spin_button.disabled = false
		State.CHOOSING:
			spin_button.text = "Сначала выбери героя"
			spin_button.disabled = true
		_:
			spin_button.text = "Крутить (осталось %d)" % GameState.spins if GameState.spins > 0 else "Круток нет"
			spin_button.disabled = not GameState.can_spin()
	var left := int(Data.slot.epic_guarantee) - _dry_spins
	pool_note.text = "Следующая рамка точно эпическая" if left == 1 else "Круток до гарантии эпической рамки: %d" % left


## Символы усиления подсвечены, только если их хватило на усиление.
func _boost_cells() -> Array[int]:
	return SlotRules.cells_with(board, SlotRules.BOOST) if result.boosts > 0 else ([] as Array[int])


func _in_squad(id: String) -> int:
	return GameState.squad.filter(func(unit: Dictionary) -> bool: return unit.id == id).size()


func _rarity_word() -> String:
	return { "common": "Обычная", "rare": "Редкая", "epic": "Эпическая" }[rarity]
