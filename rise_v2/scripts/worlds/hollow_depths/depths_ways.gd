class_name DepthsWays
extends RefCounted
## The ways through The Hollow Depths: ramps between the terraces, the paths one
## sees on the ground, and the lamps along them. Used by the plan.

const RAMP_HALF: float = 4.2
## How far a ramp reaches to both sides of the edge it crosses.
const _REACH: float = 9.0
const _LAMP_GAP: float = 13.0

var _world: WorldFloor
var _lamps: Array[Vector3] = []


func _init(world: WorldFloor) -> void:
	_world = world


## Goes from a place in a direction to the first cliff, and lays a ramp across
## it. Returns the ramp's two ends, or an empty array without a cliff.
func cut_ramp(start: Vector2, way: Vector2, half_width: float = RAMP_HALF) -> PackedVector2Array:
	var from: float = _world.shape.get_height(start)
	var gone: float = 0.0
	while gone < 60.0:
		gone += 1.0
		var rise: float = _world.shape.get_height(start + way * gone) - from
		if absf(rise) > 3.0:
			break
	if gone >= 60.0:
		return PackedVector2Array()
	var a: Vector2 = start + way * (gone - _REACH)
	var b: Vector2 = start + way * (gone + _REACH)
	lay_ramp(a, b, half_width)
	return PackedVector2Array([a, b])


## A ramp between two places at the heights they have, or at those given.
func lay_ramp(a: Vector2, b: Vector2, half_width: float, height_a: float = NAN, height_b: float = NAN) -> void:
	if is_nan(height_a):
		height_a = _world.shape.get_height(a)
	if is_nan(height_b):
		height_b = _world.shape.get_height(b)
	_world.shape.ramp(Vector3(a.x, height_a, a.y), Vector3(b.x, height_b, b.y), half_width, 1.4)
	_world.claim_line(a, b, half_width + 0.6)
	var way: Vector2 = (b - a).normalized()
	_world.claim(a - way * 3.0, 3.6)
	_world.claim(b + way * 3.0, 3.6)
	_world.shape.paint_line(WorldShape.PATH, a, b, 1.0, 3.0)


## A path that is only drawn. Lamps stand beside it if it is `lit`.
func draw(points: PackedVector2Array, is_lit: bool, inner: float = 0.9, outer: float = 2.8) -> void:
	var gone: float = _LAMP_GAP * 0.5
	var side: float = 1.0
	for part in points.size() - 1:
		_world.shape.paint_line(WorldShape.PATH, points[part], points[part + 1], inner, outer)
		if not is_lit:
			continue
		var length: float = points[part].distance_to(points[part + 1])
		var way: Vector2 = (points[part + 1] - points[part]).normalized()
		while gone < length:
			var at: Vector2 = points[part] + way * gone + way.orthogonal() * side * (outer + 1.0)
			_lamps.append(Vector3(at.x, at.y, way.angle() + PI * 0.5 * side))
			side = -side
			gone += _LAMP_GAP
		gone -= length


## The lamps can only be put down once the ground is finished.
func light_lamps() -> void:
	for lamp in _lamps:
		DepthsProps.of(_world).put(DepthsProps.Kind.LAMP, Vector2(lamp.x, lamp.y), lamp.z)
