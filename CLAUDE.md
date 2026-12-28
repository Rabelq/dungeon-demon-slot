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

- Состояние карты в `GameState`. Перед круткой слот вызывает `use_spin()`. `squad` и `boost_stock` меняет только отряд, после изменения посылает `Events.state_changed`.
- Герои и враги наследуют `Fighter`: переопределять `_choose_target()` и `_act()`.
- Числа только в `data/*.json`, не в коде. Доступ через `Data`.
- Золото волны (`gold` в `waves.json`) делится на всех её врагов, сумма за победу на первой сложности ровно 100.
- Игра начинается в хайдауте и возвращается туда через `GameState.enter_hideout()`, фаза `HIDEOUT`.
- Карты атласа лежат в `hideout/data/atlas.json`. `Data` дописывает их в конец `waves.difficulties`, поэтому `GameState.difficulty` может быть картой атласа: `Data.map_level(id)`, `Data.map_id(номер)`.
- Золото, улучшения и пройденные карты сохраняет `core/save_file.gd` в `user://save.json`. Новое, что копится между картами, добавлять и туда.
- Адский дёготь (`GameState.tar`) даёт карте т4+ случайные усиления (`GameState.map_mods`, список `mods` в `atlas.json`). После любых изменений вызвать `Atlas.refresh_levels()`. Числа врагов брать через `Data.enemy_stats()`, иначе усиления не подействуют.
- Хайдаут подключает `shop.tscn` в окно Механика.
- `Main` подключает `hideout.tscn`, `slot.tscn`, `monsters.tscn`, `squad.tscn`, `squad_panel.tscn`. Имена и корневые узлы сохранять.

## Что заглушка

- `slot/slot.gd`: случайный герой с одной звездой вместо поля 3×3. Поля `epic_guarantee`, `line_stars`, `boost_symbols_needed` в данных уже есть, но не используются.
- `monsters/monsters.gd`: один враг на волну. Крупье ослаблен константой `STUB_BOSS_STRENGTH`, её надо убрать, когда отряд и монстры станут настоящими.
- `squad/squad.gd`: обычный удар без умений, Бармен не лечит, слияния нет (лишний герой вытесняет самого слабого), усиления только копятся.

- `hideout/`: Ювелир (самоцветы, вещи) и Коллекционер (орбы, сундуки) только показывают текст `soon` из `hideout.json`. У всех карт атласа те же волны и босс, разные только здоровье, урон и золото.

## Проверка перед каждым коммитом

    godot --headless --import
    godot --headless --fixed-fps 60 res://tests/tests.tscn

Менять вид: запустить игру и посмотреть на экран. Объединять в `main` только после одобрения Max.

## Показать версию Max в браузере

    mkdir -p build/web && touch build/.gdignore
    godot --headless --export-release Web build/web/index.html
    python3 tools/pack_web.py build/web <новая папка в /home/user>

Папку выложить как отдельный артефакт для каждой ветки, чтобы версии не затирали друг друга.
