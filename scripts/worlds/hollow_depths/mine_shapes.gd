class_name MineShapes
extends RefCounted
## Meshes of what the miners left: carts, rails, scaffolds, props, barrels.
## Each is made once.

static var _made: Dictionary = {}


static func get_barrel() -> ArrayMesh:
	return _get_made("barrel", func(blocks: MeshBlocks) -> void:
		blocks.add_drum(Vector3.ZERO, 0.42, 0.54, 0.5, 9)
		blocks.add_drum(Vector3.UP * 0.5, 0.54, 0.42, 0.5, 9)
		for height: float in [0.14, 0.76]:
			blocks.add_drum(Vector3.UP * height, 0.54, 0.54, 0.09, 9))


## A cart on four wheels, 2.2 m long. It rolls along -Z.
static func get_cart() -> ArrayMesh:
	return _get_made("cart", func(blocks: MeshBlocks) -> void:
		blocks.add_box(Vector3(0.0, 0.62, 0.0), Vector3(1.35, 0.16, 2.1))
		for side: float in [-1.0, 1.0]:
			blocks.add_box(Vector3(side * 0.80, 1.12, 0.0), Vector3(0.12, 1.05, 2.3), Basis(Vector3.BACK, -side * 0.20))
			blocks.add_box(Vector3(0.0, 1.12, side * 1.12), Vector3(1.6, 1.05, 0.12), Basis(Vector3.RIGHT, side * 0.16))
			blocks.add_box(Vector3(side * 0.92, 1.62, 0.0), Vector3(0.16, 0.14, 2.6))
			blocks.add_box(Vector3(0.0, 1.62, side * 1.22), Vector3(1.9, 0.14, 0.16))
			for end: float in [-1.0, 1.0]:
				blocks.add_limb(Vector3(side * 0.62, 0.34, end * 0.68), Vector3(side * 0.80, 0.34, end * 0.68), 0.34, 0.34, 9))


## What it carries: rough lumps of ore that shine.
static func get_ore() -> ArrayMesh:
	return _get_made("ore", func(blocks: MeshBlocks) -> void:
		for n in 9:
			var at: Vector3 = Vector3(-0.42 + 0.42 * (n % 3), 1.52 + 0.16 * absf(sin(n * 2.1)), -0.66 + 0.33 * (n % 5))
			blocks.add_drum(at, 0.30, 0.12, 0.36 + 0.12 * (n % 2), 5, Vector3(0.06, 0.0, 0.03)))


## A stretch of rails, 1.5 m along Z.
static func get_rails() -> ArrayMesh:
	return _get_made("rails", func(blocks: MeshBlocks) -> void:
		for n in 2:
			blocks.add_box(Vector3(0.0, 0.04, -0.38 + 0.75 * n), Vector3(2.0, 0.12, 0.26))
		for side: float in [-1.0, 1.0]:
			blocks.add_box(Vector3(side * 0.70, 0.16, 0.0), Vector3(0.12, 0.14, 1.52)))


## One storey of a scaffold: four posts, crossed beams and a floor of planks.
static func get_storey(size: Vector3) -> ArrayMesh:
	return _get_made("storey %s" % size, func(blocks: MeshBlocks) -> void:
		var half: Vector3 = size * 0.5
		for x: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				blocks.add_box(Vector3(x * (half.x - 0.14), half.y, z * (half.z - 0.14)), Vector3(0.24, size.y + 0.3, 0.24))
			blocks.add_limb(Vector3(x * half.x, 0.2, -half.z), Vector3(x * half.x, size.y - 0.3, half.z), 0.08, 0.08, 4)
			blocks.add_limb(Vector3(-half.x, 0.2, x * half.z), Vector3(half.x, size.y - 0.3, x * half.z), 0.08, 0.08, 4)
		for n in 5:
			var across: float = -half.x + size.x * (n + 0.5) / 5.0
			blocks.add_box(Vector3(across, size.y - 0.08, 0.08 * sin(n * 3.1)), Vector3(size.x / 5.0 * 0.90, 0.13, size.z + 0.5)))


## Two props with a beam on them, for the mouth of a shaft.
static func get_frame(wide: float, tall: float) -> ArrayMesh:
	return _get_made("frame %.1f %.1f" % [wide, tall], func(blocks: MeshBlocks) -> void:
		for side: float in [-1.0, 1.0]:
			blocks.add_limb(Vector3(side * wide * 0.56, -0.4, 0.0), Vector3(side * wide * 0.46, tall, 0.0), 0.26, 0.22, 6)
			blocks.add_limb(Vector3(side * wide * 0.48, tall * 0.66, 0.0), Vector3(side * wide * 0.20, tall, 0.0), 0.12, 0.12, 5)
		blocks.add_box(Vector3(0.0, tall + 0.1, 0.0), Vector3(wide * 1.35, 0.42, 0.46), Basis(Vector3.BACK, 0.03)))


static func _get_made(key: String, build: Callable) -> ArrayMesh:
	if not _made.has(key):
		var blocks: MeshBlocks = MeshBlocks.new()
		build.call(blocks)
		_made[key] = blocks.make()
	return _made[key]
