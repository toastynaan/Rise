class_name Oubliette
extends RefCounted
## Oubliette: the normal enemies around an Ice Prison freeze, sink through
## the floor and then fall on the prisoner one at a time, four a second.
## Used by the Ice Prison ability. The bodies are GoneBodies like any other,
## so they count among the 25.

const _REACH: float = 6.0
const _FIRST_FALL: float = 0.8
const _GAP: float = 0.25
const _FREEZE_TIME: float = 2.0


## Returns how many went down.
static func sink(source: Node, prisoner: Foe, most: int) -> int:
	var rule: FrozenDimensionRule = FrozenDimensionRule.find(source)
	var horde: HordeSim = HordeSim.find(source)
	if rule == null or rule.gone == null or horde == null:
		return 0
	var center: Vector3 = prisoner.get_position()
	var own: int = prisoner.get_index()
	var near: Array = Array(horde.query_circle(center, _REACH))
	near.sort_custom(func(a: int, b: int) -> bool:
		return horde.agents.positions[a].distance_squared_to(center) < horde.agents.positions[b].distance_squared_to(center))
	var sunk: int = 0
	for index: int in near:
		if sunk >= most:
			break
		if index == own or horde.is_agent_heavy(index):
			continue
		if rule.gone.sink_later(index, _FIRST_FALL + sunk * _GAP, prisoner):
			horde.status.ice.freeze(index, _FREEZE_TIME, true)
			sunk += 1
	return sunk
