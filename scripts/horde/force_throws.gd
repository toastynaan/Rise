class_name ForceThrows
extends RefCounted
## Every throw the Force school makes, and the passives that change one.
##
##   throw()      sends an enemy flying at a speed. Hits with `throws` set
##                come here by themselves
##   hurl()       picks it up and throws it at a point
##   lob()        sends it along an arc that ends on a point
##   lob_group()  the same for many bodies, which land as one hit
##   plow()       a flying body mows down what stands in its way
##
## The rules handled here, with their numbers in ThrowRules:
##   Suspension   a body with another school's state hangs first
##   Third Hand   every fourth body is caught and thrown at another group
##   Backstop     a body driven into a wall is pinned there
##   Pile-Up      enemies trip over the ones that are down
##   Sword Dominion  bodies slice what they fly through. See FlightCuts
##
## Owned by HordeBodies (`horde.bodies.force`), which moves the bodies and
## settles their landings.

## How a thrown body was thrown. One bit each in HordeAgents.throw_marks.
enum Mark {
	## Held by an ability this tick. Nothing else can throw it.
	CARRIED = 1,
	## Lands as if it were armored.
	LOADED = 2,
	## Knocks down what it lands on.
	KNOCKS_DOWN = 4,
	## Waits in the air for its throw.
	WAITING = 8,
}

const _FLIGHT_SPEED: float = 18.0
const _MIN_FLIGHT: float = 0.4
const _MAX_FLIGHT: float = 0.75
const _MAX_PLOWS: int = 12
const _PLOW_REACH: float = 1.0
const _PLOW_TIME: float = 0.6
const _MAX_WAITING: int = 40
const _SUSPEND_HEIGHT: float = 2.0
const _MAX_CATCHES: int = 12
const _CATCH_HEIGHT: float = 1.6
const _CATCH_TIME: float = 0.3
const _MAX_PINS: int = 20
const _TRIP_REACH: float = 0.85
## Pile-Up looks at the fallen once every this many ticks, and at no more
## than this many of them.
const _TRIP_TICKS: int = 4
const _MAX_TRIP_CHECKS: int = 40
const _SPENT: int = 99
const _GROUP_SAMPLES: int = 10
const _GROUP_RADIUS: float = 3.0


## A body that hangs and is about to be thrown.
class Waiting:
	var id: int
	var time_left: float
	var velocity: Vector3
	## Where to throw it. Not finite when `velocity` says it all.
	var target: Vector3 = Vector3.INF
	var impact: float
	var radius: float
	var source: StringName


## A flying body that hits what is in its way.
class Plow:
	var id: int
	var position: Vector3
	var velocity: Vector3
	var time_left: float = _PLOW_TIME
	var hits_left: int
	var damage: float
	var source: StringName


var rules: ThrowRules = ThrowRules.new()
## Sword Dominion: what thrown bodies cut on their way.
var flight: FlightCuts
## Kinetic Inferno: throws take burning floor along. Null without it.
var fire: KineticInfernoRule
## Glacial Cataclysm: Frozen enemies slide and do not fly. Null without it.
var slides: IceSlides
## Terminal Velocity: bodies fall on through the floor. Null without it.
var falls: TerminalVelocityRule
## Out of Body: the soul of a Marked enemy flies, not the body. Null without
## it.
var souls: OutOfBodyRule
## Rebound: struck bodies fly to and fro. Null without it.
var rally: ReboundRule
## Bodies Force has thrown since the level loaded.
var thrown_count: int = 0

var _sim: HordeSim
var _bodies: HordeBodies
var _waiting: Array[Waiting] = []
var _plows: Array[Plow] = []
## Serials of bodies in flight that will be caught.
var _to_catch: Array[int] = []
## Seconds left for each pinned body, by serial.
var _pins: Dictionary = {}
var _tick: int = 0


func _init(sim: HordeSim, bodies: HordeBodies) -> void:
	_sim = sim
	_bodies = bodies
	flight = FlightCuts.new(sim)


