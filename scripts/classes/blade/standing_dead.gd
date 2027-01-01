extends TraitRule
## The Standing Dead (Severer, Rare). An enemy killed by Clean Cut is
## jerked back onto its feet and stands there dead for a second. It blocks
## the way until it falls. HordeBodies.stand() does the work.
##
## With the "falling_timber" trait (Epic) each one that falls takes the
## leg of one normal enemy behind it.

const _LIMIT: int = 20
const _FALL_LENGTH: float = 1.3
const _FALL_REACH: float = 1.3


func _on_horde_ready() -> void:
	horde.bodies.standing_limit = _LIMIT
	horde.bodies.toppled.connect(_on_toppled)


func _end() -> void:
	horde.bodies.standing_limit = 0
	horde.bodies.toppled.disconnect(_on_toppled)


func _on_toppled(place: Vector3, direction: Vector3) -> void:
	if not player.traits.has(&"falling_timber"):
		return
	for index in horde.query_circle(place + direction * _FALL_LENGTH, _FALL_REACH):
		if not horde.is_agent_heavy(index) and not horde.bodies.has(index, HordeBodies.Flag.FELLED):
			horde.bodies.fell(index, direction)
			return
