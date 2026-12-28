class_name RockPieces
extends RefCounted
## Throws the pieces of a rock that broke, as WallChunks. They hurt enemies
## they fly into.
##
##   RockPieces.throw(self, middle, 1.7, 12, push)

const _FORCE: float = 9.0
const _DAMAGE: float = 40.0


## `radius` is how wide the rock was. `push` is how fast it was going.
static func throw(source: Node, middle: Vector3, radius: float, count: int, push: Vector3 = Vector3.ZERO, material: Material = ForestLook.get_rock()) -> void:
	var level: Node = Level.of(source)
	for n in count:
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3(randf_range(0.35, 0.7), randf_range(0.3, 0.6), randf_range(0.35, 0.7)) * radius * 0.7
		box.material = material
		var piece: MeshInstance3D = MeshInstance3D.new()
		piece.mesh = box
		level.add_child(piece)
		var out: Vector3 = Vector3(randf_range(-1.0, 1.0), randf_range(-0.6, 1.0), randf_range(-1.0, 1.0)) * radius * 0.7
		piece.global_position = middle + out
		piece.rotation = Vector3(randf(), randf(), randf()) * TAU
		# From behind, if it was moving, so that the pieces fly on.
		WallChunk.launch(piece, middle - push.normalized() * radius, _FORCE + push.length(), _DAMAGE)
