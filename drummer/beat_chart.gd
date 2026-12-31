class_name BeatChart
extends RefCounted
## Разметка музыки из drummer/data/track.json: где какая часть бита и какие удары.
## Удары идут по кругу длиной cycle_beats, время считается в ударах (четвертях).

const PATH := "res://drummer/data/track.json"

var bpm: float
var offset: float  ## Секунды тишины в файле до первого удара.
var cycle: float
var phases: Array
var hits: Array


func _init() -> void:
	read(PATH)


## Взять другую разметку. Полоска бита и часы держат этот же объект, менять их не нужно.
func read(path: String) -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	bpm = data.bpm
	offset = data.offset
	cycle = data.cycle_beats
	phases = data.phases
	hits = data.hits


func to_beats(seconds: float) -> float:
	return seconds * bpm / 60


func to_seconds(beats: float) -> float:
	return beats * 60 / bpm


## Номер части бита для любого удара, хоть из сотого круга.
func phase_at(beat: float) -> int:
	var at := fposmod(beat, cycle)
	for i in range(phases.size() - 1, 0, -1):
		if at >= phases[i].from:
			return i
	return 0


func phase_index(id: String) -> int:
	return phases.find_custom(func(phase: Dictionary) -> bool: return phase.id == id)


func phase_end(index: int) -> float:
	return cycle if index == phases.size() - 1 else float(phases[index + 1].from)


func phase_start(id: String) -> float:
	return phases[phase_index(id)].from


## Удары, которые прозвучали после from и не позже to.
func hits_between(from: float, to: float) -> Array:
	var found := []
	for lap in range(floori(from / cycle), floori(to / cycle) + 1):
		for hit: Dictionary in hits:
			var at: float = hit.beat + lap * cycle
			if at > from and at <= to:
				found.append(hit)
	return found


## Для анимации руки: сколько секунд прошло с её удара, сколько до следующего и какой он силы.
func around(drum: String, beat: float) -> Dictionary:
	var at := fposmod(beat, cycle)
	var since := cycle
	var until := cycle
	var next: Dictionary = {}
	for hit: Dictionary in hits:
		if hit.drum != drum and hit.drum != "both":
			continue
		since = minf(since, fposmod(at - hit.beat, cycle))
		var wait := fposmod(hit.beat - at, cycle)
		if wait < until:
			until = wait
			next = hit
	return { "since": to_seconds(since), "until": to_seconds(until), "next": next }
