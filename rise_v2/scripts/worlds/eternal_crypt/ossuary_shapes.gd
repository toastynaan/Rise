class_name OssuaryShapes
extends RefCounted
## The meshes made of bones: skulls, heaps, walls of skulls and long bones,
## and pillars of skulls. The dark eyes of the skulls are a second mesh in the
## same place.


static func get_skulls() -> ArrayMesh:
	return CryptShapes.get_made("skulls", func(blocks: TombBlocks) -> void:
		for skull in _get_heap():
			add_skull(blocks, skull.origin, skull.basis))


static func get_skull_eyes() -> ArrayMesh:
	return CryptShapes.get_made("skull eyes", func(blocks: TombBlocks) -> void:
		for skull in _get_heap():
			_add_eyes(blocks, skull.origin, skull.basis))


## Ribs and long bones that stick out of the ground.
static func get_bones() -> ArrayMesh:
	return CryptShapes.get_made("bones", func(blocks: TombBlocks) -> void:
		blocks.add_lump(Vector3(0.0, 0.0, 0.0), Vector3(1.7, 0.7, 1.5))
		for n in 6:
			var way: Vector3 = Vector3(sin(n * 2.4) * 0.8, 0.25 + 0.55 * absf(cos(n * 1.7)), cos(n * 2.4) * 0.8)
			blocks.add_limb(way * 0.2, way * 1.05, 0.07, 0.055, 5)
			blocks.add_lump(way * 1.08, Vector3.ONE * 0.2))


## A wall of skulls between rows of long bones, on both sides of a core.
static func get_wall(size: Vector3) -> ArrayMesh:
	return CryptShapes.get_made("bone wall %s" % size, func(blocks: TombBlocks) -> void:
		blocks.add_box(Vector3.UP * size.y * 0.47, Vector3(size.x * 0.98, size.y * 0.94, size.z * 0.66))
		var rows: int = maxi(roundi(size.y / 0.95), 2)
		var across: int = maxi(roundi(size.x / 0.62), 2)
		for row in rows:
			var y: float = size.y * (row + 0.5) / rows
			for side: float in [-1.0, 1.0]:
				if row % 2 == 0:
					for n in across / 2:
						blocks.add_lump(Vector3((n * 2 + 1.0) / across * size.x - size.x * 0.5, y, side * size.z * 0.34), Vector3(size.x / across * 1.9, size.y / rows * 0.95, size.z * 0.42))
				else:
					for n in across:
						add_skull(blocks, Vector3((n + 0.5) / across * size.x - size.x * 0.5, y, side * size.z * 0.34), Basis(Vector3.UP, PI * 0.5 * (side + 1.0)) * Basis.from_scale(Vector3.ONE * size.x / across * 1.35)))


## A pillar with a ring of skulls every meter and a great skull on top.
static func get_pillar(size: Vector3) -> ArrayMesh:
	return CryptShapes.get_made("bone pillar %s" % size, func(blocks: TombBlocks) -> void:
		blocks.add_drum(Vector3.DOWN * 0.3, size.x * 0.6, size.x * 0.36, size.y * 0.82, 8)
		var rings: int = maxi(roundi(size.y / 1.3), 2)
		for ring in rings:
			var y: float = size.y * 0.8 * (ring + 0.5) / rings
			var reach: float = size.x * lerpf(0.58, 0.40, float(ring) / rings)
			for n in 6:
				var out: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * (n + 0.5 * (ring % 2)) / 6.0) * reach
				blocks.add_lump(out + Vector3.UP * y, Vector3.ONE * size.x * 0.42)
		add_skull(blocks, Vector3.UP * size.y * 0.88, Basis.from_scale(Vector3.ONE * size.x * 1.5)))


## One skull with its middle at `at`. It is 0.6 m wide at scale 1.
static func add_skull(blocks: TombBlocks, at: Vector3, turn: Basis = Basis.IDENTITY) -> void:
	var size: float = turn.x.length()
	blocks.add_lump(at, Vector3(0.58, 0.56, 0.66) * size)
	blocks.add_box(at + turn * Vector3(0.0, -0.24, -0.16), Vector3(0.34, 0.24, 0.32) * size, turn.orthonormalized())
	blocks.add_box(at + turn * Vector3(0.0, 0.06, -0.27), Vector3(0.46, 0.10, 0.14) * size, turn.orthonormalized())


static func _add_eyes(blocks: TombBlocks, at: Vector3, turn: Basis) -> void:
	for side: float in [-1.0, 1.0]:
		blocks.add_box(at + turn * Vector3(side * 0.12, -0.05, -0.30), Vector3(0.14, 0.15, 0.08), turn.orthonormalized())


static func _get_heap() -> Array[Transform3D]:
	return [Transform3D(Basis(Vector3.UP, 0.2), Vector3(0.0, 0.32, -0.35)), Transform3D(Basis(Vector3.UP, 0.9), Vector3(-0.55, 0.30, 0.05)),
		Transform3D(Basis(Vector3.UP, -0.7), Vector3(0.55, 0.30, 0.0)), Transform3D(Basis(Vector3.UP, -0.1), Vector3(0.02, 0.78, -0.05)), Transform3D(Basis(Vector3.UP, 2.8), Vector3(0.1, 0.3, 0.5))]
