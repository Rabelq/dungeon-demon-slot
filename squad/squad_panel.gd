class_name SquadBoard
extends Control
## Лежит поверх поля и ячеек под ним: воинов перетаскивают мышью или переставляют двумя нажатиями.
## Пустое место поля тянут мышью, чтобы сдвинуть карту, колесо приближает.

const CELL := Vector2(82, 112)
const STEP := 88.0
const CELLS_TOP := 512.0
const SELL := Rect2(720, 576, 152, 56)
const PAD_RADIUS := 38.0
const GOLD := Color("f2b84b")
const TEXT := Color("f6e6c8")
const DRAG_FROM := 6.0  ## Сдвиг мыши, после которого это перетаскивание, а не нажатие.

@export var squad: Squad

var selected := -1

var _pressed := -1
var _press_at := Vector2.ZERO
var _dragging := false
var _panning := false
var _mouse := Vector2.ZERO
var _inspected: Dictionary = {}
var _time := 0.0


func _ready() -> void:
	squad.arena.ground.draw.connect(_draw_ground)
	for zoom: Array in [["+", Arena.ZOOM_STEP], ["−", 1 / Arena.ZOOM_STEP]]:
		var button := Button.new()
		button.text = zoom[0]
		button.focus_mode = Control.FOCUS_NONE
		button.position = Vector2(816, 8 if zoom[0] == "+" else 50)
		button.size = Vector2(48, 38)
		button.modulate.a = 0.85
		button.tooltip_text = "Масштаб: колесо мыши. Карта: тяни мышью или WASD"
		button.pressed.connect(func() -> void: squad.arena.zoom_by(zoom[1] * zoom[1]))
		add_child(button)
	Events.run_started.connect(_drop)
	Events.hideout_entered.connect(_drop)
	mouse_exited.connect(func() -> void:
		if not _dragging:
			_mouse = Vector2(-100, -100))


static func cell_rect(index: int) -> Rect2:
	return Rect2(Vector2(index * STEP, CELLS_TOP), CELL)


## Место под точкой: ближайшее на поле, ячейка внизу или -1.
func place_at(at: Vector2) -> int:
	if Rect2(Vector2.ZERO, Arena.VIEW).has_point(at):
		var here := squad.arena.to_field(at)
		var best := -1
		var best_distance := PAD_RADIUS + 14
		for i in GameState.pad_count():
			var distance := Arena.pad(i).distance_to(here)
			if distance < best_distance:
				best = i
				best_distance = distance
		return best
	for i in int(Data.field.bench):
		if cell_rect(i).has_point(at):
			return GameState.pad_count() + i
	return -1


func _unit(place: int) -> Dictionary:
	return GameState.places[place] if place >= 0 and place < GameState.places.size() else {}


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		# Тряска экрана под бит не должна сбивать прицел.
		_mouse = get_viewport().canvas_transform * event.global_position - global_position
	if event is InputEventMouseMotion and _panning:
		squad.arena.pan(event.relative)
	if event is InputEventMagnifyGesture:
		squad.arena.zoom_by(event.factor, event.position)
	if event is InputEventPanGesture:
		squad.arena.pan(-event.delta * 12)
	if event is InputEventMouseMotion and _pressed >= 0 and _mouse.distance_to(_press_at) > DRAG_FROM:
		_dragging = true
		selected = -1
	if not event is InputEventMouseButton:
		return
	if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		if event.pressed and _mouse.y < Arena.VIEW.y:
			squad.arena.zoom_by(Arena.ZOOM_STEP if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1 / Arena.ZOOM_STEP, _mouse)
	elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		_drop()
	elif event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press()
		else:
			_release()


func _press() -> void:
	var place := place_at(_mouse)
	if selected >= 0:
		# Второе нажатие: поставить выбранного, продать его или снять выбор.
		var from := selected
		selected = -1
		if SELL.has_point(_mouse):
			squad.sell(from)
		elif place >= 0:
			_put(from, place)
		return
	if not _unit(place).is_empty():
		if squad.is_locked(place):
			_say_locked()
			return
		_pressed = place
		_press_at = _mouse
	elif _mouse.y < Arena.VIEW.y:
		_panning = true


