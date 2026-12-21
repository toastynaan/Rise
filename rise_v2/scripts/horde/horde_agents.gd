class_name HordeAgents
extends RefCounted
## The data for every swarm enemy, stored as plain arrays.
##
## A swarm enemy is not a node. It is one index into these arrays. Enemy
## number 7 has its position in positions[7], its health in healths[7], and
## so on. One loop can then move hundreds of enemies quickly.
##
## Owned by HordeSim. The helper scripts in scripts/horde/ read and write
## the arrays directly.
##
## Removing an enemy moves the last enemy into its place, so indices are
## only stable within one physics tick.

var count: int = 0
var capacity: int = 0

var positions: PackedVector3Array = PackedVector3Array()
## Where each enemy was one tick ago. The renderer blends between the two.
var previous_positions: PackedVector3Array = PackedVector3Array()
var yaws: PackedFloat32Array = PackedFloat32Array()
## 0 or less means dead and waiting to be removed.
var healths: PackedFloat32Array = PackedFloat32Array()
## The health each one started with.
var max_healths: PackedFloat32Array = PackedFloat32Array()
var type_ids: PackedInt32Array = PackedInt32Array()
## Copied from the EnemyType so the hot loops do not look it up.
var radii: PackedFloat32Array = PackedFloat32Array()
var speeds: PackedFloat32Array = PackedFloat32Array()
var damages: PackedFloat32Array = PackedFloat32Array()
## Knockback velocity, in m/s. It fades out.
var knock_x: PackedFloat32Array = PackedFloat32Array()
var knock_z: PackedFloat32Array = PackedFloat32Array()
var walk_phases: PackedFloat32Array = PackedFloat32Array()
## Seconds of hit flash left.
var flash_times: PackedFloat32Array = PackedFloat32Array()
## Seconds until the enemy may hurt the player again.
var attack_cooldowns: PackedFloat32Array = PackedFloat32Array()
## The last flow-field direction the enemy read.
var flow_x: PackedFloat32Array = PackedFloat32Array()
var flow_z: PackedFloat32Array = PackedFloat32Array()
## The grid cell each enemy is in. Filled by HordeGrid.rebuild().
var cells: PackedInt32Array = PackedInt32Array()


func _init(max_agents: int) -> void:
	capacity = max_agents
	positions.resize(capacity)
	previous_positions.resize(capacity)
	yaws.resize(capacity)
	healths.resize(capacity)
	max_healths.resize(capacity)
	type_ids.resize(capacity)
	radii.resize(capacity)
	speeds.resize(capacity)
	damages.resize(capacity)
	knock_x.resize(capacity)
	knock_z.resize(capacity)
	walk_phases.resize(capacity)
	flash_times.resize(capacity)
	attack_cooldowns.resize(capacity)
	flow_x.resize(capacity)
	flow_z.resize(capacity)
	cells.resize(capacity)


func is_full() -> bool:
	return count >= capacity


## Adds an enemy and returns its index, or -1 when the store is full.
func add(position: Vector3, type_id: int, type: EnemyType) -> int:
	if is_full():
		return -1
	var index: int = count
	count += 1
	positions[index] = position
	previous_positions[index] = position
	yaws[index] = randf() * TAU
	healths[index] = type.max_health
	max_healths[index] = type.max_health
	type_ids[index] = type_id
	radii[index] = type.radius
	speeds[index] = type.speed
	damages[index] = type.contact_damage
	knock_x[index] = 0.0
	knock_z[index] = 0.0
	walk_phases[index] = randf() * TAU
	flash_times[index] = 0.0
	attack_cooldowns[index] = 0.0
	flow_x[index] = 0.0
	flow_z[index] = 0.0
	cells[index] = 0
	return index


## Removes an enemy by moving the last enemy into its place.
func remove(index: int) -> void:
	var last: int = count - 1
	if index != last:
		positions[index] = positions[last]
		previous_positions[index] = previous_positions[last]
		yaws[index] = yaws[last]
		healths[index] = healths[last]
		max_healths[index] = max_healths[last]
		type_ids[index] = type_ids[last]
		radii[index] = radii[last]
		speeds[index] = speeds[last]
		damages[index] = damages[last]
		knock_x[index] = knock_x[last]
		knock_z[index] = knock_z[last]
		walk_phases[index] = walk_phases[last]
		flash_times[index] = flash_times[last]
		attack_cooldowns[index] = attack_cooldowns[last]
		flow_x[index] = flow_x[last]
		flow_z[index] = flow_z[last]
		cells[index] = cells[last]
	count = last
