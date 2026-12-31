class_name HideoutNpc
extends HideoutSpot
## NPC хайдаута за своим рабочим местом. Фигурки временные, как и в бою.

const RADIUS := 27.0


func _draw() -> void:
	draw_colored_polygon(HideoutRoom.ellipse(Vector2(0, 14), Vector2(118, 34)), Color(0, 0, 0, 0.35))
	HideoutRoom.glow(self, Vector2(0, 0), Vector2(150, 70), Color(Color(info.color), 0.55 if highlighted else 0.3))
	match id:
		"stash":
			_draw_chest(Vector2.ZERO, 1.4)
			draw_title(Vector2(0, 42))
			return
		"mechanic":
			_draw_slot_machine(Vector2(-62, 6))
			_draw_crate(Vector2(68, 8))
		"jeweler":
			_draw_showcase(Vector2(66, 8))
			_draw_mirror(Vector2(-70, 6))
		"collector":
			_draw_chest(Vector2(66, 8), 1.0)
			_draw_chest(Vector2(-68, 4), 0.8)
	_draw_body(Vector2(0, -RADIUS + 6))
	draw_title(Vector2(0, 50))


func _draw_body(center: Vector2) -> void:
	var lift := Vector2(0, sin(time * 2.2 + position.x) * 2 - 2)
	var head := center + lift
	for side in [-1, 1]:
		var horn := head + Vector2(side * 13, -17)
		draw_colored_polygon([horn + Vector2(-side * 6, 4), horn + Vector2(side * 7, 6), horn + Vector2(side * 13, -17)], Color("f6e6c8"))
	Figure.draw(self, info, center, RADIUS, HideoutRoom.GOLD if highlighted else Color("7a2233"), lift)
	match id:
		"mechanic":  # Очки на лбу и гаечный ключ.
			draw_line(head + Vector2(-19, -12), head + Vector2(19, -12), Color("2b1420"), 4)
			for side in [-1, 1]:
				draw_circle(head + Vector2(side * 8, -12), 7, HideoutRoom.GOLD)
				draw_circle(head + Vector2(side * 8, -12), 4.5, Color("8fe3ff"))
			var hand := head + Vector2(25, 10)
			draw_line(hand, hand + Vector2(10, -26), Color("c9ccd6"), 5, true)
			draw_arc(hand + Vector2(12, -31), 6, -0.6, 3.9, 12, Color("c9ccd6"), 4, true)
		"jeweler":  # Монокль и камень в руке.
			draw_arc(head + Vector2(8, -1), 7, 0, TAU, 20, HideoutRoom.GOLD, 2.5, true)
			draw_line(head + Vector2(13, 5), head + Vector2(16, 17), HideoutRoom.GOLD, 1.5, true)
			_draw_gem(head + Vector2(-29, 4 + sin(time * 3) * 3), 9, Color("ff5b7a"))
		"collector":  # Цилиндр с лентой.
			draw_colored_polygon(HideoutRoom.ellipse(head + Vector2(0, -20), Vector2(24, 6)), Color("1d0f18"))
			draw_rect(Rect2(head + Vector2(-15, -48), Vector2(30, 28)), Color("1d0f18"))
			draw_rect(Rect2(head + Vector2(-15, -29), Vector2(30, 6)), Color("b82733"))


func _draw_gem(at: Vector2, size: float, color: Color) -> void:
	draw_colored_polygon([at + Vector2(-size, -size * 0.3), at + Vector2(-size * 0.5, -size * 0.8), at + Vector2(size * 0.5, -size * 0.8), at + Vector2(size, -size * 0.3), at + Vector2(0, size)], color)
	draw_colored_polygon([at + Vector2(-size * 0.5, -size * 0.8), at + Vector2(size * 0.5, -size * 0.8), at + Vector2(0, -size * 0.2)], color.lightened(0.5))


