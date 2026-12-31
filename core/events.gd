extends Node
## Договор между частями игры. Части общаются только этими сигналами.
## Менять список сигналов можно только в базе (папка core).

# Слот сообщает, слушает отряд: выпал воин. boost это баф: молния, яд, лёд или тьма.
signal unit_rolled(warrior: String, element: String, boost: String)

# База сообщает, слушают все.
signal hideout_entered
signal run_started
signal wave_started(wave: int)
signal wave_ended(wave: int)
signal run_ended(victory: bool)

# Монстры сообщают, слушают база и отряд.
signal enemy_died(enemy_id: String, gold: int, coins: int)
signal enemy_leaked(enemy_id: String, bite: int)  ## Враг дошёл до главного героя.
signal wave_cleared(wave: int)

# Отряд сообщает, слушает слот: игрок смотрит на этого воина. Пусто, если ни на кого.
signal unit_inspected(unit: Dictionary)

# Монстры сообщают: с врага выпала вещь, она уже у игрока. at: точка поля.
signal item_found(item: Dictionary, at: Vector2)

# Хайдаут сообщает, слушает база: герой вошёл в портал.
signal map_entered(difficulty: int)

# База сообщает: изменилось что-то в GameState (золото, монеты, отряд, здоровье героя, фаза).
signal state_changed

# Барабанщик сообщает, слушают башни. Баф начался на ударе «тудун»:
# strength 0.6 значит +60%, duration в секундах. Конец бафа всегда приходит вторым сигналом.
signal beat_buff_started(strength: float, duration: float)
signal beat_buff_ended
# Приходит на том же ударе, чуть раньше beat_buff_started. effect: строка из drummer/data/beat_effects.json,
# чтобы вещь героя могла менять бит: attack_speed и damage (добавка башням сверх strength),
# enemy_slow (доля, 1 значит корни) и enemy_slow_time (секунды). Нет ключа, нет и действия.
signal beat_dropped(effect: Dictionary)
