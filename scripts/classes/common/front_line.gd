extends TraitRule
## Front Line (Warrior). Enemies close to the player take more damage.

const _SHARE: float = 0.2
const _BETTER_SHARE: float = 0.4


func _step(_delta: float) -> void:
	horde.hit_bonus.origin = player.global_position
	horde.hit_bonus.close_share = grade(_SHARE, _BETTER_SHARE)


func _end() -> void:
	horde.hit_bonus.close_share = 0.0
