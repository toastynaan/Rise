class_name RuptureRules
extends RefCounted
## Who is Ruptured, and how such a body bursts. Owned by HordeStatus
## (`horde.status.ruptures`). Find it with RuptureRules.find(self).
##
##   rupture(index, seconds, power)     power is the damage of the burst
##   rupture_foe(foe, seconds, power)   the same for a Foe, bosses too
##   is_ruptured(index)
##   burst_hit                          sent for each burst: place, bodies hit
##
## A hit with the status Ruptured does the same as rupture(). The body bursts
## only when it dies, from any cause, and only once. The burst hurts all
## within RADIUS and Ruptures the next body at KEEP of its strength. A chain
## ends after MOST_LINKS jumps.
##
## A boss never bursts. A heavy blow makes it ring like a drum: see KiRules.
##
## KiRules sets the numbers that passives change.

signal burst_hit(place: Vector3, serials: PackedInt32Array)

const TIME: float = 5.0
const RADIUS: float = 2.3
const KEEP: float = 0.6
const MOST_LINKS: int = 6
const _FORCE: float = 6.0
const _PASS_RANGE: float = 3.2
const _MIN_POWER: float = 1.0
## Bursts this close together in one tick count as one, as a share of RADIUS.
const _MERGE_SHARE: float = 0.75
## The most bursts in one tick. The others come in the next.
const _MOST_BURSTS: int = 10
const _CONE_HALF_ANGLE: float = 0.62
const _FLOOR_TIME: float = 1.0
const _FLOOR_AGAIN: float = 3.0

## Follow Through: how far a burst reaches away from a direct blow. 0 is off.
var cone_length: float = 0.0
## Open Ground: whoever survives a burst is knocked down.
var fells_survivors: bool = false
## Asked about each burst before it goes off: func(serial, burst) -> bool.
## true keeps it back. Whoever keeps one gives it to release() later.
var keeper: Callable = Callable()

var _sim: HordeSim
var _status: HordeStatus
## Jumps that each Ruptured body's chain has left, by serial.
var _links: Dictionary = {}
## The tick from which a burst may fell an enemy again, by serial.
var _floor_ticks: Dictionary = {}
var _booked: Array[Burst] = []


class Burst:
	var place: Vector3
	var power: float
	var links: int
	## The way of the blow, or zero for a round burst.
	var way: Vector3 = Vector3.ZERO


static func find(node: Node) -> RuptureRules:
	var horde: HordeSim = HordeSim.find(node)
	return horde.status.ruptures if horde != null and horde.status != null else null


func _init(sim: HordeSim, status: HordeStatus) -> void:
	_sim = sim
	_status = status


func rupture(index: int, seconds: float, power: float, links: int = MOST_LINKS) -> void:
	_status.put(index, Status.Kind.RUPTURED, seconds, power)
	var serial: int = _sim.agents.serials[index]
	_links[serial] = maxi(int(_links.get(serial, 0)), links)


func rupture_foe(foe: Foe, seconds: float, power: float) -> void:
	if not foe.is_alive():
		return
	if foe.get_index() != -1:
		rupture(foe.get_index(), seconds, power)
	else:
		foe.get_boss().status.put(Status.Kind.RUPTURED, seconds, power)


func is_ruptured(index: int) -> bool:
	return _status.has(index, Status.Kind.RUPTURED)


## Called by HordeStatus for a Ruptured enemy that has just died.
func on_death(index: int, death: DeathInfo) -> void:
	var burst: Burst = Burst.new()
	burst.place = _sim.agents.positions[index]
	burst.power = _sim.agents.status_powers[index * Status.COUNT + Status.Kind.RUPTURED]
	burst.links = int(_links.get(_sim.agents.serials[index], MOST_LINKS))
	var way: Vector3 = RiftSpots.flat(death.velocity)
	if keeper.is_valid() and keeper.call(_sim.agents.serials[index], burst):
		return
	if cone_length > 0.0 and not death.is_secondary and way.length_squared() > 0.01:
		burst.way = way.normalized()
	elif _merge(burst):
		return
	_booked.append(burst)


