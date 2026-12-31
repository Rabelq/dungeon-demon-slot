class_name Fx
extends Node2D
## Частицы стихий на поле. Один узел на всё поле, чтобы толпа не тормозила браузер.
## Своё у каждой стихии и бафа: пламя, капли, вихри, камни, искры, пузыри, льдинки, тени.

const MOST := 420
static var _quiet := DisplayServer.get_name() == "headless"  ## Проверкам и прогону баланса частицы не нужны.


class Bit:
	var dot: Art.Dot
	var at: Vector2
	var speed: Vector2
	var pull := 0.0  ## Ускорение вниз, вверх если меньше нуля.
	var size := 10.0
	var grow := 0.0  ## Во сколько раз вырастет к концу.
	var turn := 0.0
	var spin := 0.0
	var age := 0.0
	var life := 0.4
	var from: Color
	var into: Color
	var bright: bool


var _bits: Array[Bit] = []
var _light := Node2D.new()


static func of(arena: Arena) -> Fx:
	var known := arena.effects.get_node_or_null("Fx")
	if known != null:
		return known
	var fx := Fx.new()
	fx.name = "Fx"
	arena.effects.add_child(fx)
	return fx


func _ready() -> void:
	var glow := CanvasItemMaterial.new()
	glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_light.material = glow
	_light.draw.connect(_paint.bind(_light, true))
	add_child(_light)
	Events.hideout_entered.connect(func() -> void: _bits.clear())


## Попадание: видно все стихии, которые внутри вещества.
static func hit(arena: Arena, at: Vector2, substance: String, power := 1.0) -> void:
	if _quiet:
		return
	var fx := of(arena)
	var color := Units.color(substance)
	fx._add(Art.Dot.GLOW, at, Vector2.ZERO, 74 * power, 0.16, Color(color, 0.8), Color(color, 0), true)
	fx._add(Art.Dot.STAR, at, Vector2.ZERO, 58 * power, 0.14, Color(1, 1, 1, 0.9), Color(color, 0), true)
	var inside := Units.elements(substance)
	for id: String in inside:
		fx.burst(id, at, 4 if inside.size() == 2 else 2, power)


## Россыпь частиц одной стихии.
func burst(id: String, at: Vector2, count: int, power := 1.0) -> void:
	if _quiet:
		return
	var color := Data.element_color(id)
	for i in count:
		var way := Vector2.from_angle(randf() * TAU)
		var near := at + way * randf() * 14 * power
		match id:
			"fire":
				_add(Art.Dot.FLAME, near, way * 40 + Vector2(0, -50), randf_range(22, 38) * power, randf_range(0.3, 0.5), Color("ffc04a"), Color("ff2a00", 0), true, -120, -0.6)
			"water":
				_add(Art.Dot.BUBBLE, near, way * 130 * power + Vector2(0, -60), randf_range(9, 16), 0.42, Color("a8e0ff"), Color("2a8cff", 0), false, 420)
			"air":
				_add(Art.Dot.SWIRL, near, way * 60, randf_range(30, 46) * power, 0.4, Color("f0faff", 0.75), Color("b0d8f0", 0), false, 0, 0.8, 9)
			"earth":
				_add(Art.Dot.ROCK, near, way * 120 * power + Vector2(0, -130), randf_range(9, 17), 0.5, Color("c89458"), Color("6a4628", 0.2), false, 620, 0, 6)
			"lightning":
				_add(Art.Dot.STAR, near, way * 190 * power, randf_range(20, 34), 0.24, Color("fffbd0"), Color("ffd21e", 0), true, 0, -0.5, 5)
			"poison":
				_add(Art.Dot.BUBBLE, near, way * 26 + Vector2(0, -44), randf_range(10, 19), randf_range(0.45, 0.7), Color("b8ff5a"), Color("3a9a1a", 0), false, -40, 0.5)
			"ice":
				_add(Art.Dot.SHARD, near, way * 150 * power, randf_range(16, 28), 0.4, Color("e8fbff"), Color("7fd8ff", 0), false, 120, -0.3, 0, way.angle() + PI / 2)
			"dark":
				_add(Art.Dot.SMOKE, near, way * 34 + Vector2(0, -26), randf_range(26, 42) * power, 0.55, Color("3a1466", 0.85), Color("12041f", 0), false, -30, 0.5, 2)
				_add(Art.Dot.GLOW, near, way * 60, 15, 0.4, Color("b45aff"), Color(color, 0), true, -60)


## Огонь, дым, пыль: для врагов, ворот и взрывов.
func puff(dot: Art.Dot, at: Vector2, count: int, from: Color, size: float, speed := 60.0, life := 0.6, bright := false, pull := -40.0) -> void:
	if _quiet:
		return
	for i in count:
		_add(dot, at + Vector2.from_angle(randf() * TAU) * randf() * size * 0.4, Vector2.from_angle(randf() * TAU) * speed * randf_range(0.4, 1), size * randf_range(0.7, 1.2), life * randf_range(0.7, 1.2), from, Color(from, 0), bright, pull, 0.6, randf_range(-3, 3), randf() * TAU)


func _add(dot: Art.Dot, at: Vector2, speed: Vector2, size: float, life: float, from: Color, into: Color, bright: bool, pull := 0.0, grow := 0.0, spin := 0.0, turn := 0.0) -> void:
	if _bits.size() >= MOST or not is_visible_in_tree():
		return
	var bit := Bit.new()
	bit.dot = dot
	bit.at = at
	bit.speed = speed
	bit.size = size
	bit.life = life
	bit.from = from
	bit.into = into
	bit.bright = bright
	bit.pull = pull
	bit.grow = grow
	bit.spin = spin
	bit.turn = turn
	_bits.append(bit)


func _process(delta: float) -> void:
	var left: Array[Bit] = []
	for bit in _bits:
		bit.age += delta
		if bit.age >= bit.life:
			continue
		bit.speed.y += bit.pull * delta
		bit.speed *= 1 - 2.2 * delta
		bit.at += bit.speed * delta
		bit.turn += bit.spin * delta
		left.append(bit)
	_bits = left
	queue_redraw()
	_light.queue_redraw()


func _draw() -> void:
	_paint(self, false)


func _paint(canvas: Node2D, bright: bool) -> void:
	for bit in _bits:
		if bit.bright == bright:
			var t := bit.age / bit.life
			canvas.draw_set_transform(bit.at, bit.turn, Vector2.ONE)
			Art.dot(canvas, bit.dot, Vector2.ZERO, Vector2.ONE * bit.size * (1 + bit.grow * t), bit.from.lerp(bit.into, t * t))
