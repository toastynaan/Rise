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


## The stem, and the pale dots on the cap.
static func make_mushroom_stem() -> ArrayMesh:
	var blocks: MeshBlocks = MeshBlocks.new()
	blocks.add_drum(Vector3.DOWN * 0.2, 0.2, 0.13, 1.35, 7, Vector3(0.12, 0.0, 0.0))
	blocks.add_drum(Vector3(0.10, 0.72, 0.0), 0.27, 0.15, 0.08, 7)
	for n in 7:
		var out: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, n * 2.4)
		var share: float = 0.35 + 0.09 * n
		var at: Vector3 = Vector3(0.15, 1.52 - 0.34 * share * share, 0.0) + out * 0.62 * share
		blocks.add_drum(at, 0.10 - 0.008 * n, 0.05, 0.06, 6, out * 0.03)
	return blocks.make()


static func make_mushroom_cap() -> ArrayMesh:
	var blocks: MeshBlocks = MeshBlocks.new()
	blocks.add_drum(Vector3(0.12, 0.98, 0.0), 0.72, 0.70, 0.12, 10)
	blocks.add_drum(Vector3(0.12, 1.10, 0.0), 0.70, 0.52, 0.24, 10)
	blocks.add_drum(Vector3(0.12, 1.34, 0.0), 0.52, 0.20, 0.18, 10, Vector3(0.03, 0.0, 0.0))
	return blocks.make()


## A post with an arm, and a lantern on a chain.
static func make_lantern_post() -> ArrayMesh:
	var blocks: MeshBlocks = MeshBlocks.new()
	blocks.add_box(Vector3(0.0, 1.45, 0.0), Vector3(0.22, 3.5, 0.22), Basis(Vector3.BACK, 0.025))
	blocks.add_box(Vector3(0.42, 2.86, 0.0), Vector3(1.35, 0.17, 0.17), Basis(Vector3.BACK, 0.05))
	blocks.add_limb(Vector3(0.04, 2.15, 0.0), Vector3(0.62, 2.80, 0.0), 0.07, 0.07, 4)
	for height: float in [0.35, 2.62]:
		blocks.add_box(Vector3(0.0, height, 0.0), Vector3(0.29, 0.13, 0.29))
	blocks.add_box(Vector3(0.88, 2.66, 0.0), Vector3(0.03, 0.34, 0.03))
	blocks.add_drum(Vector3(0.88, 2.42, 0.0), 0.21, 0.05, 0.13, 6)
	blocks.add_drum(Vector3(0.88, 1.92, 0.0), 0.19, 0.19, 0.06, 6)
	for n in 6:
		var out: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * n / 6.0) * 0.17
		blocks.add_box(Vector3(0.88, 2.2, 0.0) + out, Vector3(0.025, 0.46, 0.025))
	return blocks.make()


static func make_lantern_light() -> ArrayMesh:
	var blocks: MeshBlocks = MeshBlocks.new()
	blocks.add_drum(Vector3(0.88, 1.99, 0.0), 0.09, 0.12, 0.22, 6)
	blocks.add_drum(Vector3(0.88, 2.21, 0.0), 0.12, 0.03, 0.16, 6)
	return blocks.make()
