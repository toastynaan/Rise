extends TraitRule
## Bloodied (Berserker). The player deals more damage while badly hurt.

const _BELOW: float = 0.4
const _SHARE: float = 0.25
const _BETTER_SHARE: float = 0.5


func _step(_delta: float) -> void:
	if player.health.get_ratio() < _BELOW:
		player.offense.damage_scale = 1.0 + grade(_SHARE, _BETTER_SHARE)
	else:
		player.offense.damage_scale = 1.0


func _end() -> void:
	player.offense.damage_scale = 1.0
