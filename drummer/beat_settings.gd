class_name BeatSettings
extends VBoxContainer
## Ползунки музыки и тряски. Выбор игрока хранится отдельно от прогресса.

const PATH := "user://settings.cfg"
const VOLUME := 80.0

var _drummer: Drummer
var _file := ConfigFile.new()


func _init(drummer: Drummer) -> void:
	_drummer = drummer


func _ready() -> void:
	_file.load(PATH)
	_add("volume", "Громкость музыки: %d%%", 0, 100, VOLUME, func(value: float) -> void: _drummer.clock.player.volume_db = linear_to_db(value / 100))
	_add("shake", "Тряска экрана: %d%%", 0, 200, float(_drummer.effects.shake) * 100, func(value: float) -> void: _drummer.shake_scale = value / 100)
	_add("delay", "Звук опаздывает на %d мс", -100, 400, 0, func(value: float) -> void: _drummer.clock.sound_delay = value / 1000)
	var hint := Label.new()
	hint.text = "Последний ползунок нужен, если в Bluetooth-наушниках удар слышен позже, чем виден."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 13)
	add_child(hint)


func _add(key: String, text: String, from: float, to: float, usual: float, apply: Callable) -> void:
	var label := Label.new()
	var slider := HSlider.new()
	slider.min_value = from
	slider.max_value = to
	slider.step = 5
	slider.focus_mode = Control.FOCUS_NONE
	slider.value = _file.get_value("beat", key, usual)
	label.text = text % slider.value
	apply.call(slider.value)
	slider.value_changed.connect(func(value: float) -> void:
		label.text = text % value
		apply.call(value)
		_file.set_value("beat", key, value)
		_file.save(PATH))
	add_child(label)
	add_child(slider)
