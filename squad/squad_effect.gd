class_name SquadEffect
extends Node2D
## Короткие эффекты отряда: взмах, удар о пол, взрыв, слияние, надпись.

var _paint: Callable  ## Рисует кадр: (эффект, доля времени от 0 до 1).
var _progress := 0.0


static func slash(arena: Arena, at: Vector2, size: float, color: Color) -> void:
	_add(arena, at, 0.3, func(canvas: SquadEffect, t: float) -> void:
		var head := -PI / 2 + sqrt(t) * TAU * 1.1
		canvas.draw_set_transform(Vector2.ZERO, 0, Vector2(1, WarriorArt.SQUASH))
		for half in 2:
			_crescent(canvas, size * 0.95, head + half * PI, 2.3, size * 0.42, Color(color, 0.75 * (1 - t)))
			_crescent(canvas, size * 0.95, head + half * PI, 1.7, size * 0.13, Color(1, 0.98, 0.9, 1 - t)))


static func stomp(arena: Arena, at: Vector2, size: float, color: Color) -> void:
	Fx.of(arena).puff(Art.Dot.ROCK, at + Vector2(0, 16), 9, Color("a88468"), 13, 260, 0.5, false, 420)
	Fx.of(arena).puff(Art.Dot.SMOKE, at + Vector2(0, 16), 6, Color("6a4a48", 0.6), 52, 130, 0.6)
	_add(arena, at + Vector2(0, 14), 0.5, func(canvas: SquadEffect, t: float) -> void:
		canvas.draw_set_transform(Vector2.ZERO, 0, Vector2(1, WarriorArt.SQUASH))
		Art.dot(canvas, Art.Dot.GLOW, Vector2.ZERO, Vector2.ONE * size * 2.6 * sqrt(t), Color(color, 0.8 * (1 - t)))
		ring(canvas, size * sqrt(t), size * 0.32 * (1 - t), Color(color.lightened(0.25), 1 - t))
		# Трещины светятся и гаснут.
		for i in 7:
			var way := Vector2.from_angle(TAU * i / 7 + 0.4)
			var crack: PackedVector2Array = [way * size * 0.2, way.rotated(0.16) * size * 0.45, way.rotated(-0.05) * size * 0.72]
			canvas.draw_polyline(crack, Color("160b12", 0.8 * (1 - t)), 7, true)
			canvas.draw_polyline(crack, Color(color.lightened(0.4), 1 - t), 2.5, true))


static func bolt(arena: Arena, points: Array[Vector2], color: Color) -> void:
	_add(arena, Vector2.ZERO, 0.26, func(canvas: SquadEffect, t: float) -> void:
		# Каждый кадр новый излом: разряд дрожит.
		var line := PackedVector2Array([points[0]])
		for i in range(1, points.size()):
			for step in 5:
				line.append(points[i - 1].lerp(points[i], (step + 1) / 6.0) + Vector2(randf_range(-12, 12), randf_range(-12, 12)))
			line.append(points[i])
		canvas.draw_polyline(line, Color(color, 0.3 * (1 - t)), 20, true)
		canvas.draw_polyline(line, Color(color.lightened(0.25), 0.85 * (1 - t)), 8, true)
		canvas.draw_polyline(line, Color(1, 1, 1, 1 - t * t), 3, true)
		for point in points:
			Art.dot(canvas, Art.Dot.STAR, point, Vector2.ONE * 60 * (1 - t), Color.WHITE))


static func blast(arena: Arena, at: Vector2, size: float, color: Color) -> void:
	Fx.of(arena).puff(Art.Dot.SMOKE, at, 4, Color(color.darkened(0.6), 0.6), size * 0.7, 90, 0.5)
	Fx.of(arena).puff(Art.Dot.GLOW, at, 6, color.lightened(0.3), size * 0.22, 230, 0.4, true)
	_add(arena, at, 0.38, func(canvas: SquadEffect, t: float) -> void:
		canvas.draw_set_transform(Vector2.ZERO, 0, Vector2(1, WarriorArt.SQUASH))
		Art.dot(canvas, Art.Dot.GLOW, Vector2.ZERO, Vector2.ONE * size * (1.6 + 1.6 * sqrt(t)), Color(color, 1 - t))
		Art.dot(canvas, Art.Dot.GLOW, Vector2.ZERO, Vector2.ONE * size * 1.3 * (1 - t), Color(1, 1, 0.92, 1 - t))
		ring(canvas, size * sqrt(t), size * 0.3 * (1 - t), Color(color.lightened(0.4), 1 - t)))


## Кольцо, которое тает к середине.
static func ring(canvas: CanvasItem, r: float, width: float, color: Color) -> void:
	_crescent(canvas, r, 0, TAU, minf(width, r * 0.45), Color(color, color.a * 0.8), 0.0)


## Серп: яркий у головы и по внешнему краю, к хвосту и внутрь исчезает.
static func _crescent(canvas: CanvasItem, r: float, head: float, sweep: float, width: float, color: Color, tail := 1.0) -> void:
	if r < 3 or width < 1:
		return
	var parts := 26
	for i in parts:
		var quad := PackedVector2Array()
		var colors := PackedColorArray()
		for corner: Array in [[i, 1], [i + 1, 1], [i + 1, 0], [i, 0]]:
			var t: float = corner[0] / float(parts)
			var power := 1 - t * tail
			quad.append(Vector2.from_angle(head - sweep * t) * maxf(r - (0.0 if corner[1] == 1 else width * maxf(power, 0.05)), 0))
			colors.append(Color(color, color.a * power * corner[1]))
		canvas.draw_polygon(quad, colors)


## Воины слетаются с прежних мест в одного, затем вспышка.
static func merge(arena: Arena, from: Array, to: Vector2, color: Color) -> void:
	_add(arena, to, 0.9, func(canvas: SquadEffect, t: float) -> void:
		var flight := minf(t / 0.45, 1)
		if flight < 1:
			for point: Vector2 in from:
				Art.dot(canvas, Art.Dot.GLOW, (point - to) * (1 - flight * flight), Vector2.ONE * 110, color)
				Art.dot(canvas, Art.Dot.STAR, (point - to) * (1 - flight * flight), Vector2.ONE * 80, Color.WHITE)
			return
		var burst := (t - 0.45) / 0.55
		Art.dot(canvas, Art.Dot.GLOW, Vector2.ZERO, Vector2.ONE * 330 * sqrt(burst), Color(color.lightened(0.3), 1 - burst))
		Art.dot(canvas, Art.Dot.STAR, Vector2.ZERO, Vector2.ONE * 280 * (1 - burst), Color(1, 1, 1, 1 - burst))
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
