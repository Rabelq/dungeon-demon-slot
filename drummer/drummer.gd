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
const FEET := Vector2(0, -24)  ## Где стоит герой, барабаны перед ним.
const UNIT := 50.0  ## Точек на единицу модели.
const HEAD := Color("f3dcb4")
const SHAKE_PIXELS := 15.0
const WORD_SHAKE := 0.45  ## «Тун» трясёт слабее, чем «дун».

@export var beat_bar: BeatBar

var effects: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(EFFECTS_PATH))
var effect_id: String = effects.default  ## Сменить можно в любой момент, подействует со следующего «тудун».
var change := Callable()  ## Вещи героя: берёт эффект и возвращает его с добавками. Можно не задавать.
var track := ""  ## Музыка демонической вещи, пусто: обычная.
var chart := BeatChart.new()
var clock := BeatClock.new()
var buffed := false
var shake_scale: float = effects.shake  ## Сила тряски, Max выбрал 155%.

var _color := GOLD
var _last_beat := 0.0
var _phase := -1
var _shake := 0.0
var _punch := 0.0
var _bounce := 0.0
var _glow := { "left": 0.0, "right": 0.0 }
var _rings: Array[Dictionary] = []


func _ready() -> void:
	add_child(clock)
	clock.setup(chart)
	if beat_bar != null:
		beat_bar.chart = chart


## Запустить музыку. from_beat нужен для проверок, обычно круг идёт с начала.
func start(from_beat := 0.0) -> void:
	stop()
	clock.start(from_beat)
	_last_beat = from_beat - 0.001


## Сменить музыку вместе с разметкой: drummer/data/track_<id>.json и drummer/music/<id>.ogg. Пусто: обычная.
func set_track(id: String) -> void:
	if id == track:
		return
	var playing := clock.is_running()
	stop()
	track = id
	chart.read(BeatChart.PATH if id == "" else "res://drummer/data/track_%s.json" % id)
	clock.set_track(BeatClock.TRACK if id == "" else "res://drummer/music/%s.ogg" % id)
	if playing:
		start()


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
		if change.is_valid():
			effect = change.call(effect)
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
	label.add_theme_font_override("font", Art.TITLE)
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
			SquadEffect.ring(self, wide, ring.width * 5 * (1 - part) + 2, Color(_color, 1 - part))
	draw_set_transform(Vector2.ZERO)
	# Сцена нарисована на самом поле, здесь её свет, герой и барабаны.
	var hot := _bounce * (1.0 if buffed else 0.5)
	Art.dot(self, Art.Dot.GLOW, Vector2(0, 6), Vector2(330 + 60 * hot, 230 + 40 * hot), Color(_color, 0.45 + 0.45 * hot) if buffed else Color("ff5a3a", 0.18 + 0.3 * hot))
	Art.shadow(self, Vector2(0, 0), 78)
	var light := Color.WHITE.lerp(Color(1.35, 1.2, 1.0), hot)
	Art.hero(self, FEET + Vector2(0, 3 * _bounce), UNIT, 1 - _raise("left"), 1 - _raise("right"), light)
	for side: String in ["left", "right"]:
		if _glow[side] > 0:
			var skin := FEET + Vector2(-0.95 if side == "left" else 0.95, -0.6) * UNIT
			Art.dot(self, Art.Dot.GLOW, skin, Vector2(130, 84) * (0.7 + 0.5 * _glow[side]), Color(1, 0.75, 0.3, 0.9 * _glow[side]))
			Art.dot(self, Art.Dot.STAR, skin, Vector2(110, 90) * _glow[side], Color(1, 1, 0.9, _glow[side]))


## Три положения палочки: на коже, на полпути, над головой.
func _raise(side: String) -> float:
	var lift := _lift(side)
	return 0.0 if lift < 0.12 else (0.5 if lift < 0.5 else 1.0)
