class_name MonsterArt
## Рисует врагов кодом, пока нет настоящих картинок. Все смотрят влево.


class Pose:
	var walk := 0.0  ## Шаг ног.
	var flash := 0.0  ## Белая вспышка от удара.
	var windup := 0.0  ## Замах от 0 до 1.
	var strike := 0.0  ## Только что ударил, от 1 до 0.
	var angry := false


const INK := Color("160b12")


static func draw(canvas: CanvasItem, id: String, center: Vector2, r: float, pose: Pose) -> void:
	match id:
		"beetle":
			_beetle(canvas, center, r, pose)
		"spider":
			_spider(canvas, center, r, pose)
		"orc":
			_orc(canvas, center, r, pose)
		"ogre":
			_ogre(canvas, center, r, pose)
		"croupier":
			_croupier(canvas, center, r, pose)


## Приземистый жук, на панцире точки игральной кости.
static func _beetle(canvas: CanvasItem, center: Vector2, r: float, pose: Pose) -> void:
	for i in 3:
		var step := sin(pose.walk * 2 + i * 2.1) * 0.15
		_line(canvas, center, r, [[-0.4 + i * 0.4, 0.3], [-0.7 + i * 0.55 + step, 0.55], [-0.75 + i * 0.6 + step, 0.95]], INK, 0.13)
	_line(canvas, center, r, [[-0.8, 0.2], [-1.25, 0.05], [-1.2, 0.4]], Color("d9b06a"), 0.14)
	_line(canvas, center, r, [[-0.8, -0.1], [-1.05, -0.6], [-1.35, -0.65]], INK, 0.07)
	_oval(canvas, center, r, -0.75, 0.15, 0.36, 0.34, Color("4a6a22"), pose)
	_oval(canvas, center, r, 0.1, 0.05, 0.92, 0.7, Color("8fc23f"), pose)
	_line(canvas, center, r, [[-0.4, -0.52], [-0.1, 0.0], [-0.35, 0.6]], Color("4a6a22"), 0.09)
	for pip in [[0.15, -0.3], [0.65, -0.2], [0.4, 0.05], [0.15, 0.38], [0.65, 0.32]]:
		_dot(canvas, center, r, pip[0], pip[1], 0.1, Color("f6f0e4"))
	_eye(canvas, center, r, -0.88, 0.05, 0.12, Color("ff5030"))


## Паук с пиковой мастью на брюшке.
static func _spider(canvas: CanvasItem, center: Vector2, r: float, pose: Pose) -> void:
	for side: float in [-1.0, 1.0]:
		for i in 4:
			var step := sin(pose.walk * 2 + i * 1.7 + side) * 0.12
			var reach := 0.55 + i * 0.22
			_line(canvas, center, r, [[side * 0.2, 0.15], [side * reach, -0.75 + i * 0.22 + step], [side * (reach + 0.35), 0.35 + i * 0.18 + step]], Color("4b3590"), 0.12)
	_oval(canvas, center, r, 0.35, -0.2, 0.72, 0.62, Color("8b6bd6"), pose)
	_oval(canvas, center, r, -0.35, 0.25, 0.48, 0.42, Color("6f50bd"), pose)
	var spade: Array = [[0.4, -0.62], [0.72, -0.2], [0.62, 0.0], [0.44, -0.08], [0.52, 0.16], [0.28, 0.16], [0.36, -0.08], [0.18, 0.0], [0.08, -0.2]]
	_shape(canvas, center, r, spade, Color("2a1a55"))
	for spot in [[-0.6, 0.12, 0.11], [-0.32, 0.08, 0.11], [-0.72, 0.3, 0.07], [-0.5, 0.32, 0.07]]:
		_dot(canvas, center, r, spot[0], spot[1], spot[2], Color("ff4a5a"))
	_line(canvas, center, r, [[-0.52, 0.55], [-0.56, 0.78]], Color("f6f0e4"), 0.09)
	_line(canvas, center, r, [[-0.3, 0.57], [-0.32, 0.8]], Color("f6f0e4"), 0.09)


