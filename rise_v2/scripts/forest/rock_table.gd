class_name RockTable
extends StaticBody3D
## A rock with a flat top to land on. The great chest stands at the end of a
## row of them, as far apart as the player can jump at speed. The swarm can
## climb it.
##
## Its origin is the middle of its foot. `size` is its width, height and
## depth. Keep it under 2.5 m high, or nobody can follow the player there.

const _CORNERS: int = 9
const _LIP: float = 0.35

@export var size: Vector3 = Vector3(7.0, 2.2, 7.0)


func _ready() -> void:
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size + Vector3.UP * 1.0
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = box
	# It reaches into the ground, which may slope.
	collider.position.y = size.y * 0.5 - 0.5
	add_child(collider)
	var visual: MeshInstance3D = MeshInstance3D.new()
	visual.mesh = _make_mesh()
	visual.material_override = ForestLook.get_rock()
	add_child(visual)


func _make_mesh() -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	for n in _CORNERS:
		var top: Array[Vector3] = [_get_corner(n, 1.0, size.y), _get_corner(n + 1, 1.0, size.y)]
		var edge: Array[Vector3] = [_get_corner(n, 1.06, size.y - _LIP), _get_corner(n + 1, 1.06, size.y - _LIP)]
		var foot: Array[Vector3] = [_get_corner(n, 1.22, -1.0), _get_corner(n + 1, 1.22, -1.0)]
		for corner: Vector3 in [Vector3.UP * size.y, top[0], top[1], top[0], edge[1], top[1], top[0], edge[0], edge[1], edge[0], foot[1], edge[1], edge[0], foot[0], foot[1]]:
			tool.add_vertex(corner)
	tool.generate_normals()
	return tool.commit()


func _get_corner(n: int, out: float, height: float) -> Vector3:
	var angle: float = TAU * (n % _CORNERS) / _CORNERS
	var uneven: float = 0.56 + 0.05 * sin((n % _CORNERS) * 2.3 + size.x)
	return Vector3(cos(angle) * size.x * uneven * out, height, sin(angle) * size.z * uneven * out)
