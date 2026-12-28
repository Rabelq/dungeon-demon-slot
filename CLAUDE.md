# Правила для работы над игрой

Godot 4.8, GDScript, 2D. Тексты в игре, комментарии и коммиты на русском.

## Кто чем владеет

| Папка | Владелец |
| --- | --- |
| `core/`, `tests/`, `project.godot`, `export_presets.cfg`, `.github/` | база |
| `slot/` | задача «Слот» |
| `monsters/` | задача «Монстры» |
| `squad/` | задача «Отряд» |
| `hideout/` | задача «Хайдаут» |

Чужие папки не трогать. Нужна правка в базе: сделать её отдельным изменением, чтобы она попала во все ветки.

## Договор между частями

Части не вызывают друг друга, только сигналы из `core/events.gd`:

| Кто | Сигнал | Слушает |
| --- | --- | --- |
| Слот | `hero_rolled(hero_id, stars, rarity)`, `boost_rolled(boost_id)` | отряд |
| Хайдаут | `map_entered(difficulty)`, герой вошёл в портал | база |
| База | `hideout_entered`, `run_started`, `wave_started`, `wave_ended`, `run_ended`, `state_changed` | все |
| Монстры | `enemy_died(enemy_id, gold)` | база, отряд |
| Монстры | `wave_cleared(wave)`, один раз, когда пали все враги волны | база |
| Отряд | `main_hero_died` | база |

- Состояние карты в `GameState`. Перед круткой слот вызывает `use_spin()`. Пока слот крутится или ждёт выбора героя, он держит `slot_busy`, и волну начать нельзя. `squad` и `boost_stock` меняет только отряд, после изменения посылает `Events.state_changed`.
- Герои и враги наследуют `Fighter`: переопределять `_choose_target()` и `_act()`.
- Числа только в `data/*.json`, не в коде. Доступ через `Data`.
- Золото волны (`gold` в `waves.json`) делится на всех её врагов, сумма за победу на первой сложности ровно 100.
- Игра начинается в хайдауте и возвращается туда через `GameState.enter_hideout()`, фаза `HIDEOUT`.
- Хайдаут подключает `shop.tscn` в окно Механика.
- `Main` подключает `hideout.tscn`, `slot.tscn`, `monsters.tscn`, `squad.tscn`, `squad_panel.tscn`. Имена и корневые узлы сохранять.

## Слот

- `slot/rules.gd`: правила поля без картинок. `slot/slot.gd`: ход крутки. `slot/machine.gd` и `slot/reel.gd`: вид и движение.
- `spin()` крутит мгновенно и сам выбирает при равенстве, это для тестов. Кнопка зовёт `start_spin()` с анимацией.
- Проверки слота: `slot/slot_checks.gd`, их запускает `tests/tests.gd`.
- Звуки временные, их собирает `slot/sounds/make_sounds.py`. Замена: файл с тем же именем в `slot/sounds/`.

## Что заглушка

- `monsters/monsters.gd`: один враг на волну. Крупье ослаблен константой `STUB_BOSS_STRENGTH`, её надо убрать, когда отряд и монстры станут настоящими.
- Отряд настоящий: слияние и строй в `squad/squad.gd`, умения в `squad/hero.gd`. Баланс с полными волнами ещё не настроен.

- `hideout/`: Ювелир (самоцветы, вещи) и Коллекционер (орбы, сундуки) только показывают текст `soon` из `hideout.json`. Мап-девайс вместо атласа даёт выбор из `difficulties`.

## Проверка перед каждым коммитом

    godot --headless --import
    godot --headless --fixed-fps 60 res://tests/tests.tscn
    godot --headless --fixed-fps 60 res://squad/squad_checks.tscn

Менять вид: запустить игру и посмотреть на экран. Объединять в `main` только после одобрения Max.

## Показать версию Max в браузере

    mkdir -p build/web && touch build/.gdignore
    godot --headless --export-release Web build/web/index.html
    python3 tools/pack_web.py build/web <новая папка в /home/user>

Пока монстры заглушка, для показа отряда перед сборкой включить полные волны (`git apply squad/preview_waves.patch`), после сборки убрать (`git apply -R squad/preview_waves.patch`). В ветку это изменение `monsters/` не сохранять.

Папку выложить как отдельный артефакт для каждой ветки, чтобы версии не затирали друг друга.
