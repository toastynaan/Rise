class_name KingdomShapes
extends RefCounted
## The meshes of the city: pieces of walls with windows, roofs, gables, towers
## and statues. Each stands on its origin, is made once, and brings its own
## materials, so that one node draws stone and ivy together.
##
## Walls run along x and look to both sides of z.

## How a piece of a wall looks.
enum Wall { PLAIN, WINDOW, BROKEN, TOP, TOP_WINDOW, TOP_BROKEN }

const _IVY_LEAF: float = 0.36
const _HEAVY: Array[Wall] = [Wall.PLAIN, Wall.WINDOW, Wall.BROKEN]

static var _made: Dictionary = {}


## A piece of a wall. `side` hangs ivy on its left (-1) or right end (1), or
## none (0).
static func get_wall(kind: Wall, size: Vector3, side: int) -> ArrayMesh:
	return _get_made("wall %d %s %d" % [kind, size, side], func() -> ArrayMesh:
		var blocks: MeshBlocks = MeshBlocks.new()
		_lay_wall(blocks, kind, size)
		var mesh: ArrayMesh = _join([[blocks.make(), KingdomLook.get_stone()]])
		if side != 0:
			_add_ivy(mesh, size, side)
		return mesh)


## One slope of a roof. It rises from its eave at +z to its ridge at -z.
static func get_roof(size: Vector3, holes: int) -> ArrayMesh:
	return _get_made("roof %s %d" % [size, holes], func() -> ArrayMesh:
		var tiles: MeshBlocks = MeshBlocks.new()
		var beams: MeshBlocks = MeshBlocks.new()
		var slope: float = atan2(size.y, size.z)
		var turn: Basis = Basis(Vector3.RIGHT, slope)
		var length: float = Vector2(size.y, size.z).length()
		var rows: int = 6
		var parts: int = maxi(roundi(size.x / 1.5), 1)
		for row in rows:
			for part in parts:
				if (row * 7 + part * 5 + holes) % 11 < holes and row > 0:
					continue
				var along: float = (row + 0.5) / rows
				var place: Vector3 = Vector3((part + 0.5) * size.x / parts - size.x * 0.5, size.y * along + 0.06 * (part % 2), size.z * (0.5 - along))
				tiles.add_box(place, Vector3(size.x / parts * 0.985, 0.22, length / rows * 1.10), turn * Basis(Vector3.RIGHT, -0.07))
		for part in parts + 1:
			beams.add_box(Vector3(part * size.x / parts - size.x * 0.5, size.y * 0.5 - 0.24, 0.0), Vector3(0.2, 0.26, length), turn)
		return _join([[tiles.make(), KingdomLook.get_roof()], [beams.make(), ForestLook.get_flat(KingdomLook.WOOD)]]))


## The stepped end of a house, over a wall as wide as `size.x`.
static func get_gable(size: Vector3) -> ArrayMesh:
	return _get_made("gable %s" % size, func() -> ArrayMesh:
		var blocks: MeshBlocks = MeshBlocks.new()
		var steps: int = 4
		for n in steps:
			var wide: float = size.x * (1.0 - float(n) / steps) + 0.35
			blocks.add_box(Vector3(0.0, (n + 0.5) * size.y / steps, 0.0), Vector3(wide, size.y / steps, size.z))
			blocks.add_box(Vector3(0.0, (n + 1.0) * size.y / steps, 0.0), Vector3(wide + 0.25, 0.16, size.z * 1.18))
		return _join([[blocks.make(), KingdomLook.get_stone()]]))


## A watchtower with a gallery, battlements and a pointed roof.
static func get_tower(size: Vector3, has_roof: bool) -> ArrayMesh:
	return _get_made("tower %s %s" % [size, has_roof], func() -> ArrayMesh:
		var stone: MeshBlocks = MeshBlocks.new()
		var reach: float = size.x * 0.5
		var body: float = size.y * 0.68
		stone.add_drum(Vector3.DOWN * 0.5, reach * 1.0, reach * 0.86, 2.0, 8)
		stone.add_drum(Vector3.UP * 1.4, reach * 0.80, reach * 0.72, body - 1.4, 8)
		for share: float in [0.36, 0.68]:
			stone.add_drum(Vector3.UP * body * share, reach * 0.84, reach * 0.82, 0.35, 8)
		stone.add_drum(Vector3.UP * (body - 0.9), reach * 0.74, reach * 1.02, 0.9, 8)
		stone.add_drum(Vector3.UP * body, reach * 1.02, reach * 1.02, 0.5, 8)
		for n in 8:
			var out: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * (n + 0.5) / 8.0) * reach * 0.86
			if has_roof or n % 3 != 0:
				stone.add_box(out + Vector3.UP * (body + 1.0), Vector3(0.5, 1.1, 1.05), Basis(Vector3.UP, -atan2(out.z, out.x)))
		var dark: MeshBlocks = MeshBlocks.new()
		for n in 4:
			var way: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * (n + 0.25) / 4.0)
			dark.add_box(way * reach * 0.74 + Vector3.UP * body * (0.5 + 0.09 * n), Vector3(0.3, 1.7, 0.7), Basis(Vector3.UP, -atan2(way.z, way.x)))
		var parts: Array = [[stone.make(), KingdomLook.get_stone()], [dark.make(), ForestLook.get_flat(Color(0.20, 0.16, 0.17))]]
		if has_roof:
			var roof: MeshBlocks = MeshBlocks.new()
			roof.add_drum(Vector3.UP * (body + 1.5), reach * 1.12, reach * 0.55, size.y * 0.13, 8)
			roof.add_drum(Vector3.UP * (body + 1.5 + size.y * 0.13), reach * 0.55, 0.05, size.y * 0.15, 8)
			parts.append([roof.make(), KingdomLook.get_roof()])
		var mesh: ArrayMesh = _join(parts)
		var leaves: LeafShapes = LeafShapes.new(0.0, size.y)
		_hang_around(leaves, reach * 0.98, body - 0.1, size.y * 0.34, 3, 0.6)
		_hang_around(leaves, reach * 0.86, body * 0.40, size.y * 0.20, 2, 3.4)
		_add_leaves(mesh, leaves)
		return mesh)


