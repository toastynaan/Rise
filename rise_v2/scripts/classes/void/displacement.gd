extends TraitRule
## Displacement, the Riftwalker's Core step. A normal enemy about to touch
## the player is sent to the back of the crowd instead, Corrupted. Once every
## two seconds. Made by VoidRules.
##
## With the "no_vacancy" trait (Epic) it is dropped inside the toughest enemy
## nearby. The body bursts and hurts it.

const _WAIT: float = 2.0
const _REACH: float = 1.35
const _TOUGH_REACH: float = 15.0
const _BURST_DAMAGE: float = 150.0

var _left: float = 0.0


func _step(delta: float) -> void:
	_left -= delta
	if _left > 0.0:
		return
	var rift: RiftRules = horde.status.rift
	var agents: HordeAgents = horde.agents
	for index in horde.query_circle(player.global_position, _REACH):
		if absf(agents.positions[index].y - player.global_position.y) > 1.5 or not rift.can_relocate(index):
			continue
		var is_gone: bool = player.traits.has(&"no_vacancy") and _drop_inside(index)
		if not is_gone and rift.send_back(index):
			rift.corrupt(index, VoidRules.CORRUPT_TIME, VoidRules.CORRUPT_SHARE)
			is_gone = true
		if is_gone:
			_left = _WAIT
			return


## No Vacancy. False if nobody tough is near.
func _drop_inside(index: int) -> bool:
	var foe: Foe = LightningTargets.toughest(self, player.global_position, _TOUGH_REACH, {horde.agents.serials[index]: true})
	if foe == null or not horde.status.rift.relocate(index, foe.get_position()):
		return false
	var hit: HitInfo = VoidRules.make_hit(player, &"no_vacancy", _BURST_DAMAGE, 6.0)
	hit.execute_below = 1.0
	hit.shreds = true
	horde.damage_agent(index, hit, Vector3.UP)
	hit.execute_below = 0.0
	hit.shreds = false
	foe.strike(hit, Vector3.ZERO)
	VoidFx.implode(self, foe.get_position(), 1.6)
	return true
