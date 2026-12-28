class_name MoveVoice
extends Node
## Plays the sound of a move at a chosen pitch. A move done again and again
## climbs a scale, so a row of them sounds like getting better at it. Sfx
## cannot do that, because it picks its pitch by chance.

const _FOLDER: String = "res://assets/audio/"
const _VOICES: int = 4
## Half tones above the first one. The last step holds.
const _SCALE: Array[int] = [0, 2, 4, 7, 9]
## A little chance in the pitch, so that it does not tire the ear.
const _WOBBLE: float = 0.015

var _players: Array[AudioStreamPlayer] = []
var _streams: Dictionary[StringName, AudioStream] = {}
var _next: int = 0


func _ready() -> void:
	for n in _VOICES:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)


## `step` is how many of the same came right before this one.
func play(sound: StringName, volume_db: float, step: int = 0) -> void:
	var player: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % _VOICES
	player.stream = _get_stream(sound)
	player.volume_db = volume_db
	player.pitch_scale = get_pitch(step) * randf_range(1.0 - _WOBBLE, 1.0 + _WOBBLE)
	player.play()


static func get_pitch(step: int) -> float:
	return pow(2.0, _SCALE[mini(step, _SCALE.size() - 1)] / 12.0)


func _get_stream(sound: StringName) -> AudioStream:
	if not _streams.has(sound):
		_streams[sound] = load(_FOLDER + String(sound) + ".wav")
	return _streams[sound]
