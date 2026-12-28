class_name HideoutSpot
extends Node2D
## Место, к которому можно подойти: мап-девайс, NPC, портал. Начало координат на полу.

var id: String
var info: Dictionary
var highlighted := false
var time := 0.0


func setup(new_id: String, new_info: Dictionary) -> void:
	id = new_id
	info = new_info
	position = HideoutRoom.point(info.at)


func approach() -> Vector2:
	return position + HideoutRoom.point(info.approach)


## Область для клика относительно начала координат.
func click_area() -> Rect2:
	return Rect2(-110, -130, 220, 165)


func is_under(at: Vector2) -> bool:
	return visible and click_area().has_point(at - position)


func _process(delta: float) -> void:
	time += delta
	queue_redraw()


func draw_title(at: Vector2, text: String = info.title) -> void:
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	var plate := Rect2(at + Vector2(-width / 2 - 12, -19), Vector2(width + 24, 27))
	draw_rect(plate, Color(0.09, 0.03, 0.07, 0.85))
	draw_rect(plate, Color(HideoutRoom.GOLD, 1.0 if highlighted else 0.35), false, 2)
	draw_string(font, at - Vector2(width / 2, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color.WHITE if highlighted else Color("f6e6c8"))
