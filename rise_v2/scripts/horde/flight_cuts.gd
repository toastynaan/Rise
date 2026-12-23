class_name FlightCuts
extends RefCounted
## Sword Dominion: a thrown body slices what it flies through and what it
## lands on, at most six enemies in all. Whoever it slices is not thrown.
##
## Owned by ForceThrows (`horde.bodies.force.flight`), which reports every
## throw with start() while `rules.slices` is on. HordeBodies asks may_cut()
## before a landing cuts a neighbour. Bodies thrown as a group are not
## reported. They make one cut together where they land.

## The most bodies that cut on their way at once. Any more only cut where
## they land.
const MAX_BODIES: int = 12
const MAX_CUTS: int = 6
## Half the width of the path a body cuts, in meters.
const REACH: float = 0.85
## The same for a body that is thrown flat and spinning.
const FLAT_REACH: float = 1.5
const _HEAVY_REACH: float = 0.4
const _FLAT_TURN: float = 16.0
## A cut on the way deals this share of the damage of the landing.
const _DAMAGE_SHARE: float = 0.75
const _CUT_FORCE: float = 2.5


class Flight:
	## 0 for a body that only cuts where it lands.
	var reach: float = 0.0
	var is_flat: bool = false
	## Who it has cut: serials, and instance ids of bosses made negative.
	var cut: Array[int] = []


## Bodies this ability throws go flat and spinning (Spinning Throw).
var flat_source: StringName = &""
## Cuts made on the way since the level loaded.
var cut_count: int = 0

var _sim: HordeSim
var _flights: Dictionary = {}


func _init(sim: HordeSim) -> void:
	_sim = sim


## A single body has just been thrown.
func start(index: int, source: StringName) -> void:
	var flight: Flight = Flight.new()
	if _count_cutting() < MAX_BODIES:
		flight.reach = REACH
		flight.is_flat = source != &"" and source == flat_source
		if flight.is_flat:
			flight.reach = FLAT_REACH
		if _sim.is_agent_heavy(index):
			flight.reach += _HEAVY_REACH
	_flights[_sim.agents.serials[index]] = flight


## True while the body cuts what it passes.
func is_cutting(serial: int) -> bool:
	return _flights.has(serial) and (_flights[serial] as Flight).reach > 0.0


## Asked before a landing body cuts `other`, by its key. Counts the cut.
func may_cut(index: int, other: int) -> bool:
	var serial: int = _sim.agents.serials[index]
	if not _flights.has(serial):
		_flights[serial] = Flight.new()
	return _claim(_flights[serial], other)


## Called once per tick by ForceThrows, before the bodies move.
func step(delta: float) -> void:
	var agents: HordeAgents = _sim.agents
	for serial: int in _flights.keys():
		var index: int = agents.find(serial)
		if index == -1 or agents.body_flags[index] & HordeBodies.Flag.FLYING == 0:
			_flights.erase(serial)
			continue
		var flight: Flight = _flights[serial]
		if flight.reach <= 0.0:
			continue
		if flight.is_flat:
			agents.spins[index] = 0.0
			agents.tilts[index] = PI * 0.5
			agents.yaws[index] = wrapf(agents.yaws[index] - _FLAT_TURN * delta, -PI, PI)
		_cut_path(index, serial, flight)


func _cut_path(index: int, serial: int, flight: Flight) -> void:
	var agents: HordeAgents = _sim.agents
	var place: Vector3 = agents.positions[index]
	var before: Vector3 = agents.previous_positions[index]
	var velocity: Vector3 = Vector3(agents.knock_x[index], 0.0, agents.knock_z[index])
	var direction: Vector3 = velocity.normalized()
	FlightBlades.follow(_sim, serial, place + Vector3.UP, velocity, flight.reach, flight.is_flat)
	if flight.cut.size() >= MAX_CUTS:
		return
	var hit: HitInfo = HitInfo.new()
	hit.kind = HitInfo.Kind.CUT
	hit.damage = agents.impact_damages[index] * _DAMAGE_SHARE
	hit.force = _CUT_FORCE
	hit.lift = 0.2
	hit.cut_height = SliceRules.random_cut_height()
	hit.is_secondary = true
	hit.source = agents.impact_sources[index]
	var reach: float = flight.reach + before.distance_to(place) * 0.5
	for other in _sim.query_circle((before + place) * 0.5, reach):
		if other == index or agents.body_flags[other] & HordeBodies.Flag.FLYING:
			continue
		if Hits.distance_to_line(agents.positions[other], before, place) > flight.reach:
			continue
		if _claim(flight, agents.serials[other]):
			FlightBlades.slash(_sim, agents.positions[other], direction)
			_sim.damage_agent(other, hit, direction)
			cut_count += 1
	for enemy in Hits.get_big_enemies(_sim):
		if Hits.distance_to_line(enemy.global_position, before, place) <= flight.reach + enemy.radius and _claim(flight, -enemy.get_instance_id()):
			enemy.take_hit(hit, direction)
			cut_count += 1


func _claim(flight: Flight, key: int) -> bool:
	if flight.cut.size() >= MAX_CUTS or key in flight.cut:
		return false
	flight.cut.append(key)
	return true


func _count_cutting() -> int:
	var count: int = 0
	for flight: Flight in _flights.values():
		if flight.reach > 0.0:
			count += 1
	return count
