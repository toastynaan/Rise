extends TrophyPower
## Snowball. Every second of a slide makes it hit harder and wider. A slide
## too slow to hit anything does not grow it. Hops keep the slide going. It is
## over once the player only runs again.

const _SHARE_PER_SECOND: float = 0.15
## Seconds without a slide until the snowball is gone. A dash is shorter.
const _PATIENCE: float = 0.4
const _SNOW: Color = Color(0.86, 0.91, 0.97)

var _seconds: float = 0.0
var _pause: float = 0.0
var _bash: SlideBash


func _ready() -> void:
	_bash = player.tech.get_node("Bash")


func _physics_process(delta: float) -> void:
	if player.slide.is_coasting():
		_pause = 0.0
	else:
		_pause += delta
	if _pause > _PATIENCE:
		_seconds = 0.0
	elif _bash.is_fast_enough() and count > 0:
		_grow(delta)
	_bash.snowball = _SHARE_PER_SECOND * count * _seconds


## A puff of snow each second, as wide as the slide now hits.
func _grow(delta: float) -> void:
	var before: int = floori(_seconds)
	_seconds += delta
	if floori(_seconds) > before:
		DustClouds.puff(self, player.global_position + Vector3.UP * 0.3, _bash.get_reach() * 0.6, _SNOW)
