extends Control
## Автомат: три барабана дают воина, его стихию и баф. Крутка стоит монет.
## Один барабан можно закрепить: он не крутится, но крутка дороже.

@onready var machine: SlotMachine = %Machine
@onready var message: Label = %Message
@onready var spin_button: Button = %SpinButton
@onready var sounds: SlotSounds = %Sounds
@onready var card: UnitCard = %UnitCard
@onready var coins_label: Label = %CoinsLabel
@onready var holds: Array[Node] = %Holds.get_children()

var spinning := false
var held := -1  ## Закреплённый барабан.
var result: Array[String] = []  ## Что стоит на барабанах: [воин, стихия, баф].

var _bump := 0.0


func _ready() -> void:
	spin_button.pressed.connect(press_spin)
	machine.landed.connect(_on_landed)
	machine.reel_stopped.connect(_on_reel_stopped)
	for reel in machine.reels:
		reel.ticked.connect(sounds.tick)
	for i in holds.size():
		holds[i].pressed.connect(hold.bind(i))
	Events.state_changed.connect(_refresh)
	Events.run_started.connect(_reset)
	Events.hideout_entered.connect(_reset)
	Events.run_ended.connect(func(_victory: bool) -> void: _reset())
	Events.unit_inspected.connect(func(unit: Dictionary) -> void: card.inspect(unit))
	Events.enemy_died.connect(func(_id: String, _gold: int, _coins: int) -> void: _bump = 1)
	_reset()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and not event.echo and event.physical_keycode == KEY_SPACE and is_visible_in_tree():
		press_spin()


func _process(delta: float) -> void:
	_bump = move_toward(_bump, 0, delta * 5)
	coins_label.scale = Vector2.ONE * (1 + 0.12 * _bump)


## Крутка с анимацией.
func start_spin() -> void:
	if not _roll():
		return
	spinning = true
	GameState.slot_busy = true
	message.text = "Крутим..."
	# Третий барабан тянет время, если вот-вот сложится тройка, а иногда просто дразнит.
	var tease: bool = Units.copies(SlotRules.unit(result)) == 2 or randf() < Data.slot.spin.fake_suspense
	machine.spin_to(result, held, tease and held != 2)
	sounds.play("start")
	Events.state_changed.emit()


## Крутка целиком за один вызов, без анимации. Для тестов.
func spin() -> void:
	if _roll():
		machine.clear_marks()
		machine.show_symbols(result)
		_give()


## Кнопка и пробел: крутить, а на ходу остановить барабаны.
func press_spin() -> void:
	if spinning:
		machine.finish()
	else:
		start_spin()


## Закрепить барабан или отпустить. Держать можно только один.
func hold(reel: int) -> void:
	if spinning or GameState.spins_made == 0:
		return
	held = -1 if held == reel else reel
	machine.held = held
	sounds.play("choose")
	_refresh()


func _roll() -> bool:
	if spinning or not GameState.use_spin(held >= 0):
		return false
	result = SlotRules.roll(result, held)
	return true


func _on_reel_stopped(reel: int) -> void:
	sounds.play("stop", 1.0 + reel * 0.12)
	if reel == 1 and machine.suspense:
		sounds.play("suspense")


func _on_landed() -> void:
	sounds.stop("suspense")
	if Units.copies(SlotRules.unit(result)) >= 2:
		sounds.play("line")
		machine.celebrate(50)
	elif Units.is_weak(SlotRules.unit(result).substance):
		sounds.play("choose", 0.6)
	else:
		sounds.play("win")
	_give()


## Отдать воина отряду. Автомат уже свободен, когда уходят сигналы.
func _give() -> void:
	spinning = false
	GameState.slot_busy = false
	var unit := SlotRules.unit(result)
	var color := Units.color(unit.substance)
	message.text = "%s = %s" % [Units.recipe(unit.substance), Units.info(unit.substance).name]
	message.add_theme_color_override("font_color", color.lightened(0.35))
	machine.rim = color.darkened(0.6) if Units.is_weak(unit.substance) else color
	card.show_new(unit)
	Events.unit_rolled.emit(result[0], result[1], result[2].trim_prefix("+"))
	Events.state_changed.emit()


## Новая карта или уход в хайдаут: незаконченная крутка пропадает вместе с картой.
func _reset() -> void:
	spinning = false
	GameState.slot_busy = false
	held = -1
	machine.held = -1
	sounds.stop_all()
	machine.clear_marks()
	machine.rim = SlotMachine.IDLE_RIM
	result = SlotRules.roll([], -1)
	machine.show_symbols(result)
	message.text = "Воин, стихия, баф"
	message.remove_theme_color_override("font_color")
	card.show_new({})
	_refresh()


func _refresh() -> void:
	coins_label.text = "Монеты: %d" % GameState.coins
	var price := GameState.spin_price(held >= 0)
	if spinning:
		spin_button.text = "Остановить"
	elif not GameState.has_free_cell():
		spin_button.text = "Нет свободных ячеек"
	elif GameState.coins < price:
		spin_button.text = "Нужно монет: %d" % price
	else:
		spin_button.text = "Крутить за %d (пробел)" % price
	spin_button.disabled = not spinning and not GameState.can_spin(held >= 0)
	for i in holds.size():
		holds[i].disabled = spinning or GameState.spins_made == 0
		holds[i].set_pressed_no_signal(i == held)
		holds[i].text = "Держим" if i == held else "Держать"
