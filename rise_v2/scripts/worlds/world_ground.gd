class_name WorldGround
extends StaticBody3D
## The ground of a world below the forest, from a WorldShape: what you see and
## what you stand on.
##
## A pit is drawn as a hole with steep rock sides. With `is_floating` nothing
## is drawn below: the land ends in cliffs that hang in the air, and one sees
## the sky under it. Falling in is the job of WorldHazard.
##
## Made by WorldFloor as the node "Ground".

const _POINTS: int = WorldShape.POINTS
const _CELL: float = WorldShape.CELL
const _HALF: float = WorldShape.HALF
## The land is drawn in square pieces of this many cells.
const _PIECE: int = 40
## How far a floating cliff reaches down, and how far it leans in.
const _HANG: float = 13.0
const _LEAN: float = 2.6

var shape: WorldShape
var ground: GroundHeights
var is_floating: bool = false
## For the sides of pits and floating land. Null takes the mood's rock.
var side_material: Material
## A ground shader of the world's own. It gets the same colours and the same
## map as world_ground. Null takes that one.
var ground_shader: Shader


func _ready() -> void:
	_add_shape()
	var material: ShaderMaterial = WorldLook.get_ground()
	if ground_shader != null:
		material = material.duplicate()
		material.shader = ground_shader
	material.set_shader_parameter("paths", shape.make_map())
	material.set_shader_parameter("map_size", WorldShape.SIZE)
	@warning_ignore("integer_division")
	var pieces: int = (_POINTS - 1) / _PIECE
	for x in pieces:
		for z in pieces:
			_add_piece(x * _PIECE, z * _PIECE, material)
	if side_material == null:
		side_material = ForestLook.get_rock()
	_add_sides()


func _add_shape() -> void:
	var heights: PackedFloat32Array = PackedFloat32Array()
	heights.resize(_POINTS * _POINTS)
	for n in heights.size():
		heights[n] = _get_height(n) / _CELL
	var map: HeightMapShape3D = HeightMapShape3D.new()
	map.map_width = _POINTS
	map.map_depth = _POINTS
	map.map_data = heights
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = map
	collider.scale = Vector3.ONE * _CELL
	add_child(collider)


func _get_height(n: int) -> float:
	if shape.pits[n] == 1:
		return WorldShape.BOTTOM
	return shape.heights[n]


func _get_point(x: int, z: int) -> Vector3:
	return Vector3(x * _CELL - _HALF, shape.heights[z * _POINTS + x], z * _CELL - _HALF)


func _is_pit(x: int, z: int) -> bool:
	return shape.pits[z * _POINTS + x] == 1


## Only the cells that are whole land. The rest is the sides.
func _is_land(x: int, z: int) -> bool:
	if x < 0 or z < 0 or x >= _POINTS - 1 or z >= _POINTS - 1:
		return true
	return not (_is_pit(x, z) or _is_pit(x + 1, z) or _is_pit(x, z + 1) or _is_pit(x + 1, z + 1))


func _add_piece(from_x: int, from_z: int, material: Material) -> void:
	var points: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var corners: PackedInt32Array = PackedInt32Array()
	for z in range(from_z, from_z + _PIECE + 1):
		for x in range(from_x, from_x + _PIECE + 1):
			var place: Vector3 = _get_point(x, z)
			points.append(place)
			normals.append(ground.get_normal(place))
			if x < from_x + _PIECE and z < from_z + _PIECE and _is_land(x, z):
				var first: int = (z - from_z) * (_PIECE + 1) + x - from_x
				var below: int = first + _PIECE + 1
				corners.append_array([first, first + 1, below, first + 1, below + 1, below])
	if corners.is_empty():
		return
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = corners
	var piece: ArrayMesh = ArrayMesh.new()
	piece.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_add_mesh(piece, material)


## Rock from every edge of the land down into the pit, or down into the air.
func _add_sides() -> void:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	var count: int = 0
	for z in _POINTS - 1:
		for x in _POINTS - 1:
			if not _is_land(x, z):
				continue
			for side: Array in [[1, 0, Vector2i(x + 1, z), Vector2i(x + 1, z + 1)], [-1, 0, Vector2i(x, z + 1), Vector2i(x, z)], [0, 1, Vector2i(x + 1, z + 1), Vector2i(x, z + 1)], [0, -1, Vector2i(x, z), Vector2i(x + 1, z)]]:
				if not _is_land(x + side[0], z + side[1]):
					_add_side(tool, side[2], side[3], Vector3(side[0], 0.0, side[1]))
					count += 1
	if count == 0:
		return
	tool.generate_normals()
	_add_mesh(tool.commit(), side_material)


func _add_side(tool: SurfaceTool, from: Vector2i, to: Vector2i, out: Vector3) -> void:
	var a: Vector3 = _get_point(from.x, from.y)
	var b: Vector3 = _get_point(to.x, to.y)
	var rows: Array[Vector2] = [Vector2(0.55, -1.2), Vector2(0.9, WorldShape.BOTTOM)]
	if is_floating:
		rows = [Vector2(0.4, -1.6), Vector2(-_LEAN * 0.35, -_HANG * 0.45), Vector2(-_LEAN, -_HANG)]
	var high_a: Vector3 = a
	var high_b: Vector3 = b
	for row in rows:
		var low_a: Vector3 = _get_side_point(a, from, out, row)
		var low_b: Vector3 = _get_side_point(b, to, out, row)
		for point: Vector3 in [high_a, low_a, high_b, high_b, low_a, low_b]:
			tool.add_vertex(point)
		high_a = low_a
		high_b = low_b


## Uneven, but the same for both sides that share it.
func _get_side_point(top: Vector3, at: Vector2i, out: Vector3, row: Vector2) -> Vector3:
	var own: float = 0.5 + 0.5 * sin(at.x * 2.3 + at.y * 3.7 + row.y)
	var place: Vector3 = top + out * row.x * (0.6 + 0.8 * own)
	place.y = top.y + row.y * (0.65 + 0.7 * own)
	if not is_floating and row.y == WorldShape.BOTTOM:
		place.y = WorldShape.BOTTOM
	return place


func _add_mesh(mesh: Mesh, material: Material) -> void:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	add_child(node)
