class_name EmberShapes
extends RefCounted
## The meshes of the Ember Realm, each made once. All stand on their origin.

static var _made: Dictionary = {}


## A column of basalt with six sides, 1 m to its corners and 1 m high.
static func get_hex() -> ArrayMesh:
	return _fetch(&"hex", func(blocks: MeshBlocks) -> void:
		blocks.add_drum(Vector3.ZERO, 1.0, 0.96, 1.0, 6))


## A powder keg, 1.15 m high.
static func get_keg() -> ArrayMesh:
	return _fetch(&"keg", func(blocks: MeshBlocks) -> void:
		blocks.add_drum(Vector3.ZERO, 0.36, 0.46, 0.55, 8)
		blocks.add_drum(Vector3.UP * 0.55, 0.46, 0.36, 0.55, 8))


## The glowing hoops of a keg: they say that it burns.
static func get_keg_hoops() -> ArrayMesh:
	return _fetch(&"hoops", func(blocks: MeshBlocks) -> void:
		for height: float in [0.20, 0.80]:
			blocks.add_drum(Vector3.UP * height, 0.47, 0.47, 0.10, 8)
		blocks.add_drum(Vector3.UP * 1.08, 0.12, 0.05, 0.22, 5))


## An iron bowl on three legs.
static func get_brazier() -> ArrayMesh:
	return _fetch(&"brazier", func(blocks: MeshBlocks) -> void:
		for n in 3:
			var out: Vector3 = Vector3(cos(TAU * n / 3.0), 0.0, sin(TAU * n / 3.0))
			blocks.add_limb(out * 0.48, out * 0.20 + Vector3.UP * 0.95, 0.06, 0.06, 4)
		blocks.add_drum(Vector3.UP * 0.85, 0.24, 0.58, 0.38, 7))


static func get_brazier_coals() -> ArrayMesh:
	return _fetch(&"brazier_coals", func(blocks: MeshBlocks) -> void:
		blocks.add_drum(Vector3.UP * 1.16, 0.48, 0.18, 0.22, 6))


## A cluster of obsidian blades, about 1 m wide and 1.6 m high.
static func get_shards() -> ArrayMesh:
	return _fetch(&"shards", func(blocks: MeshBlocks) -> void:
		for blade: Array in [[0.0, 0.0, 1.6, 0.24, 0.12], [0.9, 0.34, 1.1, 0.19, 0.34], [2.7, 0.30, 0.85, 0.17, 0.40], [4.3, 0.36, 1.25, 0.18, 0.30], [5.5, 0.24, 0.6, 0.15, 0.5]]:
			var out: Vector3 = Vector3(cos(blade[0]), 0.0, sin(blade[0]))
			blocks.add_drum(out * float(blade[1]), blade[3], 0.015, blade[2], 4, out * float(blade[2]) * float(blade[4])))


## A burnt tree, 4 m high: a leaning trunk with a few bare arms.
static func get_burnt_tree(kind: int) -> ArrayMesh:
	return _fetch(StringName("tree%d" % (kind % 3)), func(blocks: MeshBlocks) -> void:
		var lean: float = 0.35 * (kind % 3 - 1)
		var top: Vector3 = Vector3(lean, 4.0, 0.25)
		var fork: Vector3 = Vector3(lean * 0.3, 1.9, 0.0)
		blocks.add_curve([Vector3.ZERO, fork, top] as Array[Vector3], [0.26, 0.16, 0.03] as Array[float], 5)
		for n in 4:
			var way: float = TAU * n / 4.0 + kind * 1.3
			var from: Vector3 = fork.lerp(top, 0.18 * n)
			var out: Vector3 = Vector3(cos(way), 0.0, sin(way))
			blocks.add_curve([from, from + out * 0.75 + Vector3.UP * 0.35, from + out * 1.05 + Vector3.UP * 1.15] as Array[Vector3], [0.10, 0.06, 0.02] as Array[float], 4))


## Sharpened stakes in a row, 3 m wide.
static func get_stakes() -> ArrayMesh:
	return _fetch(&"stakes", func(blocks: MeshBlocks) -> void:
		for n in 5:
			var foot: Vector3 = Vector3((n - 2) * 0.62, 0.0, 0.0)
			blocks.add_limb(foot, foot + Vector3(0.06 * (n % 3 - 1), 1.75 + 0.2 * (n % 2), -0.75), 0.13, 0.02, 5)
		blocks.add_limb(Vector3(-1.5, 0.6, -0.2), Vector3(1.5, 0.6, -0.2), 0.07, 0.07, 4))


## The top of a tower: a broad crown with long teeth. `radius` is that of the
## tower below it.
static func make_crown(radius: float, height: float) -> ArrayMesh:
	var blocks: MeshBlocks = MeshBlocks.new()
	blocks.add_drum(Vector3.ZERO, radius, radius * 1.26, height * 0.36, 8)
	blocks.add_drum(Vector3.UP * height * 0.36, radius * 1.26, radius * 1.26, height * 0.16, 8)
	for n in 8:
		var way: float = TAU * (n + 0.5) / 8.0
		var out: Vector3 = Vector3(cos(way), 0.0, sin(way))
		var tall: float = height * (0.34 + 0.26 * (n % 2))
		blocks.add_drum(out * radius * 1.06 + Vector3.UP * height * 0.5, radius * 0.22, radius * 0.06, tall, 4, out * radius * 0.08)
	return blocks.make()


## Narrow windows in a tower that is 1 m thick and 1 m high.
static func get_slits() -> ArrayMesh:
	return _fetch(&"slits", func(blocks: MeshBlocks) -> void:
		for n in 4:
			var way: float = TAU * (n * 2 + 0.5) / 8.0
			var out: Vector3 = Vector3(cos(way), 0.0, sin(way))
			blocks.add_box(out * 0.86 + Vector3.UP * 0.5, Vector3(0.16, 0.38, 0.17), Basis(Vector3.UP, -way)))


## Torn cloth, 1 m wide and hanging 1 m down from its origin.
static func get_banner() -> ArrayMesh:
	return _fetch(&"banner", func(blocks: MeshBlocks) -> void:
		for n in 5:
			var long: float = [0.86, 1.0, 0.74, 0.95, 0.62][n]
			blocks.add_box(Vector3((n - 2) * 0.2, -long * 0.5, 0.0), Vector3(0.2, long, 0.05)))


static func _fetch(key: StringName, build: Callable) -> ArrayMesh:
	if not _made.has(key):
		var blocks: MeshBlocks = MeshBlocks.new()
		build.call(blocks)
		_made[key] = blocks.make()
	return _made[key]
