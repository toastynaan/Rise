class_name YardGround
extends StaticBody3D
## The ground of the movement yard: what you see and what you stand on, both
## from the same heights.
##
## Attach to a StaticBody3D in the yard. `ground` is shaped by
## tools/movement_yard_shape.gd. The swarm's NavGrid reads the same one.
##
## The colour says how the ground will carry a slide: cold where it is level,
## warm where it slopes, dark on cliffs and in the pits.

const _STONE: Shader = preload("res://shaders/stone.gdshader")
enum _Kind { LEVEL, SLOPE, DARK }
const _KINDS: int = 3
## Steeper than the first counts as a slope, steeper than the second as a
## cliff. 1 is level.
const _SLOPE_FROM: float = 0.985
const _CLIFF_FROM: float = 0.7
## Lower than this is not drawn: the drop around the yard.
const _LOWEST: float = -20.0
## Level or evenly sloping ground is drawn in squares of this many cells.
const _BLOCK: int = 4

@export var ground: GroundHeights
## The pits under the gaps. Ground inside it is drawn dark.
@export var pits: AABB
@export var level_color: Color = Color(0.17, 0.20, 0.23)
@export var slope_color: Color = Color(0.31, 0.23, 0.155)
@export var dark_color: Color = Color(0.055, 0.065, 0.10)

## The corners of the triangles of each kind.
var _faces: Array[PackedVector3Array] = []
var _normals: Array[PackedVector3Array] = []


func _ready() -> void:
	_add_shape()
	for kind in _KINDS:
		_faces.append(PackedVector3Array())
		_normals.append(PackedVector3Array())
	for z in range(0, ground.points - 1, _BLOCK):
		for x in range(0, ground.points - 1, _BLOCK):
			_draw_block(x, z)
	_add_mesh()


func _add_shape() -> void:
	var heights: PackedFloat32Array = ground.heights.duplicate()
	for n in heights.size():
		heights[n] /= ground.cell
	var shape: HeightMapShape3D = HeightMapShape3D.new()
	shape.map_width = ground.points
	shape.map_depth = ground.points
	shape.map_data = heights
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.scale = Vector3.ONE * ground.cell
	add_child(collider)


func _draw_block(x: int, z: int) -> void:
	if _is_even(x, z):
		_draw_square(x, z, _BLOCK)
		return
	for part in _BLOCK * _BLOCK:
		@warning_ignore("integer_division")
		_draw_square(x + part % _BLOCK, z + part / _BLOCK, 1)


## True if the whole block lies in one plane.
func _is_even(x: int, z: int) -> bool:
	var first: Vector3 = _get_point(x, z)
	var step_x: float = (_get_point(x + _BLOCK, z).y - first.y) / _BLOCK
	var step_z: float = (_get_point(x, z + _BLOCK).y - first.y) / _BLOCK
	for row in _BLOCK + 1:
		for column in _BLOCK + 1:
			var expected: float = first.y + step_x * column + step_z * row
			if absf(_get_point(x + column, z + row).y - expected) > 0.0001:
				return false
	return true


func _draw_square(x: int, z: int, size: int) -> void:
	var a: Vector3 = _get_point(x, z)
	var b: Vector3 = _get_point(x + size, z)
	var c: Vector3 = _get_point(x + size, z + size)
	var d: Vector3 = _get_point(x, z + size)
	if minf(minf(a.y, b.y), minf(c.y, d.y)) < _LOWEST:
		return
	var normal: Vector3 = (d - b).cross(c - a).normalized()
	var kind: _Kind = _get_kind((a + c) * 0.5, normal)
	_faces[kind].append_array([a, b, c, a, c, d])
	for n in 6:
		_normals[kind].append(normal)


func _get_kind(middle: Vector3, normal: Vector3) -> _Kind:
	if normal.y < _CLIFF_FROM or pits.has_point(middle):
		return _Kind.DARK
	if normal.y < _SLOPE_FROM:
		return _Kind.SLOPE
	return _Kind.LEVEL


func _get_point(x: int, z: int) -> Vector3:
	var middle: float = (ground.points - 1) * 0.5
	return Vector3((x - middle) * ground.cell, ground.heights[z * ground.points + x], (z - middle) * ground.cell)


func _add_mesh() -> void:
	var colors: Array[Color] = [level_color, slope_color, dark_color]
	var mesh: ArrayMesh = ArrayMesh.new()
	for kind in _KINDS:
		if _faces[kind].is_empty():
			continue
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _faces[kind]
		arrays[Mesh.ARRAY_NORMAL] = _normals[kind]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = _STONE
		material.set_shader_parameter("stone_color", colors[kind])
		material.set_shader_parameter("stain", 0.0)
		material.set_shader_parameter("slab_size", Vector2(2.0, 2.0))
		mesh.surface_set_material(mesh.get_surface_count() - 1, material)
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	add_child(node)