## A king of old with a sword in his hands. `size.y` is his height with the
## stone he stands on.
static func get_king(size: Vector3) -> ArrayMesh:
	return _get_made("king %s" % size, func() -> ArrayMesh:
		var blocks: MeshBlocks = MeshBlocks.new()
		var s: float = size.y / 11.0
		blocks.add_box(Vector3(0.0, 0.4, 0.0) * s, Vector3(4.2, 1.8, 4.2) * s)
		blocks.add_box(Vector3(0.0, 1.6, 0.0) * s, Vector3(3.3, 0.9, 3.3) * s)
		# The robe, the chest and the shoulders.
		blocks.add_drum(Vector3(0.0, 2.0, 0.0) * s, 1.25 * s, 0.86 * s, 3.9 * s, 8)
		blocks.add_drum(Vector3(0.0, 5.7, 0.0) * s, 0.92 * s, 1.18 * s, 1.7 * s, 8)
		blocks.add_box(Vector3(0.0, 7.35, 0.0) * s, Vector3(3.1, 0.75, 1.5) * s)
		blocks.add_box(Vector3(0.0, 4.3, 1.02) * s, Vector3(2.7, 6.2, 0.3) * s, Basis(Vector3.RIGHT, -0.06))
		for side: float in [-1.0, 1.0]:
			blocks.add_limb(Vector3(side * 1.4, 7.3, 0.0) * s, Vector3(side * 1.35, 5.6, -0.55) * s, 0.46 * s, 0.36 * s, 6)
			blocks.add_limb(Vector3(side * 1.35, 5.6, -0.55) * s, Vector3(side * 0.18, 5.3, -1.45) * s, 0.36 * s, 0.28 * s, 6)
		# The head and the crown.
		blocks.add_drum(Vector3(0.0, 7.6, -0.05) * s, 0.44 * s, 0.62 * s, 0.5 * s, 7)
		blocks.add_drum(Vector3(0.0, 8.05, -0.05) * s, 0.62 * s, 0.54 * s, 0.95 * s, 7)
		for n in 7:
			var out: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * n / 7.0) * 0.6
			blocks.add_limb((Vector3(0.0, 8.85, -0.05) + out) * s, (Vector3(0.0, 9.6, -0.05) + out * 1.12) * s, 0.24 * s, 0.05 * s, 4)
		# The sword stands before him.
		blocks.add_box(Vector3(0.0, 3.3, -1.6) * s, Vector3(0.55, 3.6, 0.2) * s)
		blocks.add_box(Vector3(0.0, 5.05, -1.6) * s, Vector3(1.7, 0.3, 0.34) * s)
		var mesh: ArrayMesh = _join([[blocks.make(), KingdomLook.get_stone()]])
		var leaves: LeafShapes = LeafShapes.new(0.0, size.y)
		leaves.add_clump(Vector3(1.2, 7.85, 0.0) * s, Vector3(0.95, 0.34, 0.8) * s, 34, _IVY_LEAF)
		_hang_around(leaves, 1.5 * s, 7.8 * s, 3.4 * s, 2, 0.0)
		_add_leaves(mesh, leaves)
		return mesh)


## A column with a foot and a broken top. Two of three `lucks` are overgrown.
static func get_column(size: Vector3, luck: int) -> ArrayMesh:
	return _get_made("column %s %d" % [size, luck], func() -> ArrayMesh:
		var mesh: ArrayMesh = _join([[RuinShapes.make_column(size), KingdomLook.get_stone()]])
		if luck > 0:
			var leaves: LeafShapes = LeafShapes.new(0.0, size.y * 1.05)
			var side: float = 3.0 - 2.0 * luck
			leaves.add_clump(Vector3(size.x * 0.1 * side, size.y * 0.97, 0.0), Vector3(size.x * 0.62, 0.38, size.x * 0.6), 40, _IVY_LEAF)
			_hang_around(leaves, size.x * 0.49, size.y * 0.95, size.y * 0.55, 3, PI * (0.5 - 0.5 * side))
			_add_leaves(mesh, leaves)
		return mesh)


