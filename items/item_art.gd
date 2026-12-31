class_name ItemArt
## Картинка вещи: клетка с рамкой редкости и сама вещь. Лист art/items.webp рендерит tools/art/items.py.

const SHEET: Texture2D = preload("res://art/items.webp")
const CELL := 192
const COLUMNS := 6
const ORDER: Array[String] = [
	"oak_sticks", "bone_sticks", "iron_mallets", "barrel_drums", "copper_drums", "skin_drums",
	"goat_mask", "joker_mask", "beak_mask", "leather_coat", "dealer_vest", "gold_cape",
	"root_sticks", "croupier_tails", "lucky_skull", "baphomet_sticks", "drowned_drums", "storm_mask",
]


static func draw(canvas: CanvasItem, item: Dictionary, rect: Rect2, light := Color.WHITE) -> void:
	var i := ORDER.find(item.base)
	canvas.draw_texture_rect_region(SHEET, rect, Rect2(i % COLUMNS * CELL, i / COLUMNS * CELL, CELL, CELL), light)


## Клетка под вещь. hot: на неё смотрят, time: для мерцания демонических.
static func cell(canvas: CanvasItem, item: Dictionary, rect: Rect2, hot := false, time := 0.0) -> void:
	Look.box(canvas, "hot" if hot else "cell", rect)
	if item.is_empty():
		return
	var color := Items.color(item)
	var level := Items.RARITIES.find(item.rarity)
	var glow := 0.18 + 0.12 * level
	if item.rarity == "demonic":
		glow += 0.2 * sin(time * 4)
	Art.dot(canvas, Art.Dot.GLOW, rect.get_center(), rect.size * 1.15, Color(color, glow))
	draw(canvas, item, rect.grow(-rect.size.x * 0.06))
	canvas.draw_rect(rect.grow(-3), Color(color, 0.95), false, 2.0 + 0.5 * level)
