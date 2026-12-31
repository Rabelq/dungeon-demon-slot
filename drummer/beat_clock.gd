class_name BeatClock
extends Node
## Играет музыку и говорит, какой удар слышит игрок прямо сейчас.
## Время берётся из самой музыки, поэтому бит не уползает, даже если игра подтормаживает.

const TRACK := "res://drummer/music/track.ogg"
const JUMP := 0.08  ## Ошибка больше этой исправляется сразу, меньше: плавно.
const PULL := 4.0
const SCREEN_LAG := 0.02  ## Кадр попадает на экран чуть позже, чем посчитан.

var chart: BeatChart
var sound_delay := 0.0  ## Поправка игрока в секундах, например для Bluetooth-наушников.
var beat := 0.0
var player := AudioStreamPlayer.new()

var _time := 0.0
var _length := 0.0


func setup(new_chart: BeatChart) -> void:
	chart = new_chart
	set_track(TRACK)
	add_child(player)


## Другая музыка. Играть начнёт со следующего start().
func set_track(path: String) -> void:
	player.stop()
	var stream: AudioStreamOggVorbis = load(path)
	stream.loop = true
	_length = stream.get_length()
	player.stream = stream


func start(from_beat := 0.0) -> void:
	_time = chart.to_seconds(from_beat)
	beat = from_beat
	player.play(_time + chart.offset)


func stop() -> void:
	player.stop()


func is_running() -> bool:
	return player.playing


## Без звуковой карты (автотесты, прогон баланса) музыка стоит на месте, время идёт по кадрам.
## Зовёт барабанщик раз в кадр, чтобы время и удары считались в одном порядке.
func advance(delta: float) -> void:
	_time += delta
	beat = chart.to_beats(_time)
	if AudioServer.get_driver_name() == "Dummy":
		return
	var error := wrapf(_heard() - _time, -_length / 2, _length / 2)
	_time += error if absf(error) > JUMP else error * minf(delta * PULL, 1)
	beat = chart.to_beats(_time)


## Место в музыке, которое сейчас доносится из динамиков.
func _heard() -> float:
	var at := player.get_playback_position() - AudioServer.get_output_latency()
	if AudioServer.is_stream_registered_as_sample(player.stream):
		# В браузере музыку играет сам браузер, мимо буфера Godot, а Godot всё равно включает его в задержку.
		at += _web_buffer()
	else:
		at += AudioServer.get_time_since_last_mix()
	return at - chart.offset - sound_delay + SCREEN_LAG


## Буфер Godot в браузере: ближайшая степень двойки к настройке задержки.
func _web_buffer() -> float:
	var rate := AudioServer.get_mix_rate()
	var wanted: float = ProjectSettings.get_setting_with_override("audio/driver/output_latency") / 1000.0 * rate
	return pow(2, roundf(log(wanted) / log(2))) / rate
