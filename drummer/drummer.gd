class_name Drummer
extends Node2D
## Главный герой с барабанами. Бьёт точно по музыке и на «тудун» даёт баф всем башням.
## Башни и враги слушают Events.beat_*, напрямую героя не зовут.
## Что делает «тудун», решает effect_id: строка из drummer/data/beat_effects.json, её сменит вещь героя.

signal struck(power: float, word: String)
signal phase_changed(id: String)

const EFFECTS_PATH := "res://drummer/data/beat_effects.json"
const GOLD := Color("f2b84b")
const DARK := Color("160b12")
const RIM := Color("7a2233")
const HEAD := Color("f3dcb4")
const SHAKE_PIXELS := 15.0
const WORD_SHAKE := 0.45  ## «Тун» трясёт слабее, чем «дун».

@export var beat_bar: BeatBar

var effects: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(EFFECTS_PATH))
var effect_id: String = effects.default  ## Сменить можно в любой момент, подействует со следующего «тудун».
var chart := BeatChart.new()
var clock := BeatClock.new()
var buffed := false
var shake_scale: float = effects.shake  ## Сила тряски, Max выбрал 155%.

var _color := GOLD
var _look: Dictionary
var _last_beat := 0.0
var _phase := -1
var _shake := 0.0
var _punch := 0.0
var _bounce := 0.0
var _glow := { "left": 0.0, "right": 0.0 }
var _rings: Array[Dictionary] = []


func _ready() -> void:
	_look = Data.heroes.main_hero  # Не раньше: до _ready числа ещё могут быть не загружены.
	add_child(clock)
	clock.setup(chart)
	if beat_bar != null:
		beat_bar.chart = chart


## Запустить музыку. from_beat нужен для проверок, обычно круг идёт с начала.
func start(from_beat := 0.0) -> void:
	stop()
	clock.start(from_beat)
	_last_beat = from_beat - 0.001


func stop() -> void:
	clock.stop()
	_phase = -1
	_set_buffed(false)
	_shake = 0
	_punch = 0
	_apply_shake()


func _exit_tree() -> void:
	stop()


func _process(delta: float) -> void:
	delta /= Engine.time_scale  # Музыка не ускоряется вместе с боем.
	if clock.is_running():
		clock.advance(delta)
		play_to(clock.beat)
	_shake = move_toward(_shake, 0, delta * 2.6)
	_punch = move_toward(_punch, 0, delta * 5)
	_bounce = move_toward(_bounce, 0, delta * 6)
	for side: String in _glow:
		_glow[side] = move_toward(_glow[side], 0, delta * 4)
	for ring in _rings:
		ring.age += delta
	_rings = _rings.filter(func(ring: Dictionary) -> bool: return ring.age < ring.life)
	_apply_shake()
	queue_redraw()


## Отыграть всё, что случилось до удара beat. После долгой паузы пропущенные удары не догоняет.
func play_to(beat: float) -> void:
	if beat > _last_beat and beat - _last_beat < 2:
		for hit in chart.hits_between(_last_beat, beat):
			_strike(hit)
	_last_beat = beat
	var phase := chart.phase_at(beat)
	if phase != _phase:
		_phase = phase
		phase_changed.emit(chart.phases[phase].id)
	_set_buffed(chart.phases[phase].id == "buff")
	if beat_bar != null:
		beat_bar.beat = beat


func _set_buffed(on: bool) -> void:
	if on == buffed:
		return
	buffed = on
	if on:
		var left := chart.phase_end(_phase) - fposmod(_last_beat, chart.cycle)
		var effect: Dictionary = effects.effects[effect_id]
		Events.beat_dropped.emit(effect)
		Events.beat_buff_started.emit(float(effect.strength), chart.to_seconds(left))
	else:
		Events.beat_buff_ended.emit()


func _strike(hit: Dictionary) -> void:
	_color = Color.html(effects.effects[effect_id].color)
	var word: String = hit.get("word", "")
	var power: float = hit.power
	for side: String in _glow:
		if hit.drum in [side, "both"]:
			_glow[side] = maxf(_glow[side], power)
	_bounce = power
	if chart.phases[chart.phase_at(hit.beat)].id == "buff" and hit.beat == chart.phase_start("buff"):
		_shake = 1.0
		_punch = 1.0
		_rings.append({ "age": 0.0, "life": 0.75, "size": 620.0, "width": 26.0 })
		_rings.append({ "age": -0.09, "life": 0.7, "size": 480.0, "width": 10.0 })
	elif word != "":
		_shake = maxf(_shake, WORD_SHAKE * power)
		_punch = maxf(_punch, 0.35 * power)
		_rings.append({ "age": 0.0, "life": 0.4, "size": 170.0, "width": 8.0 })
	elif buffed and hit.drum == "both":
		_shake = maxf(_shake, 0.4 * power)
		_punch = maxf(_punch, 0.4 * power)
	if word != "":
		_say(word, power)
	struck.emit(power, word)


## Трясёт весь экран, а не поле, поэтому не мешает тряске Arena.
func _apply_shake() -> void:
	if not is_inside_tree():
		return
	var view := get_viewport()
	if _shake * shake_scale <= 0 and _punch * shake_scale <= 0:
		view.canvas_transform = Transform2D.IDENTITY
		return
	var zoom := 1 + 0.03 * _punch * shake_scale
	var middle := view.get_visible_rect().size / 2
	var push := Vector2.from_angle(randf() * TAU) * _shake * _shake * SHAKE_PIXELS * shake_scale
	view.canvas_transform = Transform2D(0, Vector2(zoom, zoom), 0, middle - middle * zoom + push)


