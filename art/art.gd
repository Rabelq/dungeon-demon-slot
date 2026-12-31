class_name Art
## Отрендеренные картинки: фигурки, знаки, подставки, частицы. Модели и рендер лежат в tools/art.
## Лист фигурки: строки это повороты (0 лицом к нам, 2 вправо, 4 спиной), столбцы это кадры. Влево рисуется зеркально.

const INK := Color("160b12")
const GOLD := Color("f2b84b")
const TITLE: Font = preload("res://art/title.ttf")
const ICONS: Texture2D = preload("res://art/icons.webp")
const PADS: Texture2D = preload("res://art/pads.webp")
const FX: Texture2D = preload("res://art/fx.webp")
const COIN: Texture2D = preload("res://art/coin.webp")
const SHOTS: Texture2D = preload("res://art/shots.webp")

const UPGRADES: Texture2D = preload("res://art/upgrades.webp")

const ICON_ORDER: Array[String] = ["fire", "water", "air", "earth", "lightning", "poison", "ice", "dark"]
const UPGRADE_ORDER: Array[String] = ["spin", "clean", "hold", "lucky", "coins", "tips", "gold", "pawn", "damage", "speed",
	"range", "crit", "boss", "web", "hp", "heal", "beat", "bass", "armor", "encore"]
enum Dot { GLOW, FLAME, SMOKE, STAR, SHARD, BUBBLE, ROCK, SWIRL }

const TILT := 0.848  ## Косинус наклона камеры: насколько рост виден на картинке.
## cell: сторона клетки в картинке, units: сколько единиц модели в клетке, middle: высота её середины.
const SHEETS := {
	"archer": { "cell": 256, "units": 4.0, "middle": 1.12 },
	"blade": { "cell": 256, "units": 4.0, "middle": 1.12 },
	"tank": { "cell": 256, "units": 4.0, "middle": 1.12 },
	"mage": { "cell": 256, "units": 4.0, "middle": 1.12 },
	"trickster": { "cell": 256, "units": 4.0, "middle": 1.12 },
	"beetle": { "cell": 192, "units": 3.9, "middle": 0.6 },
	"spider": { "cell": 192, "units": 3.9, "middle": 0.7 },
	"orc": { "cell": 224, "units": 3.5, "middle": 1.1 },
	"ogre": { "cell": 256, "units": 3.9, "middle": 1.25 },
	"croupier": { "cell": 320, "units": 4.6, "middle": 1.5 },
	"hero": { "cell": 512, "units": 4.6, "middle": 1.25 },
}

static var _textures := {}


static func texture(id: String) -> Texture2D:
	if not _textures.has(id):
		_textures[id] = load("res://art/figures/%s.webp" % id)
	return _textures[id]


## feet: точка на полу под фигуркой, unit: точек на единицу модели. squash сжимает рост: дыхание, прыжок.
static func figure(canvas: CanvasItem, id: String, feet: Vector2, unit: float, way: Vector2, frame: int, light := Color.WHITE, squash := 1.0) -> void:
	_figure(canvas, texture(id), SHEETS[id], feet, unit, way, frame, light, squash)


## Слой одежды поверх фигурки, в цвет вещества.
static func figure_color(canvas: CanvasItem, id: String, feet: Vector2, unit: float, way: Vector2, frame: int, color: Color, squash := 1.0) -> void:
	_figure(canvas, texture(id + "_tint"), SHEETS[id], feet, unit, way, frame, color, squash)


static func _figure(canvas: CanvasItem, sheet: Texture2D, info: Dictionary, feet: Vector2, unit: float, way: Vector2, frame: int, light: Color, squash: float) -> void:
	var row := clampi(roundi(absf(atan2(way.x, way.y)) / (PI / 4)), 0, 4)
	_cell(canvas, sheet, info, feet, unit, Vector2i(frame, row), way.x < 0 and row in [1, 2, 3], light, squash)


static func _cell(canvas: CanvasItem, sheet: Texture2D, info: Dictionary, feet: Vector2, unit: float, cell: Vector2i, mirror: bool, light: Color, squash: float) -> void:
	var side: float = info.units * unit
	var size := Vector2(side, side * squash)
	var at := feet - Vector2(side / 2, (side / 2 + info.middle * TILT * unit) * squash)
	var from := Rect2(Vector2(cell) * info.cell, Vector2.ONE * info.cell)
	canvas.draw_texture_rect_region(sheet, Rect2(at, Vector2(-size.x if mirror else size.x, size.y)), from, light)


## Барабанщик. left и right: 0 палочка вверху, 1 на барабане.
static func hero(canvas: CanvasItem, feet: Vector2, unit: float, left: float, right: float, light := Color.WHITE) -> void:
	_cell(canvas, texture("hero"), SHEETS.hero, feet, unit, Vector2i(roundi(right * 2), roundi(left * 2)), false, light, 1.0)


## Знак стихии или бафа.
static func icon(canvas: CanvasItem, id: String, at: Vector2, r: float, light := Color.WHITE) -> void:
	var i := ICON_ORDER.find(id)
	canvas.draw_texture_rect_region(ICONS, Rect2(at - Vector2.ONE * r, Vector2.ONE * r * 2), Rect2(i % 4 * 192, i / 4 * 192, 192, 192), light)


## Знак улучшения из магазина.
static func upgrade(canvas: CanvasItem, id: String, at: Vector2, r: float, light := Color.WHITE) -> void:
	var i := UPGRADE_ORDER.find(id)
	canvas.draw_texture_rect_region(UPGRADES, Rect2(at - Vector2.ONE * r, Vector2.ONE * r * 2), Rect2(i % 5 * 160, i / 5 * 160, 160, 160), light)


## 0 пустое место, 1..4 подставка по тиру. r: радиус круга.
static func pad(canvas: CanvasItem, tier: int, at: Vector2, r: float, light := Color.WHITE) -> void:
	var side := r * 2.6
	canvas.draw_texture_rect_region(PADS, Rect2(at - Vector2.ONE * side / 2, Vector2.ONE * side), Rect2(tier * 256, 0, 256, 256), light)


static func dot(canvas: CanvasItem, kind: Dot, at: Vector2, size: Vector2, color: Color) -> void:
	canvas.draw_texture_rect_region(FX, Rect2(at - size / 2, size), Rect2(kind % 4 * 128, kind / 4 * 128, 128, 128), color)


static func coin(canvas: CanvasItem, at: Vector2, r: float, turn: float) -> void:
	canvas.draw_texture_rect_region(COIN, Rect2(at - Vector2.ONE * r, Vector2.ONE * r * 2), Rect2(posmod(int(turn), 6) * 128, 0, 128, 128))


static func shadow(canvas: CanvasItem, at: Vector2, r: float, power := 0.75) -> void:
	dot(canvas, Dot.GLOW, at, Vector2(r * 3.2, r * 1.7), Color(0, 0, 0, power))
