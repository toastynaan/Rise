class_name SummonThrows
extends RefCounted
## Throws the player's own summons. The rule of the Grave Tide Fusion.
##
## Owned by ArmySim (`army.throws`). ForceThrows does the same for enemies.
##
##   throw_over()   sends the nearest summons over a group. They burst on
##                  its far side
##   throw_to()     throws one summon at a point
##   seize()        takes a summon off its feet, then
##   carry()        moves it through the air, called every tick. It drops
##                  when the calls stop
##   join()         sends the summons beside a group of thrown enemies
##                  along with them
##
## A thrown summon is never lost. Where it lands it bursts and climbs out
## of the floor at once, for free, or it lands on its feet. Then it fights
## there for some seconds before it walks back to the player.
##
## At most six are in the air at once, and each can be thrown once every
## four seconds. A Colossus is not thrown. The class skill, Hurl the Host,
## passes `is_host` and keeps none of these limits.

enum Landing {
	## Falls apart, hurts what it lands on, and climbs out right there.
	BURST,
	## Stands at once and catches the enemies beside it.
	ON_FEET,
}

const MAX_IN_AIR: int = 6
## A thrown skeleton hits this much harder than a thrown enemy.
const BURST_SCALE: float = 1.5
## Seconds until the same summon can be thrown again.
const _REST: float = 4.0
const _SPEED: float = 18.0
const _MIN_FLIGHT: float = 0.4
const _MAX_FLIGHT: float = 0.8
## Seconds it fights where it landed before it walks home.
const STAY_TIME: float = 5.0
## Seconds one that lands on its feet reaches for enemies. See ArmyGrapple.
const _REACH_TIME: float = 1.4
## Seconds a carried summon hangs without a call to carry().
const _GRIP_TIME: float = 0.2
## How far beyond the middle of a group they land, and how far apart.
const _BEYOND: float = 1.9
const _GAP: float = 1.6
const _JOIN_DAMAGE: float = 16.0
const _JOIN_FORCE: float = 10.0
const _JOIN_RADIUS: float = 2.2


## One summon on its way.
class Flight:
	var summon: Summon
	var from: Vector3
	var to: Vector3
	var time: float
	var age: float = 0.0
	var spin: float
	var turn: Basis
	var landing: Landing
	## What it does to those it lands on. Null for nothing.
	var hit: HitInfo
	var radius: float


var _army: ArmySim
var _flights: Array[Flight] = []
## Seconds until each carried summon drops.
var _carried: Dictionary = {}


func _init(army: ArmySim) -> void:
	_army = army


## Sends the summons inside a circle to `target` along with the enemies
## that Force throws from there. Does nothing without the Fusion.
static func join(source: Node, center: Vector3, reach: float, target: Vector3, time: float) -> void:
	var army: ArmySim = ArmySim.find(source)
	if army == null or not army.has_trait(&"grave_tide"):
		return
	var hit: HitInfo = army.player.offense.make_hit(HitInfo.Kind.BLUNT, _JOIN_DAMAGE, _JOIN_FORCE, Schools.School.FORCE)
	hit.source = &"grave_tide"
	army.throws.throw_over(center, reach, MAX_IN_AIR, target, hit, _JOIN_RADIUS, time)


func count_in_air() -> int:
	return _flights.size() + _carried.size()


## The summons near `origin` that can be thrown now, the closest first.
## Warriors come before all others.
func pick(origin: Vector3, reach: float, count: int) -> Array[Summon]:
	var found: Array[Summon] = []
	for summon in _army.summons:
		if can_throw(summon) and summon.position.distance_to(origin) <= reach:
			found.append(summon)
	found.sort_custom(func(a: Summon, b: Summon) -> bool:
		if (a.unit == ArmySim.Unit.WARRIOR) != (b.unit == ArmySim.Unit.WARRIOR):
			return a.unit == ArmySim.Unit.WARRIOR
		return origin.distance_squared_to(a.position) < origin.distance_squared_to(b.position))
	return found.slice(0, mini(count, MAX_IN_AIR - count_in_air()))


func can_throw(summon: Summon) -> bool:
	if not summon.is_up() or summon.is_led or summon.throw_wait > 0.0 or count_in_air() >= MAX_IN_AIR:
		return false
	return summon.unit == ArmySim.Unit.WARRIOR or summon.unit == ArmySim.Unit.ARCHER


## Throws up to `count` summons near `from` over the group at `target`.
## They land in a row on its far side. Returns the ones that flew.
func throw_over(from: Vector3, reach: float, count: int, target: Vector3, hit: HitInfo, radius: float, time: float = 0.0) -> Array[Summon]:
	var chosen: Array[Summon] = pick(from, reach, count)
	var away: Vector3 = target - _army.player.global_position
	away.y = 0.0
	away = away.normalized() if away.length_squared() > 0.01 else Vector3.FORWARD
	var side: Vector3 = away.cross(Vector3.UP)
	for n in chosen.size():
		var place: Vector3 = target + away * _BEYOND + side * (n - (chosen.size() - 1) * 0.5) * _GAP
		throw_to(chosen[n], place, hit, radius, Landing.BURST, time)
	return chosen


