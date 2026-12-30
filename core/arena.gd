class_name Arena
extends Node2D
## Большое поле боя: длинная тропинка от адских ворот к барабанщику, места для башен вдоль неё, камера.
## Поле лежит внутри окна View. Координаты всего на поле свои, экран получается через масштаб и сдвиг.

const CELL := 80.0  ## Дальность и скорость в данных измеряются клетками.
const VIEW := Vector2(872, 488)  ## Размер окна на экране.
const LANE := 62.0  ## Ширина тропинки.
const ZOOM_MAX := 1.15
const ZOOM_STEP := 1.18
const PAN_SPEED := 700.0

@onready var ground: Node2D = $Ground
@onready var fighters: Node2D = $Fighters
@onready var effects: Node2D = $Effects

static var _path: Curve2D
static var _pads: Array[Vector2] = []

var _shift := Vector2.ZERO  ## Где на экране левый верхний угол поля.
var _shake := Vector2.ZERO
var _shaking: Tween


func _ready() -> void:
	show_all()


static func size() -> Vector2:
	return Data.point(Data.field.size)


## Тропинка врагов, последняя точка у помоста барабанщика.
static func path() -> Curve2D:
	if _path == null:
		_path = Curve2D.new()
		var points: Array = Data.field.path
		for i in points.size():
			var at := Data.point(points[i])
			if i == 0 or i == points.size() - 1:
				_path.add_point(at)
				continue
			# Повороты плавные.
			var before := Data.point(points[i - 1])
			var after := Data.point(points[i + 1])
			var back := at.direction_to(before) * minf(Data.field.corner, at.distance_to(before) * 0.45)
			var next := at.direction_to(after) * minf(Data.field.corner, at.distance_to(after) * 0.45)
			_path.add_point(at + back, Vector2.ZERO, -back * 0.55)
			_path.add_point(at + next, -next * 0.55, Vector2.ZERO)
	return _path


## Места для башен по обе стороны тропинки на всей её длине, по порядку от ворот к барабанщику.
static func pads() -> Array[Vector2]:
	if _pads.is_empty():
		var rules: Dictionary = Data.field.pads
		var room := Rect2(Vector2.ZERO, size()).grow(-rules.edge)
		var along := 60.0
		while along < path().get_baked_length():
			var here := path().sample_baked(along)
			var side := here.direction_to(path().sample_baked(along + 4)).orthogonal() * float(rules.from_path)
			for at: Vector2 in [here + side, here - side]:
				if room.has_point(at) and path().get_closest_point(at).distance_to(at) > rules.from_path * 0.93 \
						and at.distance_to(Data.point(Data.field.hero)) > Data.field.hero_space \
						and _pads.all(func(other: Vector2) -> bool: return other.distance_to(at) >= rules.gap):
					_pads.append(at)
			along += rules.step / 6.0
	return _pads


static func pad(index: int) -> Vector2:
	return pads()[index]


## Точка поля под точкой окна и наоборот.
func to_field(at: Vector2) -> Vector2:
	return (at - position) / scale.x


func to_view(at: Vector2) -> Vector2:
	return at * scale.x + position


## Во сколько раз увеличить надпись, чтобы на экране она была обычного размера.
func text_scale() -> Vector2:
	return Vector2.ONE / scale.x


## Показать поле целиком.
func show_all() -> void:
	_set_view(_zoom_min(), Vector2.ZERO)


## Приблизить или отдалить так, чтобы точка окна осталась на месте.
func zoom_by(factor: float, at := VIEW / 2) -> void:
	var fixed := to_field(at)
	var zoom := clampf(scale.x * factor, _zoom_min(), ZOOM_MAX)
	_set_view(zoom, at - fixed * zoom)


func pan(by: Vector2) -> void:
	_set_view(scale.x, _shift + by)


func _zoom_min() -> float:
	return maxf(VIEW.x / size().x, VIEW.y / size().y)


func _set_view(zoom: float, shift: Vector2) -> void:
	scale = Vector2.ONE * zoom
	_shift = shift.clamp(VIEW - size() * zoom, Vector2.ZERO)
	position = _shift + _shake


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var way := Vector2(
		float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)) - float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)),
		float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)) - float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)))
	if way != Vector2.ZERO:
		pan(way * PAN_SPEED * delta / Engine.time_scale)
	else:
		position = _shift + _shake


## Толчок поля при сильном ударе, power в пикселях экрана.
func shake(power: float) -> void:
	if _shaking != null:
		_shaking.kill()
	_shaking = create_tween()
	for i in 6:
		_shaking.tween_property(self, "_shake", Vector2.from_angle(randf() * TAU) * power * (1 - i / 6.0), 0.035)
	_shaking.tween_property(self, "_shake", Vector2.ZERO, 0.035)


