extends Control
## Полигон барабанщика: герой в центре, башни-заглушки вокруг, мишени ходят по дорожке.

const TOWERS := [
	{ "shape": "triangle", "color": "#6fd0ff" }, { "shape": "hexagon", "color": "#c08bff" },
	{ "shape": "square", "color": "#ff7a45" }, { "shape": "diamond", "color": "#7be08a" },
	{ "shape": "triangle", "color": "#ffd95a" }, { "shape": "hexagon", "color": "#ff6f91" },
	{ "shape": "square", "color": "#6fd0ff" }, { "shape": "diamond", "color": "#c08bff" },
]
const TARGETS := 14

var _damage := { false: 0.0, true: 0.0 }
var _seconds := { false: 0.0, true: 0.0 }
var _pulse := 0.0
var _stats := Label.new()
var _play := Button.new()
var _cover := ColorRect.new()

@onready var drummer: Drummer = $Field/Drummer
@onready var towers: Node2D = $Field/Towers
@onready var targets: Node2D = $Field/Targets
@onready var shots: Node2D = $Field/Shots


func _ready() -> void:
	for i in TARGETS:
		var target := DrummerTestTarget.new()
		target.place = float(i) / TARGETS
		targets.add_child(target)
	for i in TOWERS.size():
		var tower := DrummerTestTower.new()
		tower.look = TOWERS[i]
		tower.targets = targets
		# Под «Яростью» выходит ровно один залп на каждый удар бочки.
		tower.interval = drummer.chart.to_seconds(1 + drummer.effects.effects.rage.strength)
		tower.position = Vector2.from_angle(TAU * (i + 0.5) / TOWERS.size()) * Vector2(262, 142)
		tower.fired.connect(_on_fired)
		towers.add_child(tower)
	drummer.struck.connect(func(power: float, _word: String) -> void: _pulse = maxf(_pulse, power))
	_build_panel()
	_build_cover()


func _process(delta: float) -> void:
	_pulse = move_toward(_pulse, 0, delta * 3)
	if drummer.clock.is_running():
		_seconds[drummer.buffed] += delta
	_stats.text = "Урон башен в секунду\nобычно: %s\nпод бафом: %s" % [_rate(false), _rate(true)]
	queue_redraw()


func _rate(buffed: bool) -> String:
	return "ещё не было" if _seconds[buffed] < 0.5 else str(roundi(_damage[buffed] / _seconds[buffed]))


func _on_fired(tower: DrummerTestTower, target: DrummerTestTarget, damage: float) -> void:
	if drummer.clock.is_running():
		_damage[drummer.buffed] += damage
	target.hurt(damage)
	var beam := Line2D.new()
	beam.points = [tower.position + Vector2(0, -8), target.position]
	beam.width = 9 if drummer.buffed else 4
	beam.default_color = Color.html(tower.look.color)
	shots.add_child(beam)
	var tween := beam.create_tween()
	tween.tween_property(beam, "width", 0.0, 0.18)
	tween.tween_callback(beam.queue_free)


func _restart(from_beat: float) -> void:
	drummer.start(from_beat)
	_play.text = "Остановить музыку"


func _toggle() -> void:
	if drummer.clock.is_running():
		drummer.stop()
		_play.text = "Включить музыку"
	else:
		_restart(0)


func _build_panel() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(956, 24)
	panel.custom_minimum_size = Vector2(300, 0)
	add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	panel.add_child(column)
	_play.text = "Остановить музыку"
	_play.pressed.connect(_toggle)
	column.add_child(_play)
	var skip := Button.new()
	skip.text = "Сразу к «тун-тун-тун»"
	skip.pressed.connect(func() -> void: _restart(drummer.chart.phase_start("signal") - 4))
	column.add_child(skip)
	var label := Label.new()
	label.text = "Что даёт «тудун» (примеры)"
	column.add_child(label)
	var choice := OptionButton.new()
	for id: String in drummer.effects.effects:
		choice.add_item(drummer.effects.effects[id].name)
	choice.item_selected.connect(func(index: int) -> void:
		drummer.effect_id = drummer.effects.effects.keys()[index]
		_damage[true] = 0.0
		_seconds[true] = 0.0)
	column.add_child(choice)
	_add_slider(column, "Громкость: %d%%", 0, 100, 80, func(value: float) -> void: drummer.clock.player.volume_db = linear_to_db(value / 100))
	_add_slider(column, "Тряска экрана: %d%%", 0, 200, 100, func(value: float) -> void: drummer.shake_scale = value / 100)
	_add_slider(column, "Звук опаздывает на %d мс", -100, 400, 0, func(value: float) -> void: drummer.clock.sound_delay = value / 1000)
	var hint := Label.new()
	hint.text = "Последний ползунок нужен, если в Bluetooth-наушниках удар слышен позже, чем виден."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 13)
	column.add_child(hint)
	column.add_child(HSeparator.new())
	column.add_child(_stats)


func _add_slider(column: VBoxContainer, text: String, from: float, to: float, value: float, apply: Callable) -> void:
	var label := Label.new()
	var slider := HSlider.new()
	slider.min_value = from
	slider.max_value = to
	slider.step = 5
	var update := func(now: float) -> void:
		label.text = text % now
		apply.call(now)
	slider.value_changed.connect(update)
	slider.value = value
	update.call(value)
	slider.focus_mode = Control.FOCUS_NONE
	column.add_child(label)
	column.add_child(slider)


## Браузер разрешает звук только после нажатия, поэтому полигон начинается с кнопки.
func _build_cover() -> void:
	_cover.color = Color(0.05, 0.02, 0.04, 0.78)
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cover.z_index = 50
	add_child(_cover)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cover.add_child(center)
	var button := Button.new()
	button.text = "Врубить музыку"
	button.add_theme_font_size_override("font_size", 40)
	button.pressed.connect(func() -> void:
		_cover.queue_free()
		_restart(0))
	center.add_child(button)


func _draw() -> void:
	var middle: Vector2 = $Field.position
	draw_rect(Rect2(-60, -60, 1400, 840), Color("1a0b14").lerp(Color("4a1424"), _pulse * (0.9 if drummer.buffed else 0.35)))
	draw_set_transform(middle, 0, DrummerTestTarget.PATH_SIZE)
	draw_circle(Vector2.ZERO, 1.1, Color("5a1c2c"))
	draw_circle(Vector2.ZERO, 0.9, Color("2c1019").lerp(Color("5f2418"), _pulse * 0.8 if drummer.buffed else 0.0))
	draw_set_transform(Vector2.ZERO)
	for i in 48:
		draw_circle(middle + DrummerTestTarget.point(i / 48.0) * 1.1, 3, Color(Drummer.GOLD, 0.35 + 0.65 * _pulse if (i % 2 == 0) == (_pulse > 0.3) else 0.25))
