extends AegisStep
## Fresh Guard, the Vanguard's Synergy: when the barrier fills up, every ability
## of the player's other schools fires at once. At most every eight seconds.

const _EVERY: float = 8.0

var _wait: float = 0.0


func _step(delta: float) -> void:
	_wait -= delta


func _on_filled() -> void:
	if _wait > 0.0:
		return
	var is_any: bool = false
	for ability in player.loadout.get_abilities():
		if ability.definition.school != Schools.School.AEGIS:
			ability.make_ready()
			is_any = true
	if is_any:
		_wait = _EVERY
		AegisFx.ring(self, player.global_position, 2.2)
		Sfx.play(&"level_up", -12.0)
