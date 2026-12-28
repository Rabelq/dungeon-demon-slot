class_name Beetle
extends Monster
## Жук. Рой растекается по отряду: чем больше врагов уже грызут бойца, тем охотнее жук бежит к другому.

const RETHINK := 0.8  ## Раз в столько секунд жук заново выбирает цель, чтобы не метаться.

var prey: Fighter
var _rethink := 0.0


func _physics_process(delta: float) -> void:
	_rethink -= delta
	super(delta)


func _choose_target() -> Fighter:
	if _rethink > 0 and is_instance_valid(prey) and prey.is_alive():
		return prey
	_rethink = RETHINK
	var crowd := {}
	for other: Fighter in allies():
		if other != self and other is Beetle and is_instance_valid(other.prey):
			crowd[other.prey] = crowd.get(other.prey, 0) + 1
	prey = null
	var best := INF
	for hero: Fighter in opponents():
		var score: float = distance_to(hero) + crowd.get(hero, 0) * stats.crowd_penalty
		if score < best:
			best = score
			prey = hero
	return prey
