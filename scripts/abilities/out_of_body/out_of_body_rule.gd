class_name OutOfBodyRule
extends TraitRule
## The rule of the Out of Body Fusion (Soul + Force). Runs while the player
## has the "out_of_body" trait. See SoulRules.
##
## When Force pushes a Marked enemy, the soul flies and the body stays. The
## soul goes back up to 8 m, hurts and Marks everyone it passes through, then
## snaps home and hurts its own body. Until then the body stands empty: it
## cannot attack, the player runs through it, and so does the crowd. If the
## body dies first, the soul leaves as a loosed soul.
##
## The limits: 40 souls out at once, and each enemy once in four seconds. A
## heavy body stands empty for one second. A boss goes on fighting.
##
## ForceThrows, HordeDamage and BigEnemy report every push of Force through
## `horde.bodies.force.souls`, which is null without the Fusion.
##
##   var rule: OutOfBodyRule = OutOfBodyRule.find(self)
##   rule.knock(foe, way, 16.0, 2.4)   any soul out, Marked or not
##   rule.can_leave(foe)               false while the limits forbid it
##   rule.grip(foe)                   takes hold of a soul, or null
##   rule.get_soul(key)                the LooseSoul of an enemy, or null
##   rule.find_near(place, 6.0)        souls that are out
##
## Class steps handled here:
##   no_one_home    running through an empty body sends its soul out again
##   the_hollowing  an enemy that dies empty knocks out the souls around it

const SOURCE: StringName = &"out_of_body"
const MOST: int = 40
const REACH: float = 8.0
const TIME: float = 2.0
const HEAVY_TIME: float = 1.0
const AGAIN: float = 4.0
const PASS_DAMAGE: float = 8.0
const HOME_DAMAGE: float = 15.0
const CHEST: float = 1.2
const _HOME_TIME: float = 0.28
## The share of the way out in which it flies. Then it hangs there.
const _FLIGHT_SHARE: float = 0.5
const _WIDTH: float = 0.75
const _MOST_PASSES: int = 12
const _MOST_HELD: float = 5.0
const _STRIKE_TICKS: int = 2
const _HELD_STRIKE_TICKS: int = 24
const _WALL_STEP: float = 0.5
## An empty body has a radius below zero: nobody bumps into it.
const _NO_RADIUS: float = -2.0
const _SLUMP: float = -0.32
const _GREY: int = 2 << 22
const _RENEW_REACH: float = 1.1
const _SPREAD_REACH: float = 4.0
const _SPREAD_MOST: int = 3

var souls: Array[LooseSoul] = []
## Counted for tests.
var knock_count: int = 0
var home_count: int = 0
var orphan_count: int = 0

var _by_key: Dictionary = {}
## The tick from which each can be emptied again, by key.
var _again: Dictionary = {}
var _pass_hit: HitInfo
var _strong_hit: HitInfo
var _hit_tick: int = -1000
var _view: LooseSoulView
var _tick: int = 0
## Where empty bodies died since the last tick.
var _spread: PackedVector3Array = PackedVector3Array()


## Null without the Fusion.
static func find(source: Node) -> OutOfBodyRule:
	var sim: HordeSim = HordeSim.find(source)
	return sim.bodies.force.souls if sim != null and sim.bodies != null else null


func _on_horde_ready() -> void:
	horde.bodies.force.souls = self
	horde.status.rift.settlers.append(_keep_empty)
	player.souls.soul_takers.append(_keeps_soul)
	_view = LooseSoulView.new()
	_view.rule = self
	add_child(_view)


func _end() -> void:
	for soul in souls:
		_fill_body(soul)
	horde.bodies.force.souls = null
	horde.status.rift.settlers.erase(_keep_empty)
	player.souls.soul_takers.erase(_keeps_soul)


# --- Knocking out -----------------------------------------------------------

## Force pushes an enemy. True if its soul took the push: do not throw it.
func take(index: int, velocity: Vector3) -> bool:
	var key: int = horde.agents.serials[index]
	if is_empty(key):
		return true
	if not horde.status.marks.is_marked(index) or horde.agents.body_flags[index] & HordeSteering.IN_AIR:
		return false
	return knock(Foe.from_swarm(horde, index), velocity, REACH, _get_time(horde.is_agent_heavy(index))) != null


func take_boss(enemy: BigEnemy, velocity: Vector3) -> void:
	if horde.status.marks.is_boss_marked(enemy):
		knock(Foe.from_boss(enemy), velocity, REACH, TIME)


func can_leave(foe: Foe) -> bool:
	return foe.is_alive() and souls.size() < MOST and not _by_key.has(foe.get_key()) and int(_again.get(foe.get_key(), 0)) <= Engine.get_physics_frames()