func _say(word: String, power: float) -> void:
	var label := Label.new()
	label.text = word
	var final := word == "ДУН!"
	label.add_theme_font_size_override("font_size", 78 if final else 44)
	label.add_theme_color_override("font_color", GOLD if final else HEAD)
	label.add_theme_color_override("font_outline_color", DARK)
	label.add_theme_constant_override("outline_size", 16)
	label.z_index = 20
	add_child(label)
	label.size = label.get_minimum_size()
	label.pivot_offset = label.size / 2
	label.position = Vector2(0, -128) - label.size / 2
	label.rotation = randf_range(-0.12, 0.12)
	label.scale = Vector2.ONE * (1.1 + 0.5 * power)
	var tween := label.create_tween()
	tween.tween_property(label, "scale", Vector2.ONE, 0.12).set_ease(Tween.EASE_OUT)
	tween.tween_interval(0.5 if final else 0.1)
	tween.tween_property(label, "modulate:a", 0.0, 0.2)
	tween.parallel().tween_property(label, "position:y", label.position.y - 24, 0.2)
	tween.tween_callback(label.queue_free)


## Насколько поднята палочка: 0 лежит на барабане, 1 высоко над головой.
## Замах начинается до удара, чтобы палочка касалась кожи ровно на звуке.
func _lift(side: String) -> float:
	if not clock.is_running():
		return 0.25
	var near := chart.around(side, _last_beat)
	var hit: Dictionary = near.next
	var windup := 0.42 if hit.has("word") else 0.2
	var fall := smoothstep(0, 0.07, near.until)
	var rest := 0.22 * smoothstep(0.02, 0.16, near.since)
	return maxf(rest, (0.35 + 0.65 * hit.power) * smoothstep(windup, 0.08, near.until)) * fall


func _draw() -> void:
	for ring in _rings:
		if ring.age > 0:
			var part: float = ring.age / ring.life
			var wide: float = ring.size * (1 - pow(1 - part, 3))
			draw_set_transform(Vector2(0, 30), 0, Vector2(1, 0.62))
			draw_arc(Vector2.ZERO, wide, 0, TAU, 72, Color(_color, 0.85 * (1 - part)), ring.width * (1 - part) + 1, true)
	draw_set_transform(Vector2(0, 46), 0, Vector2(1, 0.42))
	if buffed:
		draw_circle(Vector2.ZERO, 124 + 12 * _bounce, Color(_color, 0.22 + 0.2 * _bounce))
	draw_circle(Vector2(0, 26), 100, RIM.darkened(0.6))
	draw_circle(Vector2.ZERO, 100, RIM)
	draw_circle(Vector2.ZERO, 88, RIM.darkened(0.4))
	draw_arc(Vector2.ZERO, 94, 0, TAU, 64, _color if buffed else Color(GOLD, 0.5), 4, true)
	draw_set_transform(Vector2.ZERO)

	var crouch := Vector2(0, 6 * _bounce)
	if buffed:
		draw_circle(Vector2(0, -36) + crouch, 48 + 6 * _bounce, Color(_color, 0.25))
	Figure.draw(self, _look, Vector2(0, -34), 32, RIM, crouch, _bounce * 0.35)
	for side: String in ["left", "right"]:
		_draw_drum(side)


func _draw_drum(side: String) -> void:
	var way := -1.0 if side == "left" else 1.0
	var glow: float = _glow[side]
	var top := Vector2(46 * way, 14 + 5 * glow)
	var wide := 33 + 4 * glow
	var body := PackedVector2Array([top + Vector2(-wide, 0), top + Vector2(-wide * 1.12, 22), top + Vector2(-wide * 0.86, 46), top + Vector2(wide * 0.86, 46), top + Vector2(wide * 1.12, 22), top + Vector2(wide, 0)])
	draw_colored_polygon(body, Color("8f2231").lerp(GOLD, glow * 0.35))
	draw_polyline(body, DARK, 2.5, true)
	draw_set_transform(top, 0, Vector2(1, 0.36))
	draw_circle(Vector2.ZERO, wide + 3, GOLD)
	draw_circle(Vector2.ZERO, wide - 1, HEAD.lerp(Color.WHITE, glow))
	if glow > 0:
		draw_circle(Vector2.ZERO, wide * (1 - glow * 0.5), Color(Color("ff6a3d"), glow * 0.7))
	draw_set_transform(Vector2.ZERO)

	var lift := _lift(side)
	var shoulder := Vector2(24 * way, -30 + 6 * _bounce)
	var hand := Vector2(44 * way, -14).lerp(Vector2(60 * way, -66), lift)
	var tip := top.lerp(Vector2(36 * way, -112), lift)
	draw_line(shoulder, hand, DARK, 13, true)
	draw_line(shoulder, hand, Color.html(_look.color).darkened(0.2), 8, true)
	draw_line(hand, tip, DARK, 9, true)
	draw_line(hand, tip, Color("d9a066"), 5, true)
	draw_circle(tip, 7, DARK)
	draw_circle(tip, 5, GOLD if buffed else HEAD)
	draw_circle(hand, 7, Color.html(_look.color))
