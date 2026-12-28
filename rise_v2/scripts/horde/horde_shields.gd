class_name HordeShields
extends RefCounted
## Doors, carts, coffin lids and other things that a few types of the swarm
## hold in front of themselves. Owned by HordeSim (`horde.shields`).
##
## A blow on the front goes into the shield, not into the enemy. Fire that
## already burns, and blows from the side, from behind or from above, go past
## it. When it breaks, or a fast slide hits it, it flies apart and its owner
## runs at the player with nothing.

## A blow from within this angle of straight ahead is stopped (a cosine).
const _FRONT: float = -0.35
const _SLIDE: StringName = &"slide"
## The bit of `missing` that hides the shield. See body.gdshaderinc.
const _BROKEN_BIT: int = 1 << MannequinSpec.PART_COUNT

var _sim: HordeSim


func _init(sim: HordeSim) -> void:
	_sim = sim


## Returns true if the shield took the blow.
func stop(index: int, hit: HitInfo, direction: Vector3) -> bool:
	if hit.force <= 0.0 and hit.kind != HitInfo.Kind.CUT:
		return false
	var agents: HordeAgents = _sim.agents
	if agents.body_flags[index] & HordeBodies.Flag.HELPLESS:
		return false
	var yaw: float = agents.yaws[index]
	if direction.dot(Vector3(-sin(yaw), 0.0, -cos(yaw))) > _FRONT:
		return false
	var type: EnemyType = _sim.enemy_types[agents.type_ids[index]]
	agents.shields[index] -= hit.damage
	agents.flash_times[index] = maxf(agents.flash_times[index], MannequinSpec.FLASH_TIME * 0.4)
	agents.knock_x[index] += direction.x * hit.force * type.knockback_scale * 0.3
	agents.knock_z[index] += direction.z * hit.force * type.knockback_scale * 0.3
	if hit.source == _SLIDE or agents.shields[index] <= 0.0:
		_shatter(index, type, direction)
	else:
		SteelSparks.fire(_sim, agents.positions[index] + Vector3.UP * type.body_scale - direction * 0.6, -direction)
	return true


func _shatter(index: int, type: EnemyType, direction: Vector3) -> void:
	var agents: HordeAgents = _sim.agents
	agents.shields[index] = 0.0
	agents.missing[index] |= _BROKEN_BIT
	agents.paces[index] = type.bare_pace
	ArmorShards.burst(Level.of(_sim), agents.positions[index] + Vector3.UP * type.body_scale, -direction, type.body_scale * 1.2)
	_sim.voices.yelp(index)
