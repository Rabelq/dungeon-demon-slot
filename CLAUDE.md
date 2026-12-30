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
| `drummer/` | задача «Барабанщик» |
| `cheats/` | твикер для тестов, добавлять могут все |

Чужие папки не трогать. Нужна правка в базе: сделать её отдельным изменением, чтобы она попала во все ветки.

## Договор между частями

Части не вызывают друг друга, только сигналы из `core/events.gd`:

| Кто | Сигнал | Слушает |
| --- | --- | --- |
| Слот | `hero_rolled(hero_id, stars, rarity)`, `boost_rolled(boost_id)` | отряд |
| Хайдаут | `map_entered(difficulty)`, герой вошёл в портал | база |
| База | `hideout_entered`, `run_started`, `wave_started`, `wave_ended`, `run_ended`, `state_changed` | все |
| База | `spin_charged`, убийства зарядили крутку | слот |
| Монстры | `enemy_died(enemy_id, gold)` | база, отряд |
| Монстры | `wave_cleared(wave)`, один раз, когда пали все враги волны | база |
| Отряд | `main_hero_died` | база |
| Барабанщик | `beat_dropped(effect)`, `beat_buff_started(strength, duration)`, `beat_buff_ended` | башни, враги |

- Состояние карты в `GameState`. Перед круткой слот вызывает `use_spin()`. Крутить можно и до волны, и в бою. Пока слот крутится или ждёт выбора героя, он держит `slot_busy`, и волну начать нельзя. `squad` и `boost_stock` меняет только отряд, после изменения посылает `Events.state_changed`.
- Герои и враги наследуют `Fighter`: переопределять `_choose_target()` и `_act()`.
- Числа только в `data/*.json`, не в коде. Доступ через `Data`.
- Золото волны (`gold` в `waves.json`) делится на всех её врагов, сумма за победу на первой сложности ровно 100.
- Игра начинается в хайдауте и возвращается туда через `GameState.enter_hideout()`, фаза `HIDEOUT`.
- Карты атласа лежат в `hideout/data/atlas.json`. `Data` дописывает их в конец `waves.difficulties`, поэтому `GameState.difficulty` может быть картой атласа: `Data.map_level(id)`, `Data.map_id(номер)`.
- Золото, улучшения и пройденные карты сохраняет `core/save_file.gd` в `user://save.json`. Новое, что копится между картами, добавлять и туда.
- Адский дёготь (`GameState.tar`) даёт карте т4+ случайные усиления (`GameState.map_mods`, список `mods` в `atlas.json`). После любых изменений вызвать `Atlas.refresh_levels()`. Числа врагов брать через `Data.enemy_stats()`, иначе усиления не подействуют.
- Хайдаут подключает `shop.tscn` в окно Механика.
- `Main` подключает `hideout.tscn`, `slot.tscn`, `monsters.tscn`, `squad.tscn`, `squad_panel.tscn`. Имена и корневые узлы сохранять.

## Слот

- `slot/rules.gd`: правила поля без картинок. `slot/slot.gd`: ход крутки. `slot/machine.gd` и `slot/reel.gd`: вид и движение.
- `spin()` крутит мгновенно и сам выбирает при равенстве, это для тестов. Кнопка зовёт `start_spin()` с анимацией.
- Проверки слота: `slot/slot_checks.gd`, их запускает `tests/tests.gd`.
- Звуки временные, их собирает `slot/sounds/make_sounds.py`. Замена: файл с тем же именем в `slot/sounds/`.

## Драка

- Убийства заряжают слот: `charge` в `slot.json` (`first` убийств на первую крутку, каждая следующая дороже на `growth`), счёт в `GameState`. Пробел или кнопка на поле (`slot/battle_button.gd`) крутят в бою, на выбор при равенстве `battle_choice_time` секунд.
- Новый герой в бою падает на своё место и бьёт вокруг (`drop` в `heroes.json`, `Squad._reinforce`). Раненые не лечатся, павшие ждут конца волны (`fallen` в записи бойца), но слияние с павшим возвращает его.
- Бросок костей главного героя: `squad/dice.gd`, числа `main_hero.dice` в `heroes.json`. Урон растёт с волной вместе со здоровьем врагов. Q или кнопка бьют в гущу, нажатие на поле бьёт туда, дубль даёт бросить сразу.
- Звуки отряда временные, их собирает `squad/sounds/make_sounds.py`.

