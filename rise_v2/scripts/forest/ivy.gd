class_name Ivy
extends RefCounted
## Hangs ivy on the old stones. It belongs to the stone it hangs on, so it
## falls and vanishes with it.
##
##   Ivy.hang_on_arch(visual, Vector3(6.6, 7.0, 1.5), 3)
##
## `luck` picks which parts are overgrown. The same number always gives the
## same ivy.

const _LEAF: float = 0.34
const _LUCKS: int = 4

static var _made: Dictionary = {}


## Over one shoulder of an arch of RuinShapes.make_arch().
static func hang_on_arch(stone: Node3D, size: Vector3, luck: int) -> void:
	_add(stone, "arch", size, luck, func(leaves: LeafShapes, side: float) -> void:
		var top: float = size.y * 0.93
		var from: Vector3 = Vector3(side * size.x * 0.52, size.y * 0.62, 0.0)
		var to: Vector3 = Vector3(side * size.x * 0.10, top, 0.0)
		_drape(leaves, from, to, size.z, size.y * 0.42)
		leaves.add_clump(from.lerp(to, 0.45) + Vector3(side * 0.1, size.y * 0.06, 0.0), Vector3(size.x * 0.17, size.y * 0.055, size.z * 0.72), 46, _LEAF))


## Along the highest part of a wall of RuinShapes.make_wall().
static func hang_on_wall(stone: Node3D, size: Vector3, luck: int) -> void:
	_add(stone, "wall", size, luck, func(leaves: LeafShapes, _side: float) -> void:
		var from: Vector3 = Vector3(-size.x * 0.5, size.y * 0.97, 0.0)
		var to: Vector3 = Vector3(-size.x * 0.02, size.y * 0.86, 0.0)
		_drape(leaves, from, to, size.z, size.y * 0.6)
		leaves.add_clump(from.lerp(to, 0.5) + Vector3.UP * 0.12, Vector3(size.x * 0.27, 0.32, size.z * 0.7), 52, _LEAF))


## A cap on a column that hangs down on one side.
static func hang_on_column(stone: Node3D, size: Vector3, luck: int) -> void:
	_add(stone, "column", size, luck, func(leaves: LeafShapes, side: float) -> void:
		var reach: float = size.x * 0.5
		leaves.add_clump(Vector3(reach * 0.2 * side, size.y * 0.97, 0.0), Vector3(reach * 1.25, 0.38, reach * 1.2), 40, _LEAF)
		for n in 3:
			var out: Vector3 = Vector3(side, 0.0, 0.0).rotated(Vector3.UP, (n - 1) * 0.8)
			var along: Vector3 = out.cross(Vector3.UP) * reach * 0.5
			var at: Vector3 = out * reach * 0.98 + Vector3.UP * size.y * 0.95
			leaves.add_curtain(at - along, at + along, size.y * 0.55, out, 3, _LEAF))


## A curtain on both faces.
static func _drape(leaves: LeafShapes, from: Vector3, to: Vector3, depth: float, drop: float) -> void:
	for face: float in [-1.0, 1.0]:
		var out: Vector3 = Vector3(0.0, 0.0, face)
		var strands: int = ceili(from.distance_to(to) / 0.26)
		leaves.add_curtain(from + out * depth * 0.52, to + out * depth * 0.52, drop, out, strands, _LEAF)


static func _add(stone: Node3D, shape: String, size: Vector3, luck: int, grow: Callable) -> void:
	var own: int = posmod(luck, _LUCKS)
	var key: String = "%s%s%d" % [shape, size, own % 2]
	if not _made.has(key):
		var leaves: LeafShapes = LeafShapes.new(0.0, size.y * 1.05)
		grow.call(leaves, 1.0 - 2.0 * (own % 2))
		_made[key] = leaves.make()
	var ivy: MeshInstance3D = MeshInstance3D.new()
	ivy.mesh = _made[key]
	ivy.material_override = ForestLook.get_leaves(true)
	stone.add_child(ivy)
