class_name SwordForge
extends RefCounted
## The shapes of the swords that fly, circle and fall in the Blade school.
##
##   var mesh: ArrayMesh = SwordForge.get_mesh(SwordForge.Shape.WINGED)
##
## Every sword points along -Z. Its guard is at 0 and its blade is 1 m long, so
## the scale of the node is the length of the blade in meters. Use SpiritSword
## for one that is painted and can appear and break.
##
## For the shaders, each corner also says what it is:
##   UV.x    0 at the cutting edge, 1 at the ridge
##   UV.y    0 at the guard, 1 at the point
##   UV2.x   0 for the blade, 1 for guard, grip and pommel
##   COLOR   the way outward, for the outline

enum Shape {
	## Broad and straight, with a guard like two wings. Blade Barrage.
	WINGED,
	## Narrow at the guard and broad near the point. Flying Sword, Blade Orbit.
	LEAF,
	## A great sword with a horned guard.
	GREAT,
	## Long, thin and bent.
	KATANA,
}

const _THICKNESS: float = 0.026
const _GUARD_THICKNESS: float = 0.034
const _GRIP: float = 0.024

## How each blade narrows: distance from the guard, half its width, and how far
## it is bent aside.
const _BLADES: Array = [
	[Vector3(0.0, 0.066, 0.0), Vector3(0.06, 0.086, 0.0), Vector3(0.5, 0.08, 0.0), Vector3(0.8, 0.072, 0.0), Vector3(0.92, 0.046, 0.0), Vector3(1.0, 0.0, 0.0)],
	[Vector3(0.0, 0.046, 0.0), Vector3(0.12, 0.05, 0.0), Vector3(0.35, 0.078, 0.0), Vector3(0.6, 0.112, 0.0), Vector3(0.78, 0.1, 0.0), Vector3(0.92, 0.052, 0.0), Vector3(1.0, 0.0, 0.0)],
	[Vector3(0.0, 0.11, 0.0), Vector3(0.05, 0.08, 0.0), Vector3(0.2, 0.104, 0.0), Vector3(0.28, 0.086, 0.0), Vector3(0.7, 0.094, 0.0), Vector3(0.88, 0.078, 0.0), Vector3(1.0, 0.0, 0.0)],
	[Vector3(0.0, 0.042, 0.0), Vector3(0.25, 0.042, 0.007), Vector3(0.5, 0.041, 0.026), Vector3(0.75, 0.038, 0.058), Vector3(0.93, 0.032, 0.09), Vector3(1.0, 0.0, 0.108)],
]
## The right half of each guard, from the blade to the grip. x is to the side,
## y toward the grip.
const _GUARDS: Array = [
	[Vector2(0.0, -0.05), Vector2(0.08, -0.025), Vector2(0.16, -0.07), Vector2(0.26, -0.17), Vector2(0.225, -0.04), Vector2(0.16, 0.035), Vector2(0.06, 0.065), Vector2(0.0, 0.08)],
	[Vector2(0.0, -0.04), Vector2(0.06, -0.055), Vector2(0.14, -0.11), Vector2(0.125, -0.02), Vector2(0.18, 0.045), Vector2(0.07, 0.045), Vector2(0.0, 0.07)],
	[Vector2(0.0, -0.14), Vector2(0.06, -0.06), Vector2(0.13, -0.1), Vector2(0.24, -0.22), Vector2(0.29, -0.08), Vector2(0.25, 0.035), Vector2(0.15, 0.02), Vector2(0.18, 0.11), Vector2(0.06, 0.075), Vector2(0.0, 0.11)],
	[Vector2(0.0, -0.022), Vector2(0.07, -0.018), Vector2(0.085, 0.0), Vector2(0.07, 0.018), Vector2(0.0, 0.022)],
]
const _GRIP_ENDS: Array[float] = [0.31, 0.25, 0.4, 0.36]

static var _meshes: Dictionary = {}


static func get_mesh(shape: Shape) -> ArrayMesh:
	if not _meshes.has(shape):
		_meshes[shape] = _forge(shape)
	return _meshes[shape]


static func _forge(shape: Shape) -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# No smoothing: every face is one flat tone.
	tool.set_smooth_group(-1)
	_add_blade(tool, _BLADES[shape])
	_add_guard(tool, _GUARDS[shape])
	_add_rod(tool, 0.04, _GRIP_ENDS[shape], _GRIP, _GRIP)
	_add_rod(tool, _GRIP_ENDS[shape], _GRIP_ENDS[shape] + 0.035, _GRIP, _GRIP * 2.1)
	_add_rod(tool, _GRIP_ENDS[shape] + 0.035, _GRIP_ENDS[shape] + 0.085, _GRIP * 2.1, 0.0)
	tool.generate_normals()
	return tool.commit()


