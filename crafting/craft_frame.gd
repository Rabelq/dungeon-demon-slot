class_name CraftFrame
extends ColorRect
## Окно NPC во весь экран: затемнение, панель, заголовок, реплика и кнопка «Закрыть».
## Хайдаут зовёт open(), закрывается окно само через hide().

const GOLD := Color("f2b84b")
const QUIET := Color(0.8, 0.7, 0.68)

var body := VBoxContainer.new()


func _init(title := "", line := "", width := 1000.0) -> void:
	color = Color(0.04, 0.015, 0.03, 0.6)
	set_anchors_preset(PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.set_anchors_preset(PRESET_FULL_RECT)
	center.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = width
	center.add_child(panel)
	body.add_theme_constant_override("separation", 12)
	panel.add_child(body)
	var header := HBoxContainer.new()
	var name_label := label(title, 30, GOLD)
	name_label.size_flags_horizontal = SIZE_EXPAND_FILL
	header.add_child(name_label)
	var close := Button.new()
	close.text = "Закрыть"
	close.focus_mode = FOCUS_NONE
	close.pressed.connect(hide)
	header.add_child(close)
	body.add_child(header)
	body.add_child(label(line, 17, QUIET))


func _ready() -> void:
	gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			hide())
	Events.state_changed.connect(func() -> void:
		if visible:
			refresh())


func open() -> void:
	show()
	refresh()


## Показать, что изменилось. Каждое окно пишет своё.
func refresh() -> void:
	pass


static func label(text: String, font_size := 17, font_color := Color("f6e6c8")) -> Label:
	var made := Label.new()
	made.text = text
	made.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	made.add_theme_font_size_override("font_size", font_size)
	made.add_theme_color_override("font_color", font_color)
	return made
