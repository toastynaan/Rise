class_name StoneSet
extends RefCounted
## Many blocks of one material in one draw call and one solid body: retaining
## walls, stairs, copings, plinths. Nothing breaks them. For walls that break
## use WorldMason.
##
##   var stones: StoneSet = StoneSet.new()
##   stones.add(Vector3(0, 1, 0), Vector3(4, 2, 1))
##   stones.add_face(top_from, top_to, 9.0, 1.5)
##   stones.finish(world, "Quay", CryptLook.get_stone())

static var _cube: Mesh

var _transforms: Array[Transform3D] = []
var _solids: Array[Transform3D] = []


## A block around `middle`.
func add(middle: Vector3, size: Vector3, turn: Basis = Basis.IDENTITY, is_solid: bool = true) -> void:
	var block: Transform3D = Transform3D(turn.orthonormalized() * Basis.from_scale(size), middle)
	_transforms.append(block)
	if is_solid:
		_solids.append(block)


## A wall that hangs down from the line between two places. The line is the
## middle of its top.
func add_face(from: Vector3, to: Vector3, depth: float, thickness: float, is_solid: bool = true) -> void:
	var way: Vector3 = to - from
	if way.length() < 0.01:
		return
	var turn: Basis = Basis.looking_at(way.normalized(), Vector3.UP)
	add((from + to) * 0.5 - turn.y * depth * 0.5, Vector3(thickness, depth, way.length()), turn, is_solid)


func is_empty() -> bool:
	return _transforms.is_empty()


func finish(world: WorldFloor, node_name: String, material: Material, casts_shadow: bool = true) -> MultiMeshInstance3D:
	if _cube == null:
		var blocks: MeshBlocks = MeshBlocks.new()
		blocks.add_box(Vector3.ZERO, Vector3.ONE)
		_cube = blocks.make()
	if _transforms.is_empty():
		return null
	var batch: MultiMeshInstance3D = world.add_batch(_cube, material, _transforms, casts_shadow)
	if not _solids.is_empty():
		world.add(_make_body(), node_name)
	return batch


func _make_body() -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	for solid in _solids:
		var box: BoxShape3D = BoxShape3D.new()
		box.size = solid.basis.get_scale()
		var collider: CollisionShape3D = CollisionShape3D.new()
		collider.shape = box
		collider.transform = Transform3D(solid.basis.orthonormalized(), solid.origin)
		body.add_child(collider)
	return body