## Knocks a soul out. `seconds` until it is home again. Null if the limits
## forbid it.
func knock(foe: Foe, velocity: Vector3, reach: float, seconds: float) -> LooseSoul:
	var way: Vector3 = RiftSpots.flat(velocity).normalized()
	if not can_leave(foe):
		return null
	if way == Vector3.ZERO:
		way = RiftSpots.flat(foe.get_position() - player.global_position).normalized()
	var soul: LooseSoul = LooseSoul.new()
	soul.foe = foe
	soul.body = foe.get_body()
	soul.start = foe.get_position()
	soul.place = soul.start
	soul.before = soul.start
	soul.struck_from = soul.start
	soul.way = way
	soul.reach = _find_reach(soul.start, way, reach)
	soul.out_time = maxf(seconds - _HOME_TIME, 0.2)
	soul.forget_passed()
	souls.append(soul)
	_by_key[foe.get_key()] = soul
	_again[foe.get_key()] = Engine.get_physics_frames() + ceili(AGAIN * Engine.physics_ticks_per_second)
	knock_count += 1
	var index: int = foe.get_index()
	if index == -1:
		soul.is_boss = true
		soul.is_empty = false
		soul.size = foe.get_boss().body_scale
	else:
		_empty_body(soul, index)
	SoulFx.tear(self, soul.start, atan2(-way.x, -way.z), soul.body)
	return soul


## Takes hold of a soul for an ability, whatever the limits say about its
## last time. The caller moves it with LooseSoul.hold().
func grip(foe: Foe) -> LooseSoul:
	var soul: LooseSoul = _by_key.get(foe.get_key())
	if soul == null:
		_again.erase(foe.get_key())
		soul = knock(foe, foe.get_position() - player.global_position, 1.0, TIME)
	if soul != null:
		soul.hold(soul.place)
		soul.held_time = 0.0
	return soul


func is_empty(key: int) -> bool:
	var soul: LooseSoul = _by_key.get(key)
	return soul != null and soul.is_empty


func get_soul(key: int) -> LooseSoul:
	return _by_key.get(key)


func find_near(place: Vector3, reach: float) -> Array[LooseSoul]:
	var found: Array[LooseSoul] = []
	for soul in souls:
		if RiftSpots.flat_distance(soul.place, place) <= reach:
			found.append(soul)
	return found


func _get_time(is_heavy: bool) -> float:
	return HEAVY_TIME if is_heavy else TIME


## Souls stop at walls, so that the player can see where they are.
func _find_reach(from: Vector3, way: Vector3, reach: float) -> float:
	var free: float = 0.0
	while free < reach and horde.nav.is_walkable_at(from + way * (free + _WALL_STEP)):
		free += _WALL_STEP
	return maxf(free, 0.6)


# --- The body ---------------------------------------------------------------

func _empty_body(soul: LooseSoul, index: int) -> void:
	var agents: HordeAgents = horde.agents
	soul.is_heavy = horde.is_agent_heavy(index)
	soul.size = horde.enemy_types[agents.type_ids[index]].body_scale
	soul.empty_left = HEAVY_TIME if soul.is_heavy else INF
	soul.radius = agents.radii[index]
	agents.radii[index] = _NO_RADIUS
	agents.hold_guards[index] = 0.0
	agents.knock_x[index] = 0.0
	agents.knock_z[index] = 0.0
	horde.bodies.hold(index, 0.2, 0.0)


## Runs after everybody has moved.
func _keep_empty(delta: float) -> void:
	var agents: HordeAgents = horde.agents
	var now: int = Engine.get_physics_frames()
	for soul in souls:
		if not soul.is_empty:
			continue
		var index: int = soul.foe.get_index()
		if index == -1:
			continue
		soul.empty_left -= delta
		if soul.empty_left <= 0.0:
			_fill_body(soul)
			continue
		agents.hold_times[index] = 0.1
		agents.numb_ends[index] = now + 3
		agents.numb_harms[index] = 0.0
		agents.soul_looks[index] = _GREY
		agents.body_flags[index] |= HordeBodies.Flag.LEANING
		agents.tilts[index] = lerpf(agents.tilts[index], _SLUMP, 0.3)


func _fill_body(soul: LooseSoul) -> void:
	if not soul.is_empty:
		return
	soul.is_empty = false
	var index: int = soul.foe.get_index()
	if index != -1:
		horde.agents.radii[index] = soul.radius
		horde.agents.numb_ends[index] = 0
		horde.agents.hold_times[index] = 0.0


## Souls asks this about each Marked enemy that dies. The soul of an empty
## body is not counted: it is out already.
func _keeps_soul(death: DeathInfo) -> bool:
	for soul in souls:
		var index: int = soul.foe.get_index()
		if index != -1 and horde.agents.healths[index] <= 0.0 and soul.foe.get_position().is_equal_approx(death.position):
			return true
	return false


# --- Every tick -------------------------------------------------------------