## Ivy that hangs down on `parts` of the eight sides of something round.
static func _hang_around(leaves: LeafShapes, reach: float, top: float, drop: float, parts: int, turn: float) -> void:
	for n in parts:
		var out: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, turn + (n - (parts - 1) * 0.5) * 0.8)
		var along: Vector3 = out.cross(Vector3.UP) * reach * 0.42
		leaves.add_curtain(out * reach - along + Vector3.UP * top, out * reach + along + Vector3.UP * top, drop, out, maxi(roundi(reach * 3.4), 3), _IVY_LEAF)


static func _add_leaves(mesh: ArrayMesh, leaves: LeafShapes) -> void:
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, leaves.make().surface_get_arrays(0))
	mesh.surface_set_material(mesh.get_surface_count() - 1, ForestLook.get_leaves(true))


static func _get_made(key: String, build: Callable) -> ArrayMesh:
	if not _made.has(key):
		_made[key] = build.call()
	return _made[key]


## One mesh out of several, each with its material.
static func _join(parts: Array) -> ArrayMesh:
	var mesh: ArrayMesh = ArrayMesh.new()
	for part: Array in parts:
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, (part[0] as ArrayMesh).surface_get_arrays(0))
		mesh.surface_set_material(mesh.get_surface_count() - 1, part[1])
	return mesh


static func _lay_wall(blocks: MeshBlocks, kind: Wall, size: Vector3) -> void:
	var thick: float = size.z * 0.86
	if kind in _HEAVY:
		blocks.add_box(Vector3(0.0, 0.35, 0.0), Vector3(size.x, 0.9, size.z))
	match kind:
		Wall.PLAIN, Wall.TOP:
			blocks.add_box(Vector3(0.0, size.y * 0.5, 0.0), Vector3(size.x, size.y, thick))
			blocks.add_box(Vector3(0.0, size.y - 0.14, 0.0), Vector3(size.x, 0.28, size.z * 1.06))
		Wall.WINDOW, Wall.TOP_WINDOW:
			_lay_window(blocks, size, thick)
			blocks.add_box(Vector3(0.0, size.y - 0.14, 0.0), Vector3(size.x, 0.28, size.z * 1.06))
		Wall.BROKEN:
			_lay_steps(blocks, size, thick, [0.92, 1.0, 0.72, 0.46, 0.30])
		Wall.TOP_BROKEN:
			_lay_steps(blocks, size, thick, [1.0, 0.82, 0.90, 0.40, 0.14])


## A wall around a window with a slanted top.
static func _lay_window(blocks: MeshBlocks, size: Vector3, thick: float) -> void:
	var wide: float = size.x * 0.36
	var side: float = (size.x - wide) * 0.5
	var sill: float = size.y * 0.34
	var top: float = size.y * 0.80
	for way: float in [-1.0, 1.0]:
		blocks.add_box(Vector3(way * (wide + side) * 0.5, size.y * 0.5, 0.0), Vector3(side, size.y, thick))
		blocks.add_box(Vector3(way * wide * 0.44, top - 0.04, 0.0), Vector3(0.62, 0.62, thick * 0.94), Basis(Vector3.BACK, PI * 0.25))
	blocks.add_box(Vector3(0.0, sill * 0.5, 0.0), Vector3(wide, sill, thick))
	blocks.add_box(Vector3(0.0, sill, 0.0), Vector3(wide + 0.3, 0.2, size.z * 1.12))
	blocks.add_box(Vector3(0.0, (top + size.y) * 0.5, 0.0), Vector3(wide, size.y - top, thick))


static func _lay_steps(blocks: MeshBlocks, size: Vector3, thick: float, tops: Array[float]) -> void:
	var width: float = size.x / tops.size()
	for n in tops.size():
		var height: float = size.y * tops[n]
		blocks.add_box(Vector3((n + 0.5) * width - size.x * 0.5, height * 0.5, 0.0), Vector3(width * 0.985, height, thick * (1.0 - 0.07 * (n % 2))))


static func _add_ivy(mesh: ArrayMesh, size: Vector3, side: int) -> void:
	var leaves: LeafShapes = LeafShapes.new(0.0, size.y * 1.05)
	var from: Vector3 = Vector3(side * size.x * 0.5, size.y * 0.98, 0.0)
	var to: Vector3 = Vector3(side * size.x * 0.02, size.y * 0.98, 0.0)
	leaves.add_clump(from.lerp(to, 0.45) + Vector3.UP * 0.12, Vector3(size.x * 0.25, 0.36, size.z * 0.72), 46, _IVY_LEAF)
	for face: float in [-1.0, 1.0]:
		leaves.add_curtain(from + Vector3(0.0, 0.0, face * size.z * 0.5), to + Vector3(0.0, 0.0, face * size.z * 0.5), size.y * 0.72, Vector3(0.0, 0.0, face), 9, _IVY_LEAF)
	_add_leaves(mesh, leaves)