func show_shot(from: Vector2, to: Vector2, color: Color) -> void:
	var shot := Line2D.new()
	shot.width = 8
	shot.default_color = color
	shot.points = [Vector2.ZERO, from.direction_to(to) * -26]
	shot.position = from
	effects.add_child(shot)
	var tween := shot.create_tween()
	tween.tween_property(shot, "position", to, 0.12)
	tween.tween_callback(shot.queue_free)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size()), Color("3c1020"))
	_draw_floor()
	var points := path().get_baked_points()
	draw_polyline(points, Color("160810"), LANE + 20, true)
	draw_polyline(points, Color("d99a3a"), LANE + 8, true)
	draw_polyline(points, Color("6b4a3a"), LANE, true)
	draw_polyline(points, Color("7d5845"), LANE - 18, true)
	# Следы на тропинке показывают, куда идут враги.
	var at := 60.0
	var left := 1.0
	while at < path().get_baked_length() - 40:
		var here := path().sample_baked(at)
		var way := here.direction_to(path().sample_baked(at + 4))
		draw_set_transform(here + way.orthogonal() * 10 * left, way.angle())
		draw_colored_polygon(Figure._ellipse(Vector2.ZERO, Vector2(9, 5)), Color("4a3026"))
		draw_circle(Vector2(12, 0), 3.5, Color("4a3026"))
		left = -left
		at += 34
	draw_set_transform(Vector2.ZERO)
	_draw_gate()


## Ковёр казино: ромбы, а между тропинками столы, фишки и свечи. Рисунок всегда один и тот же.
func _draw_floor() -> void:
	var step := 72.0
	for x in ceili(size().x / step) + 1:
		for y in ceili(size().y / step) + 1:
			var at := Vector2(x + 0.5 * (y % 2), y) * step
			draw_colored_polygon([at + Vector2(0, -26), at + Vector2(20, 0), at + Vector2(0, 26), at + Vector2(-20, 0)], Color("4a1628"))
			draw_circle(at, 4, Color("f2b84b", 0.16))
	var luck := RandomNumberGenerator.new()
	luck.seed = 7
	var placed: Array[Vector2] = []
	for i in 260:
		var at := Vector2(luck.randf_range(50, size().x - 50), luck.randf_range(50, size().y - 50))
		var kind := luck.randi_range(0, 3)
		var need := 190.0 if kind == 0 else 128.0
		if path().get_closest_point(at).distance_to(at) < need or at.distance_to(Data.point(Data.field.hero)) < 220 \
				or placed.any(func(other: Vector2) -> bool: return other.distance_to(at) < 105):
			continue
		placed.append(at)
		match kind:
			0:
				draw_colored_polygon(Figure._ellipse(at + Vector2(0, 10), Vector2(74, 48)), Color("160810"))
				draw_colored_polygon(Figure._ellipse(at, Vector2(74, 48)), Color("8a5a32"))
				draw_colored_polygon(Figure._ellipse(at, Vector2(64, 39)), Color("1f6a45"))
				for card in 3:
					draw_rect(Rect2(at + Vector2(-34 + card * 24, -14), Vector2(17, 25)), Color("f6f0e4"))
					draw_circle(at + Vector2(-25.5 + card * 24, -2), 4, Color("d8202c") if card != 1 else Color("160b12"))
			1:
				for chip in 5:
					var top := at - Vector2(0, chip * 7)
					draw_colored_polygon(Figure._ellipse(top + Vector2(0, 4), Vector2(19, 10)), Color("160810"))
					draw_colored_polygon(Figure._ellipse(top, Vector2(19, 10)), [Color("d8202c"), Color("f6e6c8"), Color("3a55c8")][(chip + i) % 3])
			2:
				for candle in 3:
					var foot := at + Vector2((candle - 1) * 17, absf(candle - 1) * 8)
					draw_circle(foot - Vector2(0, 32), 26, Color("ffb04a", 0.09))
					draw_rect(Rect2(foot - Vector2(5, 24), Vector2(10, 28)), Color("f0dcc0"))
					draw_colored_polygon([foot + Vector2(-5, -26), foot + Vector2(0, -42), foot + Vector2(5, -26)], Color("ffb04a"))
			_:
				draw_set_transform(at, luck.randf_range(-0.4, 0.4))
				draw_rect(Rect2(-20, -20, 40, 40), Color("160810"))
				draw_rect(Rect2(-18, -18, 36, 36), Color("f0e6d8"))
				for pip: Vector2 in [Vector2(-9, -9), Vector2(9, 9), Vector2.ZERO, Vector2(-9, 9), Vector2(9, -9)]:
					draw_circle(pip, 3.5, Color("b3261e"))
				draw_set_transform(Vector2.ZERO)


func _draw_gate() -> void:
	var at := path().sample_baked(62)
	for i in 6:
		draw_circle(at, 120 - i * 16, Color("ff4636", 0.08))
	draw_rect(Rect2(at.x - 40, at.y - 74, 60, 22), Color("2a0f18"))
	draw_rect(Rect2(at.x - 40, at.y + 52, 60, 22), Color("2a0f18"))
	for side in [-1, 1]:
		var post := at + Vector2(20, 63 * side)
		draw_circle(post, 21, Color("160810"))
		draw_circle(post, 17, Color("8a2a1c"))
		draw_colored_polygon([post + Vector2(-8, 4), post + Vector2(0, -26), post + Vector2(8, 4)], Color("ff8a3c"))
