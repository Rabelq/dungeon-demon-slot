class_name CraftCell
extends Button
## Ячейка с вещью в окне крафтера: рамка цвета редкости, значок слота, подсказка со свойствами.

const SIZE := Vector2(62, 62)

var place: Array = []  ## Место вещи, как в Items: ["stash", 3]. Пусто у ячейки горна.
var item: Dictionary = {}
var picked := false  ## Вещь уже лежит в горне.


func _init(new_place: Array = []) -> void:
	place = new_place
	custom_minimum_size = SIZE
	focus_mode = FOCUS_NONE
	flat = true


func show_item(new_item: Dictionary, is_picked := false) -> void:
	item = new_item
	picked = is_picked
	disabled = item.is_empty()
	tooltip_text = "" if item.is_empty() else describe(item)
	queue_redraw()


## Название, редкость и свойства вещи строками.
static func describe(what: Dictionary) -> String:
	var lines: Array[String] = [Items.info(what).name, Items.rarity(what).name + ", " + Data.items.slots[Items.slot(what)].name.to_lower()]
	for id: String in Items.info(what).main:
		lines.append(Items.buff_text(id, Items.info(what).main[id] * Items.rarity(what).power))
	for buff: Dictionary in what.buffs:
		lines.append("• " + Items.buff_text(buff.id, buff.value))
	return "\n".join(lines)


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	Look.box(self, "hot" if picked or (is_hovered() and not disabled) else "cell", rect)
	if item.is_empty():
		return
	var color := Items.color(item)
	draw_rect(rect.grow(-5), Color(color, 0.08 if picked else 0.2))
	draw_rect(rect.grow(-5), Color(color, 0.4 if picked else 1.0), false, 2)
	draw_set_transform(size / 2, 0, Vector2.ONE * minf(size.x, size.y) / SIZE.x)
	draw_slot_icon(self, Items.slot(item), Color(color.lightened(0.25), 0.35 if picked else 1.0))
	draw_set_transform(Vector2.ZERO)


## Простой значок слота вокруг начала координат.
static func draw_slot_icon(canvas: CanvasItem, slot: String, color: Color) -> void:
	match slot:
		"sticks":
			for side in [-1, 1]:
				canvas.draw_line(Vector2(-14 * side, 15), Vector2(12 * side, -13), color, 4, true)
				canvas.draw_circle(Vector2(13 * side, -14), 4.5, color)
		"drums":
			canvas.draw_rect(Rect2(-16, -6, 32, 19), color.darkened(0.35))
			canvas.draw_colored_polygon(HideoutRoom.ellipse(Vector2(0, 13), Vector2(16, 5)), color.darkened(0.35))
			canvas.draw_colored_polygon(HideoutRoom.ellipse(Vector2(0, -7), Vector2(16, 7)), color)
		"mask":
			canvas.draw_colored_polygon([Vector2(-15, -14), Vector2(15, -14), Vector2(13, 5), Vector2(0, 18), Vector2(-13, 5)], color)
			for side in [-1, 1]:
				canvas.draw_circle(Vector2(6.5 * side, -3), 3.5, Color("1c0c18"))
		"coat":
			canvas.draw_colored_polygon([Vector2(-7, -16), Vector2(7, -16), Vector2(18, -8), Vector2(14, 1), Vector2(10, -2), Vector2(12, 17), Vector2(-12, 17), Vector2(-10, -2), Vector2(-14, 1), Vector2(-18, -8)], color)
			canvas.draw_line(Vector2(0, -16), Vector2(0, 17), color.darkened(0.5), 2)
