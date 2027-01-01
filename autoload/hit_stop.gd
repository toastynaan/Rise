extends Node
## Freezes the game for a few hundredths of a second to give a heavy hit
## weight. Registered as the autoload "HitStop".
##
##   HitStop.stop(0.07)
##
## slow() is the long version, for the end of a boss. set_normal_speed() is for
## slow motion that stays, in the practice yard.
##
## Only manual skills use it. Automatic attacks fire too often.

const _FROZEN_SCALE: float = 0.05

var _is_stopped: bool = false
## The speed the game goes back to after a stop.
var _normal_speed: float = 1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


## `seconds` is real time, not game time.
func stop(seconds: float) -> void:
	slow(_FROZEN_SCALE, seconds)


## The game runs at `scale` of its speed for some seconds of real time.
func slow(scale: float, seconds: float) -> void:
	if _is_stopped:
		return
	_is_stopped = true
	Engine.time_scale = scale * _normal_speed
	# The last argument makes the timer ignore the slowed game clock.
	await get_tree().create_timer(seconds, true, false, true).timeout
	Engine.time_scale = _normal_speed
	_is_stopped = false


## 1.0 is real time.
func set_normal_speed(speed: float) -> void:
	_normal_speed = speed
	if not _is_stopped:
		Engine.time_scale = speed
