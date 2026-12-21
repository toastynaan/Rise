extends Node
## Freezes the game for a few hundredths of a second to give a heavy hit
## weight. Registered as the autoload "HitStop".
##
##   HitStop.stop(0.07)
##
## Only manual skills use it. Automatic attacks fire too often.

const _FROZEN_SCALE: float = 0.05

var _is_stopped: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


## `seconds` is real time, not game time.
func stop(seconds: float) -> void:
	if _is_stopped:
		return
	_is_stopped = true
	Engine.time_scale = _FROZEN_SCALE
	# The last argument makes the timer ignore the slowed game clock.
	await get_tree().create_timer(seconds, true, false, true).timeout
	Engine.time_scale = 1.0
	_is_stopped = false
