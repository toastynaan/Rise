class_name PropShapes
extends RefCounted
## The meshes of the small things that break at a touch. See ForestProps.


## Two meters of fence, along x.
static func make_fence() -> ArrayMesh:
	var blocks: MeshBlocks = MeshBlocks.new()
	blocks.add_box(Vector3(-0.85, 0.45, 0.0), Vector3(0.17, 1.5, 0.17), Basis(Vector3.BACK, 0.09))
	blocks.add_box(Vector3(0.6, 0.4, 0.0), Vector3(0.15, 1.35, 0.17), Basis(Vector3.BACK, -0.06))
	blocks.add_box(Vector3(-0.02, 0.86, 0.1), Vector3(2.1, 0.15, 0.08), Basis(Vector3.BACK, 0.05))
	blocks.add_box(Vector3(0.0, 0.46, 0.1), Vector3(2.0, 0.14, 0.08), Basis(Vector3.BACK, -0.07))
	return blocks.make()


static func make_crate() -> ArrayMesh:
	var blocks: MeshBlocks = MeshBlocks.new()
	blocks.add_box(Vector3(0.0, 0.5, 0.0), Vector3(0.98, 0.98, 0.98))
	for side: float in [-1.0, 1.0]:
		for height: float in [0.1, 0.92]:
			blocks.add_box(Vector3(side * 0.5, height, 0.0), Vector3(0.12, 0.16, 1.12))
			blocks.add_box(Vector3(0.0, height, side * 0.5), Vector3(1.12, 0.16, 0.12))
	return blocks.make()


static func make_gravestone() -> ArrayMesh:
	var blocks: MeshBlocks = MeshBlocks.new()
	var tilt: Basis = Basis(Vector3.RIGHT, 0.12) * Basis(Vector3.BACK, 0.06)
	blocks.add_box(Vector3(0.0, 0.45, 0.0), Vector3(0.95, 1.3, 0.26), tilt)
	blocks.add_box(tilt * Vector3(0.0, 1.1, 0.0) + Vector3(0.0, 0.05, 0.0), Vector3(0.6, 0.6, 0.24), tilt * Basis(Vector3.BACK, PI * 0.25))
	return blocks.make()


static func make_mushroom_stem() -> ArrayMesh:
	var blocks: MeshBlocks = MeshBlocks.new()
	blocks.add_drum(Vector3.DOWN * 0.2, 0.2, 0.13, 1.35, 6, Vector3(0.12, 0.0, 0.0))
	return blocks.make()


static func make_mushroom_cap() -> ArrayMesh:
	var blocks: MeshBlocks = MeshBlocks.new()
	blocks.add_drum(Vector3(0.12, 1.0, 0.0), 0.72, 0.62, 0.18, 8)
	blocks.add_drum(Vector3(0.12, 1.18, 0.0), 0.62, 0.2, 0.34, 8, Vector3(0.06, 0.0, 0.0))
	return blocks.make()
