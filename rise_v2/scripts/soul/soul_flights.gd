class_name SoulFlights
extends Node3D
## Souls in the air, all in one batch.
##
##   SoulFlights.of(self).bring(place)          a soul flies to the player.
##                                              Only a picture: Souls has
##                                              counted it already
##   SoulFlights.of(self).loose(place, hit)     a loosed soul: it flies at one
##                                              enemy near, hits it, Marks it
##                                              and is gone. Ten at most.
##                                              False if there was no room
##
## With Restless Souls (`is_restless`, set by SoulRules) those on their way to
## the player are slow, go straight through the crowd and Mark who they pass.
##
## Give loosed souls the hit SoulRules.make_loosed(player) unless they need a
## stronger one. Kills with that source give no Souls.

const MOST_LOOSE: int = 10
const _GROUP: String = "soul_flights"
const _MOST_HOME: int = 40
const _TRAIL: int = 4
const _HEIGHT: float = 1.2
const _HOME_SPEED: float = 15.0
const _HOME_GAIN: float = 26.0
const _RESTLESS_SPEED: float = 5.5
const _MARK_REACH: float = 0.95
const _MARK_EVERY: int = 4
const _LOOSE_SPEED: float = 15.0
const _LOOSE_REACH: float = 16.0
const _LOOSE_TIME: float = 3.0
const _TURN: float = 7.0
const _HIT_REACH: float = 0.9


class Flight:
	var place: Vector3
	var before: Vector3
	var velocity: Vector3
	var age: float = 0.0
	var is_slow: bool = false
	## Only for loosed souls.
	var hit: HitInfo
	var foe: Foe
	var past: PackedVector3Array = PackedVector3Array()


var is_restless: bool = false

var _home: Array[Flight] = []
var _loose: Array[Flight] = []
var _batch: MultiMesh
var _player: PlayerController


static func of(source: Node) -> SoulFlights:
	var flights: SoulFlights = source.get_tree().get_first_node_in_group(_GROUP) as SoulFlights
	if flights == null:
		flights = SoulFlights.new()
		Level.of(source).add_child(flights)
	return flights


func bring(place: Vector3) -> void:
	if _home.size() < _MOST_HOME:
		var flight: Flight = _start(place, Vector3(randf_range(-2.0, 2.0), 5.0, randf_range(-2.0, 2.0)))
		flight.is_slow = is_restless
		_home.append(flight)


func loose(place: Vector3, hit: HitInfo) -> bool:
	if _loose.size() >= MOST_LOOSE:
		return false
	var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
	var flight: Flight = _start(place, way * 8.0 + Vector3.UP * 5.0)
	flight.hit = hit
	_loose.append(flight)
	return true


func count_loose() -> int:
	return _loose.size()


func count_home() -> int:
	return _home.size()


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_player = PlayerController.find(self)
	_batch = PooledBatch.add_to(self, SoulLook.wisp(), SoulLook.wisp_material(), (_MOST_HOME + MOST_LOOSE) * _TRAIL, false)


func _start(place: Vector3, velocity: Vector3) -> Flight:
	var flight: Flight = Flight.new()
	flight.place = place + Vector3.UP * _HEIGHT
	flight.before = flight.place
	flight.velocity = velocity
	return flight


func _physics_process(delta: float) -> void:
	if _player == null or (_home.is_empty() and _loose.is_empty()):
		return
	var marks: MarkRules = MarkRules.find(self)
	var goal: Vector3 = _player.global_position + Vector3.UP * _HEIGHT
	for n in range(_home.size() - 1, -1, -1):
		var flight: Flight = _home[n]
		var speed: float = _HOME_SPEED + _HOME_GAIN * flight.age
		if flight.is_slow:
			speed = _RESTLESS_SPEED + maxf(flight.age - 3.0, 0.0) * 3.0
		_steer(flight, goal, speed, delta)
		if flight.is_slow and marks != null and (n + Engine.get_physics_frames()) % _MARK_EVERY == 0:
			_mark_passed(flight.place, marks)
		if flight.place.distance_squared_to(goal) < 0.4 or flight.age > 9.0:
			_home.remove_at(n)
	for n in range(_loose.size() - 1, -1, -1):
		if _hunt(_loose[n], delta):
			_loose.remove_at(n)