## Throws an enemy. A heavy one is only pushed. `impact` is the damage of
## its landing.
func throw(index: int, velocity: Vector3, impact: float, source: StringName) -> void:
	var agents: HordeAgents = _sim.agents
	if agents.healths[index] <= 0.0 or agents.throw_marks[index] & (Mark.CARRIED | Mark.WAITING):
		return
	if souls != null and souls.take(index, velocity):
		return
	if _sim.is_agent_heavy(index):
		_bodies.throw(index, velocity, impact, source)
		return
	if slides != null and slides.take(index, velocity, source):
		return
	if _suspend(index, velocity, Vector3.INF, impact, rules.splash_radius, source):
		return
	_toss(index, velocity, impact, rules.splash_radius, source)


## Picks an enemy up and throws it so that it lands on `target`.
func hurl(index: int, target: Vector3, impact: float, radius: float, source: StringName) -> void:
	if souls != null and souls.take(index, target - _sim.agents.positions[index]):
		return
	if slides != null and slides.take(index, (target - _sim.agents.positions[index]) * 2.0, source):
		return
	if not _suspend(index, Vector3.ZERO, target, impact, radius, source):
		lob(index, target, impact, radius, source)


## Throws an enemy along an arc that ends at `target` after `time`
## seconds, or after a time that suits the distance. Heavy ones too: only
## call it for a body that may be lifted. Returns the flight time.
func lob(index: int, target: Vector3, impact: float, radius: float, source: StringName, time: float = 0.0) -> float:
	var agents: HordeAgents = _sim.agents
	var gap: Vector3 = target - agents.positions[index]
	if time <= 0.0:
		time = clampf(Vector2(gap.x, gap.z).length() / _FLIGHT_SPEED, _MIN_FLIGHT, _MAX_FLIGHT)
	# The arc is exact, so an enemy that lies down gets no extra speed.
	agents.body_flags[index] &= ~HordeBodies.Flag.DOWN
	_toss(index, gap / time, impact, radius, source)
	agents.fall_speeds[index] = gap.y / time + GibSim.GRAVITY * time * 0.5
	return time


## Throws many bodies at one place. Each is hurt by its own landing. What
## they land on is hurt once, by a hit the caller books for `time` seconds
## later.
func lob_group(ids: Array[int], target: Vector3, spread: float, impact: float, source: StringName, time: float) -> int:
	var count: int = 0
	for id in ids:
		var index: int = _sim.agents.find(id)
		if index == -1:
			continue
		var offset: Vector2 = Vector2.from_angle(randf() * TAU) * sqrt(randf()) * spread
		lob(index, target + Vector3(offset.x, 0.0, offset.y), impact, 0.0, source, time)
		count += 1
	return count


## Lets a body thrown at `velocity` knock down up to `count` enemies in its
## way. It works for a body that has just died as well.
func plow(index: int, velocity: Vector3, count: int, damage: float, source: StringName) -> void:
	if _plows.size() >= _MAX_PLOWS or count <= 0:
		return
	var entry: Plow = Plow.new()
	entry.id = _sim.agents.serials[index]
	entry.position = _sim.agents.positions[index]
	entry.velocity = velocity
	entry.hits_left = count
	entry.damage = damage
	entry.source = source
	_plows.append(entry)


## True if the enemy carries something another school did to it: a status,
## or a limb lost to a blade.
func carries_state(index: int) -> bool:
	var agents: HordeAgents = _sim.agents
	return agents.status_flags[index] != 0 or agents.body_flags[index] & (HordeBodies.Flag.MAIMED | HordeBodies.Flag.FELLED) != 0


## Serials of the light enemies in a circle that nothing holds, nearest first.
func pick_light(center: Vector3, radius: float, count: int) -> Array[int]:
	var agents: HordeAgents = _sim.agents
	var found: Array[int] = []
	for index in _sim.query_circle(center, radius):
		if not _sim.is_agent_heavy(index) and agents.throw_marks[index] & Mark.CARRIED == 0:
			found.append(index)
	found.sort_custom(func(a: int, b: int) -> bool:
		return center.distance_squared_to(agents.positions[a]) < center.distance_squared_to(agents.positions[b]))
	var ids: Array[int] = []
	for index in found.slice(0, count):
		ids.append(agents.serials[index])
	return ids


