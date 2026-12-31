extends Control
## Главный экран: собирает части вместе и ведёт игрока по кругу
## хайдаут -> слот -> волна -> итог -> хайдаут.

const CHEATS := "res://cheats/cheats.gd"  ## Твикер. Нет папки, нет и твикера.

@onready var wave_label: Label = %WaveLabel
@onready var gold_label: Label = %GoldLabel
@onready var speed_button: Button = %SpeedButton
@onready var start_button: Button = %StartButton
@onready var result_screen: Control = %ResultScreen
@onready var map_screen: Control = %Map
@onready var hideout: Hideout = %Hideout


func _ready() -> void:
	# Сохраняет только настоящая игра. Автотесты и тестовые сцены чужой прогресс не трогают.
	if get_tree().current_scene == self:
		add_child(SaveFile.new())
	%VersionLabel.text = "v" + str(ProjectSettings.get_setting("application/config/version"))
	start_button.pressed.connect(GameState.start_wave)
	speed_button.toggled.connect(func(_fast: bool) -> void: _refresh())
	var drummer: Drummer = $Map/Squad.hero.drummer
	drummer.beat_bar = %BeatBar
	%BeatBar.chart = drummer.chart
	%MusicPanel.add_child(BeatSettings.new(drummer))
	%MusicButton.toggled.connect(func(open: bool) -> void: %MusicPanel.visible = open)
	%RestartButton.pressed.connect(func() -> void: _new_run(GameState.difficulty))
	%ToHideoutButton.pressed.connect(GameState.enter_hideout)
	%LeaveButton.pressed.connect(GameState.enter_hideout)
	Events.map_entered.connect(_new_run)
	add_child(BagWindow.new())
	$Map/View/Arena.add_child(DemonFx.new())
	Events.state_changed.connect(_refresh)
	Events.run_ended.connect(_show_result)
	if ResourceLoader.exists(CHEATS):
		add_child(load(CHEATS).new())
	GameState.enter_hideout()


func _new_run(difficulty: int) -> void:
	result_screen.hide()
	GameState.start_run(difficulty)


func _refresh() -> void:
	var in_hideout := GameState.phase == GameState.Phase.HIDEOUT
	hideout.visible = in_hideout
	map_screen.visible = not in_hideout
	# Ускоряется только бой на карте, прогулка по хайдауту всегда обычная.
	Engine.time_scale = 2.0 if speed_button.button_pressed and not in_hideout else 1.0
	speed_button.text = "Скорость ×2" if speed_button.button_pressed else "Скорость ×1"
	wave_label.text = "Волна %d из %d   %s" % [GameState.wave, GameState.last_wave(), Data.waves.difficulties[GameState.difficulty].name]
	gold_label.text = "Золото: %d" % GameState.gold
	start_button.disabled = GameState.phase != GameState.Phase.PREP
	start_button.text = "Волна %d" % GameState.wave if start_button.disabled else "Начать\nволну %d" % GameState.wave


func _show_result(victory: bool) -> void:
	%ResultTitle.text = "Победа!" if victory else "Главный герой пал"
	var passed := GameState.wave if victory else GameState.wave - 1
	%ResultText.text = "Пройдено волн: %d из %d\nЗолота за карту: %d" % [passed, GameState.last_wave(), GameState.run_gold]
	if not GameState.run_items.is_empty():
		%ResultText.text += "\nНайдено: " + ", ".join(GameState.run_items.map(func(item: Dictionary) -> String: return Items.info(item).name))
	if GameState.upgrades.size() < Data.slot.upgrades.size():
		var missing := GameState.upgrade_price() - GameState.gold
		%ResultText.text += "\n\nХватает на улучшение у Механика!" if missing <= 0 else "\n\nДо улучшения у Механика: %d" % missing
	result_screen.show()
