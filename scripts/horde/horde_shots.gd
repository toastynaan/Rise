class_name HordeShots
extends RefCounted
## The tricks that reach further than an arm: stones, bolts, spikes out of the
## ground, and the dead that get up again. Owned by HordeTricks.
##
## However many shooters there are, only a few shots are on their way at once.
## They are there to keep the player moving, not to fill the screen.

const _MOST_LOBS: int = 4
const _MOST_BOLTS: int = 2
## Seconds between two shots, whoever fires them.
const _GAP: float = 0.35
const _LOB_TIME: float = 1.05
const _RISE_TIME: float = 0.95
const _BOLT_LENGTH: float = 20.0
const _BOLT_WIDTH: float = 0.7
## No more of a kind are raised once this many enemies are alive.
const _RAISE_LIMIT: int = 420
const _WORLD_MASK: int = 1

var _sim: HordeSim
var _wait: float = 0.0
## Seconds until each lob and each bolt is over.
var _lobs: Array[float] = []
var _bolts: Array[float] = []


func _init(sim: HordeSim) -> void:
	_sim = sim


func step(delta: float) -> void:
	_wait -= delta
	_count_down(_lobs, delta)
	_count_down(_bolts, delta)


## False while enough is in the air already.
func may_start(kind: int) -> bool:
	if _wait > 0.0:
		return false
	match kind:
		EnemyType.Trick.BOLT:
			return _bolts.size() < _MOST_BOLTS
		EnemyType.Trick.RAISE:
			return _sim.get_count() < _RAISE_LIMIT
	return _lobs.size() < _MOST_LOBS


## It raises its arm. A bolt shows its line now.
func prepare(i: int, kind: int, type: EnemyType, player: Vector3) -> void:
	_wait = _GAP
	if kind != EnemyType.Trick.BOLT:
		return
	_bolts.append(type.trick_windup)
	var agents: HordeAgents = _sim.agents
	var place: Vector3 = agents.positions[i]
	var way: Vector3 = (player - place).slide(Vector3.UP).normalized()
	agents.flow_x[i] = way.x
	agents.flow_z[i] = way.z
	agents.locks[i] = 1
	Telegraph.line(Level.of(_sim), place, way, _get_clear_length(place, way), _BOLT_WIDTH, type.trick_windup)


func fire(i: int, kind: int, type: EnemyType, player: Vector3) -> void:
	var place: Vector3 = _sim.agents.positions[i]
	match kind:
		EnemyType.Trick.LOB:
			for n in type.trick_count:
				_lob(place + Vector3.UP * 1.7 * type.body_scale, _spread(player, n), type)
		EnemyType.Trick.RISE:
			for n in type.trick_count:
				_break_ground(_spread(player, n), type)
		EnemyType.Trick.BOLT:
			_shoot(i, place, type)
		EnemyType.Trick.RAISE:
			_raise(place, type)


## The first goes where the player stands, the others around that.
func _spread(player: Vector3, n: int) -> Vector3:
	var place: Vector3 = player
	if n > 0:
		place += Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * randf_range(2.5, 4.5)
	if _sim.nav.is_walkable_at(place):
		place.y = _sim.nav.height_at(place)
	return place


func _lob(from: Vector3, to: Vector3, type: EnemyType) -> void:
	_lobs.append(_LOB_TIME)
	EnemyLob.throw(Level.of(_sim), from, to, _LOB_TIME, type.trick_look)
	_mark(to, _LOB_TIME, type)
	Sfx.play(&"arrow", -14.0)


func _break_ground(place: Vector3, type: EnemyType) -> void:
	_lobs.append(_RISE_TIME)
	_mark(place, _RISE_TIME, type)


func _mark(place: Vector3, seconds: float, type: EnemyType) -> void:
	var level: Node = Level.of(_sim)
	var hazard: HazardCircle = HazardCircle.spawn(level, place, type.trick_radius, seconds, type.trick_damage)
	hazard.on_burst = func(at: Vector3) -> void:
		GroundSpikes.spawn(level, at, type.trick_radius, type.trick_look)
		if type.trick_burns > 0.0:
			HazardPool.spawn(level, at, type.trick_radius, type.trick_burns, type.trick_damage * 0.4)


func _shoot(i: int, place: Vector3, type: EnemyType) -> void:
	var agents: HordeAgents = _sim.agents
	var way: Vector3 = Vector3(agents.flow_x[i], 0.0, agents.flow_z[i])
	var length: float = _get_clear_length(place, way)
	EnemyAttacks.hit_line(_sim, place, way, length, _BOLT_WIDTH * 0.5 + 0.3, type.trick_damage)
	var from: Vector3 = place + Vector3.UP * type.body_scale * 1.1
	ArrowTrail.spawn(Level.of(_sim), from, from + way * length)
	Sfx.play(&"arrow", -8.0)


## The dead climb out of the ground around the one who calls them.
func _raise(place: Vector3, type: EnemyType) -> void:
	for n in type.trick_count:
		var spot: Vector3 = place + Vector3.RIGHT.rotated(Vector3.UP, TAU * n / type.trick_count + randf()) * randf_range(1.6, 3.4)
		if not _sim.is_reachable(spot):
			continue
		spot.y = _sim.nav.height_at(spot)
		GroundSpikes.spawn(Level.of(_sim), spot, 0.7, type.trick_look)
		_sim.spawn(type.raises, spot + Vector3.DOWN * 1.8)
	Sfx.play(&"raise", -8.0)


## How far a bolt flies before it meets a wall.
func _get_clear_length(place: Vector3, way: Vector3) -> float:
	var from: Vector3 = place + Vector3.UP * 1.2
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, from + way * _BOLT_LENGTH, _WORLD_MASK)
	var result: Dictionary = _sim.get_world_3d().direct_space_state.intersect_ray(query)
	if result.is_empty():
		return _BOLT_LENGTH
	return from.distance_to(result["position"])


func _count_down(times: Array[float], delta: float) -> void:
	for n in range(times.size() - 1, -1, -1):
		times[n] -= delta
		if times[n] <= 0.0:
			times.remove_at(n)
