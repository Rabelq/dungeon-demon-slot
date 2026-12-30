extends Node
## Проверки барабанщика. Запуск: godot --headless --fixed-fps 60 res://drummer/drummer_checks.tscn

var _failures := 0
var _beat := 0.0
var _started: Array = []
var _ended: Array = []
var _words := ""


func _ready() -> void:
	var drummer: Drummer = load("res://drummer/drummer.tscn").instantiate()
	add_child(drummer)
	drummer.set_process(false)
	var chart := drummer.chart
	Events.beat_buff_started.connect(func(strength: float, duration: float) -> void: _started.append([_beat, strength, duration]))
	Events.beat_buff_ended.connect(func() -> void: _ended.append(_beat))
	drummer.struck.connect(func(_power: float, word: String) -> void: _words += word)

	var track: float = drummer.clock.player.stream.get_length()
	var laps := chart.to_beats(track - chart.offset) / chart.cycle
	check(absf(laps - roundf(laps)) < 0.001, "в музыке целое число кругов: %.4f" % laps)
	check(chart.hits.any(func(hit: Dictionary) -> bool: return hit.beat == chart.phase_start("buff")), "баф начинается ровно на ударе")

	# Два круга с неровными кадрами, как на слабом компьютере.
	var count := [0]
	drummer.struck.connect(func(_power: float, _word: String) -> void: count[0] += 1)
	drummer._last_beat = -0.001
	seed(5)
	while _beat < chart.cycle * 2 - 0.01:
		drummer.play_to(_beat)
		_beat = minf(_beat + randf_range(0.01, 0.2), chart.cycle * 2 - 0.01)
	drummer.play_to(_beat)
	check(count[0] == chart.hits.size() * 2, "каждый удар прозвучал один раз: %d" % count[0])
	check(_words == "ТУНТУНТУНТУДУН!".repeat(2), "слова идут по порядку")
	check(_started.size() == 2 and _ended.size() == 1, "два бафа за два круга, первый закончился")
	check(_started[0][0] - chart.phase_start("buff") < 0.2, "баф начался в первый же кадр после удара")
	check(is_equal_approx(_started[0][1], drummer.effects.effects.rage.strength), "сила бафа из данных")
	check(absf(_started[0][2] - chart.to_seconds(chart.cycle - _started[0][0])) < 0.001, "длительность бафа до конца части")

	drummer.stop()
	check(_ended.size() == 2, "остановка музыки снимает баф")
	drummer.stop()
	check(_ended.size() == 2, "лишнего сигнала конца нет")

	# Вкладку свернули посреди круга и вернулись сразу в баф.
	drummer.play_to(chart.cycle * 5 + chart.phase_start("buff") + 2)
	check(_started.size() == 3 and count[0] == chart.hits.size() * 2, "после паузы баф включился без пулемётной дроби")

	# Другая вещь героя: тот же бит, другое действие.
	drummer.stop()
	var got := [{}]
	Events.beat_dropped.connect(func(effect: Dictionary) -> void: got[0] = effect)
	drummer.effect_id = "roots"
	drummer.play_to(chart.phase_start("buff"))
	check(got[0].get("enemy_slow") == 1.0 and _started.size() == 4, "эффект бита меняется через данные")
	drummer.queue_free()
	await get_tree().process_frame
	check(_ended.size() == 4, "удаление барабанщика снимает баф")
	check(get_viewport().canvas_transform == Transform2D.IDENTITY, "экран вернулся на место")
	print("Итог: ошибок нет" if _failures == 0 else "Итог: ошибок %d" % _failures)
	get_tree().quit(mini(_failures, 1))


func check(ok: bool, what: String) -> void:
	print(("  ok      " if ok else "  ОШИБКА  ") + what)
	if not ok:
		_failures += 1
