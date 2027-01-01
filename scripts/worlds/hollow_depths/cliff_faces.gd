class_name CliffFaces
extends RefCounted
## Dresses every cliff of the terraces in blocks of rock with clean planes, so
## that an edge is a line one can read from afar. They follow the ground, so any
## cliff that a plan or a piece makes gets them.
##
##   CliffFaces.build(world)

## The least height worth a block.
const _LEAST: float = 1.9
const _GAP: float = 2.15
const _KINDS: int = 4
const _MOST_RISE: float = 1.2
## How far a block stands back into the cliff.
const _INTO: float = 0.35


static func build(world: WorldFloor) -> void:
	var batches: Array[Array] = []
	for kind in _KINDS:
		batches.append([] as Array[Transform3D])
	var taken: Dictionary = {}
	for n in world.shape.heights.size():
		var at: Vector2 = world.shape.get_place(n) + Vector2.ONE * WorldShape.CELL * 0.5
		if world.shape.get_grade(at) < _MOST_RISE or world.shape.is_pit(at, 1.5) or _is_taken(taken, at):
			continue
		var up: Vector2 = _get_uphill(world.shape, at)
		var high: float = world.shape.get_height(at + up * 1.9)
		var low: float = world.shape.get_height(at - up * 1.9)
		if high - low < _LEAST:
			continue
		taken[Vector2i((at / _GAP).floor())] = at
		batches[world.dice.randi_range(0, _KINDS - 1)].append(_get_block(world, at + up * _INTO, high, low))
	for kind in _KINDS:
		if not batches[kind].is_empty():
			world.add_batch(CaveShapes.get_face(kind), ForestLook.get_rock(), batches[kind])


static func _get_block(world: WorldFloor, at: Vector2, high: float, low: float) -> Transform3D:
	var wide: float = world.dice.randf_range(1.5, 2.3)
	var top: float = high - world.dice.randf_range(0.10, 0.34)
	var turn: Basis = Basis(Vector3.UP, world.dice.randf() * TAU).scaled(Vector3(wide, top - low + 0.4, wide))
	return Transform3D(turn, Vector3(at.x, top, at.y))


static func _get_uphill(shape: WorldShape, at: Vector2) -> Vector2:
	return Vector2(
		shape.get_height(at + Vector2(1.5, 0.0)) - shape.get_height(at - Vector2(1.5, 0.0)),
		shape.get_height(at + Vector2(0.0, 1.5)) - shape.get_height(at - Vector2(0.0, 1.5))).normalized()


static func _is_taken(taken: Dictionary, at: Vector2) -> bool:
	var square: Vector2i = Vector2i((at / _GAP).floor())
	for x in range(-1, 2):
		for z in range(-1, 2):
			var other: Variant = taken.get(square + Vector2i(x, z))
			if other != null and (other as Vector2).distance_to(at) < _GAP:
				return true
	return false
