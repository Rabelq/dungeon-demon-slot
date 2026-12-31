class_name ItemsWindow
extends ColorRect
## Окно с вещами. Гардероб показывает надетое, сумку и стеш, стеш: сумку и стеш, сумка на карте: надетое и сумку.
## Открывают через open(), закрывают через hide().

const STASH_COLUMNS := 8
const HINT := "Тяни вещь мышью. Двойное нажатие: надеть или переложить."

@export var title := "Гардероб"
@export var line := "Встань к зеркалу, рогатый. Посмотрим, на что ты способен."
@export var with_worn := true
@export var with_stash := true

var cells: Array[ItemCell] = []
var picked: Array = []  ## Место выбранной вещи.

var _name := Label.new()
var _about := Label.new()
var _use := Button.new()
var _sell := Button.new()
var _note := Label.new()
var _beat := Label.new()
var _sell_armed := false  ## Дорогая вещь продаётся со второго нажатия.


func _ready() -> void:
	color = Color(0.04, 0.015, 0.03, 0.72)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	center.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var box := _box(VBoxContainer.new(), 10, panel)
	var header := _box(HBoxContainer.new(), 12, box)
	var name_label := _label(title, 30, Art.GOLD, header)
	name_label.add_theme_font_override("font", Art.TITLE)
	name_label.size_flags_horizontal = SIZE_EXPAND_FILL
	_button("Закрыть", hide, header)
	_label(line, 16, Color("ccb2ad"), box)
	var columns := _box(HBoxContainer.new(), 22, box)
	var left := _box(VBoxContainer.new(), 10, columns)
	if with_worn:
		left.add_child(_doll())
	_label("Сумка: берёшь с собой на карту", 15, Color("ccb2ad"), left)
	var bag := _box(GridContainer.new(), 8, left) as GridContainer
	bag.columns = 4
	for i in int(Data.items.bag_size):
		bag.add_child(_cell(["bag", i]))
	if with_stash:
		var right := _box(VBoxContainer.new(), 10, columns)
		_label("Стеш", 15, Color("ccb2ad"), right)
		var stash := _box(GridContainer.new(), 6, right) as GridContainer
		stash.columns = STASH_COLUMNS
		for i in int(Data.items.stash_size):
			stash.add_child(_cell(["stash", i]))
		_button("Разложить по редкости", _sort, right)
	box.add_child(_details())
	gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			hide())
	Events.state_changed.connect(_refresh)
	_refresh()


func open() -> void:
	_pick([])
	show()


func _unhandled_key_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
		hide()
		get_viewport().set_input_as_handled()


## Барабанщик, по бокам от него четыре места для одежды.
func _doll() -> Control:
	var doll := Control.new()
	doll.custom_minimum_size = Vector2(330, 236)
	doll.draw.connect(func() -> void:
		Look.box(doll, "cell", Rect2(Vector2.ZERO, doll.size))
		var demon := Items.demon()
		var light := Color("ff5a3a") if demon.is_empty() else Color.html(demon.color)
		Art.dot(doll, Art.Dot.GLOW, Vector2(165, 150), Vector2(300, 220), Color(light, 0.5))
		Art.hero(doll, Vector2(165, 186), 58, 0.5, 0.5))
	Events.state_changed.connect(doll.queue_redraw)
	var spots := { "mask": Vector2(10, 14), "coat": Vector2(10, 150), "sticks": Vector2(248, 14), "drums": Vector2(248, 150) }
	for id: String in spots:
		var cell := _cell(["worn", id], 72)
		cell.position = spots[id]
		doll.add_child(cell)
	return doll


func _details() -> Control:
	var box := _box(HBoxContainer.new(), 16, null)
	box.custom_minimum_size.y = 128
	var text := _box(VBoxContainer.new(), 2, box)
	text.size_flags_horizontal = SIZE_EXPAND_FILL
	for label: Label in [_name, _about, _note, _beat]:
		text.add_child(label)
	_name.add_theme_font_size_override("font_size", 20)
	_about.add_theme_font_size_override("font_size", 15)
	_note.add_theme_font_size_override("font_size", 15)
	_note.add_theme_color_override("font_color", Color("ff9a7a"))
	_beat.add_theme_font_size_override("font_size", 14)
	_beat.add_theme_color_override("font_color", Color("ccb2ad"))
	_beat.visible = with_worn
	var buttons := _box(VBoxContainer.new(), 8, box)
	for button: Button in [_use, _sell]:
		button.focus_mode = FOCUS_NONE
		button.custom_minimum_size.x = 210
		buttons.add_child(button)
	_use.pressed.connect(func() -> void: _move_quick(picked))
	_sell.pressed.connect(_on_sell)
	return box


func _cell(place: Array, side := 66.0) -> ItemCell:
	var cell := ItemCell.new(place, side)
	cell.looked.connect(func(from: ItemCell) -> void: _pick(from.place))
	cell.quick.connect(func(from: ItemCell) -> void: _move_quick(from.place))
	cell.refused.connect(func(why: String) -> void: _note.text = why)
	cells.append(cell)
	return cell


func _pick(place: Array) -> void:
	picked = place
	_sell_armed = false
	_note.text = ""
	_refresh()