## The thickest group between `nearest` and `furthest` meters from `from`,
## or Vector3.INF.
func find_group(from: Vector3, nearest: float, furthest: float) -> Vector3:
	var around: PackedInt32Array = _sim.query_circle(from, furthest)
	var best: Vector3 = Vector3.INF
	var best_count: int = 0
	for n in mini(_GROUP_SAMPLES, around.size()):
		var place: Vector3 = _sim.agents.positions[around[randi() % around.size()]]
		if Vector2(place.x - from.x, place.z - from.z).length() < nearest:
			continue
		var count: int = _sim.query_circle(place, _GROUP_RADIUS).size()
		if count > best_count:
			best_count = count
			best = place
	if best.is_finite():
		best.y = _sim.nav.height_at(best)
	return best


## Called by HordeBodies when a flying or pushed body meets a wall.
func meet_wall(index: int) -> void:
	var agents: HordeAgents = _sim.agents
	if rules.pin_time <= 0.0 or agents.healths[index] <= 0.0 or _pins.size() >= _MAX_PINS:
		return
	if agents.throw_marks[index] & Mark.WAITING:
		return
	if _sim.is_agent_heavy(index):
		if not _bodies.hold(index, rules.pin_time):
			return
	else:
		var height: float = agents.positions[index].y - _sim.nav.height_at(agents.positions[index])
		_bodies.hang(index, clampf(height, 0.5, 2.2), rules.pin_time)
		agents.spins[index] = 0.0
		agents.tilts[index] = 0.0
	_pins[agents.serials[index]] = rules.pin_time


func is_pinned(serial: int) -> bool:
	return _pins.has(serial)


func get_pin_count() -> int:
	return _pins.size()


## Runs everything that is still in the air. Called once per tick, before
## the bodies move.
func step(delta: float) -> void:
	_tick += 1
	_step_waiting(delta)
	_step_catches()
	flight.step(delta)
	_step_plows(delta)
	for id: int in _pins.keys():
		_pins[id] -= delta
		if _pins[id] <= 0.0 or _sim.agents.find(id) == -1:
			_pins.erase(id)
	if rules.trip_count > 0 and _tick % _TRIP_TICKS == 0:
		_trip()


## The throw itself, with the marks of the player's passives.
func _toss(index: int, velocity: Vector3, impact: float, radius: float, source: StringName) -> void:
	var agents: HordeAgents = _sim.agents
	_bodies.toss(index, velocity, impact, source)
	agents.impact_radii[index] = radius
	if radius > 0.0:
		agents.impact_radii[index] = maxf(radius, rules.splash_radius)
	if rules.knocks_down and radius > 0.0:
		agents.throw_marks[index] |= Mark.KNOCKS_DOWN
	if rules.loads_bodies and carries_state(index):
		agents.throw_marks[index] |= Mark.LOADED
	thrown_count += 1
	if rules.slices and radius > 0.0:
		flight.start(index, source)
	if fire != null:
		fire.note_throw(index)
	if falls != null:
		falls.note_throw(index)
	if rules.catch_every > 0 and thrown_count % rules.catch_every == 0 and _to_catch.size() < _MAX_CATCHES:
		_to_catch.append(agents.serials[index])


## Suspension. Returns true if the body now hangs and is thrown later.
func _suspend(index: int, velocity: Vector3, target: Vector3, impact: float, radius: float, source: StringName) -> bool:
	if rules.suspend_time <= 0.0 or _waiting.size() >= _MAX_WAITING or not carries_state(index):
		return false
	if _sim.is_agent_heavy(index) or _bodies.has(index, HordeBodies.Flag.HANGING):
		return false
	var wait: Waiting = Waiting.new()
	wait.time_left = rules.suspend_time
	wait.velocity = velocity
	wait.target = target
	wait.impact = impact
	wait.radius = radius
	wait.source = source
	_hang(index, wait, _SUSPEND_HEIGHT)
	return true


func _hang(index: int, wait: Waiting, height: float) -> void:
	wait.id = _sim.agents.serials[index]
	_bodies.hang(index, height, wait.time_left + 0.2)
	_sim.agents.throw_marks[index] |= Mark.WAITING
	_waiting.append(wait)


