extends TraitRule
## The Unseen Edge (Bladedancer, Mythic). While the player runs, the swarm
## goes for where they stood half a second ago, and strikes there. Bosses
## and adventurers are not fooled.

const _DELAY_TICKS: int = 30

var _places: PackedVector3Array = PackedVector3Array()
var _is_fooling: bool = false


func _step(_delta: float) -> void:
	_places.append(player.global_position)
	if _places.size() > _DELAY_TICKS:
		_places.remove_at(0)
	if PassedEnemies.is_running(player):
		_is_fooling = true
		horde.set_decoy(_places[0])
	elif _is_fooling:
		_end()


func _end() -> void:
	if _is_fooling:
		_is_fooling = false
		horde.set_decoy(null)
