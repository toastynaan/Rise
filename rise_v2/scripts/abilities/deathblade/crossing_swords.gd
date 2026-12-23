class_name CrossingSwords
extends RefCounted
## Cross Slash with the Deathblade Fusion. Two warriors dash through the
## thickest group along the two cuts and stop on the far side, so the army
## stands behind the crowd. Without warriors any other summon goes.
##
##   CrossingSwords.send(army, center, ways, 6.0, make_cut)

const _SPEED: float = 26.0
const _HALF_WIDTH: float = 1.0
## How far past the end of the cut they stop, in meters.
const _BEYOND: float = 1.5
const _STAY_TIME: float = 3.0
## Only summons this close to the group are sent.
const _RANGE: float = 18.0
const _HEIGHT: float = 1.05


## `ways` are the flat directions of the cuts, leading away from the
## player. `make_cut` makes a finished HitInfo.
static func send(army: ArmySim, center: Vector3, ways: Array[Vector3], length: float, make_cut: Callable) -> void:
	var ready: Array[Summon] = _get_ready(army, center)
	for way in ways.slice(0, 2):
		var start: Vector3 = _walk(army, center, -way, length * 0.5)
		var end: Vector3 = _walk(army, center, way, length * 0.5 + _BEYOND)
		var summon: Summon = _take_nearest(ready, start)
		if summon == null:
			return
		_dash(army, summon, start, end, make_cut.call())


static func _dash(army: ArmySim, summon: Summon, start: Vector3, end: Vector3, hit: HitInfo) -> void:
	var cuts: CutOnce = CutOnce.new()
	var dash: SummonDash = SummonDash.send(army, summon, PackedVector3Array([start, end]), _SPEED)
	dash.moved = func(from: Vector3, to: Vector3) -> void:
		var way: Vector3 = (to - from).slide(Vector3.UP).normalized()
		cuts.strip(army, from, to, _HALF_WIDTH, hit, way)
	dash.arrived = func() -> void:
		GhostSlashes.add(army, start + Vector3.UP * _HEIGHT, end + Vector3.UP * _HEIGHT, 1.3)
		army.bones.dirt(end, 5, 3.0)
		# It turns round to face the crowd it came through.
		summon.face(start - end)
		FarSide.of(army).post(summon, end, _STAY_TIME)


## The furthest point on open floor from `from` along `way`.
static func _walk(army: ArmySim, from: Vector3, way: Vector3, distance: float) -> Vector3:
	var place: Vector3 = from
	for step in ceili(distance):
		var next: Vector3 = from + way * minf(step + 1.0, distance)
		if not army.horde.nav.is_walkable_at(next):
			break
		place = next
	return place


static func _get_ready(army: ArmySim, center: Vector3) -> Array[Summon]:
	var others: Array[Summon] = []
	var warriors: Array[Summon] = []
	for summon in army.summons:
		if not summon.is_up() or summon.is_led or summon.position.distance_to(center) > _RANGE:
			continue
		if summon.unit == ArmySim.Unit.WARRIOR:
			warriors.append(summon)
		else:
			others.append(summon)
	return others if warriors.is_empty() else warriors


static func _take_nearest(ready: Array[Summon], place: Vector3) -> Summon:
	var best: Summon = null
	for summon in ready:
		if best == null or summon.position.distance_squared_to(place) < best.position.distance_squared_to(place):
			best = summon
	ready.erase(best)
	return best
