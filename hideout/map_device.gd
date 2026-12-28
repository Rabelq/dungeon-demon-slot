class_name MapDevice
extends HideoutSpot
## Мап-девайс: рулетка на постаменте. Когда карта выбрана, крутится быстрее и горит.

const SECTORS := 20
const TILT := Vector2(1, 0.5)

var active := false
var _turn := 0.0
var _heat := 0.0


func click_area() -> Rect2:
	return Rect2(-135, -80, 270, 150)


func _process(delta: float) -> void:
	_heat = move_toward(_heat, 1.0 if active else 0.0, delta * 1.5)
	_turn += delta * (0.25 + _heat * 3)
	super(delta)


func _draw() -> void:
	var light := Color("b06cf0").lerp(Color("ff7a33"), 1 - _heat)
	HideoutRoom.glow(self, Vector2(0, 0), Vector2(230, 130), Color(light, 0.35 + _heat * 0.35))
	draw_colored_polygon(HideoutRoom.ellipse(Vector2(0, 34), Vector2(132, 66)), Color(0, 0, 0, 0.45))
	for layer: Array in [[24, 124, "241019"], [16, 124, "4a2417"], [4, 116, "2e1420"], [-6, 122, "8a5a24"], [-14, 122, "f2b84b" if not highlighted else "ffe09a"]]:
		draw_colored_polygon(HideoutRoom.ellipse(Vector2(0, layer[0]), Vector2(layer[1], layer[1]) * TILT, 60), Color(layer[2]))
	var top := Vector2(0, -14)
	draw_colored_polygon(HideoutRoom.ellipse(top, Vector2(112, 112) * TILT, 60), Color("160b12"))
	for i in SECTORS:
		var from := _turn + TAU * i / SECTORS
		var to := from + TAU / SECTORS
		var middle := (from + to) / 2
		var color := Color("b82733") if i % 2 == 0 else Color("1d0f18")
		draw_colored_polygon([
			top + Vector2.from_angle(from) * 106 * TILT, top + Vector2.from_angle(middle) * 107 * TILT, top + Vector2.from_angle(to) * 106 * TILT,
			top + Vector2.from_angle(to) * 62 * TILT, top + Vector2.from_angle(from) * 62 * TILT,
		], color.lerp(light, _heat * 0.3))
		draw_circle(top + Vector2.from_angle(middle) * 88 * TILT, 3, Color(HideoutRoom.GOLD, 0.9))
	draw_colored_polygon(HideoutRoom.ellipse(top, Vector2(62, 62) * TILT), Color("5a2a18"))
	draw_colored_polygon(HideoutRoom.ellipse(top, Vector2(50, 50) * TILT), Color("7a3b22"))
	for i in 4:
		draw_line(top, top + Vector2.from_angle(_turn + TAU * i / 4) * 46 * TILT, HideoutRoom.GOLD, 4, true)
	draw_circle(top + Vector2.from_angle(-_turn * 2.2) * 98 * TILT, 6, Color.WHITE)
	_draw_map(top + Vector2(0, -44 + sin(time * 2) * 5), light)
	draw_title(Vector2(0, 72))


## Парящая карта над рулеткой.
func _draw_map(at: Vector2, light: Color) -> void:
	HideoutRoom.glow(self, at, Vector2(54, 54), Color(light, 0.8))
	var width := 17.0 * (0.35 + 0.65 * absf(cos(time * 1.3)))
	var card := Rect2(at - Vector2(width, 24), Vector2(width * 2, 48))
	draw_rect(card, Color("f6e6c8"))
	draw_rect(card, HideoutRoom.GOLD, false, 2)
	draw_colored_polygon([at + Vector2(0, -13), at + Vector2(width * 0.6, 0), at + Vector2(0, 13), at + Vector2(-width * 0.6, 0)], light.darkened(0.25))
