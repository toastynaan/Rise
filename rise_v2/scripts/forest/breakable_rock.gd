class_name BreakableRock
extends BreakableWall
## Rock and ruins of the forest that break when they are hit hard enough:
## great rocks, standing stones, arches and old walls. It bursts into flying
## pieces, leaves rubble, and what was under it is the player's.
##
## Its origin is the middle of its foot and `size` is the box it fills. The
## dark cracks are the same on everything that breaks.

enum Shape {
	## A great rock.
	LUMP,
	## A tall stone that leans a little.
	STONE,
	## Two posts with the rest of a round arch on them.
	ARCH,
	## A piece of an old wall, broken off at the top.
	WALL,
}

const _PIECES: int = 14

@export var shape: Shape = Shape.LUMP
## Experience under it. It lies there as orbs.
@export var find: int = 0

var _visual: MeshInstance3D
var _mesh: ArrayMesh


func _ready() -> void:
	color = Color(0.70, 0.62, 0.49)
	_mesh = _make_mesh()
	super()


func _build_chunk_meshes() -> void:
	_visual = MeshInstance3D.new()
	_visual.mesh = _mesh
	_visual.transform = _get_place_in_box()
	_visual.material_override = ForestLook.get_cracked_rock()
	add_child(_visual)
	if shape == Shape.ARCH or shape == Shape.WALL:
		_overgrow()
	_visual.set_instance_shader_parameter("chunk_offset", global_position.posmod(16.0))


## Ruins show the stones they were laid with, and ivy hangs on them.
func _overgrow() -> void:
	_visual.material_override = ForestLook.get_ruin()
	var luck: int = roundi(global_position.x + global_position.z)
	if shape == Shape.ARCH:
		Ivy.hang_on_arch(_visual, size, luck)
	else:
		Ivy.hang_on_wall(_visual, size, luck)


## A great rock is a lump one unit wide. The other shapes are made to size.
func _get_place_in_box() -> Transform3D:
	if shape == Shape.LUMP:
		return Transform3D(Basis.from_scale(size * Vector3(1.1, 1.16, 1.1)), Vector3.UP * size.y * 0.42)
	return Transform3D.IDENTITY


func _add_collider() -> void:
	if shape != Shape.ARCH:
		var hull: ConvexPolygonShape3D = ConvexPolygonShape3D.new()
		hull.points = _get_place_in_box() * _mesh.get_faces()
		_collider = CollisionShape3D.new()
		_collider.shape = hull
		add_child(_collider)
		return
	# Two posts, so that everyone can walk through.
	for side: float in [-1.0, 1.0]:
		var box: BoxShape3D = BoxShape3D.new()
		box.size = Vector3(size.x * 0.2, size.y * 0.6, size.z)
		_collider = CollisionShape3D.new()
		_collider.shape = box
		_collider.position = Vector3(side * size.x * 0.4, size.y * 0.3, 0.0)
		add_child(_collider)


func _throw_pieces(origin: Vector3, force: float) -> void:
	for child in get_children():
		if child is CollisionShape3D:
			child.set_deferred("disabled", true)
	_visual.visible = false
	var middle: Vector3 = to_global(Vector3.UP * size.y * 0.45)
	RockPieces.throw(self, middle, maxf(size.x, size.y) * 0.4, _PIECES, (middle - origin).slide(Vector3.UP).normalized() * force * 0.5)
	ForestRemains.scatter(self, global_position, maxf(size.x, size.z) * 1.7, roundi(size.length() * 2.0))
	_give_find()


func _give_find() -> void:
	var orbs: XpOrbs = get_tree().get_first_node_in_group(XpOrbs.GROUP) as XpOrbs
	if find > 0 and orbs != null:
		orbs.add_burst(global_position + Vector3.UP, find, clampi(find / 3, 1, 8))


func _make_mesh() -> ArrayMesh:
	match shape:
		Shape.STONE:
			return RuinShapes.make_stone(size)
		Shape.ARCH:
			return RuinShapes.make_arch(size)
		Shape.WALL:
			return RuinShapes.make_wall(size)
	return RockShapes.get_lump(0.8)