## Орк с топором и щитом из покерной фишки. В ярости краснеет.
static func _orc(canvas: CanvasItem, center: Vector2, r: float, pose: Pose) -> void:
	var skin := Color("c4553a") if pose.angry else Color("5c9a4a")
	_legs(canvas, center, r, pose, skin.darkened(0.45), 0.3)
	# Топор за спиной, при ударе опускается.
	var at := center + Vector2(-0.55, 0.2) * r
	var turn := lerpf(-0.35, -1.5, pose.strike)
	canvas.draw_line(at, at + Vector2.UP.rotated(turn) * r * 1.3, INK, r * 0.16)
	var top := at + Vector2.UP.rotated(turn) * r * 1.1
	var blade := PackedVector2Array()
	for point in [[0.05, -0.3], [-0.5, -0.42], [-0.62, 0.0], [-0.5, 0.42], [0.05, 0.25]]:
		blade.append(top + Vector2(point[0], point[1]).rotated(turn) * r)
	canvas.draw_colored_polygon(blade, Color("c9ced8"))
	_blob(canvas, center, r, [[-0.6, -0.2], [0.65, -0.2], [0.75, 0.3], [0.45, 0.85], [-0.4, 0.85], [-0.7, 0.3]], Color("6b4630"), pose)
	_blob(canvas, center, r, [[-0.55, -0.95], [0.4, -0.95], [0.6, -0.5], [0.45, 0.0], [-0.55, 0.05], [-0.75, -0.35]], skin, pose)
	_blob(canvas, center, r, [[0.45, -0.75], [0.95, -0.95], [0.6, -0.45]], skin, pose)
	_line(canvas, center, r, [[-0.7, -0.68], [-0.12, -0.55]], INK, 0.12)
	_eye(canvas, center, r, -0.5, -0.45, 0.12, Color("ffe14a"))
	_eye(canvas, center, r, -0.12, -0.42, 0.12, Color("ffe14a"))
	for tusk in [-0.6, -0.15]:
		_shape(canvas, center, r, [[tusk - 0.09, 0.0], [tusk + 0.09, 0.0], [tusk - 0.02, -0.32]], Color("f6f0e4"))
	_chip(canvas, center + Vector2(0.5, 0.4) * r, r * 0.42)


## Огр: гора с маленькой головой, вместо дубины рычаг от слота.
static func _ogre(canvas: CanvasItem, center: Vector2, r: float, pose: Pose) -> void:
	var skin := Color("c98a4b")
	_legs(canvas, center, r, pose, skin.darkened(0.4), 0.4)
	var turn := lerpf(-0.6, 0.5, pose.windup) if pose.windup > 0 else lerpf(-0.6, -1.9, pose.strike)
	_blob(canvas, center, r, [[-0.55, -0.6], [0.55, -0.65], [0.95, -0.1], [0.9, 0.5], [0.5, 0.9], [-0.5, 0.9], [-0.95, 0.5], [-0.9, -0.1]], skin, pose)
	_oval(canvas, center, r, -0.15, 0.35, 0.6, 0.45, Color("e5b981"), pose)
	_dot(canvas, center, r, -0.25, 0.45, 0.07, skin.darkened(0.5))
	_blob(canvas, center, r, [[-0.5, -1.1], [0.1, -1.15], [0.25, -0.75], [0.1, -0.4], [-0.5, -0.4], [-0.6, -0.75]], skin.lightened(0.08), pose)
	_shape(canvas, center, r, [[-0.3, -1.1], [-0.02, -1.12], [-0.2, -1.5]], Color("f6f0e4"))
	_line(canvas, center, r, [[-0.52, -0.92], [-0.05, -0.88]], INK, 0.08)
	_eye(canvas, center, r, -0.4, -0.78, 0.08, Color("ff5030"))
	_eye(canvas, center, r, -0.14, -0.76, 0.08, Color("ff5030"))
	_line(canvas, center, r, [[-0.45, -0.52], [-0.05, -0.54]], INK, 0.07)
	var at := center + Vector2(-0.8, 0.15) * r
	var end := at + Vector2.UP.rotated(turn) * r * 1.25
	canvas.draw_line(at + Vector2.DOWN.rotated(turn) * r * 0.3, end, INK, r * 0.26)
	canvas.draw_line(at + Vector2.DOWN.rotated(turn) * r * 0.25, end, Color("aab0bd"), r * 0.16)
	canvas.draw_circle(end, r * 0.36, INK)
	canvas.draw_circle(end, r * 0.3, Color("d8202c"))
	canvas.draw_circle(end + Vector2(-0.1, -0.1) * r, r * 0.08, Color("ffb0a8"))
	canvas.draw_circle(at, r * 0.2, skin.darkened(0.12))


