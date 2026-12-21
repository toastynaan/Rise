class_name HordeDamage
extends RefCounted
## Applies hits to swarm enemies and reports the deaths.
##
## Owned by HordeSim. Attacks do not call this directly. They call
## HordeSim.damage_agent() or Hits, which end up here.
##
## Rules applied here:
##   Stagger   An enemy that is being knocked back takes extra cut damage.
##   Execute   A hit with `execute_below` kills an enemy left at or under
##             that share of its health.
## A killed enemy stays in the arrays, marked dead, until remove_dead().

const _FLASH_TIME: float = 0.12
## Share of a hit's force that pushes an enemy that survives it.
const _KNOCKBACK_SHARE: float = 0.7
## Knockback speed above which an enemy counts as staggered, in m/s.
const _STAGGER_SPEED: float = 2.0
const _STAGGER_CUT_BONUS: float = 1.5

var _sim: HordeSim
var _dead: PackedInt32Array = PackedInt32Array()


func _init(sim: HordeSim) -> void:
	_sim = sim


## Hits one enemy. `direction` is the flat direction the hit travels in.
func hit(index: int, hit_info: HitInfo, direction: Vector3) -> void:
	var agents: HordeAgents = _sim.agents
	var health: float = agents.healths[index]
	if health <= 0.0:
		return
	var type: EnemyType = _sim.enemy_types[agents.type_ids[index]]
	var damage: float = hit_info.damage
	if hit_info.kind == HitInfo.Kind.CUT and _is_staggered(agents, index):
		damage *= _STAGGER_CUT_BONUS
	health -= damage
	agents.flash_times[index] = _FLASH_TIME

	if health > 0.0 and hit_info.execute_below > 0.0:
		if health <= type.max_health * _sim.health_scale * hit_info.execute_below:
			health = 0.0
	if health > 0.0:
		var push: float = hit_info.force * _KNOCKBACK_SHARE * type.knockback_scale
		agents.healths[index] = health
		agents.knock_x[index] += direction.x * push
		agents.knock_z[index] += direction.z * push
		return

	agents.healths[index] = 0.0
	_dead.append(index)
	_sim.agent_killed.emit(_describe_death(index, type, hit_info, direction))


## Removes the enemies killed since the last call. Highest index first, so
## moving the last enemy into a gap never moves one that is still listed.
func remove_dead() -> void:
	if _dead.is_empty():
		return
	_dead.sort()
	for n in range(_dead.size() - 1, -1, -1):
		_sim.agents.remove(_dead[n])
	_dead.clear()


func _is_staggered(agents: HordeAgents, index: int) -> bool:
	return absf(agents.knock_x[index]) + absf(agents.knock_z[index]) > _STAGGER_SPEED


func _describe_death(index: int, type: EnemyType, hit_info: HitInfo, direction: Vector3) -> DeathInfo:
	var death: DeathInfo = DeathInfo.new()
	death.position = _sim.agents.positions[index]
	death.yaw = _sim.agents.yaws[index]
	death.body_scale = type.body_scale
	death.tint = type.tint
	death.velocity = (direction + Vector3.UP * hit_info.lift) * hit_info.force
	death.kind = hit_info.kind
	death.cut_height = hit_info.cut_height
	death.cut_diagonal = hit_info.cut_diagonal
	death.is_secondary = hit_info.is_secondary
	death.thrown = hit_info.thrown
	death.xp_value = type.xp_value
	return death
