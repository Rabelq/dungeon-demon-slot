class_name DiceThrow
extends Control
## Умение главного героя: бросок двух костей. Нажатие на поле бросает туда, кнопка и клавиша Q в самую гущу.
## Чем больше выпало, тем сильнее удар. Дубль сразу даёт бросить ещё раз. Числа в heroes.json, main_hero.dice.

const KEY := KEY_Q
const SHOW_TIME := 1.3
const DIE := 34.0
const INK := Color("160b12")
const GOLD := Color("f2b84b")

@export var arena: Arena

var cooldown := 0.0
var pips: Array[int] = []  ## Последний бросок.
var button := Button.new()

var _flying := false
var _flight := 0.0
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _shown := 0.0
var _time := 0.0
var _sounds := {}


func _ready() -> void:
	for sound: String in ["dice", "dice_hit"]:
		_sounds[sound] = SquadEffect.sound(self, sound)
	button.position = Vector2(318, 432)
	button.size = Vector2(230, 48)
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 19)
	button.tooltip_text = "Нажми на поле, и кости полетят туда.\nКнопка и клавиша Q бросают в самую гущу.\nЧем больше выпало, тем сильнее удар. Дубль даёт бросить ещё раз."
	button.pressed.connect(throw_at_crowd)
	button.draw.connect(_draw_button)
	add_child(button)
	mouse_default_cursor_shape = Control.CURSOR_CROSS
	Events.wave_started.connect(func(_wave: int) -> void: _reset())
	Events.run_started.connect(_reset)
	Events.state_changed.connect(_refresh)
	_refresh()


func numbers() -> Dictionary:
	return Data.heroes.main_hero.dice


func can_throw() -> bool:
	return GameState.phase == GameState.Phase.BATTLE and cooldown <= 0 and not _flying and _main() != null


## Урон растёт вместе со здоровьем врагов, чтобы бросок не слабел к концу карты.
func damage_of(total: int) -> float:
	return total * numbers().damage_per_pip * pow(Data.waves.growth_per_wave.hp, GameState.wave - 1)


func throw_at(at: Vector2) -> bool:
	if not can_throw():
		return false
	pips = [randi_range(1, 6), randi_range(1, 6)]
	cooldown = numbers().cooldown
	_flying = true
	_flight = 0.0
	_from = _main().position
	_to = at.clamp(Vector2.ZERO, Arena.SIZE)
	_play("dice")
	return true


func throw_at_crowd() -> void:
	if can_throw():
		var at := _densest()
		if at != Vector2.INF:
			throw_at(at)


func _reset() -> void:
	cooldown = 0
	_flying = false
	_shown = 0


func _refresh() -> void:
	visible = GameState.phase == GameState.Phase.BATTLE


func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and not event.echo and event.physical_keycode == KEY and is_visible_in_tree():
		throw_at_crowd()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		throw_at(event.position)


func _main() -> Hero:
	for hero: Fighter in get_tree().get_nodes_in_group("heroes"):
		if hero is Hero and hero.stats.role == "main":
			return hero
	return null


func _enemies_near(at: Vector2) -> Array:
	var reach: float = numbers().radius * Arena.CELL
	return get_tree().get_nodes_in_group("enemies").filter(func(enemy: Fighter) -> bool: return enemy.position.distance_to(at) <= reach)


func _densest() -> Vector2:
	var best := Vector2.INF
	var most := 0.0
	for enemy: Fighter in get_tree().get_nodes_in_group("enemies"):
		var weight := 0.0
		for other: Fighter in _enemies_near(enemy.position):
			weight += numbers().boss_weight if other.stats.get("boss", false) else 1.0
		if weight > most:
			most = weight
			best = enemy.position
	return best


func _physics_process(delta: float) -> void:
	if GameState.phase != GameState.Phase.BATTLE:
		return
	cooldown = maxf(cooldown - delta, 0)
	if _flying:
		_flight += delta / numbers().flight
		if _flight >= 1:
			_hit()


