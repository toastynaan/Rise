extends Ability
## Telekinetic Grasp (Force). Picks up the nearest enemies and hurls them
## at the thickest group. Where a body lands, everything near it is hit.
##
## Values read from the data file: cooldown, count, damage, radius, range,
## strength (1: also throws loose wall chunks, 2: can lift Brutes).
##
## With the "hurl_skeletons" trait it also throws the player's own
## skeleton warriors, half as many as the enemies it can lift. They burst
## where they land and are raised again for free.

## A throw crosses this many meters a second, within the time limits below.
const _THROW_SPEED: float = 18.0
const _MIN_FLIGHT_TIME: float = 0.4
const _MAX_FLIGHT_TIME: float = 0.75
const _GROUP_RADIUS: float = 3.5
const _CHUNK_SPEED: float = 22.0
const _AIM_RANGE: float = 18.0
## Roughly how fast a crowd walks, and how long a throw is in the air.
const _CROWD_SPEED: float = 4.0
const _LEAD_TIME: float = 0.55
## A thrown skeleton hits this much harder than a thrown enemy.
const _BONE_BURST: float = 1.5
## The grip strength needed to throw wall chunks, and to lift Brutes.
const _CHUNK_STRENGTH: float = 1.0
const _HEAVY_STRENGTH: float = 2.0
const _BONE_TINT: Color = Color(0.86, 0.84, 0.74)


func _activate() -> bool:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null:
		return false
	var reach: float = value("range", 9.0)
	var count: int = int(value("count", 1.0))
	var target: Vector3 = Targeting.densest(self, global_position, _AIM_RANGE, _GROUP_RADIUS)
	if not Targeting.found(target):
		return false
	if not Targeting.found(Targeting.find_well(self, global_position, _AIM_RANGE)):
		target = _lead(target)

	var grabbed: Array[int] = _pick_nearest(horde, reach, count)
	var skeletons: Array[Vector3] = _take_skeletons(reach, ceili(count * 0.5))
	if grabbed.is_empty() and skeletons.is_empty():
		return false
	for index in grabbed:
		_throw(horde, index, target)
	for start in skeletons:
		_throw_skeleton(start, target)
	if value("strength", 0.0) >= _CHUNK_STRENGTH:
		_throw_chunks(target, reach)
	Sfx.play(&"grasp")
	return true


## The nearest enemies the grasp is strong enough to lift.
func _pick_nearest(horde: HordeSim, reach: float, count: int) -> Array[int]:
	var can_lift_heavy: bool = value("strength", 0.0) >= _HEAVY_STRENGTH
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
	var flight_time: float = _get_flight_time(distance)
	var heavy_scale: float = 1.0
	if horde.is_agent_heavy(index):
		heavy_scale = 1.8

	var throw: HitInfo = HitInfo.new()
	throw.damage = 100000.0
	throw.thrown = true
	throw.source = definition.id
	throw.force = distance / flight_time
	throw.lift = _get_rise_speed(flight_time) / throw.force
	horde.damage_agent(index, throw, flat.normalized())

	var landing: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * heavy_scale, 9.0 * heavy_scale)
	player.impacts.schedule(target, flight_time, landing, scaled_area(value("radius", 2.4)) * heavy_scale)


## Takes skeleton warriors out of the army to be thrown. Each one comes
## back as a free raise.
func _take_skeletons(reach: float, count: int) -> Array[Vector3]:
	var none: Array[Vector3] = []
	var army: ArmySim = ArmySim.find(self)
	if army == null or not player.traits.has(&"hurl_skeletons"):
		return none
	var taken: Array[Vector3] = army.take_units(ArmySim.Unit.WARRIOR, global_position, count)
	army.add_free_raises(ArmySim.Unit.WARRIOR, taken.size())
	return taken


## Shows a skeleton flying along an arc to `target` and books the landing.
func _throw_skeleton(start: Vector3, target: Vector3) -> void:
	var flat: Vector3 = target - start
	flat.y = 0.0
	var distance: float = maxf(flat.length(), 1.0)
	var flight_time: float = _get_flight_time(distance)
	var gore: DeathDirector = DeathDirector.find(self)
	if gore != null:
		var body: DeathInfo = DeathInfo.new()
		body.position = start
		body.body_scale = 0.95
		body.tint = _BONE_TINT
		body.velocity = flat.normalized() * (distance / flight_time) + Vector3.UP * _get_rise_speed(flight_time)
		gore.show_summon_death(body)
	var landing: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * _BONE_BURST, 10.0)
	player.impacts.schedule(target, flight_time, landing, scaled_area(value("radius", 2.4)))


## Sends loose wall chunks near the player flying at the target.
func _throw_chunks(target: Vector3, reach: float) -> void:
	for node in get_tree().get_nodes_in_group(WallChunk.GROUP):
		var chunk: WallChunk = node as WallChunk
		if chunk == null or chunk.global_position.distance_to(global_position) > reach:
			continue
		var direction: Vector3 = (target + Vector3.UP - chunk.global_position).normalized()
		chunk.linear_velocity = direction * _CHUNK_SPEED + Vector3.UP * 3.0


## Seconds a thrown body spends in the air to cross `distance` meters.
func _get_flight_time(distance: float) -> float:
	return clampf(distance / _THROW_SPEED, _MIN_FLIGHT_TIME, _MAX_FLIGHT_TIME)


## The upward speed that brings a body back to the floor after `flight_time`.
func _get_rise_speed(flight_time: float) -> float:
	return GibSim.GRAVITY * flight_time * 0.5
