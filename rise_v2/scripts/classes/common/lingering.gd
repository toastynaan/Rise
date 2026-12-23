extends TraitRule
## Lingering (Mage). The states the player's hits leave last longer.

const _SHARE: float = 0.25
const _BETTER_SHARE: float = 0.5


func _step(_delta: float) -> void:
	player.offense.state_time_scale = 1.0 + grade(_SHARE, _BETTER_SHARE)


func _end() -> void:
	player.offense.state_time_scale = 1.0
