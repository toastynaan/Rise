class_name ShockArcs
extends RefCounted
## The arcs that leave discharged enemies, and the sparks that dying ones
## throw. Owned by ShockRules (`horde.status.shock.arcs`).
##
## An arc is booked while a hit lands and runs in the next tick. Its hit is
## secondary, so it never discharges the enemy it reaches: one hit makes one
## jump. It leaves that enemy Shocked.
##
## With nobody in reach, the arc of a heavy enemy or a boss strikes that
## enemy itself (Earthing).
##
## LightningRules sets the variables from the player's class.

const RANGE: float = 4.0
const _SHOCK_TIME: float = 3.0
const _WET_REACH: float = 2.0
const _MAX_PER_TICK: int = 50
const _EARTH_GAP_TICKS: int = 60
const _SPARK_RANGE: float = 8.0
## Sparks one enemy can be hit by in a second.
const _SPARKS_PER_ENEMY: int = 5
const _SPARKS_PER_TICK: int = 10
## No Distance.
const _FAR_PER_SECOND: float = 40.0
const _SIGHT: float = 36.0
const _SIGHT_SAMPLES: int = 12

## False: a hit on a Shocked enemy sends no arc. Set by LightningRules.
var is_open: bool = false
## How far an arc jumps, in meters.
var reach: float = RANGE
## Long Arc: it goes to the farthest enemy, and hits up to twice as hard.
var is_long: bool = false
## Conduction: it takes one other state along.
var carries_states: bool = false
## No Distance: it reaches any enemy the player can see.
var is_boundless: bool = false
## Absolute Storm: arcs move ice. Null without the Fusion.
var cold: AbsoluteStormRule
## Spirit Storm: arcs go over standing souls. Null without the Fusion.
var spirits: SpiritStormRule

var _sim: HordeSim
var _shock: ShockRules
var _waiting: Array[ShockArc] = []
## Places and strengths of sparks that wait for their turn.
var _sparks: Array[Array] = []
var _carry: CarriedStates
var _earthed: Dictionary = {}
var _spark_counts: Dictionary = {}
var _far_left: float = 0.0
## Reached in this tick. Arcs that choose freely spread out.
var _reached_now: Dictionary = {}


func _init(sim: HordeSim, shock: ShockRules) -> void:
	_sim = sim
	_shock = shock
	_carry = CarriedStates.new(sim)


## An arc from `foe`, which was just discharged. With `to` it goes there and
## nowhere else. `by` is the hit that set it off.
func book(foe: Foe, damage: float, to: Foe = null, by: HitInfo = null) -> void:
	var arc: ShockArc = ShockArc.new()
	arc.source = foe
	arc.place = foe.get_position()
	arc.damage = damage
	arc.to = to
	if _shock.edge != null:
		arc.cut = _shock.edge.copy_cut(by)
	arc.is_cold = cold != null and cold.is_statue(foe)
	if carries_states:
		arc.state = _carry.read(foe)
	_waiting.append(arc)


## The charge of an enemy that died at `place`.
func book_spark(place: Vector3, damage: float) -> void:
	_sparks.append([place, damage])


func step() -> void:
	var now: int = Engine.get_physics_frames()
	_far_left = minf(_far_left + _FAR_PER_SECOND / Engine.physics_ticks_per_second, _FAR_PER_SECOND * 0.25)
	if now % 60 == 0:
		_spark_counts.clear()
		_carry.forget_old()
	_reached_now.clear()
	for n in mini(_waiting.size(), _MAX_PER_TICK):
		_run(_waiting.pop_front())
	for n in mini(_sparks.size(), _SPARKS_PER_TICK):
		var spark: Array = _sparks.pop_front()
		_throw_spark(spark[0], spark[1])


func _run(arc: ShockArc) -> void:
	if arc.to != null and arc.to.is_alive():
		_strike(arc, arc.to)
		return
	var skip: Dictionary = {arc.source.get_key(): true}
	if spirits != null:
		spirits.lead_arc(arc, reach, skip)
	for n in _sim.status.rules.arc_targets:
		var foe: Foe = _find_target(arc, skip)
		if foe == null:
			break
		skip[foe.get_key()] = true
		_strike(arc, foe)
	if skip.size() == 1:
		_earth(arc)


func _find_target(arc: ShockArc, skip: Dictionary) -> Foe:
	var distance: float = reach
	if _shock.is_wet(arc.source.get_key()):
		distance *= _WET_REACH
	if arc.is_cold and cold != null:
		var warm: Foe = cold.find_warm(arc.place, distance, skip)
		if warm != null:
			return warm
	if is_boundless and _far_left >= 1.0:
		var far: Foe = _find_in_sight(arc.place, skip)
		if far != null:
			_far_left -= 1.0
			return far
	if is_long:
		return LightningTargets.farthest(_sim, arc.place, distance, skip, _reached_now)
	return LightningTargets.nearest(_sim, arc.place, distance, skip)


