class_name CryptShapes
extends RefCounted
## The meshes of the graves and tombs, each made once. All stand on their
## origin, and their front looks to -Z.
##
## The statues are in KingShapes, bones in OssuaryShapes.

static var _made: Dictionary = {}


## Makes a mesh the first time it is asked for. `build` gets a TombBlocks.
static func get_made(key: String, build: Callable) -> ArrayMesh:
	if not _made.has(key):
		var blocks: TombBlocks = TombBlocks.new()
		build.call(blocks)
		_made[key] = blocks.make()
	return _made[key]


## A slab with a pointed head.
static func get_gravestone() -> ArrayMesh:
	return get_made("gravestone", func(blocks: TombBlocks) -> void:
		blocks.add_box(Vector3(0.0, 0.05, 0.0), Vector3(1.15, 0.4, 0.55))
		blocks.add_box(Vector3(0.0, 0.65, 0.0), Vector3(0.86, 1.1, 0.24))
		blocks.add_gable(Vector3(0.0, 1.2, 0.0), Vector3(0.98, 0.5, 0.28)))


static func get_cross() -> ArrayMesh:
	return get_made("cross", func(blocks: TombBlocks) -> void:
		blocks.add_box(Vector3(0.0, 0.1, 0.0), Vector3(1.0, 0.5, 0.7))
		blocks.add_box(Vector3(0.0, 1.15, 0.0), Vector3(0.28, 2.1, 0.24))
		blocks.add_box(Vector3(0.0, 1.55, 0.0), Vector3(1.15, 0.28, 0.22))
		blocks.add_pointed_arch(Vector3(0.0, 1.35, 0.0), 0.75, 0.55, 0.12, 0.16, 3))


## A slim stone needle, taller than the rest of the row.
static func get_needle() -> ArrayMesh:
	return get_made("needle", func(blocks: TombBlocks) -> void:
		blocks.add_box(Vector3(0.0, 0.2, 0.0), Vector3(1.1, 0.7, 1.1))
		blocks.add_drum(Vector3(0.0, 0.5, 0.0), 0.46, 0.27, 2.0, 4)
		blocks.add_spike(Vector3(0.0, 2.5, 0.0), 0.33, 0.55))


## Earth over a grave.
static func get_mound() -> ArrayMesh:
	return get_made("mound", func(blocks: TombBlocks) -> void:
		blocks.add_box(Vector3(0.0, 0.0, 0.0), Vector3(1.25, 0.26, 2.5))
		blocks.add_box(Vector3(0.0, 0.15, 0.0), Vector3(0.85, 0.22, 2.1)))


static func get_sarcophagus(size: Vector3) -> ArrayMesh:
	return get_made("sarcophagus %s" % size, func(blocks: TombBlocks) -> void:
		blocks.add_box(Vector3(0.0, size.y * 0.06, 0.0), Vector3(size.x, size.y * 0.24, size.z))
		blocks.add_box(Vector3(0.0, size.y * 0.36, 0.0), Vector3(size.x * 0.82, size.y * 0.50, size.z * 0.90))
		for side: float in [-1.0, 1.0]:
			for n in 3:
				blocks.add_box(Vector3(side * size.x * 0.42, size.y * 0.36, (n - 1) * size.z * 0.34), Vector3(size.x * 0.09, size.y * 0.5, size.z * 0.08))
		blocks.add_box(Vector3(0.0, size.y * 0.66, 0.0), Vector3(size.x * 0.98, size.y * 0.14, size.z * 0.99))
		blocks.add_gable(Vector3(0.0, size.y * 0.73, 0.0), Vector3(size.x * 0.86, size.y * 0.27, size.z * 0.92)))


## A pillar of four shafts with a foot and a head.
static func get_pillar(size: Vector3, is_whole: bool = true) -> ArrayMesh:
	return get_made("pillar %s %s" % [size, is_whole], func(blocks: TombBlocks) -> void:
		var wide: float = size.x
		blocks.add_box(Vector3(0.0, 0.25, 0.0), Vector3(wide * 1.35, 1.1, wide * 1.35))
		blocks.add_box(Vector3(0.0, size.y * 0.5, 0.0), Vector3(wide * 0.62, size.y * 0.94, wide * 0.62))
		for n in 4:
			var out: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * n / 4.0) * wide * 0.38
			blocks.add_drum(out + Vector3.UP * 0.6, wide * 0.18, wide * 0.18, size.y * 0.86 - 0.6, 6)
		if is_whole:
			blocks.add_drum(Vector3.UP * size.y * 0.86, wide * 0.45, wide * 0.78, size.y * 0.09, 8)
			blocks.add_box(Vector3(0.0, size.y * 0.975, 0.0), Vector3(wide * 1.3, size.y * 0.05, wide * 1.3))
		else:
			blocks.add_drum(Vector3.UP * size.y * 0.82, wide * 0.45, wide * 0.18, size.y * 0.12, 6, Vector3(wide * 0.2, 0.0, 0.1)))


