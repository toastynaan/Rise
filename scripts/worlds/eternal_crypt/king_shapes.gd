class_name KingShapes
extends RefCounted
## The statues of the dead kings: long robes, crowns, and both hands on a
## sword that stands before them. About 9 m tall, front to -Z, standing on
## their origin. Bigger ones are the same mesh, scaled.

const HEIGHT: float = 9.4


static func get_king(is_headless: bool = false) -> ArrayMesh:
	return CryptShapes.get_made("king %s" % is_headless, func(blocks: TombBlocks) -> void:
		_add_robe(blocks)
		_add_arms(blocks)
		_add_sword(blocks)
		if is_headless:
			blocks.add_drum(Vector3(0.0, 7.0, 0.0), 0.46, 0.22, 0.4, 6, Vector3(0.12, 0.0, 0.05))
		else:
			_add_head(blocks))


## The king on his throne, a skeleton in a robe. About 6 m tall.
static func get_seated() -> ArrayMesh:
	return CryptShapes.get_made("seated king", func(blocks: TombBlocks) -> void:
		blocks.add_box(Vector3(0.0, 1.0, -0.4), Vector3(2.4, 1.0, 2.6))
		for side: float in [-1.0, 1.0]:
			blocks.add_box(Vector3(side * 0.6, 0.6, -1.5), Vector3(0.8, 1.5, 0.7))
			blocks.add_limb(Vector3(side * 1.3, 4.0, 0.2), Vector3(side * 1.7, 2.5, -0.5), 0.32, 0.22)
			blocks.add_limb(Vector3(side * 1.7, 2.5, -0.5), Vector3(side * 1.7, 2.1, -1.8), 0.22, 0.16)
		blocks.add_drum(Vector3(0.0, 1.4, 0.2), 1.0, 1.25, 2.6, 8)
		blocks.add_box(Vector3(0.0, 4.1, 0.2), Vector3(3.0, 0.6, 1.3))
		blocks.add_lump(Vector3(0.0, 5.2, -0.1), Vector3(1.25, 1.35, 1.35))
		blocks.add_box(Vector3(0.0, 4.65, -0.4), Vector3(0.65, 0.5, 0.6))
		_add_crown(blocks, Vector3(0.0, 5.55, -0.05), 0.66))


static func _add_robe(blocks: TombBlocks) -> void:
	blocks.add_box(Vector3(0.0, 0.2, 0.0), Vector3(3.0, 0.7, 2.7))
	blocks.add_drum(Vector3(0.0, 0.5, 0.0), 1.35, 0.92, 4.4, 8)
	for side: float in [-1.0, 1.0]:
		blocks.add_box(Vector3(side * 0.62, 2.7, -0.92), Vector3(0.34, 4.4, 0.34), Basis(Vector3.RIGHT, 0.09))
	blocks.add_drum(Vector3(0.0, 4.8, 0.0), 0.92, 1.18, 1.8, 8)
	blocks.add_box(Vector3(0.0, 5.0, -0.02), Vector3(1.9, 0.34, 1.9))
	_add_cloak(blocks)
	blocks.add_box(Vector3(0.0, 6.6, 0.0), Vector3(2.7, 0.7, 1.5))
	for side: float in [-1.0, 1.0]:
		blocks.add_box(Vector3(side * 1.45, 6.55, 0.0), Vector3(1.0, 0.7, 1.6), Basis(Vector3.BACK, -side * 0.35))


## Its folds run down the back, longer towards the middle, under a high collar.
static func _add_cloak(blocks: TombBlocks) -> void:
	for n in 5:
		var out: float = absf(n - 2.0)
		var tall: float = 6.6 - out * 0.35
		blocks.add_box(Vector3((n - 2) * 0.54, 6.75 - tall * 0.5, 1.08 - out * 0.10), Vector3(0.50, tall, 0.34 + 0.16 * float(n % 2)), Basis(Vector3.RIGHT, -0.06 - 0.02 * float(n % 2)))
	blocks.add_box(Vector3(0.0, 7.15, 0.62), Vector3(1.7, 1.0, 0.26), Basis(Vector3.RIGHT, 0.22))


static func _add_arms(blocks: TombBlocks) -> void:
	for side: float in [-1.0, 1.0]:
		blocks.add_limb(Vector3(side * 1.45, 6.4, 0.0), Vector3(side * 1.35, 5.0, -0.55), 0.42, 0.34)
		blocks.add_limb(Vector3(side * 1.35, 5.0, -0.55), Vector3(side * 0.16, 4.95, -1.5), 0.38, 0.24)


static func _add_sword(blocks: TombBlocks) -> void:
	blocks.add_box(Vector3(0.0, 2.4, -1.5), Vector3(0.52, 4.2, 0.16))
	blocks.add_box(Vector3(0.0, 4.5, -1.5), Vector3(1.9, 0.26, 0.34))
	blocks.add_box(Vector3(0.0, 5.0, -1.5), Vector3(0.24, 0.9, 0.24))
	blocks.add_box(Vector3(0.0, 5.5, -1.5), Vector3(0.44, 0.40, 0.40))


static func _add_head(blocks: TombBlocks) -> void:
	blocks.add_drum(Vector3(0.0, 6.9, 0.0), 0.40, 0.40, 0.4, 6)
	blocks.add_drum(Vector3(0.0, 7.2, -0.08), 0.46, 0.56, 1.0, 8)
	# The beard and the brow make the face readable from below.
	blocks.add_box(Vector3(0.0, 7.05, -0.55), Vector3(0.62, 0.9, 0.3), Basis(Vector3.RIGHT, 0.12))
	blocks.add_box(Vector3(0.0, 7.95, -0.55), Vector3(0.95, 0.18, 0.24))
	blocks.add_box(Vector3(0.0, 7.72, -0.66), Vector3(0.16, 0.42, 0.2))
	_add_crown(blocks, Vector3(0.0, 8.15, -0.05), 0.64)


static func _add_crown(blocks: TombBlocks, foot: Vector3, radius: float) -> void:
	blocks.add_drum(foot, radius, radius * 1.08, radius * 0.6, 8)
	for n in 8:
		var out: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * (n + 0.5) / 8.0) * radius * 0.98
		blocks.add_spike(foot + out + Vector3.UP * radius * 0.55, radius * 0.24, radius * (0.9 + 0.5 * float(n % 2)))
