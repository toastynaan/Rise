extends Node
## Plays sound effects. Registered as the autoload "Sfx".
##
##   Sfx.play(&"slash")
##
## The name is a file in assets/audio/ without ".wav". A name with no file
## is silently ignored, so code can ask for sounds that do not exist yet.
##
## A horde makes hundreds of sounds a second. Each sound therefore has a
## shortest gap between plays (`_MIN_GAP`), and only a few can play at once.

const _FOLDER: String = "res://assets/audio/"
const _VOICES: int = 14
## Seconds that must pass before the same sound plays again.
const _MIN_GAP: float = 0.06
## Sounds that should play less often than that.
const _SLOW_GAPS: Dictionary = {&"kill": 0.09, &"pickup": 0.07, &"impact": 0.12}

var _players: Array[AudioStreamPlayer] = []
var _streams: Dictionary = {}
var _last_played: Dictionary = {}
var _next_voice: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in _VOICES:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)


## Plays a sound. `volume_db` of 0 is full volume, -6 is about half.
func play(sound: StringName, volume_db: float = 0.0) -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	var gap: float = _SLOW_GAPS.get(sound, _MIN_GAP)
	if now - float(_last_played.get(sound, -10.0)) < gap:
		return
	var stream: AudioStream = _get_stream(sound)
	if stream == null:
		return
	_last_played[sound] = now

	var player: AudioStreamPlayer = _players[_next_voice]
	_next_voice = (_next_voice + 1) % _VOICES
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = randf_range(0.94, 1.06)
	player.play()


func _get_stream(sound: StringName) -> AudioStream:
	if not _streams.has(sound):
		var path: String = _FOLDER + String(sound) + ".wav"
		if ResourceLoader.exists(path):
			_streams[sound] = load(path)
		else:
			_streams[sound] = null
	return _streams[sound]