func _step_waiting(delta: float) -> void:
	for n in range(_waiting.size() - 1, -1, -1):
		var wait: Waiting = _waiting[n]
		wait.time_left -= delta
		if wait.time_left > 0.0:
			continue
		_waiting.remove_at(n)
		var index: int = _sim.agents.find(wait.id)
		if index == -1 or _sim.agents.throw_marks[index] & Mark.WAITING == 0:
			continue
		if wait.target.is_finite():
			lob(index, wait.target, wait.impact, wait.radius, wait.source)
		else:
			_toss(index, wait.velocity, wait.impact, wait.radius, wait.source)


## Third Hand. Catches a marked body just before it lands.
func _step_catches() -> void:
	var agents: HordeAgents = _sim.agents
	for n in range(_to_catch.size() - 1, -1, -1):
		var index: int = agents.find(_to_catch[n])
		if index == -1 or agents.body_flags[index] & HordeBodies.Flag.FLYING == 0:
			_to_catch.remove_at(n)
			continue
		var place: Vector3 = agents.positions[index]
		var height: float = place.y - _sim.nav.height_at(place)
		if agents.fall_speeds[index] > 0.0 or height > _CATCH_HEIGHT:
			continue
		_to_catch.remove_at(n)
		var target: Vector3 = find_group(place, 4.0, 15.0)
		if not target.is_finite():
			continue
		var wait: Waiting = Waiting.new()
		wait.time_left = _CATCH_TIME
		wait.target = target
		wait.impact = agents.impact_damages[index]
		wait.radius = maxf(agents.impact_radii[index], rules.splash_radius)
		wait.source = agents.impact_sources[index]
		_hang(index, wait, _CATCH_HEIGHT + 0.6)
		ForceFx.burst(_sim, place, 1.4)
		ForceFx.beam(_sim, place + Vector3.UP, target + Vector3.UP, 0.06)


func _step_plows(delta: float) -> void:
	var agents: HordeAgents = _sim.agents
	for n in range(_plows.size() - 1, -1, -1):
		var entry: Plow = _plows[n]
		entry.time_left -= delta
		# A body that slices its way does not mow as well.
		if flight.is_cutting(entry.id):
			_plows.remove_at(n)
			continue
		var index: int = agents.find(entry.id)
		if index != -1:
			entry.position = agents.positions[index]
		else:
			entry.position += entry.velocity * delta
		for other in _sim.query_circle(entry.position, _PLOW_REACH):
			if entry.hits_left <= 0:
				break
			if other == index or agents.body_flags[other] & HordeBodies.Flag.HELPLESS:
				continue
			entry.hits_left -= 1
			_mow(other, entry)
		if entry.hits_left <= 0 or entry.time_left <= 0.0:
			_plows.remove_at(n)


func _mow(index: int, entry: Plow) -> void:
	var hit: HitInfo = HitInfo.new()
	hit.damage = entry.damage
	hit.force = entry.velocity.length() * 0.5
	hit.is_secondary = true
	hit.source = entry.source
	if rules.slices:
		hit.kind = HitInfo.Kind.CUT
		hit.cut_height = SliceRules.random_cut_height()
	_sim.damage_agent(index, hit, entry.velocity.normalized())
	if rules.slices:
		return
	if _sim.agents.healths[index] > 0.0 and not _sim.is_agent_heavy(index):
		var side: Vector3 = entry.velocity.cross(Vector3.UP).normalized() * randf_range(-2.5, 2.5)
		_bodies.throw(index, entry.velocity * 0.3 + side + Vector3.UP * 3.0)


## Pile-Up. An enemy that walks into one that is down falls over it.
func _trip() -> void:
	var agents: HordeAgents = _sim.agents
	var checks: int = 0
	for i in agents.count:
		if agents.body_flags[i] & HordeBodies.Flag.DOWN == 0 or agents.trips[i] >= rules.trip_count:
			continue
		checks += 1
		if checks > _MAX_TRIP_CHECKS:
			return
		for other in _sim.query_circle(agents.positions[i], _TRIP_REACH):
			if agents.move_scales[other] < 1.0 or _sim.is_agent_heavy(other) or agents.trips[i] >= rules.trip_count:
				continue
			if _bodies.put_down(other):
				agents.trips[i] += 1
				# Those who trip do not trip others.
				agents.trips[other] = _SPENT