func _step(delta: float) -> void:
	_tick += 1
	if _tick - _hit_tick > 20 and not souls.is_empty():
		_hit_tick = _tick
		_pass_hit = SoulRules.make_hit(player, SOURCE, PASS_DAMAGE)
		_pass_hit.is_secondary = true
		_strong_hit = SoulRules.make_hit(player, SOURCE, PASS_DAMAGE * 2.0)
		_strong_hit.is_secondary = true
	if not _spread.is_empty():
		_spread_out()
	for n in range(souls.size() - 1, -1, -1):
		var soul: LooseSoul = souls[n]
		if not soul.foe.is_alive():
			_lose(soul)
			souls.remove_at(n)
			continue
		soul.before = soul.place
		if _move(soul, delta):
			_come_home(soul)
			souls.erase(soul)
	if player.traits.has(&"no_one_home"):
		_renew_passed()
	if _tick % 120 == 0:
		for key: int in _again.keys():
			if int(_again[key]) < Engine.get_physics_frames():
				_again.erase(key)


## True once it is back in its body.
func _move(soul: LooseSoul, delta: float) -> bool:
	soul.age += delta
	match soul.leg:
		LooseSoul.Leg.OUT:
			var share: float = minf(soul.age / (soul.out_time * _FLIGHT_SHARE), 1.0)
			soul.place = soul.start + soul.way * soul.reach * (1.0 - pow(1.0 - share, 2.4))
			if soul.age >= soul.out_time:
				soul.go_home()
		LooseSoul.Leg.HELD:
			soul.held_time += delta
			if Engine.get_physics_frames() - soul.held_tick > 2 or soul.held_time > _MOST_HELD:
				soul.go_home()
			elif soul.age > 0.0 and _tick % _HELD_STRIKE_TICKS == 0:
				soul.forget_passed()
		LooseSoul.Leg.FLUNG:
			var next: Vector3 = soul.place + soul.velocity * delta
			soul.flight_left -= soul.velocity.length() * delta
			if soul.flight_left <= 0.0 or not horde.nav.is_walkable_at(next):
				soul.go_home()
			else:
				soul.place = next
		LooseSoul.Leg.HOME:
			soul.home_age += delta
			var share: float = minf(soul.home_age / _HOME_TIME, 1.0)
			soul.place = soul.home_from.lerp(soul.foe.get_position(), share * share)
			if share >= 1.0:
				return true
	soul.place.y = horde.nav.height_at(soul.place)
	if (_tick + soul.foe.get_key()) % _STRIKE_TICKS == 0:
		_strike(soul)
	return false


## Hurts and Marks whoever stood between here and the last blow.
func _strike(soul: LooseSoul) -> void:
	var from: Vector3 = soul.struck_from
	soul.struck_from = soul.place
	if soul.passes >= _MOST_PASSES and not soul.is_held():
		return
	var hit: HitInfo = _strong_hit if soul.strength > 1.0 else _pass_hit
	if hit == null:
		return
	for foe in LightningTargets.along(self, from, soul.place, _WIDTH * soul.size, soul.passed):
		soul.passes += 1
		foe.strike(hit, soul.way)


func _come_home(soul: LooseSoul) -> void:
	_by_key.erase(soul.foe.get_key())
	_fill_body(soul)
	home_count += 1
	var hit: HitInfo = SoulRules.make_hit(player, SOURCE, HOME_DAMAGE * soul.strength)
	hit.is_secondary = true
	SoulFx.implode(self, soul.foe.get_position(), 0.9 * soul.size)
	soul.foe.strike(hit, Vector3.ZERO)


## The body died first.
func _lose(soul: LooseSoul) -> void:
	_by_key.erase(soul.foe.get_key())
	orphan_count += 1
	SoulFlights.of(self).loose(soul.place, SoulRules.make_loosed(player))
	if soul.is_empty and player.traits.has(&"the_hollowing"):
		_spread.append(soul.foe.get_position())


# --- Class steps ------------------------------------------------------------

## No One Home. The player runs through an empty body, and its soul flies
## out once more, twice as strong.
func _renew_passed() -> void:
	if player.get_horizontal_speed() < 2.0:
		return
	for soul in souls:
		if soul.is_empty and not soul.is_renewed and not soul.is_held() and RiftSpots.flat_distance(soul.foe.get_position(), player.global_position) < _RENEW_REACH:
			soul.is_renewed = true
			soul.strength = 2.0
			soul.start = soul.foe.get_position()
			soul.place = soul.start
			soul.struck_from = soul.start
			soul.way = RiftSpots.flat(player.velocity).normalized()
			soul.reach = _find_reach(soul.start, soul.way, REACH)
			soul.age = 0.0
			soul.leg = LooseSoul.Leg.OUT
			soul.passes = 0
			soul.forget_passed()
			SoulFx.ring(self, soul.start, 1.2)
			Sfx.play(&"dash", -10.0)


## The Hollowing.
func _spread_out() -> void:
	for place in _spread:
		var left: int = _SPREAD_MOST
		for index in horde.query_circle(place, _SPREAD_REACH):
			if left == 0:
				break
			var foe: Foe = Foe.from_swarm(horde, index)
			var away: Vector3 = foe.get_position() - player.global_position
			if knock(foe, away, REACH, _get_time(horde.is_agent_heavy(index))) != null:
				left -= 1
				SoulThreads.of(self).flash(place + Vector3.UP, foe.get_position() + Vector3.UP)
	_spread.clear()
