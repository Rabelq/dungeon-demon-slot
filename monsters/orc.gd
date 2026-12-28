class_name Orc
extends Monster
## Орк. Обычный боец, но раненый впадает в ярость: краснеет, быстрее идёт и чаще бьёт.


func take_damage(amount: float, attacker: Fighter = null) -> void:
	super(amount, attacker)
	if not angry and is_alive() and hp < max_hp * stats.rage_below_hp:
		angry = true
		attack_interval *= stats.rage_interval
		speed *= stats.rage_speed