## Крупье: рогатый демон в жилетке и козырьке, в руке веер карт.
static func _croupier(canvas: CanvasItem, center: Vector2, r: float, pose: Pose) -> void:
	var skin := Color("ff5a3a") if pose.angry else Color("d8303c")
	_legs(canvas, center, r, pose, Color("1b1420"), 0.24)
	for side: float in [-1.0, 1.0]:
		_shape(canvas, center, r, [[-0.1 + side * 0.18, -0.95], [-0.1 + side * 0.42, -0.85], [-0.1 + side * 0.62, -1.4]], Color("f0dcc0"))
	_blob(canvas, center, r, [[-0.55, -0.3], [0.5, -0.3], [0.62, 0.3], [0.42, 0.85], [-0.45, 0.85], [-0.62, 0.3]], Color("f3ede2"), pose)
	_shape(canvas, center, r, [[-0.52, -0.28], [-0.3, -0.3], [-0.06, 0.45], [-0.06, 0.85], [-0.45, 0.85], [-0.6, 0.3]], Color("241a2c"))
	_shape(canvas, center, r, [[0.48, -0.28], [0.22, -0.3], [-0.02, 0.45], [-0.02, 0.85], [0.42, 0.85], [0.6, 0.3]], Color("241a2c"))
	for button in [0.55, 0.7]:
		_dot(canvas, center, r, -0.14, button, 0.04, Color("f2b84b"))
	_blob(canvas, center, r, [[-0.55, -0.95], [0.3, -0.95], [0.4, -0.55], [0.1, -0.2], [-0.35, -0.2], [-0.58, -0.55]], skin, pose)
	_shape(canvas, center, r, [[-0.62, -0.98], [0.35, -0.98], [0.42, -0.76], [-0.85, -0.7]], Color("1f8a55"))
	_line(canvas, center, r, [[-0.86, -0.7], [0.42, -0.76]], Color("f2b84b"), 0.05)
	_eye(canvas, center, r, -0.38, -0.58, 0.075, Color("ffe14a"))
	_eye(canvas, center, r, -0.05, -0.58, 0.075, Color("ffe14a"))
	_line(canvas, center, r, [[-0.42, -0.4], [-0.2, -0.33], [0.05, -0.44]], INK, 0.05)
	_shape(canvas, center, r, [[-0.35, -0.28], [-0.12, -0.18], [0.1, -0.28], [0.1, -0.05], [-0.12, -0.14], [-0.35, -0.05]], Color("d8202c"))
	# Веер карт раскрывается во время замаха.
	var hand := center + Vector2(-0.82, 0.12) * r
	canvas.draw_line(center + Vector2(-0.52, -0.1) * r, hand, Color("f3ede2"), r * 0.2)
	var spread := lerpf(0.28, 0.6, pose.windup)
	for i in 4:
		var turn := (i - 1.5) * spread - 0.35
		var card := PackedVector2Array()
		for corner in [[-0.15, -0.62], [0.15, -0.62], [0.15, -0.05], [-0.15, -0.05]]:
			card.append(hand + Vector2(corner[0], corner[1]).rotated(turn) * r)
		canvas.draw_colored_polygon(card, Color("f6f0e4"))
		card.append(card[0])
		canvas.draw_polyline(card, INK, 1.5, true)
		canvas.draw_circle(hand + Vector2(0, -0.4).rotated(turn) * r, r * 0.07, Color("d8202c") if i % 2 == 0 else INK)
	canvas.draw_circle(hand, r * 0.13, skin)
	# В другой руке лопатка, которой двигают фишки.
	var at := center + Vector2(0.72, 0.2) * r
	var turn := lerpf(0.35, -1.2, pose.strike)
	var end := at + Vector2.UP.rotated(turn) * r * 1.0
	canvas.draw_line(at + Vector2.DOWN.rotated(turn) * r * 0.5, end, Color("8a5a32"), r * 0.09)
	canvas.draw_line(end + Vector2.LEFT.rotated(turn) * r * 0.3, end + Vector2.RIGHT.rotated(turn) * r * 0.3, Color("f2b84b"), r * 0.18)
	canvas.draw_circle(at, r * 0.13, skin)


