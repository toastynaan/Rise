class_name AegisBrand
extends RefCounted
## Puts the Brand on enemies and finds those that carry one. Swarm enemies
## and bosses alike.
##
##   AegisBrand.put(horde, foe)               for six seconds
##   AegisBrand.find(self, place, 12.0, 20)   the nearest Branded ones

const TIME: float = 6.0
const _BIT: int = 1 << Status.Kind.BRANDED


static func put(horde: HordeSim, foe: Foe, seconds: float = TIME) -> void:
	if foe == null or not foe.is_alive():
		return
	if foe.get_boss() != null:
		foe.get_boss().status.put(Status.Kind.BRANDED, seconds, 0.0)
	else:
		horde.status.put(foe.get_index(), Status.Kind.BRANDED, seconds, 0.0)


static func is_on(horde: HordeSim, foe: Foe) -> bool:
	if foe == null or not foe.is_alive():
		return false
	if foe.get_boss() != null:
		return foe.get_boss().status.has(Status.Kind.BRANDED)
	return horde.status.has(foe.get_index(), Status.Kind.BRANDED)


static func take_off(horde: HordeSim, foe: Foe) -> void:
	if not is_on(horde, foe):
		return
	if foe.get_boss() != null:
		foe.get_boss().status.clear(Status.Kind.BRANDED)
	else:
		horde.status.remove(foe.get_index(), Status.Kind.BRANDED)


## Brands every enemy within `radius`.
static func put_near(source: Node, center: Vector3, radius: float) -> void:
	var horde: HordeSim = HordeSim.find(source)
	for foe in LightningTargets.around(source, center, radius):
		put(horde, foe)


## Up to `most` Branded enemies within `reach`, the nearest first. `skip` holds
## the keys of those to leave out.
static func find(source: Node, center: Vector3, reach: float, most: int, skip: Dictionary = {}) -> Array[Foe]:
	var found: Array[Foe] = []
	var horde: HordeSim = HordeSim.find(source)
	if horde == null:
		return found
	var agents: HordeAgents = horde.agents
	var near: Array[Vector2] = []
	for index in horde.query_circle(center, reach):
		if agents.status_flags[index] & _BIT and agents.healths[index] > 0.0 and not skip.has(agents.serials[index]):
			near.append(Vector2(agents.positions[index].distance_squared_to(center), index))
	near.sort()
	for enemy in Hits.get_big_enemies(source):
		var is_near: bool = enemy.get_flat_distance_to(center) <= reach + enemy.radius
		if found.size() < most and is_near and enemy.status.has(Status.Kind.BRANDED) and not skip.has(-enemy.get_instance_id()):
			found.append(Foe.from_boss(enemy))
	for entry in near:
		if found.size() >= most:
			break
		found.append(Foe.from_swarm(horde, int(entry.y)))
	return found
