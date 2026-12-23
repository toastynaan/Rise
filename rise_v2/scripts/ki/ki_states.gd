class_name KiStates
extends RefCounted
## Reads the states of other schools on an enemy, and passes them on. Used by
## heavy blows and Through the Body.
##
##   var states: Array = KiStates.read(horde, foe)   [[kind, seconds, power]]
##   KiStates.give(horde, foe, states[0], 0.6)
##   KiStates.has_other(horde, index)                any but Ruptured

const _KI: int = 1 << Status.Kind.RUPTURED


static func has_other(horde: HordeSim, index: int) -> bool:
	return horde.agents.status_flags[index] & ~_KI != 0 or horde.agents.wounds[index] > 0


static func has_other_boss(enemy: BigEnemy) -> bool:
	if enemy.status.wounds > 0 or enemy.status.ice_pace < 1.0:
		return true
	for kind in Status.COUNT:
		if kind != Status.Kind.RUPTURED and enemy.status.has(kind):
			return true
	return false


static func read(horde: HordeSim, foe: Foe) -> Array:
	var found: Array = []
	var index: int = foe.get_index()
	var boss: BigEnemy = foe.get_boss()
	if index == -1 and boss == null:
		return found
	for kind in Status.COUNT:
		if kind == Status.Kind.RUPTURED or kind == Status.Kind.BLEEDING:
			continue
		if index != -1 and horde.agents.status_flags[index] & (1 << kind) != 0:
			var slot: int = index * Status.COUNT + kind
			found.append([kind, horde.agents.status_times[slot], horde.agents.status_powers[slot]])
		elif boss != null and boss.status.has(kind):
			found.append([kind, boss.status.get_time(kind), boss.status.get_power(kind)])
	var wounds: int = horde.agents.wounds[index] if index != -1 else boss.status.wounds
	if wounds > 0:
		found.append([Status.Kind.BLEEDING, 0.0, 1.0])
	return found


## `share` is what is left of its strength. Bleeding passes one wound, and a
## freeze keeps that share of its time.
static func give(horde: HordeSim, foe: Foe, state: Array, share: float) -> void:
	var kind: int = state[0]
	var index: int = foe.get_index()
	if index != -1:
		if kind == Status.Kind.BLEEDING:
			horde.wounds.open(index, 1)
		elif kind == Status.Kind.FROZEN:
			horde.status.apply(index, kind, float(state[1]) * share, 0.0)
		else:
			horde.status.apply(index, kind, state[1], float(state[2]) * share)
	elif foe.is_alive():
		if kind == Status.Kind.BLEEDING:
			horde.wounds.open_boss(foe.get_boss(), 1)
		elif kind != Status.Kind.FROZEN:
			foe.get_boss().status.put(kind, state[1], float(state[2]) * share)
