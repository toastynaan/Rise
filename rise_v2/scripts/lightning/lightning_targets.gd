class_name LightningTargets
extends RefCounted
## Finds what lightning jumps to: swarm enemies and bosses alike, each as a
## Foe. The finders return null when nothing is in range.
##
## `skip` holds the keys (Foe.get_key) of enemies to leave out.

const _HEAVY_WEIGHT: float = 1.0e6


## The nearest one. With `only_shocked` just those that carry a charge.
static func nearest(source: Node, from: Vector3, reach: float, skip: Dictionary = {}, only_shocked: bool = false, heading: Vector3 = Vector3.ZERO) -> Foe:
	return _find(source, from, reach, skip, only_shocked, heading, false, {})


## The farthest one still in reach. Those in `tired` only come after all
## others.
static func farthest(source: Node, from: Vector3, reach: float, skip: Dictionary, tired: Dictionary) -> Foe:
	return _find(source, from, reach, skip, false, Vector3.ZERO, true, tired)


## A boss, else a heavy enemy, else the one with the most health.
static func toughest(source: Node, from: Vector3, reach: float, skip: Dictionary = {}) -> Foe:
	for enemy in Hits.get_big_enemies(source):
		if enemy.get_flat_distance_to(from) <= reach + enemy.radius and not skip.has(-enemy.get_instance_id()):
			return Foe.from_boss(enemy)
	var horde: HordeSim = HordeSim.find(source)
	if horde == null:
		return null
	var best: int = -1
	var best_weight: float = 0.0
	for index in horde.query_circle(from, reach):
		var weight: float = horde.agents.healths[index]
		if horde.is_agent_heavy(index):
			weight += _HEAVY_WEIGHT
		if weight > best_weight and not skip.has(horde.agents.serials[index]):
			best_weight = weight
			best = index
	return Foe.from_swarm(horde, best) if best != -1 else null


## Everyone within `radius`, swarm first.
static func around(source: Node, center: Vector3, radius: float) -> Array[Foe]:
	var found: Array[Foe] = []
	var horde: HordeSim = HordeSim.find(source)
	if horde != null:
		for index in horde.query_circle(center, radius):
			found.append(Foe.from_swarm(horde, index))
	for enemy in Hits.get_big_enemies(source):
		if enemy.get_flat_distance_to(center) <= radius + enemy.radius:
			found.append(Foe.from_boss(enemy))
	return found


## Everyone near the line from `from` to `to` whose key is not in `struck`.
## They are written down there, so nobody is found twice.
static func along(source: Node, from: Vector3, to: Vector3, half_width: float, struck: Dictionary) -> Array[Foe]:
	var found: Array[Foe] = []
	var horde: HordeSim = HordeSim.find(source)
	if horde != null:
		for index in horde.query_circle((from + to) * 0.5, from.distance_to(to) * 0.5 + half_width):
			var serial: int = horde.agents.serials[index]
			if not struck.has(serial) and Hits.distance_to_line(horde.agents.positions[index], from, to) <= half_width:
				struck[serial] = true
				found.append(Foe.from_swarm(horde, index))
	for enemy in Hits.get_big_enemies(source):
		var key: int = -enemy.get_instance_id()
		if not struck.has(key) and Hits.distance_to_line(enemy.global_position, from, to) <= half_width + enemy.radius:
			struck[key] = true
			found.append(Foe.from_boss(enemy))
	return found


static func _find(source: Node, from: Vector3, reach: float, skip: Dictionary, only_shocked: bool, heading: Vector3, wants_far: bool, tired: Dictionary) -> Foe:
	var horde: HordeSim = HordeSim.find(source)
	if horde == null:
		return null
	var agents: HordeAgents = horde.agents
	var best: int = -1
	var best_boss: BigEnemy = null
	var best_score: float = -INF
	for index in horde.query_circle(from, reach):
		var serial: int = agents.serials[index]
		if skip.has(serial) or (only_shocked and not horde.status.shock.is_shocked(index)):
			continue
		var offset: Vector3 = agents.positions[index] - from
		if heading != Vector3.ZERO and offset.dot(heading) <= 0.0:
			continue
		var score: float = _score(offset.length(), wants_far, tired.has(serial), reach)
		if score > best_score:
			best_score = score
			best = index
	for enemy in Hits.get_big_enemies(source):
		var key: int = -enemy.get_instance_id()
		var distance: float = maxf(enemy.get_flat_distance_to(from) - enemy.radius, 0.0)
		if distance > reach or skip.has(key) or (only_shocked and not enemy.status.has(Status.Kind.SHOCKED)):
			continue
		if heading != Vector3.ZERO and (enemy.global_position - from).dot(heading) <= 0.0:
			continue
		var score: float = _score(distance, wants_far, tired.has(key), reach)
		if score > best_score:
			best_score = score
			best_boss = enemy
	if best_boss != null:
		return Foe.from_boss(best_boss)
	return Foe.from_swarm(horde, best) if best != -1 else null


static func _score(distance: float, wants_far: bool, is_tired: bool, reach: float) -> float:
	var score: float = distance if wants_far else -distance
	return score - reach if is_tired else score
