class_name MainHero
extends Node2D
## Заглушка главного героя в конце тропинки: помост, барабаны и полоса здоровья.
## Настоящего барабанщика с музыкой делают отдельно (папка drummer), он встанет сюда же.

const RADIUS := 44.0
const BAR := Rect2(-80, 84, 160, 22)

var _hurt := 0.0
var _time := 0.0


func _ready() -> void:
	Events.enemy_leaked.connect(func(_id: String, bite: int) -> void:
		_hurt = 1
		var arena: Arena = get_parent().get_parent()
		arena.shake(6)
		SquadEffect.popup(arena, position, "−%d" % bite, Color("ff6a5a"), 24, 1.0))


func _process(delta: float) -> void:
	_time += delta
	_hurt = move_toward(_hurt, 0, delta * 2.5)
	queue_redraw()


func _draw() -> void:
	draw_circle(Vector2(0, 10), 98, Color("160b12"))
	draw_circle(Vector2(0, 10), 93, Color("7a2233").lerp(Color("ff4636"), _hurt))
	draw_circle(Vector2(0, 10), 80, Color("5a1428"))
	draw_arc(Vector2(0, 10), 93, 0, TAU, 48, Color("f2b84b"), 4, true)
	Figure.draw(self, Data.heroes.main_hero, Vector2(0, -22), RADIUS, Color("f2b84b"), Vector2(0, sin(_time * 2.5) * 2), _hurt * 0.7)
	for side in [-1, 1]:
		var at := Vector2(44 * side, 34)
		draw_rect(Rect2(at - Vector2(23, 0), Vector2(46, 25)), Color("8a2a1c"))
		draw_colored_polygon(Figure._ellipse(at, Vector2(25, 11)), Color("f6e6c8"))
		draw_polyline(Figure._ellipse(at, Vector2(25, 11)), Color("160b12"), 1.5, true)
	var share: float = GameState.hero_hp / Data.heroes.main_hero.hp
	draw_rect(BAR.grow(2), Color("160b12"))
	draw_rect(Rect2(BAR.position, Vector2(BAR.size.x * share, BAR.size.y)), Color("e8434d").lerp(Color("62d06b"), share))
	draw_string(ThemeDB.fallback_font, BAR.position + Vector2(0, 18), str(GameState.hero_hp), HORIZONTAL_ALIGNMENT_CENTER, BAR.size.x, 20, Color("fff6dd"))