func _mark_passed(place: Vector3, marks: MarkRules) -> void:
	for index in HordeSim.find(self).query_circle(place, _MARK_REACH):
		marks.mark(index)
	for enemy in Hits.get_big_enemies(self):
		if enemy.get_flat_distance_to(place) <= _MARK_REACH + enemy.radius:
			marks.mark_boss(enemy)


## Returns true when it is done.
func _hunt(flight: Flight, delta: float) -> bool:
	if flight.foe == null or not flight.foe.is_alive():
		flight.foe = _find_target(flight.place)
	if flight.foe == null:
		# Nobody near. It circles the player and goes out.
		var around: Vector3 = Vector3(cos(flight.age * 3.0), 0.0, sin(flight.age * 3.0)) * 2.0
		_steer(flight, _player.global_position + Vector3.UP * 2.0 + around, 8.0, delta)
		return flight.age > _LOOSE_TIME
	var goal: Vector3 = flight.foe.get_position() + Vector3.UP
	_steer(flight, goal, _LOOSE_SPEED + flight.age * 8.0, delta)
	if flight.place.distance_to(goal) > _HIT_REACH + _get_width(flight.foe):
		return flight.age > _LOOSE_TIME * 2.0
	flight.foe.strike(flight.hit, RiftSpots.flat(flight.velocity).normalized())
	SoulFx.ring(self, flight.foe.get_position(), 1.0)
	return true


## Prefers those who are not Marked yet, and spreads over the crowd.
func _find_target(place: Vector3) -> Foe:
	var taken: Dictionary = {}
	for flight in _loose:
		if flight.foe != null:
			taken[flight.foe.get_key()] = true
	var marks: MarkRules = MarkRules.find(self)
	if marks != null:
		var horde: HordeSim = HordeSim.find(self)
		var best: int = -1
		var best_distance: float = INF
		for index in horde.query_circle(place, _LOOSE_REACH):
			var distance: float = place.distance_squared_to(horde.agents.positions[index])
			if distance < best_distance and not marks.is_marked(index) and not taken.has(horde.agents.serials[index]):
				best_distance = distance
				best = index
		if best != -1:
			return Foe.from_swarm(horde, best)
	var other: Foe = LightningTargets.nearest(self, place, _LOOSE_REACH, taken)
	return other if other != null else LightningTargets.nearest(self, place, _LOOSE_REACH)


func _get_width(foe: Foe) -> float:
	return foe.get_boss().radius if foe.get_boss() != null else 0.0


func _steer(flight: Flight, goal: Vector3, speed: float, delta: float) -> void:
	flight.age += delta
	var wanted: Vector3 = (goal - flight.place).normalized() * speed
	flight.velocity = flight.velocity.lerp(wanted, minf(_TURN * (1.0 + flight.age * 2.0) * delta, 1.0))
	flight.before = flight.place
	flight.place += flight.velocity * delta
	if Engine.get_physics_frames() % 2 == 0:
		flight.past.insert(0, flight.place)
		if flight.past.size() >= _TRAIL:
			flight.past.resize(_TRAIL - 1)


func _process(_delta: float) -> void:
	var fraction: float = Engine.get_physics_interpolation_fraction()
	var shown: int = 0
	for flight in _home:
		shown = _show(flight, shown, fraction, 0.62)
	for flight in _loose:
		shown = _show(flight, shown, fraction, 0.95)
	_batch.visible_instance_count = shown


func _show(flight: Flight, slot: int, fraction: float, size: float) -> int:
	var place: Vector3 = flight.before.lerp(flight.place, fraction)
	var seed_value: float = fmod(absf(flight.get_instance_id() * 0.0137), 1.0)
	_put(slot, place, flight.velocity, size, 1.0, seed_value)
	slot += 1
	for n in flight.past.size():
		var share: float = 1.0 - float(n + 1) / _TRAIL
		_put(slot, flight.past[n], flight.velocity, size * share, share * 0.4, seed_value)
		slot += 1
	return slot


func _put(slot: int, place: Vector3, way: Vector3, size: float, strength: float, seed_value: float) -> void:
	_batch.set_instance_transform(slot, SoulLook.aim(place, way, Vector3.ONE * size))
	_batch.set_instance_color(slot, SoulLook.TINT)
	_batch.set_instance_custom_data(slot, Color(seed_value, strength, 0.0, 0.0))
