extends TraitRule
## Rage (Berserker). The less health the player has, the faster they attack.

const _MOST: float = 0.4
const _BETTER_MOST: float = 0.7


func _step(_delta: float) -> void:
	player.stats.set_haste(&"rage", grade(_MOST, _BETTER_MOST) * (1.0 - player.health.get_ratio()))


func _end() -> void:
	player.stats.set_haste(&"rage", 0.0)
