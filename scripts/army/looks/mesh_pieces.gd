class_name MeshPieces
extends RefCounted
## Builds one mesh out of simple shapes: boxes, rods, balls and spikes.
## Bones, graves
## and arrows are made with it. It never makes a body.
##
##   var pieces: MeshPieces = MeshPieces.new()
##   pieces.rod(Vector3.ZERO, Vector3.UP, 0.05, bone_color)
##   mesh_instance.mesh = pieces.commit()
##
## Each vertex keeps its colour, and in UV2.y how much it glows, for
## shaders/bone_prop.gdshader. Set `glow` before adding shapes.

var glow: float = 0.0
## A number kept in UV2.x, for shaders that move the parts of a body.
var part: int = 0

var _vertices: PackedVector3Array = PackedVector3Array()
var _normals: PackedVector3Array = PackedVector3Array()
var _colors: PackedColorArray = PackedColorArray()
var _marks: PackedVector2Array = PackedVector2Array()
var _indices: PackedInt32Array = PackedInt32Array()


## A box around `center`. `turn` is in radians.
func box(center: Vector3, size: Vector3, color: Color, turn: Vector3 = Vector3.ZERO) -> void:
	var shape: BoxMesh = BoxMesh.new()
	shape.size = size
	_add(shape, Transform3D(Basis.from_euler(turn), center), color)


## A six-sided rod between two points. `end_radius` tapers it. Below 0 it
## stays as thick as it starts.
func rod(from: Vector3, to: Vector3, radius: float, color: Color, end_radius: float = -1.0) -> void:
	var shape: CylinderMesh = CylinderMesh.new()
	shape.bottom_radius = radius
	shape.top_radius = radius if end_radius < 0.0 else end_radius
	shape.height = from.distance_to(to)
	shape.radial_segments = 6
	shape.rings = 0
	_add(shape, Transform3D(basis_along(to - from), (from + to) * 0.5), color)


## A bone: a rod with a knob at both ends.
func bone(from: Vector3, to: Vector3, radius: float, color: Color) -> void:
	rod(from, to, radius, color)
	ball(from, Vector3.ONE * radius * 1.6, color)
	ball(to, Vector3.ONE * radius * 1.6, color)


## A ball stretched to `radii`.
func ball(center: Vector3, radii: Vector3, color: Color) -> void:
	var shape: SphereMesh = SphereMesh.new()
	shape.radius = 1.0
	shape.height = 2.0
	shape.radial_segments = 8
	shape.rings = 4
	_add(shape, Transform3D(Basis.from_scale(radii), center), color)


func commit() -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV2] = _marks
	arrays[Mesh.ARRAY_INDEX] = _indices
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _add(shape: PrimitiveMesh, place: Transform3D, color: Color) -> void:
	var source: Array = shape.get_mesh_arrays()
	var first: int = _vertices.size()
	var normal_basis: Basis = place.basis.inverse().transposed()
	var linear: Color = color.srgb_to_linear()
	var shape_vertices: PackedVector3Array = source[Mesh.ARRAY_VERTEX]
	var shape_normals: PackedVector3Array = source[Mesh.ARRAY_NORMAL]
	for n in shape_vertices.size():
		_vertices.append(place * shape_vertices[n])
		_normals.append((normal_basis * shape_normals[n]).normalized())
		_colors.append(linear)
		_marks.append(Vector2(part, glow))
	for index: int in source[Mesh.ARRAY_INDEX]:
		_indices.append(first + index)


## A basis whose up axis points along `direction`.
static func basis_along(direction: Vector3) -> Basis:
	var up: Vector3 = direction.normalized()
	var helper: Vector3 = Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.FORWARD
	var side: Vector3 = helper.cross(up).normalized()
	return Basis(side, up, side.cross(up))
