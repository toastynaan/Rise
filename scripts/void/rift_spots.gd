class_name RiftSpots
extends RefCounted
## Finds floor that Void may put a body on: not in a wall, with a way to the
## player, and no more than MOST meters from them. A closed room has no way
## to the player, so nothing ever lands behind the guardian's door.
##
## Every finder returns Vector3.INF when there is no such place.

const MOST: float = 25.0
const _SEARCH_STEP: float = 1.0
const _DIRECTIONS: int = 8
const _SAMPLES: int = 24
const _CROWD_REACH: float = 20.0
const _BACK_NEAREST: float = 8.0
const _BACK_FURTHEST: float = 18.0
const _BEHIND: float = 1.5
const _GROUP_SAMPLES: int = 10
const _GROUP_RADIUS: float = 3.0


## True if an enemy that stands here is in the fight.
static func is_open(horde: HordeSim, place: Vector3) -> bool:
	if not horde.is_reachable(place):
		return false
	var player: PlayerController = PlayerController.find(horde)
	return player == null or flat_distance(place, player.global_position) <= MOST


## `place` itself, or the open floor nearest to it within `reach`.
static func find_open(horde: HordeSim, place: Vector3, reach: float = 4.0) -> Vector3:
	if is_open(horde, place):
		return on_floor(horde, place)
	var distance: float = _SEARCH_STEP
	while distance <= reach:
		for n in _DIRECTIONS:
			var spot: Vector3 = place + Vector3.FORWARD.rotated(Vector3.UP, TAU * n / _DIRECTIONS) * distance
			if is_open(horde, spot):
				return on_floor(horde, spot)
		distance += _SEARCH_STEP
	return Vector3.INF


## The back of the crowd: behind the furthest enemies on the side of the
## player where `from` lies.
static func find_back(horde: HordeSim, from: Vector3) -> Vector3:
	var player: PlayerController = PlayerController.find(horde)
	if player == null:
		return Vector3.INF
	var origin: Vector3 = player.global_position
	var side: Vector3 = flat(from - origin)
	side = side.normalized() if side.length_squared() > 0.01 else player.get_facing_direction()
	var best: Vector3 = origin + side * (_BACK_NEAREST + 3.0)
	var best_distance: float = _BACK_NEAREST
	var around: PackedInt32Array = horde.query_circle(origin, _CROWD_REACH)
	for n in mini(_SAMPLES, around.size()):
		var place: Vector3 = horde.agents.positions[around[randi() % around.size()]]
		var offset: Vector3 = flat(place - origin)
		var distance: float = offset.length()
		if distance > best_distance and distance < _BACK_FURTHEST and offset.dot(side) > distance * 0.5:
			best_distance = distance
			best = place + offset / distance * _BEHIND
	return find_open(horde, best)


## The thickest group between two distances from `origin` that can be reached.
static func find_group(horde: HordeSim, origin: Vector3, nearest: float, furthest: float) -> Vector3:
	var place: Vector3 = horde.bodies.force.find_group(origin, nearest, furthest)
	return find_open(horde, place, 3.0) if place.is_finite() else Vector3.INF


## The thickest group within `reach` of `origin` that stands at least `gap`
## meters from `avoid`: the next group after that one.
static func find_other_group(horde: HordeSim, origin: Vector3, reach: float, avoid: Vector3, gap: float) -> Vector3:
	var agents: HordeAgents = horde.agents
	var others: PackedInt32Array = PackedInt32Array()
	for index in horde.query_circle(origin, reach):
		if flat_distance(agents.positions[index], avoid) >= gap:
			others.append(index)
	var best: Vector3 = Vector3.INF
	var most: int = 0
	for n in mini(_GROUP_SAMPLES, others.size()):
		var place: Vector3 = agents.positions[others[randi() % others.size()]]
		var count: int = horde.query_circle(place, _GROUP_RADIUS).size()
		if count > most:
			most = count
			best = place
	return find_open(horde, best, 3.0) if best.is_finite() else Vector3.INF


## Place number `n` in a tight round pile. `spacing` is the gap between bodies.
static func slot(n: int, spacing: float) -> Vector3:
	return Vector3.RIGHT.rotated(Vector3.UP, n * 2.39996) * sqrt(float(n)) * spacing


static func on_floor(horde: HordeSim, place: Vector3) -> Vector3:
	return Vector3(place.x, horde.nav.height_at(place), place.z)


static func flat(way: Vector3) -> Vector3:
	return Vector3(way.x, 0.0, way.z)


static func flat_distance(from: Vector3, to: Vector3) -> float:
	return Vector2(to.x - from.x, to.z - from.z).length()
