extends TraitRule
## Double Cast (Mage). Every eighth ability fired goes off twice. Ability asks
## PlayerOffense.claim_double_cast().

const _EVERY: float = 8.0
const _BETTER_EVERY: float = 5.0


func _step(_delta: float) -> void:
	player.offense.double_cast_every = int(grade(_EVERY, _BETTER_EVERY))


func _end() -> void:
	player.offense.double_cast_every = 0
