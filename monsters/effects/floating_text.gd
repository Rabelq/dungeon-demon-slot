class_name FloatingText
extends Label
## Всплывающая надпись над полем: урон, золото, реплика босса.

const BOX := Vector2(260, 30)


static func show_at(arena: Arena, at: Vector2, line: String, color: Color, font_size: int, time := 0.6) -> void:
	var label := FloatingText.new()
	label.text = line
	label.size = BOX
	label.scale = arena.text_scale()
	label.position = at - BOX / 2 * label.scale
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color("160b12"))
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_font_size_override("font_size", font_size)
	arena.effects.add_child(label)
	var tween := label.create_tween()
	tween.tween_property(label, "position:y", label.position.y - 26 * label.scale.y, time)
	tween.parallel().tween_property(label, "modulate:a", 0.0, time * 0.4).set_delay(time * 0.6)
	tween.tween_callback(label.queue_free)
