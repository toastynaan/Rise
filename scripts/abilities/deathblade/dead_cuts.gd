class_name DeadCuts
extends RefCounted
## Makes one summon repeat a cut the player has just made, from where it
## stands. Used by the Deathblade rule and by Blade in the Back.
##
##   DeadCuts.copy(army, summon, cutter, target)
##
## Severing Slash sends a wave. Cross Slash becomes two crossed lines.
## Cleave is a long chop. Everything else is one sweep of the blade. The
## copy hits as hard as the player's own cut.
##
## A summon copies once a second at most. A copy is never reported to
## PlayerOffense, so nothing copies it in turn.

const _AGAIN_AFTER: float = 1.0
const _FORCE: float = 3.0
const _HEIGHT: float = 1.05
const _SWEEP_REACH: float = 2.9
const _SWEEP_HALF_WIDTH: float = 1.2
const _CHOP_REACH: float = 3.6
const _CHOP_HALF_WIDTH: float = 1.0
const _CROSS_ANGLE: float = 0.6
## Beyond this many meters a summon cannot reach the player's target and
## cuts at whatever it is fighting.
const _NEAR: float = 4.5


## `cutter` is the player's ability, or null for a cut of a skill. `target`
## is a point near what the player cut. Returns false if it could not.
static func copy(army: ArmySim, summon: Summon, cutter: Ability, target: Vector3) -> bool:
	if not summon.is_up() or not is_rested(summon):
		return false
	summon.copied_at = Engine.get_physics_frames()
	var is_wave: bool = cutter != null and cutter.definition.id == &"severing_slash"
	if not is_wave and summon.position.distance_to(target) > _NEAR and summon.aim.is_finite():
		target = summon.aim
	var way: Vector3 = target - summon.position
	way.y = 0.0
	way = summon.get_forward() if way.length_squared() < 0.01 else way.normalized()
	summon.face(way)
	show_strike(summon)

	if is_wave:
		cutter.call(&"launch", summon.position, way)
		return true
	var hit: HitInfo = _make_hit(army, summon, cutter)
	var id: StringName = &"" if cutter == null else cutter.definition.id
	match id:
		&"cross_slash":
			_cross(army, summon, way, hit, cutter)
		&"cleave":
			_cut(army, summon.position, way, _CHOP_REACH, _CHOP_HALF_WIDTH, hit)
			BladeArc.spawn(Level.of(army), summon.position + Vector3.UP * 1.2 + way * 0.6, way, Vector3.DOWN, 1.9, 2.6, Schools.School.NECROMANCY)
		_:
			_cut(army, summon.position, way, _SWEEP_REACH, _SWEEP_HALF_WIDTH, hit)
			_show_sweep(army, summon, way)
	return true


## True if a copy would meet somebody. Waves always fly out.
static func can_reach(summon: Summon, cutter: Ability, target: Vector3) -> bool:
	if cutter != null and cutter.definition.id == &"severing_slash":
		return true
	if summon.position.distance_to(target) <= _NEAR:
		return true
	return summon.aim.is_finite() and summon.position.distance_to(summon.aim) <= _NEAR


## True once a summon may copy again.
static func is_rested(summon: Summon) -> bool:
	return Engine.get_physics_frames() - summon.copied_at >= _AGAIN_AFTER * Engine.physics_ticks_per_second


## Swings its arm down without the blow that normally goes with it.
static func show_strike(summon: Summon) -> void:
	if summon.strike_age < 0.0:
		summon.strike_age = summon.type.wind_up + 0.001


static func _make_hit(army: ArmySim, summon: Summon, cutter: Ability) -> HitInfo:
	if cutter != null:
		return cutter.make_hit(HitInfo.Kind.CUT, cutter.value("damage"), _FORCE)
	var hit: HitInfo = army.make_hit(summon, summon.type.contact_damage)
	hit.kind = HitInfo.Kind.CUT
	hit.cut_height = SliceRules.random_cut_height()
	hit.force = _FORCE
	return hit


static func _cut(army: ArmySim, from: Vector3, way: Vector3, reach: float, half_width: float, hit: HitInfo) -> void:
	Hits.strip(army, from, from + way * reach, half_width, hit, way)


## Two lines that cross half a cut's length ahead of the summon.
static func _cross(army: ArmySim, summon: Summon, way: Vector3, hit: HitInfo, cutter: Ability) -> void:
	var half: float = cutter.value("length", 5.0) * 0.5
	var middle: Vector3 = summon.position + way * half * 0.8
	for side: float in [-_CROSS_ANGLE, _CROSS_ANGLE]:
		var line: Vector3 = way.rotated(Vector3.UP, side)
		_cut(army, middle - line * half, line, half * 2.0, cutter.value("width", 0.7), hit)
		GhostSlashes.add(army, middle - line * half + Vector3.UP * _HEIGHT, middle + line * half + Vector3.UP * _HEIGHT)


static func _show_sweep(army: ArmySim, summon: Summon, way: Vector3) -> void:
	var side: Vector3 = way.cross(Vector3.UP) * (1.0 if randf() < 0.5 else -1.0)
	var middle: Vector3 = summon.position + way * 1.5 + Vector3.UP * _HEIGHT * summon.size
	var slant: Vector3 = side * 1.5 + Vector3.UP * randf_range(-0.5, 0.5)
	GhostSlashes.add(army, middle - slant, middle + slant)