## Lets a burst that was kept back go off at `place`.
func release(burst: Burst, place: Vector3) -> void:
	burst.place = place
	if not _merge(burst):
		_booked.append(burst)


## Called once per tick by HordeStatus. A burst can kill a body that bursts
## in turn. That one waits for the next tick.
func step() -> void:
	if Engine.get_physics_frames() % 60 == 0:
		_forget_old()
	if _booked.is_empty():
		return
	var due: Array[Burst] = _booked.slice(0, _MOST_BURSTS)
	_booked = _booked.slice(_MOST_BURSTS)
	for burst in due:
		_run(burst)


func _merge(burst: Burst) -> bool:
	for other in _booked:
		if other.way == Vector3.ZERO and other.place.distance_to(burst.place) < RADIUS * _MERGE_SHARE:
			other.power = maxf(other.power, burst.power)
			other.links = maxi(other.links, burst.links)
			return true
	return false


func _run(burst: Burst) -> void:
	var hit: HitInfo = HitInfo.new()
	hit.damage = burst.power
	hit.force = _FORCE
	hit.lift = 0.5
	hit.school = Schools.School.KI
	hit.is_secondary = true
	hit.source = &"rupture"
	# First, so that a body the burst kills can go off in turn.
	_pass_on(burst)
	var serials: PackedInt32Array = PackedInt32Array()
	for foe in _find_struck(burst):
		var away: Vector3 = burst.way
		if away == Vector3.ZERO:
			away = RiftSpots.flat(foe.get_position() - burst.place).normalized()
		foe.strike(hit, away)
		serials.append(foe.get_key())
		if fells_survivors and foe.get_index() != -1:
			_fell(foe.get_index())
	KiFx.burst(_sim, burst.place, RADIUS, burst.way, cone_length)
	burst_hit.emit(burst.place, serials)


func _find_struck(burst: Burst) -> Array[Foe]:
	if burst.way == Vector3.ZERO:
		return LightningTargets.around(_sim, burst.place, RADIUS)
	var struck: Array[Foe] = []
	for foe in LightningTargets.around(_sim, burst.place, cone_length):
		var offset: Vector3 = RiftSpots.flat(foe.get_position() - burst.place)
		if offset.length() < 0.8 or offset.normalized().dot(burst.way) > cos(_CONE_HALF_ANGLE):
			struck.append(foe)
	return struck


func _pass_on(burst: Burst) -> void:
	var power: float = burst.power * KEEP
	if burst.links <= 0 or power < _MIN_POWER:
		return
	for n in _status.rules.rupture_targets:
		var next: int = _find_next(burst.place + burst.way)
		if next != -1:
			rupture(next, TIME, power, burst.links - 1)


## The living enemy nearest to `place` that is not Ruptured yet.
func _find_next(place: Vector3) -> int:
	var best: int = -1
	var best_distance: float = INF
	for index in _sim.query_circle(place, _PASS_RANGE):
		var distance: float = place.distance_squared_to(_sim.agents.positions[index])
		if distance < best_distance and _sim.agents.healths[index] > 0.0 and not is_ruptured(index):
			best_distance = distance
			best = index
	return best


func _fell(index: int) -> void:
	var serial: int = _sim.agents.serials[index]
	if Engine.get_physics_frames() < int(_floor_ticks.get(serial, 0)):
		return
	if KiFloor.knock_down(_sim, index, _FLOOR_TIME):
		_floor_ticks[serial] = Engine.get_physics_frames() + roundi((_FLOOR_TIME + _FLOOR_AGAIN) * Engine.physics_ticks_per_second)


func _forget_old() -> void:
	for serial: int in _links.keys():
		var index: int = _sim.agents.find(serial)
		if index == -1 or not is_ruptured(index):
			_links.erase(serial)
	for serial: int in _floor_ticks.keys():
		if Engine.get_physics_frames() > int(_floor_ticks[serial]):
			_floor_ticks.erase(serial)
