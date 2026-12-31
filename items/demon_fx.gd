class_name DemonFx
extends Node2D
## Как демоническая вещь меняет поле: цвет пола, частицы в воздухе и вспышка на «тудун».
## Лежит на полу под воинами. Какой демон надет, говорит Items.demon().

const AMBIENT := 16.0  ## Частиц в секунду.

var _arena: Arena
var _demon: Dictionary = {}
var _pulse := 0.0
var _debt := 0.0


func _ready() -> void:
	_arena = get_parent()
	_arena.move_child.call_deferred(self, _arena.fighters.get_index())
	var shade := CanvasItemMaterial.new()
	shade.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
	material = shade
	Events.run_started.connect(_refresh)
	Events.state_changed.connect(_refresh)
	Events.beat_dropped.connect(func(_effect: Dictionary) -> void: _burst())
	_refresh()


func _refresh() -> void:
	_demon = Items.demon()
	visible = not _demon.is_empty()
	set_process(visible)
	queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_pulse = move_toward(_pulse, 0, delta * 1.6)
	_debt += delta * AMBIENT
	var fx := Fx.of(_arena)
	while _debt >= 1:
		_debt -= 1
		var at := Vector2(randf(), randf()) * Arena.size()
		match _demon.fx:
			"fire":
				fx.puff(Art.Dot.GLOW, at, 1, Color("ff8a3a"), 13, 40, 1.8, true, -90)
			"ice":
				fx.puff(Art.Dot.BUBBLE, at, 1, Color("9fe6ff", 0.7), 20, 20, 2.2, false, -46)
			_:
				fx.puff(Art.Dot.STAR, at, 1, Color("d8c0ff"), 24, 60, 0.35, true, 0)
	queue_redraw()


func _burst() -> void:
	if _demon.is_empty() or not is_visible_in_tree():
		return
	_pulse = 1
	var path := Arena.path()
	var color := Color.html(_demon.color)
	match _demon.fx:
		"fire":  # Стена огня пробегает по тропинке.
			for along in range(0, int(path.get_baked_length()), 90):
				Fx.of(_arena).burst("fire", path.sample_baked(along), 2, 1.7)
		"ice":  # Волна от барабанщика.
			for i in 3:
				SquadEffect.blast(_arena, Data.point(Data.field.hero), 260.0 + i * 260, color)
		_:  # Молнии с неба по врагам.
			var enemies := get_tree().get_nodes_in_group("enemies")
			enemies.shuffle()
			for enemy: Monster in enemies.slice(0, 6):
				var strike: Array[Vector2] = [enemy.position + Vector2(randf_range(-90, 90), -420), enemy.position]
				SquadEffect.bolt(_arena, strike, color)


func _draw() -> void:
	if not _demon.is_empty():
		draw_rect(Rect2(Vector2.ZERO, Arena.size()), Color.html(_demon.tint).lerp(Color.WHITE, 0.6 * _pulse))
