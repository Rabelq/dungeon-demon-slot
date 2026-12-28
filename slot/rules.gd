class_name SlotRules
## Правила поля 3×3 без картинок. Поле: девять символов по строкам, слева направо.

const BOOST := "boost"
const LINES: Array[Array] = [
	[0, 1, 2], [3, 4, 5], [6, 7, 8],
	[0, 3, 6], [1, 4, 7], [2, 5, 8],
	[0, 4, 8], [2, 4, 6],
]


## Случайный ключ с учётом веса: { ключ: вес }.
static func pick(weights: Dictionary) -> String:
	var total := 0.0
	for key: String in weights:
		total += weights[key]
	var roll := randf() * total
	var last := ""
	for key: String in weights:
		if weights[key] <= 0:
			continue
		last = key
		roll -= weights[key]
		if roll < 0:
			break
	return last


## Поле, на котором есть хотя бы один герой.
static func roll_board(symbols: Dictionary) -> Array[String]:
	var board: Array[String] = []
	while board.all(func(symbol: String) -> bool: return symbol == BOOST):
		board.clear()
		for i in 9:
			board.append(pick(symbols))
	return board


## Редкость рамки. dry_spins: сколько круток подряд не было эпической.
static func roll_rarity(weights: Dictionary, dry_spins: int) -> String:
	if dry_spins >= int(Data.slot.epic_guarantee) - 1:
		return "epic"
	return pick(weights)


## Что выпало: линии героев, лучшие по числу символов (если линий нет) и сколько усилений.
static func read(board: Array[String]) -> Dictionary:
	var lines: Array[Array] = []
	for line in LINES:
		if board[line[0]] != BOOST and board[line[0]] == board[line[1]] and board[line[1]] == board[line[2]]:
			lines.append(line)
	var counts := {}
	for symbol in board:
		if symbol != BOOST:
			counts[symbol] = counts.get(symbol, 0) + 1
	var leaders: Array[String] = []
	if lines.is_empty():
		var best: int = counts.values().max()
		for id: String in counts:
			if counts[id] == best:
				leaders.append(id)
	return {
		"lines": lines,
		"leaders": leaders,
		"counts": counts,
		"boosts": floori(board.count(BOOST) / float(Data.slot.boost_symbols_needed)),
	}


## Одинаковые пары на первых двух барабанах, которые третий может закрыть в линию.
static func suspense_cells(board: Array[String]) -> Array[int]:
	var cells: Array[int] = []
	for line in LINES:
		if line[2] % 3 == 2 and line[0] % 3 == 0 or line[0] % 3 == 2 and line[2] % 3 == 0:
			var pair: Array = line.filter(func(cell: int) -> bool: return cell % 3 < 2)
			if board[pair[0]] != BOOST and board[pair[0]] == board[pair[1]]:
				for cell: int in pair:
					if cell not in cells:
						cells.append(cell)
	return cells


static func cells_with(board: Array[String], symbol: String) -> Array[int]:
	var cells: Array[int] = []
	for i in board.size():
		if board[i] == symbol:
			cells.append(i)
	return cells