## Four faces between each two places along the blade.
static func _add_blade(tool: SurfaceTool, places: Array) -> void:
	tool.set_uv2(Vector2.ZERO)
	for n in places.size() - 1:
		var near: Vector3 = places[n]
		var far: Vector3 = places[n + 1]
		var middle: Vector3 = Vector3((near.z + far.z) * 0.5, 0.0, -(near.x + far.x) * 0.5)
		for side: float in [-1.0, 1.0]:
			for face: float in [-1.0, 1.0]:
				var corners: Array = [
					_blade_corner(near, side, 0.0), _blade_corner(near, 0.0, face),
					_blade_corner(far, 0.0, face), _blade_corner(far, side, 0.0)]
				_add_triangle(tool, [corners[0], corners[1], corners[2]], middle)
				if far.y > 0.0:
					_add_triangle(tool, [corners[0], corners[2], corners[3]], middle)


## A corner is its place, the way outward and its UV.
static func _blade_corner(place: Vector3, side: float, face: float) -> Array:
	var thickness: float = _THICKNESS * clampf(place.y / 0.05, 0.0, 1.0)
	var way: Vector3 = Vector3(side, face, 0.0)
	if place.y <= 0.0:
		way = Vector3.FORWARD
	return [Vector3(place.z + side * place.y, face * thickness, -place.x), way, Vector2(absf(face), place.x)]


## A flat plate, cut out along its border.
static func _add_guard(tool: SurfaceTool, half: Array) -> void:
	tool.set_uv2(Vector2.RIGHT)
	var border: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in half:
		border.append(point)
	for n in range(half.size() - 2, 0, -1):
		border.append(Vector2(-half[n].x, half[n].y))
	var triangles: PackedInt32Array = Geometry2D.triangulate_polygon(border)
	for face: float in [-1.0, 1.0]:
		for n in range(0, triangles.size(), 3):
			var corners: Array = []
			for step in 3:
				corners.append(_guard_corner(border[triangles[n + step]], face))
			_add_triangle(tool, corners, corners[0][0] + Vector3.DOWN * face)
	for n in border.size():
		var here: Vector2 = border[n]
		var next: Vector2 = border[(n + 1) % border.size()]
		var along: Vector2 = (next - here).normalized()
		# Inward is to the one side of the border all the way round.
		var inward: Vector2 = Vector2(along.y, -along.x)
		if Geometry2D.is_point_in_polygon((here + next) * 0.5 - inward * 0.004, border):
			inward = -inward
		var middle: Vector3 = Vector3((here.x + next.x) * 0.5 + inward.x, 0.0, (here.y + next.y) * 0.5 + inward.y)
		_add_triangle(tool, [_guard_corner(here, -1.0), _guard_corner(here, 1.0), _guard_corner(next, 1.0)], middle)
		_add_triangle(tool, [_guard_corner(here, -1.0), _guard_corner(next, 1.0), _guard_corner(next, -1.0)], middle)


static func _guard_corner(point: Vector2, face: float) -> Array:
	return [Vector3(point.x, face * _GUARD_THICKNESS, point.y), Vector3(signf(point.x), face, signf(point.y)), Vector2(0.5, 0.0)]


static func _add_rod(tool: SurfaceTool, from: float, to: float, wide_from: float, wide_to: float) -> void:
	tool.set_uv2(Vector2.RIGHT)
	var middle: Vector3 = Vector3(0.0, 0.0, (from + to) * 0.5)
	var ways: Array[Vector3] = [Vector3.RIGHT, Vector3.UP, Vector3.LEFT, Vector3.DOWN]
	for n in 4:
		var one: Vector3 = ways[n]
		var two: Vector3 = ways[(n + 1) % 4]
		var corners: Array = [
			[one * wide_from + Vector3.BACK * from, one, Vector2(0.5, 0.0)], [two * wide_from + Vector3.BACK * from, two, Vector2(0.5, 0.0)],
			[two * wide_to + Vector3.BACK * to, two, Vector2(0.5, 0.0)], [one * wide_to + Vector3.BACK * to, one, Vector2(0.5, 0.0)]]
		_add_triangle(tool, [corners[0], corners[1], corners[2]], middle)
		if wide_to > 0.0:
			_add_triangle(tool, [corners[0], corners[2], corners[3]], middle)


## Adds a triangle that faces away from `middle`.
static func _add_triangle(tool: SurfaceTool, corners: Array, middle: Vector3) -> void:
	var face: Plane = Plane(corners[0][0], corners[1][0], corners[2][0])
	if face.normal.dot(corners[0][0] - middle) < 0.0:
		corners = [corners[0], corners[2], corners[1]]
	for corner: Array in corners:
		var way: Vector3 = (corner[1] as Vector3).normalized() * 0.5 + Vector3.ONE * 0.5
		tool.set_color(Color(way.x, way.y, way.z))
		tool.set_uv(corner[2])
		tool.add_vertex(corner[0])
