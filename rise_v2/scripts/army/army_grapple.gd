class_name ArmyGrapple
extends RefCounted
## Holds the front line: summons catch the enemies that touch them, and
## the enemies fight back.
##
## Owned by ArmySim. A caught enemy stops and thrashes for a second and a
## half. Then it slips free and cannot be caught again for three seconds.
## How many one summon can hold is `grip` in its type. The swarm keeps its
## path: the rest walk around, pushed aside by HordeBlockers.
##
##   heavy enemies   only a Colossus catches one, once its ability has the
##                   "heavy_grip" rule
##   bosses          are never caught
##
## A summon that Force threw onto its feet reaches further for a moment and
## catches two more. It also pulls enemies that fly past out of the air.

const HOLD_TIME: float = 1.5
const HOLD_GUARD: float = 3.0
## Seconds between checks for enemies hurting a summon.
const _HURT_INTERVAL: float = 0.8
## How fast a caught enemy thrashes, in radians of its walk per second.
const _THRASH: float = 17.0
const _HEAVY_GRIP: int = 1
const _LONG_REACH: float = 1.9
const _LONG_GRIP: int = 2
## How fast an enemy comes down that is pulled out of the air, in m/s.
const _PULL_SPEED: float = 11.0

var _army: ArmySim


func _init(army: ArmySim) -> void:
	_army = army


func step(delta: float) -> void:
	for summon in _army.summons:
		if not summon.is_solid:
			continue
		for n in range(summon.grips.size() - 1, -1, -1):
			summon.grips[n] -= delta
			if summon.grips[n] <= 0.0:
				summon.grips.remove_at(n)
		summon.hurt_wait -= delta
		if not summon.body.touching.is_empty() or summon.reach_left > 0.0:
			_fight(summon, delta)


## How many enemies a summon can hold now.
func _get_grip(summon: Summon) -> int:
	var extra: int = _LONG_GRIP if summon.reach_left > 0.0 else 0
	if summon.kind == ArmySim.Kind.WARRIOR and not summon.is_passing() and _army.has_rule(&"shields"):
		extra += 1
	return summon.type.grip + extra


## The enemies it can lay hands on now.
func _get_near(summon: Summon) -> PackedInt32Array:
	if summon.reach_left > 0.0:
		return _army.horde.query_circle(summon.position, _LONG_REACH)
	return summon.body.touching


func _fight(summon: Summon, delta: float) -> void:
	var horde: HordeSim = _army.horde
	var agents: HordeAgents = horde.agents
	var held: int = 0
	var heavy_held: int = 0
	var worst: float = 0.0
	var striker: int = -1
	for index in _get_near(summon):
		if index >= agents.count or agents.healths[index] <= 0.0:
			continue
		var flags: int = agents.body_flags[index]
		if flags & HordeBodies.Flag.HELD:
			held += 1
			if horde.is_agent_heavy(index):
				heavy_held += 1
			agents.walk_phases[index] += _THRASH * delta
		# A held enemy cannot reach the player, but it hits its captor.
		if flags & HordeBodies.Flag.HELPLESS == 0:
			var harm: float = agents.damages[index]
			if flags & HordeBodies.Flag.MAIMED:
				harm *= HordeBodies.MAIMED_DAMAGE
			if harm > worst:
				worst = harm
				striker = index
	if summon.hurt_wait <= 0.0 and worst > 0.0:
		summon.hurt_wait = _HURT_INTERVAL
		_army.hurt(summon, worst * horde.damage_scale, Foe.from_swarm(horde, striker))
	# An enemy that died in its grip leaves a hand free.
	while summon.grips.size() > held:
		summon.grips.remove_at(0)
	var free: int = _get_grip(summon) - summon.grips.size()
	if free > 0:
		_catch(summon, free, heavy_held)


func _catch(summon: Summon, free: int, heavy_held: int) -> void:
	var horde: HordeSim = _army.horde
	var agents: HordeAgents = horde.agents
	var may_hold_heavy: bool = summon.unit == ArmySim.Unit.COLOSSUS and _army.has_rule(&"heavy_grip")
	if summon.reach_left > 0.0:
		free -= _pull_down(summon, free)
	for index in _get_near(summon):
		if free <= 0:
			return
		if index >= agents.count or agents.healths[index] <= 0.0 or agents.hold_guards[index] > 0.0:
			continue
		if horde.is_agent_heavy(index):
			if not may_hold_heavy or heavy_held >= _HEAVY_GRIP:
				continue
			heavy_held += 1
		if not horde.bodies.hold(index, HOLD_TIME, HOLD_GUARD):
			continue
		var way: Vector3 = summon.position - agents.positions[index]
		agents.yaws[index] = atan2(-way.x, -way.z)
		summon.grips.append(HOLD_TIME)
		free -= 1
		_army.grappled.emit(summon, index)


## Brings up to `free` light enemies that fly past down beside the summon.
## Returns how many are on their way down.
func _pull_down(summon: Summon, free: int) -> int:
	var agents: HordeAgents = _army.horde.agents
	var pulled: int = 0
	for index in _get_near(summon):
		if agents.body_flags[index] & HordeBodies.Flag.FLYING == 0 or _army.horde.is_agent_heavy(index):
			continue
		if pulled >= free:
			break
		pulled += 1
		if agents.fall_speeds[index] > -_PULL_SPEED:
			agents.fall_speeds[index] = -_PULL_SPEED
			agents.knock_x[index] *= 0.1
			agents.knock_z[index] *= 0.1
	return pulled
