class_name ForestGround
extends StaticBody3D
## The floor of the forest: hills with the river cut between them.
##
## The part you see is a grid of points with a hole along the river, plus the
## two banks and the bed. The part you stand on is a height map on the same
## grid, which is also the swarm's, so that NavGrid and the feet agree. The
## hills come from `ground`, shaped by tools/forest_hills.gd.
##
## `paths` is the map of worn ground, drawn by tools/build_forest.gd.

const SIZE: float = 240.0
const _CELL: float = 1.5
const _POINTS: int = 161
## How far the visible ground runs on past the edge of the map.
const _MARGIN: float = 30.0
const _BANK_STEP: float = 2.0
## The land is drawn in square pieces of this many cells.
const _PIECE: int = 40
const _PIECES: int = 5

@export var paths: Texture2D
@export var ground: GroundHeights


func _ready() -> void:
	_add_shape()
	_add_ground()
	_add_bed()


func _add_shape() -> void:
	var heights: PackedFloat32Array = PackedFloat32Array()
	heights.resize(_POINTS * _POINTS)
	for z in _POINTS:
		for x in _POINTS:
			var place: Vector3 = Vector3(x * _CELL - SIZE * 0.5, 0.0, z * _CELL - SIZE * 0.5)
			heights[z * _POINTS + x] = (ground.get_height(place) + RiverLine.get_height(place)) / _CELL
	var shape: HeightMapShape3D = HeightMapShape3D.new()
	shape.map_width = _POINTS
	shape.map_depth = _POINTS
	shape.map_data = heights
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.scale = Vector3.ONE * _CELL
	add_child(collider)


func _add_ground() -> void:
	var material: ShaderMaterial = ForestLook.get_ground()
	material.set_shader_parameter("paths", paths)
	material.set_shader_parameter("map_size", SIZE)
	for x in _PIECES:
		for z in _PIECES:
			var corner: Vector3 = Vector3(x * _PIECE, 0.0, z * _PIECE) * _CELL - Vector3(1.0, 0.0, 1.0) * (SIZE * 0.5 + _MARGIN)
			var piece: ArrayMesh = _make_piece(corner)
			piece.surface_set_material(0, material)
			_add_mesh(piece)


func _make_piece(corner: Vector3) -> ArrayMesh:
	var points: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var corners: PackedInt32Array = PackedInt32Array()
	for z in _PIECE + 1:
		for x in _PIECE + 1:
			var place: Vector3 = corner + Vector3(x, 0.0, z) * _CELL
			points.append(ground.put(place))
			normals.append(ground.get_normal(place))
			if x < _PIECE and z < _PIECE:
				var first: int = z * (_PIECE + 1) + x
				var below: int = first + _PIECE + 1
				corners.append_array([first, first + 1, below, first + 1, below + 1, below])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = corners
	var piece: ArrayMesh = ArrayMesh.new()
	piece.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return piece


## The banks and the bed, as one strip that follows the river.
func _add_bed() -> void:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides: Array[float] = [-1.0, -(1.0 - RiverLine.BANK / RiverLine.HALF_WIDTH), 1.0 - RiverLine.BANK / RiverLine.HALF_WIDTH, 1.0]
	var depths: Array[float] = [0.0, -RiverLine.DEPTH, -RiverLine.DEPTH, 0.0]
	var end: float = SIZE * 0.5 + _MARGIN
	var x: float = -end
	while x < end:
		for part in 3:
			var corners: Array[Vector3] = [
				_get_bank(x, sides[part], depths[part]), _get_bank(x + _BANK_STEP, sides[part], depths[part]),
				_get_bank(x + _BANK_STEP, sides[part + 1], depths[part + 1]), _get_bank(x, sides[part + 1], depths[part + 1])]
			for n: int in [0, 1, 2, 0, 2, 3]:
				tool.add_vertex(corners[n])
		x += _BANK_STEP
	tool.generate_normals()
	tool.set_material(ForestLook.get_rock())
	_add_mesh(tool.commit())


func _get_bank(x: float, side: float, height: float) -> Vector3:
	var place: Vector3 = Vector3(x, height, RiverLine.get_middle(x) + side * RiverLine.HALF_WIDTH)
	# The top of the bank meets the land, which rises at the places to leap.
	if absf(side) > 0.99:
		place.y += ground.get_height(place)
	return place


func _add_mesh(mesh: Mesh) -> void:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	add_child(node)
