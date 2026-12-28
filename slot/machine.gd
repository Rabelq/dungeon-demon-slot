class_name SlotMachine
extends Control
## Корпус автомата: рамка с лампочками, три барабана и подсветка того, что выпало.

signal reel_stopped(reel: int)
signal landed  ## Все барабаны стоят.
signal cell_clicked(cell: int)

const GAP := 4.0
const EDGE := 22.0
const IDLE_RIM := Color("7a2233")
const BULBS_ACROSS := 11

var reels: Array[SlotReel] = []
var rim := IDLE_RIM
var suspense := false

var _overlay := Control.new()
var _coins := CPUParticles2D.new()
var _bright: Array[int] = []  ## Клетки, которые остаются яркими. Пусто: яркие все.
var _lines: Array[Array] = []
var _time := 0.0
var _flash := 0.0
var _choosing := false


func _ready() -> void:
	for i in 3:
		var reel := SlotReel.new()
		reel.position = Vector2(EDGE + i * (SlotReel.CELL + GAP), EDGE)
		reel.stopped.connect(_on_reel_stopped.bind(i))
		add_child(reel)
		reels.append(reel)
	_overlay.set_anchors_preset(PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)
	_setup_coins()


func is_spinning() -> bool:
	return reels.any(func(reel: SlotReel) -> bool: return reel.spinning)


func show_board(board: Array[String], pool: Dictionary) -> void:
	for i in 3:
		reels[i].show_symbols(_column(board, i), pool)


func spin_to(board: Array[String], pool: Dictionary, new_rim: Color) -> void:
	clear_marks()
	rim = new_rim
	_flash = 1
	var numbers: Dictionary = Data.slot.spin
	var slow: float = 0.0 if SlotRules.suspense_cells(board).is_empty() else numbers.suspense
	for i in 3:
		reels[i].spin_to(_column(board, i), pool, numbers.stops[i], slow if i == 2 else 0.0)


func finish() -> void:
	for reel in reels:
		reel.finish()


func clear_marks() -> void:
	_bright = []
	_lines = []
	_choosing = false
	suspense = false
	_coins.emitting = false


## Подсветить клетки, остальные притушить.
func mark(cells: Array[int], lines: Array[Array] = [], choosing := false) -> void:
	_bright = cells
	_lines = lines
	_choosing = choosing


func celebrate(coins: int) -> void:
	_flash = 1
	_coins.amount = coins
	_coins.restart()


func cell_rect(cell: int) -> Rect2:
	var at := Vector2(cell % 3, floori(cell / 3.0))
	return Rect2(Vector2(EDGE, EDGE) + at * Vector2(SlotReel.CELL + GAP, SlotReel.CELL), Vector2.ONE * SlotReel.CELL)


func _column(board: Array[String], reel: int) -> Array[String]:
	return [board[reel], board[reel + 3], board[reel + 6]]


func _on_reel_stopped(reel: int) -> void:
	reel_stopped.emit(reel)
	if not is_spinning():
		clear_marks()
		landed.emit()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for cell in 9:
			if cell_rect(cell).has_point(event.position):
				cell_clicked.emit(cell)


func _process(delta: float) -> void:
	_time += delta
	_flash = move_toward(_flash, 0, delta * 1.6)
	queue_redraw()
	_overlay.queue_redraw()


func _draw() -> void:
	var body := Rect2(Vector2.ZERO, size)
	for i in 4:
		draw_rect(body.grow(1 + i * 2), Color(rim, (0.10 + 0.25 * _flash) * (1 - i / 4.0)), false, 2)
	draw_rect(body, Color("4a1020").lerp(rim, 0.35 + 0.3 * _flash))
	draw_rect(body, rim.lightened(0.25 * _flash), false, 3)
	var window := body.grow(-EDGE)
	draw_rect(window.grow(4), SymbolArt.GOLD.darkened(0.25))
	draw_rect(window, SymbolArt.DARK)
	for i in 3:
		draw_rect(Rect2(reels[i].position, reels[i].size), Color("2b1421"))
	_draw_bulbs(body.grow(-9))


