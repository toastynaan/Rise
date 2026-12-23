extends TraitRule
## Red Footprints (passive). Running through spilled blood heals the player
## and uses it up.

const _REACH: float = 0.8
const _HEAL_SHARE: float = 0.004
const _BETTER_HEAL_SHARE: float = 0.008


func _step(_delta: float) -> void:
	if not player.is_on_floor() or not PassedEnemies.is_running(player):
		return
	var place: Vector3 = player.global_position
	var cells: int = SpilledBlood.of(self).drink(place, _REACH)
	if cells == 0:
		return
	player.blood.heal_share(grade(_HEAL_SHARE, _BETTER_HEAL_SHARE) * cells)
	BloodFx.draw_in(self, place + Vector3.UP * 0.1, player, 0.13)
	BloodFx.ring(self, place, 0.7)