func _hit() -> void:
	_flying = false
	_shown = 1.0
	var total := pips[0] + pips[1]
	var strong := total >= int(numbers().strong_from)
	if pips[0] == pips[1]:
		cooldown = 0
		SquadEffect.popup(arena, _to - Vector2(0, 50), "Дубль! Бросай ещё", GOLD, 24, 1.6)
	SquadEffect.landing(arena, _to, numbers().radius * Arena.CELL, GOLD if strong else Color("e8e0f5"))
	arena.shake(total * 0.9)
	_play("dice_hit", 1.35 - total * 0.05)
	var hero := _main()
	for enemy: Fighter in _enemies_near(_to):
		if hero != null:
			hero.push(enemy, _to, total * numbers().push_per_pip)
		enemy.take_damage(damage_of(total), hero)


func _play(sound: String, pitch := 1.0) -> void:
	if is_visible_in_tree():
		_sounds[sound].pitch_scale = pitch
		_sounds[sound].play()


func _process(delta: float) -> void:
	_time += delta
	_shown = move_toward(_shown, 0, delta / SHOW_TIME)
	button.disabled = not can_throw()
	button.text = "Бросить кости (Q)" if cooldown <= 0 else "Кости через %d" % ceili(cooldown)
	button.queue_redraw()
	queue_redraw()


func _draw() -> void:
	var reach: float = numbers().radius * Arena.CELL
	var mouse := get_local_mouse_position()
	if can_throw() and Rect2(Vector2.ZERO, size).has_point(mouse) and not button.get_rect().has_point(mouse):
		draw_circle(mouse, reach, Color(GOLD, 0.1))
		draw_arc(mouse, reach, 0, TAU, 48, Color(GOLD, 0.8), 2, true)
	if _flying:
		draw_arc(_to, reach, 0, TAU, 48, Color(GOLD, 0.6), 2, true)
		var at := _from.lerp(_to, _flight) - Vector2(0, sin(_flight * PI) * 130)
		for i in 2:
			var face := posmod(int(_time * 22) + i * 3, 6) + 1
			_draw_die(at + Vector2(i * 44 - 22, i * 8), face, _time * (13 + i * 4), 1.0)
	elif _shown > 0:
		var total := pips[0] + pips[1]
		var alpha := minf(_shown * 3, 1)
		var at := _to - Vector2(0, 18)
		for i in 2:
			_draw_die(at + Vector2(i * 44 - 62, 0), pips[i], 0.12 - 0.3 * i, alpha)
		var color := GOLD if total >= int(numbers().strong_from) else Color("f6e6c8")
		var font := ThemeDB.fallback_font
		var font_size := 34 + total * 2
		draw_string_outline(font, at + Vector2(16, 16), str(total), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 12, Color(INK, alpha))
		draw_string(font, at + Vector2(16, 16), str(total), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(color, alpha))


func _draw_die(at: Vector2, face: int, turn: float, alpha: float) -> void:
	draw_set_transform(at, turn)
	draw_rect(Rect2(-DIE / 2, -DIE / 2, DIE, DIE).grow(3), Color(INK, alpha))
	draw_rect(Rect2(-DIE / 2, -DIE / 2, DIE, DIE), Color("c8273a", alpha))
	var spots: Array[Vector2] = []
	if face % 2 == 1:
		spots.append(Vector2.ZERO)
	if face >= 2:
		spots.append_array([Vector2(-1, -1), Vector2(1, 1)])
	if face >= 4:
		spots.append_array([Vector2(1, -1), Vector2(-1, 1)])
	if face == 6:
		spots.append_array([Vector2(-1, 0), Vector2(1, 0)])
	for spot in spots:
		draw_circle(spot * DIE * 0.27, DIE * 0.1, Color(1, 0.95, 0.83, alpha))
	draw_set_transform(Vector2.ZERO)


func _draw_button() -> void:
	if cooldown > 0:
		var ready_share: float = 1 - cooldown / numbers().cooldown
		button.draw_rect(Rect2(8, button.size.y - 9, (button.size.x - 16) * ready_share, 4), GOLD)
	elif can_throw():
		button.draw_rect(Rect2(Vector2.ZERO, button.size).grow(2), Color(GOLD, 0.6 + 0.4 * sin(_time * 6)), false, 3)
