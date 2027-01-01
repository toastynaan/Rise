extends Ability
## Glacier Heart (Force + Frost). Presses Frozen enemies into one block of
## ice and shoves it at the toughest enemy. See HeartBlock.
##
## Values read from the data file: damage, cooldown, force, range, bodies.

## With fewer Frozen than this near, it freezes some light ones itself.
const _LEAST: int = 3
const _FREEZE_TIME: float = 3.0


func _activate() -> bool:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null or horde.status == null:
		return false
	var reach: float = value("range", 13.0)
	var bodies: Array[int] = _find_bodies(horde, reach, int(value("bodies", 8.0)))
	if bodies.is_empty():
		return false
	var block: HeartBlock = HeartBlock.new()
	block.bodies = bodies
	block.hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), value("force", 10.0))
	block.brush_hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * 0.25, value("force", 10.0))
	block.brush_hit.throws = true
	block.direction = SkillAim.get_flat_direction(player)
	block.reach = reach + 5.0
	block.release(self)
	return true


## The serials of the Frozen light enemies nearest to the player.
func _find_bodies(horde: HordeSim, reach: float, most: int) -> Array[int]:
	var ice: IceRules = horde.status.ice
	var found: Array[int] = []
	var others: Array[int] = []
	for serial in horde.bodies.force.pick_light(global_position, reach, 400):
		var index: int = horde.agents.find(serial)
		if ice.is_frozen(index):
			found.append(serial)
		elif ice.can_freeze(index):
			others.append(serial)
		if found.size() >= most:
			return found
	while found.size() < _LEAST and not others.is_empty():
		var serial: int = others.pop_front()
		if ice.freeze(horde.agents.find(serial), _FREEZE_TIME, true):
			found.append(serial)
	return found
