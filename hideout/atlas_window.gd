class_name AtlasWindow
extends ColorRect
## Окно мап-девайса: атлас слева, выбранная карта справа.

signal map_chosen(id: String)

@onready var view: AtlasView = %View
@onready var open_button: Button = %OpenButton

var _reset_armed := false  ## Сброс срабатывает со второго нажатия.


func _ready() -> void:
	view.picked.connect(select)
	open_button.pressed.connect(func() -> void: map_chosen.emit(view.selected))
	%CloseAtlas.pressed.connect(hide)
	%SmearButton.pressed.connect(_on_smear)
	%WashButton.pressed.connect(_on_wash)
	%ResetButton.pressed.connect(_on_reset)
	gui_input.connect(_on_outside_input)
	visibility_changed.connect(_disarm_reset)
	Events.state_changed.connect(_on_state_changed)


func open(fresh: Array[String]) -> void:
	view.fresh = fresh
	show()
	select(fresh[0] if not fresh.is_empty() else _next_map())


func select(id: String) -> void:
	_disarm_reset()
	view.selected = id
	var map := Atlas.map(id)
	var open := Atlas.is_open(id)
	%Progress.text = "Пройдено карт: %d из %d" % [GameState.maps_done.size(), Atlas.maps().size()]
	_show_tar(map)
	%MapName.text = map.name
	%MapTier.text = "Тир %d" % map.tier
	%MapTier.add_theme_color_override("font_color", Atlas.color(int(map.tier)))
	%MapAbout.text = _about(map)
	%MapState.text = _state(map)
	open_button.disabled = not open
	open_button.text = "Открыть портал" if open else "Закрыта"


## Что предложить сразу: первую открытую непройденную карту, иначе начальную.
func _next_map() -> String:
	for map: Dictionary in Atlas.maps():
		if Atlas.is_open(map.id) and not Atlas.is_done(map.id):
			return map.id
	return Data.atlas.start


func _about(map: Dictionary) -> String:
	var level: Dictionary = Data.waves.difficulties[Data.map_level(map.id)]
	var lines: Array[String] = ["Волн: %d" % GameState.last_wave()]
	for change: Array in [["Здоровье врагов", level.hp], ["Урон врагов", level.damage], ["Золото", level.gold]]:
		var percent := roundi((change[1] - 1) * 100)
		lines.append("%s: %s" % [change[0], "обычное" if percent == 0 and change[0] != "Урон врагов" else "обычный" if percent == 0 else "%+d%%" % percent])
	if Atlas.tar_for_win(map.id) > 0:
		lines.append("Дёготь за победу: %d" % Atlas.tar_for_win(map.id))
	return "\n".join(lines)


func _show_tar(map: Dictionary) -> void:
	%Tar.visible = map.tier >= Data.atlas.tar.from_tier
	var mods := Atlas.mods(map.id)
	var full: bool = mods.size() >= Data.atlas.tar.max_mods
	%TarCount.text = "Адский дёготь: %d" % GameState.tar
	%SmearButton.text = "%s за %d" % ["Перемазать" if full else "Намазать", Data.atlas.tar.price]
	%SmearButton.disabled = not Atlas.can_smear(map.id)
	%WashButton.visible = not mods.is_empty()
	var lines: Array[String] = []
	for mod: Dictionary in mods:
		lines.append("%s: %s" % [mod.name, mod_text(mod)])
	if lines.is_empty():
		lines.append("Намажь карту, и она получит случайное усиление: играть труднее, награда больше. Усилений бывает до %d, держатся они до победы." % Data.atlas.tar.max_mods)
	%Mods.text = "\n".join(lines)


static func mod_text(mod: Dictionary) -> String:
	var parts: Array[String] = []
	for change: Array in [["hp", "здоровье врагов"], ["damage", "урон врагов"], ["speed", "скорость врагов"], ["attack_speed", "частота ударов врагов"], ["gold", "золото"]]:
		if mod.has(change[0]):
			parts.append("%s %+d%%" % [change[1], roundi((mod[change[0]] - 1) * 100)])
	for change: Array in [["spins", "крутки на старте"], ["tar", "дёготь"]]:
		if mod.has(change[0]):
			parts.append("%s %+d" % [change[1], mod[change[0]]])
	return ", ".join(parts)


## Прогресс мог измениться снаружи, например из твикера.
func _on_state_changed() -> void:
	if visible:
		select(view.selected)


func _on_smear() -> void:
	if Atlas.smear(view.selected):
		view.splash(view.selected)
	select(view.selected)


func _on_wash() -> void:
	Atlas.wash(view.selected)
	select(view.selected)


func _state(map: Dictionary) -> String:
	if not Atlas.is_open(map.id):
		var sources: Array[String] = []
		for other: Dictionary in Atlas.maps():
			if map.id in other.opens:
				sources.append(other.name)
		return "Чтобы открыть, пройди: " + " или ".join(sources)
	if Atlas.is_done(map.id):
		return "Пройдена, можно зайти ещё раз"
	var next: Array[String] = []
	for id: String in map.opens:
		if not Atlas.is_open(id):
			next.append("%s (Т%d)" % [Atlas.map(id).name, Atlas.map(id).tier])
	return "Победа откроет: " + ", ".join(next) if not next.is_empty() else "Новых карт за ней нет"


func _on_reset() -> void:
	if not _reset_armed:
		_reset_armed = true
		%ResetButton.text = "Точно стереть всё?"
		return
	GameState.reset_progress()
	Atlas.refresh_levels()
	open([])


func _disarm_reset() -> void:
	_reset_armed = false
	%ResetButton.text = "Начать игру сначала"


func _on_outside_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		hide()