static func _legs(canvas: CanvasItem, center: Vector2, r: float, pose: Pose, color: Color, width: float) -> void:
	for side: float in [-1.0, 1.0]:
		var step := sin(pose.walk + (PI if side > 0 else 0.0)) * 0.14
		_line(canvas, center, r, [[side * 0.32, 0.7], [side * 0.32 + step, 1.05]], color, width)



static func _chip(canvas: CanvasItem, at: Vector2, r: float) -> void:
	canvas.draw_circle(at, r * 1.12, INK)
	canvas.draw_circle(at, r, Color("d8202c"))
	for i in 6:
		canvas.draw_arc(at, r * 0.82, TAU * i / 6, TAU * i / 6 + 0.5, 6, Color("f6f0e4"), r * 0.34)
	canvas.draw_circle(at, r * 0.5, Color("f2b84b"))


static func _points(center: Vector2, r: float, raw: Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for point: Array in raw:
		points.append(center + Vector2(point[0], point[1]) * r)
	return points


static func _shape(canvas: CanvasItem, center: Vector2, r: float, raw: Array, color: Color) -> void:
	canvas.draw_colored_polygon(_points(center, r, raw), color)


## Часть тела: обводка и белая вспышка при попадании.
static func _blob(canvas: CanvasItem, center: Vector2, r: float, raw: Array, color: Color, pose: Pose) -> void:
	_outlined(canvas, _points(center, r, raw), r, color, pose)


static func _oval(canvas: CanvasItem, center: Vector2, r: float, x: float, y: float, width: float, height: float, color: Color, pose: Pose) -> void:
	_outlined(canvas, Figure._ellipse(center + Vector2(x, y) * r, Vector2(width, height) * r), r, color, pose)


static func _outlined(canvas: CanvasItem, points: PackedVector2Array, r: float, color: Color, pose: Pose) -> void:
	canvas.draw_colored_polygon(points, color.lerp(Color.WHITE, pose.flash))
	points.append(points[0])
	canvas.draw_polyline(points, INK, maxf(r * 0.08, 1.5), true)


static func _line(canvas: CanvasItem, center: Vector2, r: float, raw: Array, color: Color, width: float) -> void:
	canvas.draw_polyline(_points(center, r, raw), color, maxf(width * r, 1.5), true)


static func _dot(canvas: CanvasItem, center: Vector2, r: float, x: float, y: float, size: float, color: Color) -> void:
	canvas.draw_circle(center + Vector2(x, y) * r, size * r, color)


static func _eye(canvas: CanvasItem, center: Vector2, r: float, x: float, y: float, size: float, color: Color) -> void:
	_dot(canvas, center, r, x, y, size * 1.4, INK)
	_dot(canvas, center, r, x, y, size, color)
