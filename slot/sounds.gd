class_name SlotSounds
extends Node
## Звуки слота. Чтобы заменить звук, положи свой файл с тем же именем в slot/sounds.

const NAMES: Array[String] = ["start", "tick", "stop", "suspense", "win", "line", "ask", "choose", "boost", "frame_rare", "frame_epic", "charged"]
const TICK_GAP_MS := 55  ## Щелчки трёх барабанов чаще этого сливаются в шум.

var _players: Dictionary = {}
var _last_tick := 0


func _ready() -> void:
	for sound in NAMES:
		var player := AudioStreamPlayer.new()
		player.stream = load("res://slot/sounds/%s.wav" % sound)
		player.max_polyphony = 3
		add_child(player)
		_players[sound] = player


func play(sound: String, pitch := 1.0) -> void:
	_players[sound].pitch_scale = pitch
	_players[sound].play()


func stop(sound: String) -> void:
	_players[sound].stop()


func stop_all() -> void:
	for player: AudioStreamPlayer in _players.values():
		player.stop()


func tick() -> void:
	var now := Time.get_ticks_msec()
	if now - _last_tick >= TICK_GAP_MS:
		_last_tick = now
		play("tick", randf_range(0.95, 1.05))