func _release() -> void:
	_panning = false
	if _pressed < 0:
		return
	var from := _pressed
	var dragged := _dragging
	_pressed = -1
	_dragging = false
	if not dragged:
		selected = from
	elif SELL.has_point(_mouse):
		squad.sell(from)
	elif place_at(_mouse) >= 0:
		_put(from, place_at(_mouse))


## Одинаковые воины сплавляются, остальные меняются местами.
func _put(from: int, to: int) -> void:
	if squad.can_fuse(from, to):
		squad.fuse(from, to)
	elif squad.can_move(from, to):
		squad.move(from, to)
	elif from != to:
		_say_locked()


func _say_locked() -> void:
	SquadEffect.popup(squad.arena, squad.arena.to_field(Vector2(Arena.VIEW.x / 2, 250)), "Идёт волна: на поле не переставить", Color("ffb09a"), 22, 1.6)


func _drop() -> void:
	selected = -1
	_pressed = -1
	_dragging = false


## Кого держат мышью или выбрали нажатием.
func _held() -> int:
	return _pressed if _dragging else selected


func _process(delta: float) -> void:
	_time += delta
	# Выбранного могли слить или продать, а ещё могла начаться волна.
	if selected >= 0 and (_unit(selected).is_empty() or squad.is_locked(selected)):
		selected = -1
	if _pressed >= 0 and (_unit(_pressed).is_empty() or squad.is_locked(_pressed)):
		_pressed = -1
		_dragging = false
	var looked: Dictionary = _unit(_held() if _held() >= 0 else place_at(_mouse))
	# Держим одного над другим: показать, какой выйдет сплав.
	var target := _unit(place_at(_mouse))
	if _held() >= 0 and Units.can_fuse(looked, target):
		looked = Units.fused(looked, target)
	if looked != _inspected:
		_inspected = looked
		Events.unit_inspected.emit(looked)
	mouse_default_cursor_shape = CURSOR_POINTING_HAND if _held() >= 0 or not looked.is_empty() else CURSOR_ARROW
	queue_redraw()
	squad.arena.ground.queue_redraw()


## Места вдоль тропинки, дальность и подсветка. Рисуется на самом поле, под башнями.
func _draw_ground() -> void:
	if GameState.places.is_empty():
		return
	var ground: Node2D = squad.arena.ground
	var held := _held()
	var over := place_at(_mouse)
	var pulse := 0.5 + 0.5 * sin(_time * 6)
	var chosen := _unit(held if held >= 0 else over)
	for i in GameState.pad_count():
		var at := Arena.pad(i)
		if _unit(i).is_empty():
			ground.draw_circle(at, PAD_RADIUS * 0.72, Color("160810", 0.5))
			ground.draw_arc(at, PAD_RADIUS * 0.72, 0, TAU, 28, Color(GOLD, 0.55 + 0.45 * pulse if held >= 0 else 0.3), 5 if held >= 0 else 3, true)
		if i == over and held >= 0:
			ground.draw_circle(at, PAD_RADIUS, Color("fff0bd", 0.35))
		if _is_pair(chosen, _unit(i)):
			ground.draw_arc(at, PAD_RADIUS + 14, 0, TAU, 40, Color("8fe0a0", 0.5 + 0.5 * pulse), 8, true)
		if i == selected:
			ground.draw_arc(at, PAD_RADIUS + 14, 0, TAU, 40, Color("fff0bd"), 8, true)
	_draw_reach(ground, held, over)


## С кем можно сплавить или слить того, на кого смотрят.
func _is_pair(chosen: Dictionary, other: Dictionary) -> bool:
	return not is_same(chosen, other) and (Units.can_fuse(chosen, other) or Units.same(chosen, other))


func _draw() -> void:
	if GameState.places.is_empty():
		return
	draw_rect(Rect2(Vector2.ZERO, Arena.VIEW), Color(GOLD, 0.55), false, 2)
	var held := _held()
	var over := place_at(_mouse)
	_draw_cells(over, held, 0.5 + 0.5 * sin(_time * 6))
	_draw_sell(held)
	if _dragging:
		WarriorArt.draw(self, _unit(_pressed), _mouse, 25)
	if held >= 0 and Units.can_fuse(_unit(held), _unit(over)):
		var alloy := Units.fused(_unit(held), _unit(over))
		var text: String = "Сплав: " + Units.info(alloy.substance).name
		var font := get_theme_default_font()
		var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		var at := Vector2(clampf(_mouse.x - width / 2, 4, size.x - width - 4), _mouse.y - 48)
		draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 8, Color("160b12"))
		draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("ffd76a"))


