class_name SquadEffect
extends Node2D
## Короткие эффекты отряда: взмах, удар о пол, взрыв, слияние, надпись.

var _paint: Callable  ## Рисует кадр: (эффект, доля времени от 0 до 1).
var _progress := 0.0


static func slash(arena: Arena, at: Vector2, size: float, color: Color) -> void:
	_add(arena, at, 0.28, func(canvas: SquadEffect, t: float) -> void:
		var from := -PI / 2 + t * TAU
		canvas.draw_circle(Vector2.ZERO, size, Color(color, 0.1 * (1 - t)))
		canvas.draw_arc(Vector2.ZERO, size * 0.72, from, from + 2.4, 24, Color(color, 0.55 * (1 - t)), 15, true)
		canvas.draw_arc(Vector2.ZERO, size * 0.8, from, from + 2.4, 24, Color("fff6dd", 1 - t), 3, true))


static func stomp(arena: Arena, at: Vector2, size: float, color: Color) -> void:
	_add(arena, at, 0.45, func(canvas: SquadEffect, t: float) -> void:
		canvas.draw_circle(Vector2.ZERO, size * sqrt(t), Color(color, 0.25 * (1 - t)))
		canvas.draw_arc(Vector2.ZERO, size * sqrt(t), 0, TAU, 48, Color(color, 1 - t), 8 * (1 - t) + 1, true)
		for i in 7:
			var way := Vector2.from_angle(TAU * i / 7 + 0.4)
			canvas.draw_line(way * size * 0.3, way * size * (0.4 + 0.5 * t), Color("160b12", 0.8 * (1 - t)), 3, true))


static func bolt(arena: Arena, points: Array[Vector2], color: Color) -> void:
	var line := PackedVector2Array([points[0]])
	for i in range(1, points.size()):
		for step in [0.33, 0.66]:
			line.append(points[i - 1].lerp(points[i], step) + Vector2(randf_range(-9, 9), randf_range(-9, 9)))
		line.append(points[i])
	_add(arena, Vector2.ZERO, 0.22, func(canvas: SquadEffect, t: float) -> void:
		canvas.draw_polyline(line, Color(color, 0.6 * (1 - t)), 8, true)
		canvas.draw_polyline(line, Color("fff6dd", 1 - t), 2.5, true))


static func blast(arena: Arena, at: Vector2, size: float, color: Color) -> void:
	_add(arena, at, 0.35, func(canvas: SquadEffect, t: float) -> void:
		canvas.draw_circle(Vector2.ZERO, size * sqrt(t), Color(color, 0.45 * (1 - t)))
		canvas.draw_arc(Vector2.ZERO, size * sqrt(t), 0, TAU, 40, Color(color.lightened(0.5), 1 - t), 4, true))


## Воины слетаются с прежних мест в одного, затем вспышка.
static func merge(arena: Arena, from: Array, to: Vector2, color: Color) -> void:
	_add(arena, to, 0.9, func(canvas: SquadEffect, t: float) -> void:
		var flight := minf(t / 0.45, 1)
		if flight < 1:
			for point: Vector2 in from:
				canvas.draw_circle((point - to) * (1 - flight * flight), 24, color)
				canvas.draw_circle((point - to) * (1 - flight * flight), 13, Color("fff6dd"))
			return
		var burst := (t - 0.45) / 0.55
		for i in 12:
			var ray := Vector2.from_angle(TAU * i / 12)
			canvas.draw_line(ray * (20 + 40 * burst), ray * (34 + 60 * burst), Color("f2b84b", 1 - burst), 4, true)
		canvas.draw_arc(Vector2.ZERO, 20 + 50 * burst, 0, TAU, 40, Color("ffe9b0", 1 - burst), 5, true))


static func popup(arena: Arena, at: Vector2, text: String, color: Color, font_size := 18, seconds := 0.8) -> void:
	var here := arena.to_view(at)
	var popup_effect := _add(arena, at + Vector2(0, -44), seconds, func(canvas: SquadEffect, t: float) -> void:
		var font := ThemeDB.fallback_font
		var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		# Подпись не должна уходить за край поля.
		var left := clampf(-width / 2, 20 - here.x, Arena.VIEW.x - 20 - here.x - width)
		var place := Vector2(left, -24 * t)
		var alpha := minf(1, (1 - t) * 3)
		canvas.draw_string_outline(font, place, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 6, Color("160b12", alpha))
		canvas.draw_string(font, place, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(color, alpha)))
	popup_effect.scale = arena.text_scale()


static func _add(arena: Arena, at: Vector2, seconds: float, paint: Callable) -> SquadEffect:
	var effect := SquadEffect.new()
	effect._paint = paint
	effect.position = at
	arena.effects.add_child(effect)
	var tween := effect.create_tween()
	tween.tween_property(effect, "_progress", 1.0, seconds)
	tween.tween_callback(effect.queue_free)
	return effect


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	_paint.call(self, _progress)
