class_name RecipeDrops
extends CanvasLayer
## Рецепты с убитых врагов. Найденный сразу изучен, на экране появляется надпись.

const SHOW_TIME := 5.0

var note := Label.new()


func _ready() -> void:
	layer = 20
	note.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	note.offset_left = -400
	note.offset_right = 400
	note.offset_top = 130
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note.add_theme_font_size_override("font_size", 28)
	note.add_theme_color_override("font_outline_color", Color("160b12"))
	note.add_theme_constant_override("outline_size", 10)
	note.hide()
	add_child(note)
	Events.enemy_died.connect(_on_enemy_died)
	Events.hideout_entered.connect(note.hide)


func _on_enemy_died(_enemy_id: String, _gold: int, _coins: int) -> void:
	if GameState.phase != GameState.Phase.BATTLE:
		return
	var id := Crafting.roll_drop(GameState.difficulty)
	if id != "":
		find(id)


func find(id: String) -> void:
	if not Crafting.learn(id):
		return
	var made: Dictionary = Data.items.items[id]
	note.text = "Найден рецепт: " + made.name
	note.add_theme_color_override("font_color", Color.html(Data.items.rarities[made.rarity].color))
	note.modulate.a = 1
	note.show()
	var tween := create_tween()
	tween.tween_interval(SHOW_TIME)
	tween.tween_property(note, "modulate:a", 0.0, 0.6)
	tween.tween_callback(note.hide)
