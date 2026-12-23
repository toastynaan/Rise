extends TraitRule
## Hold Ground (Guardian). The player takes less damage inside a crowd.

const _CROWD: int = 10
const _REACH: float = 5.0
const _SHARE: float = 0.15
const _BETTER_SHARE: float = 0.3
const _LOOK_TICKS: int = 12


func _step(_delta: float) -> void:
	if Engine.get_physics_frames() % _LOOK_TICKS != 0:
		return
	if horde.query_circle(player.global_position, _REACH).size() >= _CROWD:
		player.health.set_harm_scale(&"hold_ground", 1.0 - grade(_SHARE, _BETTER_SHARE))
	else:
		player.health.set_harm_scale(&"hold_ground", 1.0)


func _end() -> void:
	player.health.set_harm_scale(&"hold_ground", 1.0)
