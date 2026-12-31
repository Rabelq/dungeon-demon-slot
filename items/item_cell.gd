class_name ItemCell
extends Control
## Одно место для вещи. Вещь тянут мышью, двойное нажатие быстро её перекладывает.

signal looked(cell: ItemCell)  ## Навели мышь или нажали.
signal quick(cell: ItemCell)
signal refused(why: String)

var place: Array  ## Место вещи, см. Items.
var picked := false:
	set(value):
		picked = value
		queue_redraw()

var _hot := false
var _time := 0.0


func _init(new_place: Array, side := 66.0) -> void:
	place = new_place
	custom_minimum_size = Vector2(side, side)
	size = custom_minimum_size


func _ready() -> void:
	mouse_entered.connect(_set_hot.bind(true))
	mouse_exited.connect(_set_hot.bind(false))
	Events.state_changed.connect(queue_redraw)


func item() -> Dictionary:
	return Items.at(place)


func _set_hot(on: bool) -> void:
	_hot = on
	queue_redraw()


func _process(delta: float) -> void:
	if is_visible_in_tree() and item().get("rarity", "") == "demonic":
		_time += delta
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		looked.emit(self)
		if event.double_click:
			quick.emit(self)


func _get_drag_data(_at: Vector2) -> Variant:
	if item().is_empty():
		return null
	var shown := item()
	var holder := Control.new()
	var picture := Control.new()
	picture.size = size
	picture.position = -size / 2
	picture.draw.connect(func() -> void: ItemArt.draw(picture, shown, Rect2(Vector2.ZERO, picture.size)))
	holder.add_child(picture)
	set_drag_preview(holder)
	return { "item_place": place }


func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	return data is Dictionary and data.has("item_place")


func _drop_data(_at: Vector2, data: Variant) -> void:
	var why := Items.why_not(data.item_place, place)
	if why != "":
		refused.emit(why)
	elif Items.move(data.item_place, place):
		looked.emit(self)


func _draw() -> void:
	ItemArt.cell(self, item(), Rect2(Vector2.ZERO, size), _hot or picked, _time)
	if place[0] == "worn" and item().is_empty():
		draw_string(get_theme_default_font(), Vector2(4, size.y / 2 + 5), Data.items.slots[place[1]].name, HORIZONTAL_ALIGNMENT_CENTER, size.x - 8, 14, Color("a08a86"))
