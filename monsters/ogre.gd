class_name Ogre
extends Monster
## Огр. Долго замахивается (на полу виден красный круг) и бьёт всех, кто в круге.
## Если убить его во время замаха, удара не будет.


func _act(target: Fighter) -> void:
	var at := target.position
	var target_id := target.get_instance_id()  # К концу замаха цель может погибнуть, ссылку хранить нельзя.
	mark_ground(at, stats.splash_radius, stats.windup)
	cast(stats.windup, func() -> void: _slam(at, target_id))


func _slam(at: Vector2, target_id: int) -> void:
	_lunge = 1.0
	_lunge_direction = position.direction_to(at)
	Shockwave.burst(arena, at, stats.splash_radius * Arena.CELL, Color("ffb066"))
	for hero: Fighter in heroes_near(at, stats.splash_radius):
		hero.take_damage(damage if hero.get_instance_id() == target_id else damage * stats.splash_share, self)