## A pointed roof with a cornice under it, for a tomb.
static func get_roof(size: Vector3) -> ArrayMesh:
	return get_made("roof %s" % size, func(blocks: TombBlocks) -> void:
		blocks.add_box(Vector3(0.0, size.y * 0.09, 0.0), Vector3(size.x, size.y * 0.18, size.z))
		blocks.add_gable(Vector3(0.0, size.y * 0.18, 0.0), Vector3(size.x * 0.96, size.y * 0.82, size.z * 0.94))
		for side: float in [-1.0, 1.0]:
			for end: float in [-1.0, 1.0]:
				blocks.add_box(Vector3(side * size.x * 0.46, size.y * 0.3, end * size.z * 0.46), Vector3(0.7, size.y * 0.35, 0.7))
				blocks.add_spike(Vector3(side * size.x * 0.46, size.y * 0.47, end * size.z * 0.46), 0.42, size.y * 0.42)
		blocks.add_box(Vector3(0.0, size.y * 1.12, -size.z * 0.44), Vector3(0.2, 1.2, 0.2))
		blocks.add_box(Vector3(0.0, size.y * 1.17, -size.z * 0.44), Vector3(0.75, 0.2, 0.2)))


## A round roof on a ring, for the other kind of tomb.
static func get_dome(size: Vector3) -> ArrayMesh:
	return get_made("dome %s" % size, func(blocks: TombBlocks) -> void:
		var wide: float = size.x * 0.5
		blocks.add_box(Vector3(0.0, size.y * 0.08, 0.0), Vector3(size.x, size.y * 0.16, size.z))
		blocks.add_drum(Vector3.UP * size.y * 0.16, wide * 0.86, wide * 0.86, size.y * 0.16, 10)
		blocks.add_drum(Vector3.UP * size.y * 0.32, wide * 0.80, wide * 0.62, size.y * 0.28, 10)
		blocks.add_drum(Vector3.UP * size.y * 0.60, wide * 0.62, wide * 0.24, size.y * 0.22, 10)
		blocks.add_spike(Vector3.UP * size.y * 0.82, wide * 0.24, size.y * 0.5, 6))


## A wall with a pointed window, `size` big. Its foot is solid.
static func get_window_wall(size: Vector3) -> ArrayMesh:
	return get_made("window %s" % size, func(blocks: TombBlocks) -> void:
		var side: float = size.x * 0.30
		var sill: float = size.y * 0.24
		blocks.add_box(Vector3(0.0, sill * 0.5, 0.0), Vector3(size.x, sill, size.z))
		blocks.add_box(Vector3(0.0, sill + 0.12, 0.0), Vector3(size.x * 0.6, 0.24, size.z * 1.3))
		for way: float in [-1.0, 1.0]:
			blocks.add_box(Vector3(way * (size.x - side) * 0.5, size.y * 0.5, 0.0), Vector3(side, size.y, size.z))
			blocks.add_gable(Vector3(way * (size.x - side) * 0.5, size.y, 0.0), Vector3(side, size.y * 0.09, size.z))
		blocks.add_pointed_arch(Vector3(0.0, size.y * 0.62, 0.0), size.x - side, size.y * 0.32, side * 0.7, size.z * 0.96, 4)
		blocks.add_box(Vector3(0.0, sill + size.y * 0.28, 0.0), Vector3(0.16, size.y * 0.56, 0.16)))


## A row of iron bars with points.
static func get_fence() -> ArrayMesh:
	return get_made("fence", func(blocks: TombBlocks) -> void:
		blocks.add_box(Vector3(0.0, 0.35, 0.0), Vector3(2.9, 0.08, 0.08))
		blocks.add_box(Vector3(0.0, 1.15, 0.0), Vector3(2.9, 0.08, 0.08))
		for n in 6:
			blocks.add_box(Vector3(-1.25 + n * 0.5, 0.75, 0.0), Vector3(0.07, 1.5, 0.07))
			blocks.add_spike(Vector3(-1.25 + n * 0.5, 1.5, 0.0), 0.10, 0.3))


static func get_urn() -> ArrayMesh:
	return get_made("urn", func(blocks: TombBlocks) -> void:
		blocks.add_drum(Vector3.ZERO, 0.20, 0.36, 0.42, 7)
		blocks.add_drum(Vector3.UP * 0.42, 0.36, 0.17, 0.32, 7)
		blocks.add_drum(Vector3.UP * 0.74, 0.24, 0.20, 0.12, 7)
		blocks.add_spike(Vector3.UP * 0.86, 0.17, 0.18, 6))


## Candles of different heights that have run together. The flames are apart,
## see get_flames().
static func get_candles() -> ArrayMesh:
	return get_made("candles", func(blocks: TombBlocks) -> void:
		blocks.add_drum(Vector3.DOWN * 0.1, 0.62, 0.5, 0.18, 8)
		for candle in _get_candles():
			blocks.add_drum(Vector3(candle.x, 0.0, candle.z), candle.w * 1.15, candle.w, candle.y, 6))


static func get_flames() -> ArrayMesh:
	return get_made("flames", func(blocks: TombBlocks) -> void:
		for candle in _get_candles():
			var foot: Vector3 = Vector3(candle.x, candle.y + 0.03, candle.z)
			blocks.add_drum(foot, 0.02, 0.058, 0.09, 5)
			blocks.add_spike(foot + Vector3.UP * 0.09, 0.058, 0.27, 5))


## x and z, with the height as y and how thick it is as w.
static func _get_candles() -> Array[Vector4]:
	return [Vector4(0.0, 0.78, 0.0, 0.085), Vector4(0.25, 0.50, 0.10, 0.075), Vector4(-0.20, 0.60, 0.14, 0.07), Vector4(0.08, 0.36, -0.26, 0.08), Vector4(-0.26, 0.27, -0.14, 0.07),
		Vector4(0.40, 0.26, -0.16, 0.07), Vector4(-0.02, 0.42, 0.34, 0.075), Vector4(-0.44, 0.20, 0.10, 0.065)]
