class_name TwoExecutioners
extends RefCounted
## Cleave with the Deathblade Fusion. The summon that stands most nearly
## opposite the player steps up and strikes the same target from the other
## side. Under the usual health, a heavy enemy or boss then loses the armor
## on both sides in one blow.
##
##   TwoExecutioners.strike(army, target, direction, radius, hit)

## Only a summon this close to the target can step up, in meters.
const _RANGE: float = 11.0
const _STEP_TIME: float = 0.1
const _MIN_SPEED: float = 18.0
const _GAP: float = 0.9


## `direction` is the way the player's cut goes. `hit` is the summon's own
## and must not be shared with the player's cut.
static func strike(army: ArmySim, target: Vector3, direction: Vector3, radius: float, hit: HitInfo) -> void:
	var partner: Summon = _find_opposite(army, target, direction)
	if partner == null:
		return
	var place: Vector3 = target + direction * (_GAP + partner.type.radius + _get_target_radius(army, target))
	if not army.horde.nav.is_walkable_at(place):
		place = partner.position
	hit.opens_both = true
	var speed: float = maxf(partner.position.distance_to(place) / _STEP_TIME, _MIN_SPEED)
	var dash: SummonDash = SummonDash.send(army, partner, PackedVector3Array([place]), speed)
	dash.arrived = func() -> void:
		partner.face(-direction)
		Hits.strip(army, target, target + direction * 0.5, radius, hit, -direction)
		_show(army, target, -direction, radius)


## The summon furthest round the target from the player.
static func _find_opposite(army: ArmySim, target: Vector3, direction: Vector3) -> Summon:
	var best: Summon = null
	var best_side: float = -2.0
	for summon in army.summons:
		var offset: Vector3 = (summon.position - target).slide(Vector3.UP)
		if not summon.is_up() or summon.is_led or offset.length() > _RANGE:
			continue
		var side: float = offset.normalized().dot(direction)
		if side > best_side:
			best_side = side
			best = summon
	return best


static func _get_target_radius(army: ArmySim, target: Vector3) -> float:
	for boss in Hits.get_big_enemies(army):
		if boss.get_flat_distance_to(target) <= boss.radius:
			return boss.radius
	return 0.35


static func _show(army: ArmySim, target: Vector3, way: Vector3, radius: float) -> void:
	var middle: Vector3 = target + Vector3.UP * 1.1
	var side: Vector3 = way.cross(Vector3.UP)
	BladeArc.spawn(Level.of(army), middle - way * 0.6, way, Vector3.DOWN + side * randf_range(-0.5, 0.5), maxf(radius, 1.8), 2.6, Schools.School.NECROMANCY)
	var slant: Vector3 = (Vector3.UP * 0.8 + side) * 1.3
	GhostSlashes.add(army, middle + slant, middle - slant, 1.2)
