class_name Look
## Готовые рамки и полоски для того, что рисуется кодом: ячейки, здоровье, подписи.

static var _boxes := {}


## kind: cell, hot, sell, bar.
static func box(canvas: CanvasItem, kind: String, rect: Rect2) -> void:
	canvas.draw_style_box(_kind(kind), rect)


## Та же рамка для панелей, с отступами до содержимого.
static func style(kind: String, margin: float) -> LacquerBox:
	var made: LacquerBox = _kind(kind).duplicate()
	made.set_content_margin_all(margin)
	return made


static func _kind(kind: String) -> LacquerBox:
	if _boxes.is_empty():
		_boxes.cell = _make("1c0c18", "3a1628", "a87a3a", 9, 2.5, 0.05)
		_boxes.hot = _make("5a3a18", "7a4a1c", "ffe08a", 9, 3, 0.16)
		_boxes.sell = _make("4a3a10", "241a08", "d8a040", 9, 2.5, 0.1)
		_boxes.bar = _make("0e060c", "1c0c18", "c89040", 6, 2, 0)
	return _boxes[kind]


static func _make(top: String, bottom: String, metal: String, radius: float, rim: float, gloss: float) -> LacquerBox:
	var made := LacquerBox.new()
	made.top = Color(top)
	made.bottom = Color(bottom)
	made.metal = Color(metal)
	made.radius = radius
	made.rim = rim
	made.gloss = gloss
	made.shadow = 4
	return made


## Полоса здоровья: rect это сама заливка, рамка снаружи.
static func bar(canvas: CanvasItem, rect: Rect2, share: float, color: Color, trail := 0.0) -> void:
	box(canvas, "bar", rect.grow(4))
	if trail > share:
		canvas.draw_rect(Rect2(rect.position, Vector2(rect.size.x * trail, rect.size.y)), Color("f6d9b0"))
	if share <= 0:
		return
	var full := Rect2(rect.position, Vector2(rect.size.x * share, rect.size.y))
	canvas.draw_polygon([full.position, Vector2(full.end.x, full.position.y), full.end, Vector2(full.position.x, full.end.y)],
		[color.lightened(0.3), color.lightened(0.3), color.darkened(0.35), color.darkened(0.35)])
	canvas.draw_rect(Rect2(full.position, Vector2(full.size.x, maxf(full.size.y * 0.3, 1))), Color(1, 1, 1, 0.22))
