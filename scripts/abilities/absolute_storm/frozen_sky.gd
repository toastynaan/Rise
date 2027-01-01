extends Ability
## Frozen Sky (Frost + Lightning). Pillars of ice lift Frozen enemies off the
## floor. Lightning passes along them once, from the first to the last. Then
## the pillars crack and the statues fall on the crowd. The rest is in
## LiftedStatues.
##
## With nobody Frozen in range it freezes a few of the nearest first.
##
## Values read from the data file: damage, cooldown, range, bodies, height,
## fall (damage of a landing, as a share of damage), charge (arc damage).

const _SELF_MADE: int = 3
const _FREEZE_TIME: float = 3.0


func _activate() -> bool:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null:
		return false
	var reach: float = value("range", 14.0)
	var serials: Array[int] = _pick(horde, reach)
	if serials.is_empty():
		_freeze_some(horde, reach)
		serials = _pick(horde, reach)
	if serials.is_empty():
		return false
	var statues: LiftedStatues = LiftedStatues.new()
	statues.serials = serials
	statues.height = value("height", 3.0)
	statues.hit = LightningRules.make_hit(player, definition.id, value("damage"), 0.0, value("charge", 8.0))
	statues.fall_damage = statues.hit.damage * value("fall", 1.5)
	Level.of(self).add_child(statues)
	GameEvents.camera_shake_requested.emit(0.25)
	Sfx.play(&"blast", -6.0)
	return true


## The nearest normal enemies that stand Frozen on the floor.
func _pick(horde: HordeSim, reach: float) -> Array[int]:
	var agents: HordeAgents = horde.agents
	var found: Array[int] = []
	for index in horde.status.ice.find_frozen_near(global_position, reach):
		if agents.body_flags[index] & HordeSteering.IN_AIR == 0 and agents.throw_marks[index] & ForceThrows.Mark.CARRIED == 0 and not horde.is_agent_heavy(index):
			found.append(index)
	found.sort_custom(func(a: int, b: int) -> bool:
		return global_position.distance_squared_to(agents.positions[a]) < global_position.distance_squared_to(agents.positions[b]))
	var serials: Array[int] = []
	for index in found.slice(0, int(value("bodies", 10.0))):
		serials.append(agents.serials[index])
	return serials


func _freeze_some(horde: HordeSim, reach: float) -> void:
	var skip: Dictionary = {}
	for n in _SELF_MADE:
		var foe: Foe = LightningTargets.nearest(self, global_position, reach, skip)
		if foe == null:
			return
		skip[foe.get_key()] = true
		if foe.get_index() != -1:
			horde.status.ice.freeze(foe.get_index(), _FREEZE_TIME)
