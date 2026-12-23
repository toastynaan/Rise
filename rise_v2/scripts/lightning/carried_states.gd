class_name CarriedStates
extends RefCounted
## Conduction, the Stormcaller's Synergy step: an arc carries one state of
## another school from the enemy it leaves to the enemy it hits, at half
## strength. Frozen arrives as Chilled. A carried state is not carried again.
## Used by ShockArcs.

const _KEEP: float = 0.5
const _MIN_SECONDS: float = 1.0
## The order in which a state is picked.
const _ORDER: Array[int] = [Status.Kind.FROZEN, Status.Kind.BURNING, Status.Kind.BLEEDING, Status.Kind.CORRUPTED, Status.Kind.RUPTURED, Status.Kind.CHILLED, Status.Kind.MARKED, Status.Kind.BRANDED]

var _sim: HordeSim
## The states that each enemy got from an arc, as Status flags, by key.
var _caught: Dictionary = {}


func _init(sim: HordeSim) -> void:
	_sim = sim


## The state that an arc takes from `foe`: [kind, seconds, power]. Empty if
## there is none.
func read(foe: Foe) -> Array:
	var caught: int = _caught.get(foe.get_key(), 0)
	for kind in _ORDER:
		if caught & (1 << kind) or not _has(foe, kind):
			continue
		if kind == Status.Kind.FROZEN:
			return [Status.Kind.CHILLED, IceRules.MAX_FREEZE * _KEEP, IceRules.REFUSED_CHILL]
		if kind == Status.Kind.BLEEDING:
			return [kind, 0.0, maxf(_count_wounds(foe) * _KEEP, 1.0)]
		return _halve(foe, kind)
	return []


func give(foe: Foe, state: Array) -> void:
	var kind: int = state[0]
	if not _has(foe, kind):
		_caught[foe.get_key()] = int(_caught.get(foe.get_key(), 0)) | 1 << kind
	var index: int = foe.get_index()
	if kind == Status.Kind.BLEEDING:
		if index != -1:
			_sim.wounds.open(index, int(state[2]))
		else:
			_sim.wounds.open_boss(foe.get_boss(), int(state[2]))
	elif index != -1:
		_sim.status.apply(index, kind, state[1], state[2])
	elif foe.is_alive():
		foe.get_boss().status.put(kind, state[1], state[2])


## Drops what has run out, so that a state it gets anew can be carried.
func forget_old() -> void:
	for key: int in _caught.keys():
		var index: int = _sim.agents.find(key) if key > 0 else -1
		if index == -1 or _sim.agents.status_flags[index] & int(_caught[key]) == 0:
			_caught.erase(key)


func _has(foe: Foe, kind: int) -> bool:
	var index: int = foe.get_index()
	if index != -1:
		return _sim.status.has(index, kind)
	if not foe.is_alive():
		return false
	if kind == Status.Kind.BLEEDING:
		return foe.get_boss().status.wounds > 0
	return foe.get_boss().status.has(kind)


func _count_wounds(foe: Foe) -> int:
	var index: int = foe.get_index()
	if index != -1:
		return _sim.wounds.get_count(index)
	return _sim.wounds.get_boss_count(foe.get_boss())


func _halve(foe: Foe, kind: int) -> Array:
	var index: int = foe.get_index()
	if index != -1:
		var slot: int = index * Status.COUNT + kind
		return [kind, maxf(_sim.agents.status_times[slot], _MIN_SECONDS), _sim.agents.status_powers[slot] * _KEEP]
	var status: BossStatus = foe.get_boss().status
	return [kind, maxf(status.get_time(kind), _MIN_SECONDS), status.get_power(kind) * _KEEP]
