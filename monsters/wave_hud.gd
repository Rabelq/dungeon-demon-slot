class_name WaveHud
extends Node2D
## Надписи поверх поля: кто придёт следующим, объявление волны и здоровье босса.

const PREVIEW := Rect2(588, 70, 244, 0)
const ROW := 62.0
const BOSS_BAR := Rect2(176, 22, 520, 18)
const TITLE_TIME := 1.8
const INK := Color("160b12")
const TEXT := Color("f6e6c8")
const GOLD := Color("f2b84b")

var _boss: Fighter
var _boss_trail := 1.0  ## Светлый след показывает, сколько здоровья только что снято.
var _title := ""
var _title_left := 0.0


func _ready() -> void:
	Events.state_changed.connect(queue_redraw)


func announce(wave: int) -> void:
	_boss = null
	_title = "Волна %d" % wave
	for group in _groups(wave):
		if group.stats.get("boss", false):
			_title = "Босс: " + group.stats.name
	_title_left = TITLE_TIME


func track_boss(boss: Fighter) -> void:
	_boss = boss
	_boss_trail = 1.0


func _process(delta: float) -> void:
	_title_left = maxf(_title_left - delta, 0)
	if _has_boss():
		_boss_trail = move_toward(_boss_trail, _boss.hp / _boss.max_hp, delta * 0.25)
	queue_redraw()


func _draw() -> void:
	if GameState.phase == GameState.Phase.PREP:
		_draw_preview()
	elif GameState.phase == GameState.Phase.BATTLE:
		if _title_left > 0:
			var alpha := minf(_title_left * 2, 1)
			_text(Vector2(0, Arena.SIZE.y * 0.3), Arena.SIZE.x, _title, 46, Color(GOLD, alpha), 12)
		if _has_boss():
			_draw_boss_bar()


## Одинаковые группы волны складываются: { id, count, stats }.
func _groups(wave: int) -> Array[Dictionary]:
	var groups: Array[Dictionary] = []
	for group: Array in Data.waves.waves[wave - 1].enemies:
		var same := groups.filter(func(known: Dictionary) -> bool: return known.id == group[0])
		if same.is_empty():
			groups.append({ "id": group[0], "count": int(group[1]), "stats": Data.enemies[group[0]] })
		else:
			same[0].count += int(group[1])
	return groups


func _draw_preview() -> void:
	var groups := _groups(GameState.wave)
	var box := PREVIEW
	box.size.y = 40 + ROW * 1.35 * groups.size()
	draw_rect(box, Color(INK, 0.82))
	draw_rect(box, Color(GOLD, 0.6), false, 2)
	_text(box.position + Vector2(0, 25), box.size.x, "Идут на вас", 15, GOLD)
	for i in groups.size():
		var group := groups[i]
		var top := box.position + Vector2(0, 40 + ROW * 1.35 * i)
		MonsterArt.draw(self, group.id, top + Vector2(46, 34), 22 if group.stats.get("boss", false) else 19, MonsterArt.Pose.new())
		var font := ThemeDB.fallback_font
		draw_string(font, top + Vector2(84, 20), "%s ×%d" % [group.stats.name, group.count], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, TEXT)
		draw_multiline_string(font, top + Vector2(84, 38), group.stats.about, HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 92, 12, 3, Color(TEXT, 0.75))


func _draw_boss_bar() -> void:
	draw_rect(BOSS_BAR.grow(3), INK)
	var full := BOSS_BAR.size.x
	draw_rect(Rect2(BOSS_BAR.position, Vector2(full * _boss_trail, BOSS_BAR.size.y)), Color("f6c9a0"))
	draw_rect(Rect2(BOSS_BAR.position, Vector2(full * _boss.hp / _boss.max_hp, BOSS_BAR.size.y)), Color("d8202c"))
	# Черта на половине: здесь босс ускорится и позовёт жуков.
	var half: float = BOSS_BAR.position.x + full * _boss.stats.rage_below_hp
	draw_line(Vector2(half, BOSS_BAR.position.y - 3), Vector2(half, BOSS_BAR.end.y + 3), GOLD, 3)
	_text(BOSS_BAR.position + Vector2(0, 15), 90, _boss.stats.name, 15, TEXT)


func _text(at: Vector2, width: float, line: String, font_size: int, color: Color, outline := 5) -> void:
	var font := ThemeDB.fallback_font
	draw_string_outline(font, at, line, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, outline, Color(INK, color.a))
	draw_string(font, at, line, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, color)


func _has_boss() -> bool:
	return is_instance_valid(_boss) and _boss.is_alive()
