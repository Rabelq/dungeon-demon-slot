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
const FIELD: Texture2D = preload("res://art/field.webp")

@onready var ground: Node2D = $Ground
@onready var fighters: Node2D = $Fighters
@onready var effects: Node2D = $Effects

static var _path: Curve2D
static var _pads: Array[Vector2] = []

var _shift := Vector2.ZERO  ## Где на экране левый верхний угол поля.
var _shake := Vector2.ZERO
var _shaking: Tween


func _ready() -> void:
	var glow := FieldGlow.new()
	add_child(glow)
	move_child(glow, 1)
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


## Пол, тропинка, ворота, сцена и мебель это одна картина, её рендерит tools/art/field.py по field.json.
func _draw() -> void:
	draw_texture_rect(FIELD, Rect2(Vector2.ZERO, size()), false)