## Барабанщик

- Главный герой в центре бьёт в барабаны, на «тудун» башни на пару секунд получают баф. Пока отдельный полигон `drummer/drummer_test.tscn`, в игру не подключён. Подключить: сцена `drummer/drummer.tscn`, методы `start()` и `stop()`, полоска `drummer/beat_bar.gd` в поле `beat_bar`.
- `strength` 0.6 значит +60%. `beat_buff_ended` приходит всегда, и при остановке музыки, свой таймер башням не нужен.
- Что делает «тудун», записано в `drummer/data/beat_effects.json`, выбирает `Drummer.effect_id`. Так вещи героя будут менять бит. Примеры слушателей: `test_tower.gd`, `test_target.gd`.
- Время берётся из музыки (`beat_clock.gd`), а не из таймеров. Удары героя и части бита размечены в `drummer/data/track.json`.
- Музыка временная, её собирает `drummer/music/make_track.py` из той же разметки. Заменить: положить свой `drummer/music/track.ogg` с целым числом кругов и поправить `bpm`, `offset`, `cycle_beats`, `phases`, `hits`.
- Тряска двигает `canvas_transform` окна, поле `Arena` не трогает.

## Твикер

- `cheats/cheats.gd`, открывается кнопкой или клавишей T. `Main` подключает его, только если файл есть.
- Новая валюта: строка в `cheats/data/cheats.json` (`name`, `field` из `GameState`, `add`, для карты `on_map`).
- Убрать из релиза: дописать `cheats/*` в `exclude_filter` в `export_presets.cfg`.

## Баланс

- Max: игра сложная, мобов с каждой волной больше, одну карту проходят много раз ради прокачки. Без улучшений первая карта почти не проходится, проигрыш приносит золото.
- Версия 0.6: без улучшений т1 2 победы из 20, с покупкой улучшений первая победа на 3-6 карте (3 прогона).
- Крутки: `start_spins`, `spins_per_wave` и `charge` в `slot/data/slot.json`. Число врагов: `monsters/data/waves.json`.
- Тиры атласа: `growth_per_tier` в `atlas.json`. Прогоны 2026-12-28 в версии 0.6 со всеми 5 улучшениями и без дёгтя, выборка маленькая: т2 1 из 5, т3 1 из 5, т4 0 из 5. Появится новая прокачка, надбавки поднять. Для карты атласа передать её номер из `Data.map_level(id)` в `difficulty=`.
- Проверить: `godot --headless --fixed-fps 60 res://tests/balance.tscn -- runs=20 bought=0 seed=1`, весь путь до первой победы: `-- runs=25 career=1`. Строки с ответом начинаются с «ИТОГ».

## Что заглушка

- Слот, монстры и отряд настоящие. Слияние и строй в `squad/squad.gd`, умения в `squad/hero.gd`, повадки врагов в `monsters/*.gd`.

- `hideout/`: Ювелир (самоцветы, вещи) и Коллекционер (орбы, сундуки) только показывают текст `soon` из `hideout.json`. У всех карт атласа те же волны и босс, разные только здоровье, урон и золото.

## Проверка перед каждым коммитом

    godot --headless --import
    godot --headless --fixed-fps 60 res://tests/tests.tscn
    godot --headless --fixed-fps 60 res://squad/squad_checks.tscn
    godot --headless --fixed-fps 60 res://monsters/monsters_checks.tscn
    godot --headless --fixed-fps 60 res://drummer/drummer_checks.tscn

Менять вид: запустить игру и посмотреть на экран. Объединять в `main` только после одобрения Max.

## Показать версию Max в браузере

    mkdir -p build/web && touch build/.gdignore
    godot --headless --export-release Web build/web/index.html
    python3 tools/pack_web.py build/web <новая папка в /home/user>

Папку выложить как отдельный артефакт для каждой ветки, чтобы версии не затирали друг друга. Тестовую сцену части можно выложить так же: на время сборки поменять `run/main_scene` в `project.godot`.
