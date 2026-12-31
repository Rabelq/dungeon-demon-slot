class_name MonsterArt
## Рисует врагов из отрендеренных листов: восемь кадров шага, у Крупье ещё ставка.


class Pose:
	var way := Vector2(-0.7, 0.7)  ## Куда идёт.
	var walk := 0.0  ## Шаг ног, полный круг это TAU.
	var flash := 0.0  ## Белая вспышка от удара.
	var windup := 0.0  ## Замах от 0 до 1.
	var strike := 0.0  ## Только что ударил, от 1 до 0.
	var angry := false
	var cold := 0.0  ## Насколько замедлен, от 0 до 1.


const UNIT := { "beetle": 1.3, "spider": 1.2, "orc": 1.3, "ogre": 1.2, "croupier": 1.2 }  ## Единица модели в долях радиуса.


static func draw(canvas: CanvasItem, id: String, center: Vector2, r: float, pose: Pose) -> void:
	var feet := center + Vector2(0, r * 0.8)
	var frame := posmod(floori(pose.walk / TAU * 8), 8)
	if id == "croupier" and pose.strike > 0:
		frame = 9
	elif id == "croupier" and pose.windup > 0:
		frame = 8
	var light := Color(1.3, 0.72, 0.62) if pose.angry else Color.WHITE
	light = light.lerp(Color(0.55, 0.85, 1.35), pose.cold)
	light = light.lerp(Color(3, 3, 3), pose.flash)
	light.a = 1
	Art.figure(canvas, id, feet, r * UNIT[id], pose.way, frame, light)
