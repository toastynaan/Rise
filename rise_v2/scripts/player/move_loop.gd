class_name MoveLoop
extends AudioStreamPlayer
## One sound that goes on for as long as something lasts, such as the wind.
## Sfx only plays sounds that end.
##
##   var wind: MoveLoop = MoveLoop.make(&"wind_loop", -6.0, 0.8, 1.3)
##   wind.follow(0.5, delta)      every frame, 0 is silent and 1 is full
##
## The sound is a file in assets/audio/ whose end runs into its start. It
## stands still while the game is paused, as every sound player does.

const _FOLDER: String = "res://assets/audio/"
## How quickly it swells and dies away. Higher is quicker.
const _SWELL: float = 9.0
const _FADE: float = 14.0
## Quieter than this it stops.
const _SILENT: float = 0.004

var _loudest: float = 1.0
var _low_pitch: float = 1.0
var _high_pitch: float = 1.0
var _share: float = 0.0


static func make(sound: StringName, loudest_db: float, low_pitch: float, high_pitch: float) -> MoveLoop:
	var made: MoveLoop = MoveLoop.new()
	made.stream = _make_endless(load(_FOLDER + String(sound) + ".wav") as AudioStreamWAV)
	made._loudest = db_to_linear(loudest_db)
	made._low_pitch = low_pitch
	made._high_pitch = high_pitch
	return made


## Moves toward how strong it should be, from 0 to 1. Volume and pitch both
## come from that.
func follow(wanted: float, delta: float) -> void:
	var rate: float = _SWELL
	if wanted < _share:
		rate = _FADE
	_share = lerpf(_share, wanted, 1.0 - exp(-rate * delta))
	if _share < _SILENT and wanted <= 0.0:
		_share = 0.0
		stop()
		return
	volume_db = linear_to_db(maxf(_share * _loudest, 0.0001))
	pitch_scale = lerpf(_low_pitch, _high_pitch, _share)
	if not playing:
		play()


static func _make_endless(sound: AudioStreamWAV) -> AudioStreamWAV:
	var endless: AudioStreamWAV = sound.duplicate() as AudioStreamWAV
	endless.loop_end = roundi(sound.get_length() * sound.mix_rate)
	endless.loop_begin = 0
	endless.loop_mode = AudioStreamWAV.LOOP_FORWARD
	return endless
