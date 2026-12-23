class_name TrailLoop
extends RefCounted
## Notices when the player's burning trail closes into a loop.
##
## Give it every new point of the trail. add() returns the outline of the
## loop when the newest point meets an older one, and an empty list
## otherwise.

const _CLOSE_RANGE: float = 1.25
## A loop is at least this long around and this wide open, in meters.
const _MIN_LENGTH: float = 7.0
const _MIN_AREA: float = 4.0

var _points: PackedVector2Array = PackedVector2Array()
## The tick each point stops burning on.
var _ends: Array[int] = []


func add(place: Vector3, seconds: float) -> PackedVector2Array:
	var now: int = Engine.get_physics_frames()
	while not _ends.is_empty() and _ends[0] < now:
		_ends.pop_front()
		_points.remove_at(0)
	var point: Vector2 = Vector2(place.x, place.z)
	_points.append(point)
	_ends.append(now + int(seconds * Engine.physics_ticks_per_second))
	var length: float = 0.0
	for n in range(_points.size() - 2, -1, -1):
		length += _points[n].distance_to(_points[n + 1])
		if length < _MIN_LENGTH or _points[n].distance_to(point) > _CLOSE_RANGE:
			continue
		var loop: PackedVector2Array = _points.slice(n)
		if _get_area(loop) < _MIN_AREA:
			continue
		_points.clear()
		_ends.clear()
		return loop
	return PackedVector2Array()


static func _get_area(loop: PackedVector2Array) -> float:
	var total: float = 0.0
	for n in loop.size():
		total += loop[n].cross(loop[(n + 1) % loop.size()])
	return absf(total) * 0.5
