extends TraitRule
## First Cut (Rogue). The first hit on an unhurt enemy deals double damage.

const _SHARE: float = 1.0
const _BETTER_SHARE: float = 2.0


func _step(_delta: float) -> void:
	horde.hit_bonus.first_share = grade(_SHARE, _BETTER_SHARE)


func _end() -> void:
	horde.hit_bonus.first_share = 0.0
