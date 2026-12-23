class_name CrowdPunches
extends RefCounted
## Makes enemies punch each other. Owned by GalvanicFistRule.
##
##   punches.throw(foe, way, 9.0, &"galvanic_fist")   one punch that way
##   punches.throw_wide(foe, 9.0, source)             at everyone around it
##
## A normal enemy hits the first in front of it. A heavy one or a boss swings
## wide and hits up to four. The punches are side effects: they are never
## heavy blows and set off no charge.

const HEAVY_TARGETS: int = 4
const WIDE_TARGETS: int = 12
const _REACH: float = 2.3
const _HEAVY_REACH: float = 3.4
const _WIDE_REACH: float = 3.6
## The half width of a normal punch.
const _WIDTH: float = 0.75
const _LEAN: float = 0.3
const _FORCE: float = 4.0
const _SHOCK_TIME: float = 4.0
const _SHOCK_POWER: float = 2.0

## True if whoever is hit is left Shocked (The Thousand-Fisted Storm).
var leaves_shock: bool = false
## Counted for tests.
var thrown_count: int = 0

var _horde: HordeSim
var _ki: KiRules


func _init(horde: HordeSim, ki: KiRules) -> void:
	_horde = horde
	_ki = ki


## Returns how many it hit. `damage` is a finished number.
func throw(foe: Foe, way: Vector3, damage: float, source: StringName) -> int:
	if not foe.is_alive():
		return 0
	thrown_count += 1
	var from: Vector3 = foe.get_position()
	var is_big: bool = is_big_one(foe)
	var reach: float = _HEAVY_REACH if is_big else _REACH
	var edge: float = foe.get_boss().radius if foe.get_boss() != null else 0.0
	_pose(foe, way)
	KiFx.punch(_horde, from + Vector3.UP * 1.6, from + way * (reach + edge) + Vector3.UP * 1.5, 2.2 if is_big else 1.4, true)
	# The charge runs along the arm, above the heads, where it can be seen.
	LightningBolts.draw(_horde, from + Vector3.UP * 1.75, from + way * (reach + edge) + Vector3.UP * 1.85, 0.2, 0.22, 0.15)
	var struck: Array[Foe] = []
	for other in LightningTargets.around(_horde, from + way * (reach + edge) * 0.5, (reach + edge) * 0.5 + _WIDTH):
		if other.get_key() != foe.get_key() and _is_before(from, way, other.get_position(), is_big):
			struck.append(other)
	return _hit_nearest(struck, from, way, HEAVY_TARGETS if is_big else 1, damage, source)


## A swing all the way round.
func throw_wide(foe: Foe, damage: float, source: StringName) -> int:
	if not foe.is_alive():
		return 0
	thrown_count += 1
	var from: Vector3 = foe.get_position()
	var reach: float = _WIDE_REACH
	if foe.get_boss() != null:
		reach += foe.get_boss().radius
	for n in 4:
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * n / 4.0 + 0.4)
		KiFx.punch(_horde, from + Vector3.UP * 1.3, from + way * reach + Vector3.UP, 2.0, true)
	KiFx.ring(_horde, from, reach)
	var struck: Array[Foe] = []
	for other in LightningTargets.around(_horde, from, reach):
		if other.get_key() != foe.get_key():
			struck.append(other)
	return _hit_nearest(struck, from, Vector3.ZERO, WIDE_TARGETS, damage, source)


## Uses up a charge without an arc. A boss does not go numb.
func spend_charge(foe: Foe) -> void:
	var index: int = foe.get_index()
	if index != -1:
		_horde.status.clear(index, Status.Kind.SHOCKED)
		_horde.status.shock.make_numb(index, true)
	elif foe.is_alive():
		foe.get_boss().status.clear(Status.Kind.SHOCKED)


func is_big_one(foe: Foe) -> bool:
	return foe.get_boss() != null or (foe.get_index() != -1 and _horde.is_agent_heavy(foe.get_index()))


func _is_before(from: Vector3, way: Vector3, place: Vector3, is_big: bool) -> bool:
	var offset: Vector3 = RiftSpots.flat(place - from)
	var ahead: float = offset.dot(way)
	if ahead <= 0.05:
		return false
	return is_big or absf(offset.dot(way.cross(Vector3.UP))) <= _WIDTH


func _hit_nearest(struck: Array[Foe], from: Vector3, way: Vector3, most: int, damage: float, source: StringName) -> int:
	struck.sort_custom(func(one: Foe, two: Foe) -> bool:
		return one.get_position().distance_squared_to(from) < two.get_position().distance_squared_to(from))
	var hit: HitInfo = _ki.make_hit(source, 0.0, _FORCE)
	hit.damage = damage
	hit.is_secondary = true
	for n in mini(most, struck.size()):
		var push: Vector3 = way
		if way == Vector3.ZERO:
			push = RiftSpots.flat(struck[n].get_position() - from).normalized()
		struck[n].strike(hit, push)
		if leaves_shock:
			_horde.status.shock.shock_foe(struck[n], _SHOCK_TIME, _SHOCK_POWER)
	return mini(most, struck.size())


## It turns and leans into its punch.
func _pose(foe: Foe, way: Vector3) -> void:
	var index: int = foe.get_index()
	if index == -1:
		return
	var agents: HordeAgents = _horde.agents
	agents.yaws[index] = atan2(-way.x, -way.z)
	if agents.body_flags[index] & HordeBodies.Flag.HELPLESS == 0:
		agents.tilts[index] = -_LEAN
		agents.body_flags[index] |= HordeBodies.Flag.LEANING
