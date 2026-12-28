class_name StoneBridge
extends StaticBody3D
## An old stone bridge over the river: a paved deck, and on each side a rail
## with posts, small pillars and a handrail that rises to the middle.
##
## Its origin is the middle of the deck, level with the banks. It runs along
## z. The deck you walk on is flat, so that the swarm's map agrees with it.

const _DECK: float = 0.7
const _RAIL_WIDTH: float = 0.7
const _RAIL_HEIGHT: float = 1.1
## How far the handrail rises to the middle.
const _RISE: float = 0.55
const _PILLARS: int = 12
const _POSTS: int = 4

## The width of the deck, and its length from bank to bank.
@export var size: Vector2 = Vector2(6.0, 15.4)


func _ready() -> void:
	_add_box(Vector3(0.0, 0.05 - _DECK * 0.5, 0.0), Vector3(size.x, _DECK, size.y))
	for side: float in [-1.0, 1.0]:
		_add_box(Vector3(side * _get_rail(), _RAIL_HEIGHT * 0.5 - 0.2, 0.0), Vector3(_RAIL_WIDTH, _RAIL_HEIGHT, size.y))
	var visual: MeshInstance3D = MeshInstance3D.new()
	visual.mesh = _make_mesh()
	visual.material_override = ForestLook.get_masonry()
	add_child(visual)


func _get_rail() -> float:
	return size.x * 0.5 + 0.4


func _add_box(at: Vector3, extent: Vector3) -> void:
	var box: BoxShape3D = BoxShape3D.new()
	box.size = extent
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = box
	collider.position = at
	add_child(collider)


func _make_mesh() -> ArrayMesh:
	var blocks: MeshBlocks = MeshBlocks.new()
	blocks.add_box(Vector3(0.0, 0.05 - _DECK * 0.5, 0.0), Vector3(size.x + 1.5, _DECK, size.y))
	for side: float in [-1.0, 1.0]:
		_add_rail(blocks, side * _get_rail())
		# The arch that carries it, seen from the river.
		for n in 9:
			var share: float = (n + 0.5) / 9.0 * 2.0 - 1.0
			var drop: float = 0.3 + 1.7 * share * share
			blocks.add_box(Vector3(side * (size.x * 0.5 + 0.55), -0.3 - drop * 0.5, share * size.y * 0.42), Vector3(0.5, drop, size.y * 0.1))
	return blocks.make()


func _add_rail(blocks: MeshBlocks, x: float) -> void:
	blocks.add_box(Vector3(x, 0.14, 0.0), Vector3(0.62, 0.3, size.y))
	for n in _PILLARS:
		var share: float = (n + 0.5) / _PILLARS
		var z: float = (share - 0.5) * size.y
		var next: float = (share + 0.5 / _PILLARS - 0.5) * size.y
		var last: float = (share - 0.5 / _PILLARS - 0.5) * size.y
		blocks.add_box(Vector3(x, 0.25 + _get_height(z) * 0.5 - 0.1, z), Vector3(0.24, _get_height(z) - 0.2, 0.24))
		blocks.add_limb(Vector3(x, _get_height(last) + 0.12, last), Vector3(x, _get_height(next) + 0.12, next), 0.27, 0.27, 6)
	for n in _POSTS:
		var z: float = (float(n) / (_POSTS - 1) - 0.5) * (size.y - 0.4)
		var top: float = _get_height(z) + 0.5
		blocks.add_box(Vector3(x, top * 0.5 - 0.2, z), Vector3(0.62, top + 0.4, 0.62))
		blocks.add_box(Vector3(x, top + 0.05, z), Vector3(0.78, 0.16, 0.78))
		blocks.add_drum(Vector3(x, top + 0.12, z), 0.16, 0.27, 0.2, 7)
		blocks.add_drum(Vector3(x, top + 0.32, z), 0.27, 0.1, 0.24, 7)


func _get_height(z: float) -> float:
	return 0.82 + _RISE * cos(PI * z / size.y)