func _refresh() -> void:
	var item: Dictionary = {} if picked.is_empty() else Items.at(picked)
	for cell in cells:
		cell.picked = not item.is_empty() and cell.place == picked
	_use.visible = not item.is_empty()
	_sell.visible = not item.is_empty()
	_beat.text = "Сейчас на «тудун»: " + _beat_text()
	if item.is_empty():
		_name.text = "Выбери вещь"
		_name.remove_theme_color_override("font_color")
		_about.text = HINT
		return
	_name.text = "%s, %s" % [Items.info(item).name, Items.rarity(item).name.to_lower()]
	_name.add_theme_color_override("font_color", Items.color(item))
	_about.text = describe(item)
	var to := _quick_target(picked)
	_use.text = { "worn": "Надеть", "bag": "В сумку", "stash": "В стеш" }[to[0]] if not to.is_empty() else "Некуда положить"
	if not to.is_empty() and picked[0] == "worn":
		_use.text = "Снять"
	_use.disabled = to.is_empty()
	_sell.text = "Точно продать?" if _sell_armed else "Продать за %d" % Items.price(item)


## Всё о вещи: что она меняет в бите и какие на ней бафы.
static func describe(item: Dictionary) -> String:
	var lines: Array[String] = []
	var info := Items.info(item)
	if info.has("about"):
		lines.append(info.about)
	var effects: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Drummer.EFFECTS_PATH)).effects
	if info.has("demon"):
		var demon: Dictionary = Data.items.demons[info.demon]
		lines.append("Своя музыка и вид поля. «Тудун»: " + effects[demon.effect].name)
	elif info.has("effect"):
		lines.append("«Тудун»: " + effects[info.effect].name)
	var totals := Items.totals(item)
	var parts: Array[String] = []
	for id: String in totals:
		parts.append(Items.buff_text(id, totals[id]))
	for i in range(0, parts.size(), 2):
		lines.append("   ".join(parts.slice(i, i + 2)))
	return "\n".join(lines)


func _beat_text() -> String:
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Drummer.EFFECTS_PATH))
	var id := Items.beat_effect()
	var effect := Items.with_worn(all.effects[all.default if id == "" else id])
	var parts: Array[String] = [effect.name]
	for change: Array in [["strength", "сила +%d%%"], ["attack_speed", "скорость ещё +%d%%"], ["damage", "урон ещё +%d%%"], ["enemy_damage", "врагам −%d%% здоровья"]]:
		if effect.get(change[0], 0.0) > 0:
			parts.append(change[1] % roundi(effect[change[0]] * 100))
	if effect.get("enemy_slow", 0.0) >= 1:
		parts.append("корни %.1f с" % effect.enemy_slow_time)
	elif effect.get("enemy_slow", 0.0) > 0:
		parts.append("замедление %d%%" % roundi(effect.enemy_slow * 100))
	return ", ".join(parts)


## Куда вещь уйдёт по кнопке и двойному нажатию.
func _quick_target(from: Array) -> Array:
	var item := Items.at(from)
	if from[0] == "worn":
		var home := Items.free_place("stash") if with_stash else []
		return Items.free_place("bag") if home.is_empty() else home
	if with_worn:
		return ["worn", Items.slot(item)]
	return Items.free_place("stash" if from[0] == "bag" else "bag")


func _move_quick(from: Array) -> void:
	if from.is_empty() or Items.at(from).is_empty():
		return
	var to := _quick_target(from)
	if to.is_empty():
		return
	var why := Items.why_not(from, to)
	if Items.move(from, to):
		_pick(to)
	else:
		_note.text = why


func _on_sell() -> void:
	var item := Items.at(picked)
	if item.is_empty():
		return
	if picked[0] == "worn" and GameState.phase == GameState.Phase.BATTLE:
		_note.text = "Во время волны не переодеться"
		return
	if not _sell_armed and item.rarity in ["epic", "legendary", "demonic"]:
		_sell_armed = true
		_refresh()
		return
	_sell_armed = false
	Items.sell(picked)


## Сначала самые редкие, внутри редкости по виду.
func _sort() -> void:
	var items: Array[Dictionary] = GameState.stash.filter(func(item: Dictionary) -> bool: return not item.is_empty())
	items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var first := Items.RARITIES.find(a.rarity)
		var second := Items.RARITIES.find(b.rarity)
		return first > second if first != second else ItemArt.ORDER.find(a.base) < ItemArt.ORDER.find(b.base))
	for i in GameState.stash.size():
		GameState.stash[i] = items[i] if i < items.size() else {}
	_pick([])
	Events.state_changed.emit()


func _box(box: Container, gap: int, parent: Node) -> Container:
	for key: String in ["separation", "h_separation", "v_separation"]:
		box.add_theme_constant_override(key, gap)
	if parent != null:
		parent.add_child(box)
	return box


func _label(text: String, font_size: int, font_color: Color, parent: Node) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", font_color)
	parent.add_child(label)
	return label


func _button(text: String, action: Callable, parent: Node) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = FOCUS_NONE
	button.size_flags_horizontal = SIZE_SHRINK_BEGIN
	button.pressed.connect(action)
	parent.add_child(button)
	return button