func _draw_slot_machine(at: Vector2) -> void:
	draw_rect(Rect2(at + Vector2(-34, -104), Vector2(68, 106)), Color("8c1c2e"))
	draw_rect(Rect2(at + Vector2(-34, -104), Vector2(68, 106)), HideoutRoom.GOLD, false, 3)
	draw_circle(at + Vector2(0, -106), 15, HideoutRoom.GOLD)
	draw_circle(at + Vector2(0, -106), 10, Color("ff7a33") if fmod(time, 1.2) < 0.6 else Color("ffd98a"))
	for i in 9:
		var cell := Rect2(at + Vector2(-26 + (i % 3) * 18, -86 + floori(i / 3.0) * 18), Vector2(16, 16))
		draw_rect(cell, Color("f6e6c8"))
		draw_circle(cell.get_center(), 5, [Color("b82733"), Color("4a9f6e"), Color("5b3fa0")][(i * 2 + int(time * 1.5)) % 3])
	draw_rect(Rect2(at + Vector2(-24, -22), Vector2(48, 10)), Color("3a0f1c"))
	draw_line(at + Vector2(37, -44), at + Vector2(46, -74), Color("c9ccd6"), 4, true)
	draw_circle(at + Vector2(46, -76), 7, Color("e8434d"))


func _draw_crate(at: Vector2) -> void:
	draw_rect(Rect2(at + Vector2(-32, -38), Vector2(64, 40)), Color("6b3f22"))
	draw_rect(Rect2(at + Vector2(-32, -38), Vector2(64, 40)), Color("3b2012"), false, 3)
	draw_line(at + Vector2(-32, -18), at + Vector2(32, -18), Color("3b2012"), 2)
	for i in 3:
		var gear := at + Vector2(-17 + i * 18, -44 - (i % 2) * 8)
		for tooth in 8:
			draw_circle(gear + Vector2.from_angle(TAU * tooth / 8 + time * 0.4 * (1 if i % 2 else -1)) * 9, 2.6, Color("b9a06a"))
		draw_circle(gear, 9, Color("b9a06a"))
		draw_circle(gear, 3.5, Color("3b2012"))


func _draw_showcase(at: Vector2) -> void:
	draw_rect(Rect2(at + Vector2(-40, -34), Vector2(80, 36)), Color("4a2417"))
	draw_rect(Rect2(at + Vector2(-40, -66), Vector2(80, 32)), Color(0.55, 0.85, 0.95, 0.22))
	draw_rect(Rect2(at + Vector2(-40, -66), Vector2(80, 68)), HideoutRoom.GOLD, false, 2.5)
	draw_line(at + Vector2(-40, -34), at + Vector2(40, -34), HideoutRoom.GOLD, 2)
	for i in 3:
		_draw_gem(at + Vector2(-25 + i * 25, -46), 9, [Color("4aa3ff"), Color("e8434d"), Color("62d06b")][i])


func _draw_mirror(at: Vector2) -> void:
	draw_line(at + Vector2(0, -30), at, Color("8a5a24"), 6)
	draw_colored_polygon(HideoutRoom.ellipse(at, Vector2(22, 6)), Color("8a5a24"))
	draw_colored_polygon(HideoutRoom.ellipse(at + Vector2(0, -62), Vector2(29, 40)), HideoutRoom.GOLD)
	draw_colored_polygon(HideoutRoom.ellipse(at + Vector2(0, -62), Vector2(23, 34)), Color("6f93a8"))
	draw_line(at + Vector2(-9, -52), at + Vector2(7, -80), Color(1, 1, 1, 0.55), 4, true)


func _draw_chest(at: Vector2, size: float) -> void:
	var body := Rect2(at + Vector2(-38, -34) * size, Vector2(76, 36) * size)
	var lid := HideoutRoom.ellipse(at + Vector2(0, -34) * size, Vector2(38, 24) * size).slice(20)
	lid.append(at + Vector2(38, -34) * size)
	draw_colored_polygon(lid, Color("5b3fa0"))
	draw_rect(body, Color("46307d"))
	for x in [-26, 20]:
		draw_rect(Rect2(at + Vector2(x, -50) * size, Vector2(7, 52) * size), HideoutRoom.GOLD.darkened(0.15))
	draw_rect(body, HideoutRoom.GOLD, false, 2.5)
	draw_circle(at + Vector2(0, -30) * size, 8 * size, HideoutRoom.GOLD)
	draw_circle(at + Vector2(0, -30) * size, 4 * size, Color("ff9d5c").lerp(Color.WHITE, 0.5 + 0.5 * sin(time * 2)))
