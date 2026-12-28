class_name SlotCard
extends Button
## Карточка под полем: выпавший герой, усиление или герой, которого можно выбрать.

var _symbol := ""
var _title := ""
var _note := ""
var _stars := 0
var _rim := Color.WHITE


static func hero(id: String, stars: int, rim: Color, note := "") -> SlotCard:
	var card := SlotCard.new()
	card._symbol = id
	card._title = SymbolArt.name_of(id)
	card._stars = stars
	card._rim = rim
	card._note = note
	return card


static func boost(id: String, note := "") -> SlotCard:
	var card := SlotCard.new()
	card._symbol = SlotRules.BOOST
	card._title = Data.boost(id).name
	card._rim = Color.html(Data.boost(id).color)
	card._note = note
	return card


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	focus_mode = Control.FOCUS_NONE
	flat = true
	clip_contents = true


## Сделать карточку кнопкой выбора.
func choosable(on_choose: Callable) -> SlotCard:
	flat = false
	tooltip_text = _title
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	pressed.connect(on_choose)
	return self


func _draw() -> void:
	if flat:
		draw_rect(Rect2(Vector2.ZERO, size), SymbolArt.DARK)
		draw_rect(Rect2(Vector2.ZERO, size).grow(-1), _rim, false, 2)
	var middle := size.x / 2
	SymbolArt.draw(self, _symbol, Vector2(middle, 27), 17, _rim)
	if _stars > 0:
		Figure.draw_stars(self, _stars, Vector2(middle, 56), 6)
	var font := get_theme_default_font()
	var title_size := 14
	while title_size > 9 and font.get_string_size(_title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x > size.x - 6:
		title_size -= 1
	draw_string(font, Vector2(0, 74), _title, HORIZONTAL_ALIGNMENT_CENTER, size.x, title_size, SymbolArt.CREAM)
	if _note and size.x > 60:
		draw_string(font, Vector2(0, 88), _note, HORIZONTAL_ALIGNMENT_CENTER, size.x, 11, Color("cdb4b0"))