## Throws one summon at `target`. It stops short of a wall. Returns how
## long it flies, or 0 if it cannot be thrown now.
func throw_to(summon: Summon, target: Vector3, hit: HitInfo, radius: float, landing: Landing, time: float = 0.0, is_host: bool = false) -> float:
	if not _carried.has(summon) and not seize(summon, is_host):
		return 0.0
	_carried.erase(summon)
	var flight: Flight = Flight.new()
	flight.summon = summon
	flight.from = summon.position
	flight.to = _find_floor(summon.position, target)
	var way: Vector3 = flight.to - flight.from
	way.y = 0.0
	flight.time = time
	if time <= 0.0:
		flight.time = clampf(way.length() / _SPEED, _MIN_FLIGHT, _MAX_FLIGHT)
	flight.spin = randf_range(8.0, 13.0)
	flight.turn = summon.tumble
	flight.landing = landing
	if landing == Landing.ON_FEET:
		flight.spin = 0.0
		flight.turn = Basis.IDENTITY
	flight.hit = hit
	flight.radius = radius
	summon.face(way)
	_flights.append(flight)
	return flight.time


## Takes a summon off its feet. Nothing can hurt it until it lands.
## Returns false if it cannot be thrown now.
func seize(summon: Summon, is_host: bool = false) -> bool:
	if is_host:
		if not summon.is_alive() or summon.is_led or summon.state == Summon.State.HIDDEN:
			return false
	elif not can_throw(summon):
		return false
	summon.set_state(Summon.State.THROWN)
	summon.tumble = Basis.IDENTITY
	summon.march_to = Vector3.INF
	summon.arms = 0.0
	summon.throw_wait = _REST
	_carried[summon] = _GRIP_TIME
	return true


## Moves a seized summon. `turn` is how its whole body is turned.
func carry(summon: Summon, place: Vector3, turn: Basis) -> void:
	if _carried.has(summon):
		_carried[summon] = _GRIP_TIME
		summon.position = place
		summon.tumble = turn


## Called once a tick by ArmySim.
func step(delta: float) -> void:
	for summon in _army.summons:
		summon.throw_wait = maxf(summon.throw_wait - delta, 0.0)
		summon.stay_left = maxf(summon.stay_left - delta, 0.0)
		summon.reach_left = maxf(summon.reach_left - delta, 0.0)
	for summon: Summon in _carried.keys():
		_carried[summon] -= delta
		if summon not in _army.summons:
			_carried.erase(summon)
		elif _carried[summon] <= 0.0:
			throw_to(summon, summon.position, null, 0.0, Landing.ON_FEET, 0.3)
	for n in range(_flights.size() - 1, -1, -1):
		var flight: Flight = _flights[n]
		if flight.summon not in _army.summons:
			_flights.remove_at(n)
			continue
		flight.age += delta
		_fly(flight)
		if flight.age >= flight.time:
			_flights.remove_at(n)
			_land(flight)


## Follows the same arc as a thrown enemy.
func _fly(flight: Flight) -> void:
	var share: float = minf(flight.age / flight.time, 1.0)
	var height: float = GibSim.GRAVITY * flight.time * flight.time * 0.125
	var place: Vector3 = flight.from.lerp(flight.to, share)
	place.y += 4.0 * height * share * (1.0 - share)
	flight.summon.position = place
	flight.summon.tumble = Basis(Vector3.RIGHT, -flight.spin * flight.age) * flight.turn


func _land(flight: Flight) -> void:
	var summon: Summon = flight.summon
	summon.tumble = Basis.IDENTITY
	summon.stay_left = STAY_TIME
	if flight.hit != null:
		_army.player.impacts.schedule(flight.to, 0.0, flight.hit, flight.radius)
	if flight.landing == Landing.ON_FEET:
		summon.position = flight.to
		summon.goal = flight.to
		summon.reach_left = _REACH_TIME
		summon.set_state(Summon.State.STANDING)
		_army.bones.dirt(flight.to, 5, 3.5, 0.5)
		return
	_army.bones.burst(flight.to, int(9.0 * summon.size), Vector3.UP * 5.0, summon.size)
	_army.sprouts.hands(flight.to, 0.5 * summon.size, 3, 0.25, 0.8)
	summon.rise(flight.to)


## The floor at `target`, or the last open floor on the way there.
func _find_floor(from: Vector3, target: Vector3) -> Vector3:
	var nav: NavGrid = _army.horde.nav
	var place: Vector3 = target
	for share: float in [1.0, 0.85, 0.7, 0.55, 0.4, 0.25, 0.1]:
		place = Vector3(lerpf(from.x, target.x, share), 0.0, lerpf(from.z, target.z, share))
		if nav.is_walkable_at(place) and nav.has_clear_line(Vector3(from.x, 0.0, from.z), place):
			break
		place = Vector3(from.x, 0.0, from.z)
	place.y = nav.height_at(place)
	return place
