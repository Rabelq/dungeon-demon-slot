class_name HideoutWalker
extends Node2D
## Главный герой в хайдауте. Идёт по дороге от клика или туда, куда жмут клавиши.

signal arrived

const RADIUS := 26.0

var room: HideoutRoom
var _path := PackedVector2Array()
var _walk := 0.0


func walk_to(target: Vector2) -> void:
	_path = room.find_path(position, target)


func stop() -> void:
	_path.clear()


func is_walking() -> bool:
	return not _path.is_empty()


## Шаг по клавишам. Вдоль стены или стола герой скользит, а не застревает.
func step(direction: Vector2, delta: float) -> void:
	stop()
	var shift: Vector2 = direction.normalized() * Data.hideout.hero.speed * delta
	for turn in [0.0, 0.5, -0.5, 1.0, -1.0, 1.4, -1.4]:
		var next: Vector2 = position + shift.rotated(turn) * cos(turn)
		if room.is_walkable(next):
			position = next
			_walk += delta * 11
			break


func _process(delta: float) -> void:
	if is_walking():
		var left: float = Data.hideout.hero.speed * delta
		_walk += delta * 11
		while left > 0 and is_walking():
			var distance := position.distance_to(_path[0])
			position = position.move_toward(_path[0], left)
			left -= distance
			if left >= 0:
				_path.remove_at(0)
		if not is_walking():
			arrived.emit()
	queue_redraw()


func _draw() -> void:
	HideoutRoom.glow(self, Vector2(0, 8), Vector2(70, 40), Color(1.0, 0.75, 0.35, 0.35))
	var lift := Vector2(0, -absf(sin(_walk)) * 7)
	# Начало координат под ногами, чтобы герой правильно заходил за предметы и перед ними.
	Figure.draw(self, Data.heroes.main_hero, Vector2(0, -RADIUS), RADIUS, HideoutRoom.GOLD, lift)
