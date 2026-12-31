class_name Hideout
extends Control
## Хайдаут: место между картами. Герой ходит, у NPC улучшения, мап-девайс открывает портал.
## Портал посылает Events.map_entered, дальше карту запускает база.

const MOVE_KEYS := {
	KEY_W: Vector2.UP, KEY_UP: Vector2.UP, KEY_S: Vector2.DOWN, KEY_DOWN: Vector2.DOWN,
	KEY_A: Vector2.LEFT, KEY_LEFT: Vector2.LEFT, KEY_D: Vector2.RIGHT, KEY_RIGHT: Vector2.RIGHT,
}

@onready var room: HideoutRoom = $Room
@onready var things: Node2D = $Things
@onready var hint: Label = %Hint
@onready var window: Control = %Window
@onready var atlas: AtlasWindow = %AtlasWindow

var hero := HideoutWalker.new()
var device := MapDevice.new()
var portal := HideoutPortal.new()
var spots: Array[HideoutSpot] = []

var _panels := {}  ## Окна других частей: { место: Control }, открываются через open().
var _goal: HideoutSpot  ## К кому герой идёт после клика.
var _fresh_maps: Array[String] = []  ## Открылись после последней победы, игрок их ещё не видел.
var _won_tar := 0  ## Дёготь за последнюю победу, для подсказки.
var _held := false  ## Кнопку мыши держат: герой идёт за курсором.
var _held_at := Vector2.INF


func _ready() -> void:
	for id: String in Data.hideout.spots:
		_add_spot(device if id == "device" else HideoutNpc.new(), id, Data.hideout.spots[id])
	_add_spot(portal, "portal", Data.hideout.portal)
	hero.room = room
	hero.arrived.connect(_on_arrived)
	things.add_child(hero)
	atlas.map_chosen.connect(choose_map)
	%CloseButton.pressed.connect(window.hide)
	window.gui_input.connect(_on_window_input)
	Events.hideout_entered.connect(_enter)
	Events.run_ended.connect(_on_run_ended)
	Events.state_changed.connect(_refresh)
	_enter()


func open(spot: HideoutSpot) -> void:
	hero.stop()
	_goal = null
	if spot == portal:
		portal.hide()
		device.active = false
		Events.map_entered.emit(portal.difficulty)
		return
	if spot == device:
		atlas.open(_fresh_maps)
		_fresh_maps = []
		_won_tar = 0
		return
	var panel := _panel(spot)
	if panel != null:
		panel.open()
		return
	%WindowTitle.text = spot.info.title
	%WindowLine.text = spot.info.line
	%WindowGold.visible = spot.info.has("shop")
	%Shop.visible = spot.info.has("shop")
	if %Shop.visible:
		%Shop.open(spot.info.shop)
	%Soon.visible = spot.info.has("soon")
	%Soon.text = spot.info.get("soon", "")
	window.show()


func choose_map(id: String) -> void:
	atlas.hide()
	device.active = true
	portal.open(Data.map_level(id))


func has_window() -> bool:
	return window.visible or atlas.visible or _panels.values().any(func(panel: Control) -> bool: return panel.visible)


func close_windows() -> void:
	window.hide()
	atlas.hide()
	for panel: Control in _panels.values():
		panel.hide()


## Место, до которого герой уже дотягивается.
func near_spot() -> HideoutSpot:
	var best: HideoutSpot = null
	var best_distance: float = Data.hideout.interact_distance
	for spot in spots:
		var distance := hero.position.distance_to(spot.approach())
		if spot.visible and distance < best_distance:
			best = spot
			best_distance = distance
	return best


func go_to(spot: HideoutSpot) -> void:
	_goal = spot
	hero.walk_to(spot.approach())


func _add_spot(spot: HideoutSpot, id: String, info: Dictionary) -> void:
	spot.setup(id, info)
	spots.append(spot)
	things.add_child(spot)


## Своё окно места: сцена из ключа window в hideout.json. Корень Control на весь экран с методом open().
## Сцены ещё нет, значит окно не готово, и место показывает текст soon.
func _panel(spot: HideoutSpot) -> Control:
	var path: String = spot.info.get("window", "")
	if not _panels.has(spot.id) and path != "" and ResourceLoader.exists(path):
		_panels[spot.id] = load(path).instantiate()
		_panels[spot.id].hide()
		add_child(_panels[spot.id])
	return _panels.get(spot.id)


func _enter() -> void:
	hero.stop()
	hero.position = HideoutRoom.point(Data.hideout.hero.start)
	_goal = null
	_held = false
	portal.hide()
	device.active = false
	close_windows()
	Atlas.refresh_levels()
	_refresh()


func _refresh() -> void:
	%WindowGold.text = "Золото: %d" % GameState.gold
	%Gold.text = %WindowGold.text
	if GameState.tar > 0:
		%Gold.text = "Дёготь: %d   %s" % [GameState.tar, %Gold.text]


func _process(delta: float) -> void:
	if not is_visible_in_tree() or has_window():
		return
	var direction := Vector2.ZERO
	for key: Key in MOVE_KEYS:
		if Input.is_physical_key_pressed(key):
			direction += MOVE_KEYS[key]
	if direction != Vector2.ZERO:
		_goal = null
		_held = false
		hero.step(direction, delta)
	var mouse := get_local_mouse_position()
	_held = _held and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if _held and mouse.distance_to(_held_at) > 8:
		_held_at = mouse
		hero.walk_to(mouse)

	if portal.visible and hero.position.distance_to(portal.position) < Data.hideout.portal_enter_distance:
		open(portal)
		return
	var near := near_spot()
	var hovered := _spot_at(mouse)
	for spot in spots:
		spot.highlighted = spot == hovered or spot == near
	if near != null:
		hint.text = "E: " + near.info.action
	elif portal.visible:
		hint.text = "Портал открыт, заходи"
	elif not _fresh_maps.is_empty() or _won_tar > 0:
		hint.text = _news()
	else:
		hint.text = "Клик или WASD: идти. Клик по персонажу или рулетке: подойти и открыть"


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if has_window():
			if event.physical_keycode in [KEY_ESCAPE, KEY_E]:
				close_windows()
		elif event.physical_keycode == KEY_E and near_spot() != null:
			open(near_spot())


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var at: Vector2 = event.position
		var spot := _spot_at(at)
		if spot != null:
			_held = false
			go_to(spot)
		else:
			_goal = null
			_held = true
			_held_at = at
			hero.walk_to(at)


func _on_run_ended(victory: bool) -> void:
	var id := Data.map_id(GameState.difficulty)
	if victory and id != "":
		_won_tar = Atlas.tar_for_win(id)
		GameState.tar += _won_tar
		_fresh_maps = Atlas.complete(id)
		Atlas.wash(id)


## Что принесла последняя победа.
func _news() -> String:
	var parts: Array[String] = []
	if _won_tar > 0:
		parts.append("Адский дёготь: +%d" % _won_tar)
	if not _fresh_maps.is_empty():
		parts.append("Открылись карты: " + ", ".join(_fresh_maps.map(func(id: String) -> String: return Atlas.map(id).name)))
	return ". ".join(parts)


func _on_arrived() -> void:
	if _goal != null:
		open(_goal)


func _on_window_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		window.hide()


func _spot_at(at: Vector2) -> HideoutSpot:
	for spot in spots:
		if spot.is_under(at):
			return spot
	return null
