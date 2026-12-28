extends Control
## Главный экран: собирает части вместе и ведёт игрока по кругу
## слот -> волна -> итог -> магазин -> новая карта.

@onready var wave_label: Label = %WaveLabel
@onready var gold_label: Label = %GoldLabel
@onready var speed_button: Button = %SpeedButton
@onready var start_button: Button = %StartButton
@onready var result_screen: Control = %ResultScreen
@onready var shop_screen: Control = %ShopScreen


func _ready() -> void:
	%VersionLabel.text = "v" + str(ProjectSettings.get_setting("application/config/version"))
	start_button.pressed.connect(GameState.start_wave)
	speed_button.toggled.connect(_on_speed_toggled)
	%RestartButton.pressed.connect(func() -> void: _new_run(GameState.difficulty))
	%ToShopButton.pressed.connect(_show_shop)
	for i in Data.waves.difficulties.size():
		var button := Button.new()
		button.text = "Новая карта\n%s" % Data.waves.difficulties[i].name
		button.custom_minimum_size = Vector2(0, 64)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_new_run.bind(i))
		%NewRunButtons.add_child(button)
	Events.state_changed.connect(_refresh)
	Events.run_ended.connect(_show_result)
	_new_run(0)


func _new_run(difficulty: int) -> void:
	result_screen.hide()
	shop_screen.hide()
	GameState.start_run(difficulty)


func _refresh() -> void:
	wave_label.text = "Волна %d из %d   %s" % [GameState.wave, GameState.last_wave(), Data.waves.difficulties[GameState.difficulty].name]
	gold_label.text = "Золото: %d" % GameState.gold
	%ShopGold.text = gold_label.text
	start_button.visible = GameState.phase == GameState.Phase.PREP
	start_button.text = "Начать волну %d" % GameState.wave


func _on_speed_toggled(fast: bool) -> void:
	Engine.time_scale = 2.0 if fast else 1.0
	speed_button.text = "Скорость ×2" if fast else "Скорость ×1"


func _show_result(victory: bool) -> void:
	%ResultTitle.text = "Победа!" if victory else "Главный герой пал"
	var passed := GameState.wave if victory else GameState.wave - 1
	%ResultText.text = "Пройдено волн: %d из %d\nЗолота за карту: %d" % [passed, GameState.last_wave(), GameState.run_gold]
	result_screen.show()


func _show_shop() -> void:
	result_screen.hide()
	shop_screen.show()
