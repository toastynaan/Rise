class_name Wounded
extends RefCounted
## Finds enemies by their wounds, swarm and bosses alike, for Open Vein.
## The finders of one enemy return null when there is none.
##
##   Wounded.furthest(self, place, 20.0, 5)     the furthest with 5 wounds
##   Wounded.most_in_view(self, place, 20.0)    the most wounded one in view
##
## `skip` holds the keys (Prey.key) of enemies to leave out.

const _BOSS_WEIGHT: float = 100.0
const _HEAVY_WEIGHT: float = 2.0


## The one furthest from `from` with at least `least` wounds.
static func furthest(source: Node, from: Vector3, reach: float, least: int, skip: Dictionary = {}) -> Prey:
	return _pick(source, from, reach, least, skip, false, func(prey: Prey) -> float: return prey.get_place().distance_to(from))


## The one nearest to `from`.
static func nearest(source: Node, from: Vector3, reach: float, least: int, skip: Dictionary = {}) -> Prey:
	return _pick(source, from, reach, least, skip, false, func(prey: Prey) -> float: return 1000.0 - prey.get_place().distance_to(from))


## The one with the most wounds that the camera shows. A boss comes first,
## and a wound on a heavy enemy counts twice.
static func most_in_view(source: Node, from: Vector3, reach: float, skip: Dictionary = {}) -> Prey:
	return _pick(source, from, reach, 1, skip, true, _weigh)


## Everyone in reach with at least `least` wounds, bosses first.
static func all_near(source: Node, from: Vector3, reach: float, least: int = 1) -> Array[Prey]:
	var found: Array[Prey] = []
	var horde: HordeSim = HordeSim.find(source)
	if horde == null:
		return found
	for enemy in Hits.get_big_enemies(source):
		if enemy.get_flat_distance_to(from) <= reach + enemy.radius and horde.wounds.get_boss_count(enemy) >= least:
			found.append(Prey.of_boss(source, enemy))
	for index in horde.query_circle(from, reach):
		if horde.agents.wounds[index] > 0 and horde.wounds.get_count(index) >= least and horde.agents.healths[index] > 0.0:
			found.append(Prey.of_index(horde, index))
	return found


static func is_in_view(source: Node, place: Vector3) -> bool:
	var camera: Camera3D = source.get_viewport().get_camera_3d()
	return camera == null or camera.is_position_in_frustum(place + Vector3.UP)


static func _weigh(prey: Prey) -> float:
	var weight: float = prey.get_wounds()
	if prey.is_boss():
		return weight * _BOSS_WEIGHT
	return weight * _HEAVY_WEIGHT if prey.is_tough() else weight


static func _pick(source: Node, from: Vector3, reach: float, least: int, skip: Dictionary, must_be_seen: bool, weigh: Callable) -> Prey:
	var best: Prey = null
	var best_weight: float = -INF
	for prey in all_near(source, from, reach, least):
		if skip.has(prey.key):
			continue
		var weight: float = weigh.call(prey)
		if weight > best_weight and (not must_be_seen or is_in_view(source, prey.get_place())):
			best = prey
			best_weight = weight
	return best