func _draw_cells(over: int, held: int, pulse: float) -> void:
	var font := get_theme_default_font()
	var pads := GameState.pad_count()
	for i in int(Data.field.bench):
		var rect := cell_rect(i)
		var unit := _unit(pads + i)
		draw_rect(rect, Color("241019"))
		draw_rect(rect.grow(-1), Color("fff0bd") if pads + i == over and held >= 0 else Color(GOLD, 0.45), false, 2)
		if unit.is_empty():
			draw_string(font, Vector2(rect.position.x, rect.get_center().y + 5), "пусто", HORIZONTAL_ALIGNMENT_CENTER, CELL.x, 13, Color(TEXT, 0.25))
			continue
		if _dragging and _pressed == pads + i:
			continue
		WarriorArt.draw(self, unit, rect.position + Vector2(CELL.x / 2, 42), 22)
		draw_string(font, rect.position + Vector2(0, 92), Data.warrior(unit.warrior).name, HORIZONTAL_ALIGNMENT_CENTER, CELL.x, 13, TEXT)
		var substance: String = Units.info(unit.substance).name
		var note_size := 11
		while note_size > 7 and font.get_string_size(substance, HORIZONTAL_ALIGNMENT_LEFT, -1, note_size).x > CELL.x - 4:
			note_size -= 1
		draw_string(font, rect.position + Vector2(0, 106), substance, HORIZONTAL_ALIGNMENT_CENTER, CELL.x, note_size, Units.color(unit.substance).lightened(0.3))
		# Точки: сколько одинаковых уже есть до слияния.
		if unit.tier < int(Data.heroes.scaling.max_tier):
			for dot in int(Data.heroes.scaling.merge_count):
				draw_circle(rect.position + Vector2(CELL.x - 9 - dot * 9, 9), 3, GOLD if dot < Units.copies(unit) else Color(TEXT, 0.2))
	# Пары того, кого держат, подсвечены.
	var chosen := _unit(held if held >= 0 else over)
	for i in range(pads, GameState.places.size()):
		if _is_pair(chosen, _unit(i)):
			draw_rect(cell_rect(i - pads).grow(-1), Color("8fe0a0", 0.5 + 0.5 * pulse), false, 4)
	if selected >= pads:
		draw_rect(cell_rect(selected - pads).grow(1), Color("fff0bd"), false, 4)


func _draw_sell(held: int) -> void:
	var font := get_theme_default_font()
	var active := held >= 0
	var hot := active and SELL.has_point(_mouse)
	draw_rect(SELL, Color("5a4310") if hot else Color("241019"))
	draw_rect(SELL.grow(-1), Color(GOLD, 1.0 if active else 0.4), false, 2)
	var text: String = "Продать за %d" % Units.sell_price(_unit(held)) if active else "Продать: тащи сюда"
	draw_string(font, SELL.position + Vector2(0, 34), text, HORIZONTAL_ALIGNMENT_CENTER, SELL.size.x, 14, GOLD if active else Color(TEXT, 0.6))


## Дальность: у того, на кого смотрят, или у того, кого ставят, на новом месте.
func _draw_reach(ground: Node2D, held: int, over: int) -> void:
	var at := Vector2.ZERO
	var unit := {}
	if held >= 0:
		unit = _unit(held)
		var place := over if over >= 0 and over < GameState.pad_count() else held
		if place < GameState.pad_count():
			at = Arena.pad(place)
		else:
			unit = {}
	elif over >= 0 and over < GameState.pad_count():
		unit = _unit(over)
		at = Arena.pad(over)
	if unit.is_empty():
		return
	var reach: float = Units.stats(unit).range * Arena.CELL
	var color := Units.color(unit.substance)
	ground.draw_circle(at, reach, Color(color, 0.12))
	ground.draw_arc(at, reach, 0, TAU, 72, Color(color, 0.9), 4, true)