func _strike(arc: ShockArc, foe: Foe) -> void:
	var to: Vector3 = foe.get_position()
	_reached_now[foe.get_key()] = true
	var damage: float = arc.damage * arc.boost
	if is_long:
		damage *= 1.0 + minf(arc.place.distance_to(to) / reach, 1.0)
	var way: Vector3 = to - arc.place
	way.y = 0.0
	if arc.cut != null and _shock.edge != null:
		_shock.edge.repeat(arc.cut, arc.place, foe)
	foe.strike(_make_hit(damage, arc.damage, &"shock_arc"), way.normalized())
	if not arc.state.is_empty() and foe.is_alive():
		_carry.give(foe, arc.state)
	if arc.is_cold and cold != null:
		cold.pass_on(arc.place, foe)
	LightningBolts.draw(_sim, arc.place + Vector3.UP * 1.1, to + Vector3.UP * 1.1, 0.2, 0.2, 0.35)
	LightningFx.sparks(_sim, to + Vector3.UP * 1.1)


## Nobody is in reach: a big body takes its own arc.
func _earth(arc: ShockArc) -> void:
	var foe: Foe = arc.source
	var index: int = foe.get_index()
	if not foe.is_alive() or (index != -1 and not _sim.is_agent_heavy(index)):
		return
	var now: int = Engine.get_physics_frames()
	if now - int(_earthed.get(foe.get_key(), -_EARTH_GAP_TICKS)) < _EARTH_GAP_TICKS:
		return
	if _earthed.size() > 60:
		_earthed.clear()
	_earthed[foe.get_key()] = now
	var place: Vector3 = foe.get_position()
	if arc.cut != null and _shock.edge != null:
		_shock.edge.repeat(arc.cut, place, foe)
	foe.strike(_make_hit(arc.damage, arc.damage, &"shock_arc"), Vector3.ZERO)
	for n in 3:
		var foot: Vector3 = place + Vector3(randf_range(-1.4, 1.4), 0.05, randf_range(-1.4, 1.4))
		LightningBolts.draw(_sim, place + Vector3.UP * 1.9, foot, 0.22, 0.24, 0.3)
	LightningFx.sparks(_sim, place + Vector3.UP * 0.3)


func _throw_spark(place: Vector3, damage: float) -> void:
	var skip: Dictionary = {}
	for key: int in _spark_counts:
		if int(_spark_counts[key]) >= _SPARKS_PER_ENEMY:
			skip[key] = true
	var foe: Foe = LightningTargets.toughest(_sim, place, _SPARK_RANGE, skip)
	if foe == null:
		return
	_spark_counts[foe.get_key()] = int(_spark_counts.get(foe.get_key(), 0)) + 1
	var to: Vector3 = foe.get_position() + Vector3.UP * 1.2
	foe.strike(_make_hit(damage, damage, &"last_spark"), Vector3.ZERO)
	LightningBolts.draw(_sim, place + Vector3.UP * 0.7, to, 0.24, 0.22, 0.2, LightningBolts.COLD)
	LightningFx.sparks(_sim, to)


## The farthest of a few enemies that the camera shows, with no wall between
## them and the player.
func _find_in_sight(from: Vector3, skip: Dictionary) -> Foe:
	var player: PlayerController = PlayerController.find(_sim)
	if player == null or _sim.get_count() == 0:
		return null
	var camera: Camera3D = _sim.get_viewport().get_camera_3d()
	var agents: HordeAgents = _sim.agents
	var best: int = -1
	var best_distance: float = 0.0
	for n in _SIGHT_SAMPLES:
		var index: int = randi() % _sim.get_count()
		var place: Vector3 = agents.positions[index]
		var distance: float = from.distance_to(place)
		if distance <= best_distance or agents.healths[index] <= 0.0 or skip.has(agents.serials[index]) or _reached_now.has(agents.serials[index]):
			continue
		if place.distance_to(player.global_position) > _SIGHT or (camera != null and not camera.is_position_in_frustum(place + Vector3.UP)):
			continue
		if not _sim.nav.has_clear_line(player.global_position, place):
			continue
		best = index
		best_distance = distance
	return Foe.from_swarm(_sim, best) if best != -1 else null


func _make_hit(damage: float, power: float, source: StringName) -> HitInfo:
	var hit: HitInfo = HitInfo.new()
	hit.damage = damage
	hit.school = Schools.School.LIGHTNING
	hit.is_secondary = true
	hit.source = source
	hit.status = Status.Kind.SHOCKED
	hit.status_time = _SHOCK_TIME
	hit.status_power = power
	return hit
