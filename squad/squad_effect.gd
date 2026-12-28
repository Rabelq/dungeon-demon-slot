class_name SquadEffect
extends Node2D
## Короткие эффекты отряда: карта, огонь, зелье, удар Палача, прикрытие, слияние.

var _paint: Callable  ## Рисует кадр: (эффект, доля времени от 0 до 1).
var _progress := 0.0


static func card(arena: Arena, from: Vector2, to: Vector2) -> void:
	_add(arena, from, 0.16, func(canvas: SquadEffect, t: float) -> void:
		canvas.draw_set_transform((to - from) * t, t * TAU)
		canvas.draw_rect(Rect2(-5, -8, 10, 16), Color("f6e6c8"))
		canvas.draw_rect(Rect2(-2.5, -4, 5, 8), Color("c8273a")))


static func fire(arena: Arena, from: Vector2, to: Vector2, size: float) -> void:
	arena.show_shot(from, to, Color("ff7a33"))
	_add(arena, to, 0.4, func(canvas: SquadEffect, t: float) -> void:
		canvas.draw_circle(Vector2.ZERO, size * sqrt(t), Color("ff7a33", 0.45 * (1 - t)))
		canvas.draw_arc(Vector2.ZERO, size * sqrt(t), 0, TAU, 40, Color("ffd07a", 1 - t), 4, true))


static func potion(arena: Arena, from: Vector2, to: Vector2) -> void:
	_add(arena, from, 0.45, func(canvas: SquadEffect, t: float) -> void:
		var color := Color("4fc48a", 1 - t)
		if from != to:
			canvas.draw_line(Vector2.ZERO, to - from, color, 5, true)
		canvas.draw_arc(to - from, 18 + 14 * t, 0, TAU, 32, color, 4, true))


static func slash(arena: Arena, at: Vector2) -> void:
	_add(arena, at, 0.3, func(canvas: SquadEffect, t: float) -> void:
		var color := Color("ffe0d8", 1 - t)
		for side in [-1, 1]:
			canvas.draw_line(Vector2(-26 * side, -26), Vector2(26 * side, 26), color, 6 * (1 - t) + 1, true))


static func guard(arena: Arena, ally: Vector2, tank: Vector2) -> void:
	_add(arena, ally, 0.25, func(canvas: SquadEffect, t: float) -> void:
		canvas.draw_line(Vector2.ZERO, tank - ally, Color("7ab8ff", 0.7 * (1 - t)), 3, true))


## Герои слетаются с прежних мест в одного, затем вспышка.
static func merge(arena: Arena, from: Array, to: Vector2, stats: Dictionary, rim: Color) -> void:
	_add(arena, to, 0.9, func(canvas: SquadEffect, t: float) -> void:
		var flight := minf(t / 0.45, 1)
		if flight < 1:
			for point: Vector2 in from:
				Figure.draw(canvas, stats, (point - to) * (1 - flight * flight), Fighter.RADIUS, rim)
			return
		var burst := (t - 0.45) / 0.55
		for i in 12:
			var ray := Vector2.from_angle(TAU * i / 12)
			canvas.draw_line(ray * (20 + 40 * burst), ray * (34 + 60 * burst), Color("f2b84b", 1 - burst), 4, true)
		canvas.draw_arc(Vector2.ZERO, 20 + 50 * burst, 0, TAU, 40, Color("ffe9b0", 1 - burst), 5, true))


static func popup(arena: Arena, at: Vector2, text: String, color: Color, font_size := 18, seconds := 0.8) -> void:
	_add(arena, at + Vector2(0, -44), seconds, func(canvas: SquadEffect, t: float) -> void:
		var font := ThemeDB.fallback_font
		var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		# Подпись не должна уходить за край поля.
		var left := clampf(-width / 2, 20 - at.x, Arena.SIZE.x - 20 - at.x - width)
		var place := Vector2(left, -24 * t)
		var alpha := minf(1, (1 - t) * 3)
		canvas.draw_string_outline(font, place, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 6, Color("160b12", alpha))
		canvas.draw_string(font, place, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(color, alpha)))


static func _add(arena: Arena, at: Vector2, seconds: float, paint: Callable) -> void:
	var effect := SquadEffect.new()
	effect._paint = paint
	effect.position = at
	arena.effects.add_child(effect)
	var tween := effect.create_tween()
	tween.tween_property(effect, "_progress", 1.0, seconds)
	tween.tween_callback(effect.queue_free)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	_paint.call(self, _progress)
