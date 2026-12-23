extends TraitRule
## Slip Through, a Lightning passive. Running through a numb enemy makes the
## player a quarter faster for a second. It does not add up. Made by
## LightningRules.

const _PACE: float = 0.25
const _TIME: float = 1.0
const _REACH: float = 0.85

var _time_left: float = 0.0


func _end() -> void:
	player.stats.set_pace(&"slip_through", 0.0)


func _step(delta: float) -> void:
	_time_left -= delta
	if PassedEnemies.is_running(player):
		for index in horde.query_circle(player.global_position, _REACH):
			if horde.status.shock.is_open(index):
				if _time_left <= 0.0:
					LightningFx.sparks(self, player.global_position + Vector3.UP * 0.5)
				_time_left = _TIME
				break
	player.stats.set_pace(&"slip_through", _PACE if _time_left > 0.0 else 0.0)