func _draw_bulbs(track: Rect2) -> void:
	var step := track.size.x / (BULBS_ACROSS - 1)
	var down := roundi(track.size.y / step)
	var bulbs: Array[Vector2] = []
	for i in BULBS_ACROSS - 1:
		bulbs.append(track.position + Vector2(i * step, 0))
	for i in down:
		bulbs.append(track.position + Vector2(track.size.x, i * track.size.y / down))
	for i in BULBS_ACROSS - 1:
		bulbs.append(track.end - Vector2(i * step, 0))
	for i in down:
		bulbs.append(track.position + Vector2(0, track.size.y * (1 - float(i) / down)))
	var spinning := is_spinning()
	for i in bulbs.size():
		var lit: bool
		if spinning:
			lit = posmod(i - int(_time * (30 if suspense else 16)), 4) < 2
		elif _lines:
			lit = (i + int(_time * 7)) % 2 == 0
		else:
			lit = posmod(i - int(_time * 2.5), 5) == 0
		if lit:
			draw_circle(bulbs[i], 7, Color(rim.lightened(0.4), 0.3))
		draw_circle(bulbs[i], 3.6, Color("fff0bd") if lit else Color("7d4a2c"))


func _draw_overlay() -> void:
	if suspense:
		var column := Rect2(reels[2].position, reels[2].size)
		_overlay.draw_rect(column.grow(1), Color(SymbolArt.GOLD, 0.6 + 0.4 * sin(_time * 22)), false, 4)
	if _bright:
		var pulse := 0.5 + 0.5 * sin(_time * 7)
		for cell in 9:
			var rect := cell_rect(cell)
			if suspense and cell % 3 == 2:
				continue
			if cell not in _bright:
				_overlay.draw_rect(rect, Color(0.05, 0.02, 0.04, 0.62))
			elif _choosing or suspense or _lines:
				_overlay.draw_rect(rect.grow(-3), Color(SymbolArt.GOLD, 0.45 + 0.55 * pulse), false, 3)
			else:
				_overlay.draw_rect(rect.grow(-3), Color(rim.lightened(0.2), 0.9), false, 3)
	for line in _lines:
		var from := cell_rect(line[0]).get_center()
		var to := cell_rect(line[2]).get_center()
		var beyond := (to - from).normalized() * 36
		_overlay.draw_line(from - beyond, to + beyond, Color(SymbolArt.GOLD, 0.3), 14, true)
		_overlay.draw_line(from - beyond, to + beyond, Color("fff0bd", 0.85), 4, true)


func _setup_coins() -> void:
	_coins.emitting = false
	_coins.one_shot = true
	_coins.explosiveness = 0.85
	_coins.lifetime = 1.3
	_coins.position = size / 2
	_coins.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_coins.emission_rect_extents = Vector2(110, 60)
	_coins.direction = Vector2.UP
	_coins.spread = 55
	_coins.initial_velocity_min = 160
	_coins.initial_velocity_max = 420
	_coins.gravity = Vector2(0, 900)
	_coins.scale_amount_min = 0.35
	_coins.scale_amount_max = 0.7
	var shape := Gradient.new()
	shape.offsets = [0.0, 0.62, 0.68, 0.94, 1.0]
	shape.colors = [Color.WHITE, Color.WHITE, Color(0.7, 0.55, 0.4), Color(0.7, 0.55, 0.4), Color(1, 1, 1, 0)]
	var coin := GradientTexture2D.new()
	coin.gradient = shape
	coin.fill = GradientTexture2D.FILL_RADIAL
	coin.fill_from = Vector2(0.5, 0.5)
	coin.fill_to = Vector2(1, 0.5)
	coin.width = 24
	coin.height = 24
	_coins.texture = coin
	_coins.color = Color("ffd15c")
	add_child(_coins)
