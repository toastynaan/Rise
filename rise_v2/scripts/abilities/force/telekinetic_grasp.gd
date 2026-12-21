extends Ability
## Telekinetic Grasp (Force). Picks up the nearest enemies and hurls them
## at the thickest group. Where a body lands, everything near it is hit.
##
## Values read from the data file: cooldown, count, damage, radius, range,
## heavy (1 from the rank that can lift Brutes), chunks (1 from the rank
## that also throws loose wall chunks).

## The thrown body's gravity. Must match GibSim.gravity.
const _BODY_GRAVITY: float = 24.0
const _GROUP_RADIUS: float = 3.5
const _CHUNK_SPEED: float = 22.0
const _AIM_RANGE: float = 18.0
## Roughly how fast a crowd walks, and how long a throw is in the air.
const _CROWD_SPEED: float = 4.0
const _LEAD_TIME: float = 0.55


func _activate() -> bool:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null:
		return false
	var reach: float = value("range", 9.0)
	var grabbed: Array[int] = _pick_nearest(horde, reach, int(value("count", 1.0)))
	if grabbed.is_empty():
		return false
	var target: Vector3 = Targeting.densest(self, global_position, _AIM_RANGE, _GROUP_RADIUS)
	if not Targeting.found(target):
		return false
	if not Targeting.found(Targeting.find_well(self, global_position, _AIM_RANGE)):
		target = _lead(target)

	for index in grabbed:
		_throw(horde, index, target)
	if value("chunks", 0.0) >= 1.0:
		_throw_chunks(target, reach)
	Sfx.play(&"grasp")
	return true


## The nearest enemies the grasp is strong enough to lift.
func _pick_nearest(horde: HordeSim, reach: float, count: int) -> Array[int]:
	var can_lift_heavy: bool = value("heavy", 0.0) >= 1.0
	var candidates: Array[int] = []
	for index in horde.query_circle(global_position, reach):
		if can_lift_heavy or not horde.is_agent_heavy(index):
			candidates.append(index)
	var origin: Vector3 = global_position
	candidates.sort_custom(func(a: int, b: int) -> bool:
		return origin.distance_squared_to(horde.get_agent_position(a)) < origin.distance_squared_to(horde.get_agent_position(b)))
	return candidates.slice(0, count)


## A group that is not held in a well keeps walking at the player while
## the body is in the air. Aim where the group will be.
func _lead(target: Vector3) -> Vector3:
	var to_player: Vector3 = global_position - target
	to_player.y = 0.0
	var walked: float = minf(_CROWD_SPEED * _LEAD_TIME, maxf(to_player.length() - 2.0, 0.0))
	return target + to_player.normalized() * walked


## Kills the enemy with a hit that sends its body along an arc to `target`,
## and books the landing.
func _throw(horde: HordeSim, index: int, target: Vector3) -> void:
	var start: Vector3 = horde.get_agent_position(index)
	var flat: Vector3 = target - start
	flat.y = 0.0
	var distance: float = maxf(flat.length(), 1.0)
	var flight_time: float = clampf(distance / 18.0, 0.4, 0.75)
	var heavy_scale: float = 1.0
	if horde.is_agent_heavy(index):
		heavy_scale = 1.8

	var throw: HitInfo = HitInfo.new()
	throw.damage = 100000.0
	throw.thrown = true
	throw.force = distance / flight_time
	throw.lift = (_BODY_GRAVITY * flight_time * 0.5) / throw.force
	horde.damage_agent(index, throw, flat.normalized())

	var landing: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * heavy_scale, 9.0 * heavy_scale)
	player.impacts.schedule(target, flight_time, landing, scaled_area(value("radius", 2.4)) * heavy_scale)


## Sends loose wall chunks near the player flying at the target.
func _throw_chunks(target: Vector3, reach: float) -> void:
	for node in get_tree().get_nodes_in_group(WallChunk.GROUP):
		var chunk: WallChunk = node as WallChunk
		if chunk == null or chunk.global_position.distance_to(global_position) > reach:
			continue
		var direction: Vector3 = (target + Vector3.UP - chunk.global_position).normalized()
		chunk.linear_velocity = direction * _CHUNK_SPEED + Vector3.UP * 3.0
