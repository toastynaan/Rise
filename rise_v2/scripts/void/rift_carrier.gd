class_name RiftCarrier
extends CarriedStates
## Carrier, the Riftwalker's Synergy step: an enemy that Void relocates gives
## one state of another school, at half strength, to two enemies where it
## lands. A state given this way is not passed on. Used by RiftRules.

const _REACH: float = 3.0
const _TARGETS: int = 2
## Moves looked at in one tick.
const _MOST: int = 12


func pass_on(moves: Array[RiftMove]) -> void:
	for entry in moves.slice(0, _MOST):
		var index: int = _sim.agents.find(entry.serial)
		if index == -1 or not entry.is_relocated or _sim.agents.status_flags[index] == 0:
			continue
		var state: Array = read(Foe.from_swarm(_sim, index))
		if state.is_empty():
			continue
		var skip: Dictionary = {entry.serial: true}
		for n in _TARGETS:
			var foe: Foe = LightningTargets.nearest(_sim, entry.to, _REACH, skip)
			if foe == null:
				break
			skip[foe.get_key()] = true
			give(foe, state)
			VoidFx.thread(_sim, entry.to + Vector3.UP, foe.get_position() + Vector3.UP)


## Void's own state does not count.
func _has(foe: Foe, kind: int) -> bool:
	return kind != Status.Kind.CORRUPTED and super(foe, kind)
