class_name MainHero
extends Node2D
## Главный герой в конце тропинки: барабанщик из папки drummer и полоса здоровья.
## Музыка играет всю карту, от входа до итога.

const DRUMMER := preload("res://drummer/drummer.tscn")
const SIZE := 1.25
const BAR := Rect2(-80, 84, 160, 22)

var drummer: Drummer = DRUMMER.instantiate()

var _hurt := 0.0


func _ready() -> void:
	drummer.scale = Vector2.ONE * SIZE
	drummer.show_behind_parent = true
	add_child(drummer)
	drummer.change = Items.with_worn
	Events.run_started.connect(func() -> void:
		_dress()
		drummer.start())
	Events.state_changed.connect(_dress)
	Events.run_ended.connect(func(_victory: bool) -> void: drummer.stop())
	Events.hideout_entered.connect(drummer.stop)
	Events.enemy_leaked.connect(func(_id: String, bite: int) -> void:
		_hurt = 1
		var arena: Arena = get_parent().get_parent()
		arena.shake(6)
		SquadEffect.popup(arena, position, "−%d" % bite, Color("ff6a5a"), 24, 1.0))


## Надетые вещи решают, какая играет музыка и что даёт «тудун».
func _dress() -> void:
	var effect := Items.beat_effect()
	drummer.effect_id = drummer.effects.default if effect == "" else effect
	drummer.set_track(Items.demon().get("track", ""))


func _process(delta: float) -> void:
	_hurt = move_toward(_hurt, 0, delta * 2.5)
	drummer.modulate = Color.WHITE.lerp(Color("ff5a4a"), _hurt)
	queue_redraw()


func _draw() -> void:
	var share := minf(float(GameState.hero_hp) / GameState.hero_max_hp(), 1)
	Look.bar(self, BAR, share, Color("e8434d").lerp(Color("52c45e"), share))
	draw_string_outline(ThemeDB.fallback_font, BAR.position + Vector2(0, 18), str(GameState.hero_hp), HORIZONTAL_ALIGNMENT_CENTER, BAR.size.x, 20, 6, Color("160b12"))
	draw_string(ThemeDB.fallback_font, BAR.position + Vector2(0, 18), str(GameState.hero_hp), HORIZONTAL_ALIGNMENT_CENTER, BAR.size.x, 20, Color("fff6dd"))
