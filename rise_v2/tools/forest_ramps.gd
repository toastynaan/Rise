extends RefCounted
## Small ramps on the slopes of the forest. Used by tools/forest_hills.gd.
##
## A ramp points downhill, the way a slide comes: a gentle rise, a sharp lip,
## and ground that falls away behind it. Whoever slides over one takes off,
## and lands on the slope below. Whoever walks steps over it.
##
## There is at most one in each square of _GAP meters: where the ground is
## steep enough above it and goes on falling below it.

const _GAP: float = 21.0
const _TRIES: int = 14
const _HEIGHT: float = 1.5
const _LENGTH: float = 6.5
const _HALF_WIDTH: float = 3.2
const _SIDE: float = 2.2
## How steep the slope has to be: a slide has to gain speed on it.
const _LEAST_GRADE: float = 0.2
## The slope must run on this far to both sides of the lip.
const _RUN_UP: float = 9.0
## Points that may not move have to be this far away.
const _ROOM: float = 6.0
const _EDGE: float = 108.0


## Adds them to `heights`. `is_fixed` is 1 for points that may not move.
static func add(ground: GroundHeights, heights: PackedFloat32Array, is_fixed: PackedByteArray) -> void:
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = 11
	var count: int = 0
	var x: float = -_EDGE
	while x < _EDGE:
		var z: float = -_EDGE
		while z < _EDGE:
			var best: Vector3 = _find(ground, is_fixed, dice, Vector3(x, 0.0, z))
			if best.is_finite():
				_raise(ground, heights, best, _get_fall(ground, best).normalized())
				count += 1
			z += _GAP
		x += _GAP
	print("Ramps: ", count)


## The steepest good place of a few in one square, or INF.
static func _find(ground: GroundHeights, is_fixed: PackedByteArray, dice: RandomNumberGenerator, corner: Vector3) -> Vector3:
	var best: Vector3 = Vector3.INF
	var steepest: float = _LEAST_GRADE
	for n in _TRIES:
		var place: Vector3 = corner + Vector3(dice.randf_range(3.0, _GAP - 3.0), 0.0, dice.randf_range(3.0, _GAP - 3.0))
		var fall: Vector3 = _get_fall(ground, place)
		var way: Vector3 = fall.normalized()
		var above: float = ground.get_height(place - way * _RUN_UP) - ground.get_height(place)
		var below: float = ground.get_height(place) - ground.get_height(place + way * _RUN_UP)
		if minf(above, below) / _RUN_UP > steepest * 0.75 and fall.length() > steepest and _has_room(ground, is_fixed, place):
			best = place
			steepest = fall.length()
	return best


## Which way the ground falls, and how steeply, over a few meters.
static func _get_fall(ground: GroundHeights, place: Vector3) -> Vector3:
	var reach: float = 3.0
	var x: float = ground.get_height(place - Vector3(reach, 0.0, 0.0)) - ground.get_height(place + Vector3(reach, 0.0, 0.0))
	var z: float = ground.get_height(place - Vector3(0.0, 0.0, reach)) - ground.get_height(place + Vector3(0.0, 0.0, reach))
	return Vector3(x, 0.0, z) / (reach * 2.0)


static func _has_room(ground: GroundHeights, is_fixed: PackedByteArray, place: Vector3) -> bool:
	for n in _get_near(ground, place, _ROOM):
		if is_fixed[n] == 1:
			return false
	return true


static func _raise(ground: GroundHeights, heights: PackedFloat32Array, lip: Vector3, way: Vector3) -> void:
	var across: Vector3 = Vector3(-way.z, 0.0, way.x)
	for n in _get_near(ground, lip, _LENGTH + _HALF_WIDTH):
		var gap: Vector3 = _get_place(ground, n) - lip
		var along: float = gap.dot(way)
		if along > 0.0 or along < -_LENGTH:
			continue
		var side: float = 1.0 - smoothstep(_HALF_WIDTH, _HALF_WIDTH + _SIDE, absf(gap.dot(across)))
		heights[n] += _HEIGHT * pow(1.0 + along / _LENGTH, 1.4) * side


static func _get_near(ground: GroundHeights, place: Vector3, reach: float) -> PackedInt32Array:
	var found: PackedInt32Array = PackedInt32Array()
	for n in ground.heights.size():
		var point: Vector3 = _get_place(ground, n)
		if absf(point.x - place.x) <= reach and absf(point.z - place.z) <= reach:
			found.append(n)
	return found


static func _get_place(ground: GroundHeights, n: int) -> Vector3:
	@warning_ignore("integer_division")
	return (Vector3(n % ground.points, 0.0, n / ground.points) - Vector3(1.0, 0.0, 1.0) * (ground.points - 1) * 0.5) * ground.cell
