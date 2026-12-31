class_name BeatBar
extends Control
## Полоска бита: видно, сколько осталось до «тудун» и сколько ещё держится баф.

const COLORS := { "calm": Color("3b2230"), "build": Color("7a2233"), "signal": Color("d8492f"), "buff": Color("f2b84b") }

var chart: BeatChart
var beat := 0.0:
	set(value):
		beat = value
		queue_redraw()


func _draw() -> void:
	if chart == null:
		return
	var at := fposmod(beat, chart.cycle)
	var current := chart.phase_at(beat)
	var font := get_theme_default_font()
	Look.box(self, "bar", Rect2(Vector2.ZERO, size).grow(4))
	for i in chart.phases.size():
		var from: float = chart.phases[i].from
		var color: Color = COLORS[chart.phases[i].id]
		var block := Rect2(_x(from), 0, _x(chart.phase_end(i)) - _x(from), size.y)
		draw_rect(block.grow_individual(-1, 0, -1, 0), color if i == current else color.darkened(0.45))
	for hit: Dictionary in chart.hits:
		var tall: float = size.y * (0.2 + 0.7 * hit.power)
		var bright := 1.0 if hit.has("word") else 0.4
		draw_line(Vector2(_x(hit.beat) + 2, size.y), Vector2(_x(hit.beat) + 2, size.y - tall), Color(1, 0.95, 0.85, bright * (0.35 if hit.beat < at else 1.0)), 3)
	draw_line(Vector2(_x(at), -6), Vector2(_x(at), size.y + 6), Color.WHITE, 4)
	draw_string_outline(font, Vector2(0, -12), chart.phases[current].name, HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, 8, Color("160b12"))
	draw_string(font, Vector2(0, -12), chart.phases[current].name, HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, Color("f6e6c8"))


func _x(at: float) -> float:
	return at / chart.cycle * size.x
