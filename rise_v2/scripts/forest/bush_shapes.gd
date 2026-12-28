class_name BushShapes
extends RefCounted
## The meshes of the bushes and ferns, each made once. See ForestBushes.

const _LEAF: float = 0.26
const _FLOWERS: int = 9

static var _made: Dictionary = {}


static func make(kind: ForestBushes.Kind) -> ArrayMesh:
	if not _made.has(kind):
		_made[kind] = _build(kind)
	return _made[kind]


static func _build(kind: ForestBushes.Kind) -> ArrayMesh:
	var leaves: LeafShapes = LeafShapes.new(-0.1, 1.15)
	if kind == ForestBushes.Kind.FERN:
		for n in 9:
			var way: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * n / 9.0)
			leaves.add_frond(way * 0.05, way, 0.85 + 0.2 * (n % 3), 0.30)
		return leaves.make()
	leaves.add_clump(Vector3(0.0, 0.42, 0.0), Vector3(0.85, 0.66, 0.80), 96, _LEAF)
	leaves.add_clump(Vector3(0.62, 0.28, 0.30), Vector3(0.55, 0.46, 0.55), 46, _LEAF)
	leaves.add_clump(Vector3(-0.50, 0.30, -0.36), Vector3(0.62, 0.50, 0.56), 50, _LEAF)
	if kind == ForestBushes.Kind.BLOOM:
		for n in _FLOWERS:
			var out: Vector3 = Vector3(cos(n * 2.4), 0.45 + 0.11 * n, sin(n * 2.4)).normalized()
			leaves.add_flower(Vector3(0.0, 0.42, 0.0) + out * Vector3(0.92, 0.74, 0.88), out, 0.17)
	return leaves.make()
