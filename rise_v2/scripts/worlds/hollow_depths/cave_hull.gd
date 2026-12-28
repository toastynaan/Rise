class_name CaveHull
extends StaticBody3D
## The wall of the cavern: rock all around the map, low in some places and out
## of sight in others, so that the cold light of further caves comes in over it.
## A second wall stands further out. One runs into the first, never into air.
##
## Made by HollowDepths. Set `cavern` and `ground` first.

const _SIDES: int = 150
## How high above the ground the part is that one bumps into.
const _SOLID: float = 16.0
## How much of the wall gives way to the view in the north-east and north-west.
const _LOWER: float = 0.9

var cavern: DepthsShape
var ground: GroundHeights
var luck: int = 0

var _noise: FastNoiseLite = FastNoiseLite.new()


func _ready() -> void:
	_noise.seed = luck + 31
	_noise.frequency = 1.0
	var near: Array[PackedVector3Array] = []
	var heights: Array[float] = [-6.0, 4.0, _SOLID]
	for above in heights:
		near.append(_make_ring(func(way: Vector2) -> Vector3: return _get_low_point(way, above)))
	for share: float in [0.34, 0.68, 1.0]:
		near.append(_make_ring(func(way: Vector2) -> Vector3: return _get_high_point(way, share)))
	_draw(near)
	_add_shape(near.slice(0, heights.size()))
	var far: Array[PackedVector3Array] = []
	for share: float in [0.0, 0.4, 0.75, 1.0]:
		far.append(_make_ring(func(way: Vector2) -> Vector3: return _get_far_point(way, share)))
	_draw(far)


## How high the wall goes in a direction. Around the doors and behind the stair
## it reaches the roof.
func _get_top(way: Vector2) -> float:
	var height: float = 40.0 + 46.0 * _noise.get_noise_2d(way.x * 1.9, way.y * 1.9) + 12.0 * _noise.get_noise_2d(way.x * 7.0, way.y * 7.0)
	# The two great openings of the sky stand here. See hollow_depths_sky.
	height = lerpf(height, 27.0 + height * 0.1, smoothstep(0.52, 0.66, -way.y) * _LOWER)
	height = lerpf(height, 92.0, smoothstep(0.93, 0.99, -way.y))
	height = lerpf(height, 70.0, smoothstep(0.86, 0.98, way.y))
	return maxf(height, 24.0)


func _get_low_point(way: Vector2, above: float) -> Vector3:
	var out: float = cavern.get_wall(way)
	var foot: float = ground.get_height(Vector3(way.x * out, 0.0, way.y * out))
	out += 0.10 * above + 1.4 * _noise.get_noise_3d(way.x * 11.0, way.y * 11.0, above * 0.4) * clampf(above * 0.2, 0.0, 1.0)
	return Vector3(way.x * out, foot + above, way.y * out)


## Above that it leans in again, like the side of a dome.
func _get_high_point(way: Vector2, share: float) -> Vector3:
	var low: Vector3 = _get_low_point(way, _SOLID)
	var out: float = Vector2(low.x, low.z).length() + 4.0 * _noise.get_noise_3d(way.x * 8.0, way.y * 8.0, share * 3.0) - 12.0 * share * share
	return Vector3(way.x * out, lerpf(low.y, maxf(_get_top(way), low.y + 6.0), share), way.y * out)


func _get_far_point(way: Vector2, share: float) -> Vector3:
	var out: float = cavern.get_wall(way) + 38.0 + 10.0 * _noise.get_noise_2d(way.x * 5.0 + 9.0, way.y * 5.0) - 14.0 * share * share
	var top: float = 64.0 + 62.0 * _noise.get_noise_2d(way.x * 2.3 + 40.0, way.y * 2.3)
	top = lerpf(top, 34.0, smoothstep(0.45, 0.62, -way.y) * (1.0 - smoothstep(0.93, 0.98, -way.y)))
	return Vector3(way.x * out, lerpf(-10.0, maxf(top, 30.0), share), way.y * out)


func _make_ring(get_point: Callable) -> PackedVector3Array:
	var ring: PackedVector3Array = PackedVector3Array()
	for side in _SIDES:
		ring.append(get_point.call(Vector2.from_angle(TAU * side / _SIDES)))
	return ring


## Triangles that look inward, from the lowest ring up.
func _get_faces(rings: Array[PackedVector3Array]) -> PackedVector3Array:
	var faces: PackedVector3Array = PackedVector3Array()
	for row in rings.size() - 1:
		for side in _SIDES:
			var next: int = (side + 1) % _SIDES
			var a: Vector3 = rings[row + 1][side]
			var b: Vector3 = rings[row + 1][next]
			var c: Vector3 = rings[row][next]
			var d: Vector3 = rings[row][side]
			faces.append_array([a, b, c, a, c, d])
	return faces


func _draw(rings: Array[PackedVector3Array]) -> void:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	for point in _get_faces(rings):
		tool.add_vertex(point)
	tool.generate_normals()
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = DepthsLook.get_giant()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _add_shape(rings: Array[PackedVector3Array]) -> void:
	var shape: ConcavePolygonShape3D = ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(_get_faces(rings))
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	add_child(collider)
