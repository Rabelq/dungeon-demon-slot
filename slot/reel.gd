class_name SlotReel
extends Control
## Один барабан: лента символов едет вниз и останавливается на нужном в середине.

signal ticked  ## Через окно проехал ещё один символ.
signal stopped

const CELL := 92.0
const ROWS := 2.0  ## Видна средняя строка и по половине соседних.

var spinning := false

var _strip: Array[String] = []  ## Сверху запасной символ, затем три видимых, дальше всё, что проедет.
var _scroll := 0.0  ## Сколько символов осталось проехать.
var _distance := 0.0
var _time := 0.0
var _duration := 0.0
var _slow_from := 0.0  ## Доля пути до замедления, 1 если замедления нет.
var _slow_time := 0.0


func _init() -> void:
	clip_contents = true
	custom_minimum_size = Vector2(CELL, CELL * ROWS)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Сразу показать три символа без движения.
func show_symbols(symbols: Array[String], pool: Dictionary) -> void:
	spinning = false
	_strip = [SlotRules.pick(pool)]
	_strip.append_array(symbols)
	_scroll = 0
	_time = INF
	queue_redraw()


## seconds: время до остановки. slow: сколько секунд в конце барабан едет медленнее.
func spin_to(symbols: Array[String], pool: Dictionary, seconds: float, slow: float) -> void:
	var numbers: Dictionary = Data.slot.spin
	var fast_cells := roundi(numbers.speed * seconds)
	var slow_cells := roundi(numbers.speed * slow * numbers.suspense_share)
	var strip: Array[String] = [SlotRules.pick(pool)]
	strip.append_array(symbols)
	for i in fast_cells + slow_cells - 3:
		strip.append(SlotRules.pick(pool))
	strip.append_array(_strip.slice(1, 4))
	_strip = strip
	_distance = fast_cells + slow_cells
	_slow_from = fast_cells / _distance
	_slow_time = slow
	_duration = seconds + slow
	_scroll = _distance
	_time = 0
	spinning = true


## Остановить немедленно.
func finish() -> void:
	if spinning:
		_time = _duration
		_stop()


func _process(delta: float) -> void:
	if _time == INF:
		return
	_time += delta
	var bounce_time: float = Data.slot.spin.bounce_time
	if spinning and _time >= _duration:
		_stop()
	elif spinning:
		var before := ceili(_scroll)
		_scroll = _distance * (1.0 - _progress())
		if ceili(_scroll) != before:
			ticked.emit()
	elif _time < _duration + bounce_time:
		var t := (_time - _duration) / bounce_time
		_scroll = -Data.slot.spin.bounce * sin(t * TAU * 1.5) * pow(1 - t, 2)
	else:
		_scroll = 0
		_time = INF
	queue_redraw()


func _progress() -> float:
	var fast_time := _duration - _slow_time
	if _time < fast_time or _slow_time <= 0:
		return _slow_from * _time / fast_time
	var t := (_time - fast_time) / _slow_time
	return _slow_from + (1 - _slow_from) * lerpf(t, 1 - (1 - t) * (1 - t), 0.7)


func _stop() -> void:
	spinning = false
	_scroll = 0
	stopped.emit()


func _draw() -> void:
	if _strip.is_empty():
		return
	var first := floori(_scroll)
	for i in range(first - 1, first + 4):
		if i + 1 < 0 or i + 1 >= _strip.size():
			continue
		var symbol := _strip[i + 1]
		var center := Vector2(CELL / 2, (i - _scroll + ROWS / 2 - 1) * CELL)
		Art.dot(self, Art.Dot.GLOW, center + Vector2(0, 6), Vector2(104, 92), Color(0.25, 0.08, 0.05, 0.55))
		# На ходу символы вытянуты, это заменяет размытие.
		if spinning:
			draw_set_transform(Vector2(0, center.y * -0.22), 0, Vector2(1, 1.22))
		SymbolArt.draw(self, symbol, center, 29)
		draw_set_transform(Vector2.ZERO)
	# Тень сверху и снизу, чтобы барабан казался круглым.
	var shade := Color(0.12, 0.03, 0.06, 0.85)
	var none := Color(shade, 0)
	var deep := size.y * 0.34
	draw_polygon([Vector2.ZERO, Vector2(CELL, 0), Vector2(CELL, deep), Vector2(0, deep)], [shade, shade, none, none])
	draw_polygon([Vector2(0, size.y - deep), Vector2(CELL, size.y - deep), size, Vector2(0, size.y)], [none, none, shade, shade])
