extends TraitRule
## Light Feet (Rogue). Running without a stop makes the player faster.

const _AFTER: float = 3.0
const _SHARE: float = 0.15
const _BETTER_SHARE: float = 0.3
const _RUN_SPEED: float = 3.0

var _time: float = 0.0


func _step(delta: float) -> void:
	_time += delta
	if player.get_horizontal_speed() < _RUN_SPEED:
		_time = 0.0
	if _time >= _AFTER:
		player.stats.set_pace(&"light_feet", grade(_SHARE, _BETTER_SHARE))
	else:
		player.stats.set_pace(&"light_feet", 0.0)


func _end() -> void:
	player.stats.set_pace(&"light_feet", 0.0)
