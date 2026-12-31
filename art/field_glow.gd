class_name FieldGlow
extends Node2D
## Живой свет на поле: свечи и лава мерцают, из ворот и лавы летят угли. Места огней сохранил tools/art/field.py.

const PATH := "res://art/field_lights.json"

var _lights: Array = JSON.parse_string(FileAccess.get_file_as_string(PATH))
var _time := 0.0
var _embers: Array[Dictionary] = []


func _ready() -> void:
	var glow := CanvasItemMaterial.new()
	glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = glow


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	if randf() < delta * 14:
		var hot := _lights.filter(func(light: Array) -> bool: return light[3] == 14 and light[2][2] < 0.1 or light[3] == 60)
		if not hot.is_empty():
			var light: Array = hot.pick_random()
			_embers.append({ "at": Vector2(light[0], light[1]) + Vector2(randf_range(-55, 55), randf_range(0, 45)), "age": 0.0, "way": randf_range(-14, 14), "size": randf_range(5, 11) })
	for ember in _embers:
		ember.age += delta
		ember.at += Vector2(ember.way + sin(_time * 3 + ember.size) * 12, -38) * delta
	_embers = _embers.filter(func(ember: Dictionary) -> bool: return ember.age < 2.2)
	queue_redraw()


func _draw() -> void:
	for i in _lights.size():
		var light: Array = _lights[i]
		var flicker := 0.75 + 0.15 * sin(_time * 7.3 + i * 2.1) + 0.1 * sin(_time * 17.7 + i * 5.3)
		var size := 60 + 26 * sqrt(light[3])
		Art.dot(self, Art.Dot.GLOW, Vector2(light[0], light[1]), Vector2.ONE * size * (0.92 + 0.08 * flicker), Color(light[2][0], light[2][1], light[2][2], 0.34 * flicker))
	for ember in _embers:
		Art.dot(self, Art.Dot.GLOW, ember.at, Vector2.ONE * ember.size, Color(1, 0.62, 0.2, 1 - ember.age / 2.2))
