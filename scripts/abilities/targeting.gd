class_name Targeting
extends RefCounted
## Shared rules for what an automatic ability aims at.
##
## Every function returns a position, or Targeting.NONE when nothing is in
## range. Check with Targeting.found(). Both swarm enemies and bosses are
## considered.

const NONE: Vector3 = Vector3.INF
## How many enemies densest() tries as the middle of a group.
const _DENSITY_SAMPLES: int = 10
const _MIDDLE_STEPS: int = 3


static func found(target: Vector3) -> bool:
	return target.is_finite()


## The closest enemy.
static func nearest(source: Node, origin: Vector3, max_range: float) -> Vector3:
	var best: Vector3 = NONE
	var best_distance: float = max_range * max_range
	var horde: HordeSim = HordeSim.find(source)
	if horde != null:
		var index: int = horde.find_nearest(origin, max_range)
		if index != -1:
			best = horde.get_agent_position(index)
			best_distance = origin.distance_squared_to(best)
	for enemy in Hits.get_big_enemies(source):
		var distance: float = origin.distance_squared_to(enemy.global_position)
		if distance < best_distance:
			best_distance = distance
			best = enemy.global_position
	return best


## The closest enemy whose body is within `reach`. Unlike nearest(), a
## boss counts from its edge, not its middle. For attacks at arm's length.
static func nearest_touching(source: Node, origin: Vector3, reach: float) -> Vector3:
	var best: Vector3 = nearest(source, origin, reach)
	if found(best):
		return best
	for enemy in Hits.get_big_enemies(source):
		if enemy.get_flat_distance_to(origin) <= reach + enemy.radius:
			return enemy.global_position
	return NONE


## The enemy with the most health. A boss in range always wins.
static func toughest(source: Node, origin: Vector3, max_range: float) -> Vector3:
	for enemy in Hits.get_big_enemies(source):
		if origin.distance_to(enemy.global_position) <= max_range + enemy.radius:
			return enemy.global_position
	var horde: HordeSim = HordeSim.find(source)
	if horde == null:
		return NONE
	var best: Vector3 = NONE
	var best_health: float = 0.0
	var range_squared: float = max_range * max_range
	for index in horde.get_count():
		var health: float = horde.get_agent_health(index)
		if health <= best_health:
			continue
		var position: Vector3 = horde.get_agent_position(index)
		if origin.distance_squared_to(position) <= range_squared:
			best_health = health
			best = position
	return best


## The middle of the thickest group of enemies. Enemies held in a gravity
## well count as the thickest group there is.
static func densest(source: Node, origin: Vector3, max_range: float, group_radius: float) -> Vector3:
	var well: Vector3 = find_well(source, origin, max_range)
	if found(well):
		return well
	var horde: HordeSim = HordeSim.find(source)
	if horde == null:
		return NONE

	var in_range: PackedInt32Array = horde.query_circle(origin, max_range)
	if in_range.is_empty():
		return nearest(source, origin, max_range)
	var best: Vector3 = NONE
	var best_count: int = 0
	for sample in mini(_DENSITY_SAMPLES, in_range.size()):
		var position: Vector3 = horde.get_agent_position(in_range[randi() % in_range.size()])
		var count: int = horde.query_circle(position, group_radius).size()
		if count > best_count:
			best_count = count
			best = position
	return _get_middle(horde, best, group_radius)


## The position of an open gravity well in range, or NONE.
static func find_well(source: Node, origin: Vector3, max_range: float) -> Vector3:
	for node in source.get_tree().get_nodes_in_group(WellField.GROUP):
		var well: Node3D = node as Node3D
		if well != null and origin.distance_to(well.global_position) <= max_range:
			return well.global_position
	return NONE


## The sampled enemy may stand at the edge of its group. This walks the
## aim point to the group's middle: take the average position of the
## enemies around the point, move there, and repeat.
static func _get_middle(horde: HordeSim, position: Vector3, group_radius: float) -> Vector3:
	for step in _MIDDLE_STEPS:
		var members: PackedInt32Array = horde.query_circle(position, group_radius)
		if members.is_empty():
			return position
		var total: Vector3 = Vector3.ZERO
		for index in members:
			total += horde.get_agent_position(index)
		position = total / members.size()
	return position
