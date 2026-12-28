class_name CaveShapes
extends RefCounted
## Meshes of the cave itself: pillars, hanging stones, rock faces, crystals and
## mushrooms. All are turned shapes with flat planes. Each is made once for each
## set of numbers, so that things of one shape are drawn together.

static var _made: Dictionary = {}


## A shape turned around its middle. `profile` lists radius and height from the
## top down. `rough` bends its planes, the same way from top to bottom, so that
## long folds run down it. `lean` shifts the top aside.
static func turn(profile: Array[Vector2], sides: int, rough: float, luck: int, lean: Vector2 = Vector2.ZERO) -> ArrayMesh:
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = luck
	var folds: PackedFloat32Array = PackedFloat32Array()
	for side in sides:
		folds.append(1.0 + rough * dice.randf_range(-1.0, 1.0))
	var foot: float = profile[-1].y
	var tall: float = maxf(profile[0].y - foot, 0.01)
	var rings: Array[PackedVector3Array] = []
	for point in profile:
		var ring: PackedVector3Array = PackedVector3Array()
		var aside: Vector2 = lean * (point.y - foot) / tall
		for side in sides:
			var out: Vector2 = Vector2.from_angle(TAU * (side + 0.3 * (folds[side] - 1.0)) / sides) * point.x * folds[side] * (1.0 + rough * 0.35 * dice.randf_range(-1.0, 1.0))
			ring.append(Vector3(out.x + aside.x, point.y, out.y + aside.y))
		rings.append(ring)
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	for row in rings.size() - 1:
		for side in sides:
			var next: int = (side + 1) % sides
			var a: Vector3 = rings[row][side]
			var b: Vector3 = rings[row][next]
			var c: Vector3 = rings[row + 1][next]
			var d: Vector3 = rings[row + 1][side]
			for corner: Vector3 in [a, c, b, a, d, c]:
				tool.add_vertex(corner)
	tool.generate_normals()
	return tool.commit()


## A pillar that holds the roof of the cavern: wide at its foot and at its top.
static func get_pillar(kind: int, waist: float, height: float) -> ArrayMesh:
	return _get_made("pillar %d %.1f %.1f" % [kind, waist, height], func() -> ArrayMesh:
		var profile: Array[Vector2] = [
			Vector2(waist * 3.6, height), Vector2(waist * 2.1, height * 0.86), Vector2(waist * 1.3, height * 0.66), Vector2(waist, height * 0.42),
			Vector2(waist * 1.04, height * 0.22), Vector2(waist * 1.25, height * 0.09), Vector2(waist * 1.62, height * 0.02), Vector2(waist * 1.8, -4.0)]
		return turn(profile, 13, 0.17, 40 + kind, Vector2(waist * 0.7, waist * 0.4)))


## A stone that hangs down. Its origin is its tip, and it is `height` long.
static func get_spike(kind: int, width: float, height: float) -> ArrayMesh:
	return _get_made("spike %d %.1f %.1f" % [kind, width, height], func() -> ArrayMesh:
		var profile: Array[Vector2] = [
			Vector2(width, height), Vector2(width * 0.62, height * 0.72), Vector2(width * 0.42, height * 0.44), Vector2(width * 0.20, height * 0.16), Vector2(0.02, 0.0)]
		return turn(profile, 7, 0.20, 70 + kind))


## What stays at the roof when the lower part of a hanging stone has fallen.
static func get_stump(width: float, height: float) -> ArrayMesh:
	return _get_made("stump %.1f %.1f" % [width, height], func() -> ArrayMesh:
		return turn([Vector2(width * 2.2, height), Vector2(width * 1.3, height * 0.45), Vector2(width * 0.98, 0.0), Vector2(0.01, 0.4)] as Array[Vector2], 7, 0.20, 91))


## A block of the terraces' edges. Its top is level, one unit high.
static func get_face(kind: int) -> ArrayMesh:
	return _get_made("face %d" % kind, func() -> ArrayMesh:
		var profile: Array[Vector2] = [Vector2(0.01, 0.0), Vector2(0.86, 0.0), Vector2(1.0, -0.06), Vector2(1.02, -0.55), Vector2(1.16, -0.86), Vector2(1.24, -1.08)]
		return turn(profile, 6 + kind % 2, 0.13, 120 + kind))


## A stone that stands up from the ground, 1 m high.
static func get_stub(kind: int) -> ArrayMesh:
	return _get_made("stub %d" % kind, func() -> ArrayMesh:
		return turn([Vector2(0.02, 1.0), Vector2(0.10, 0.62), Vector2(0.20, 0.26), Vector2(0.36, -0.1)] as Array[Vector2], 6, 0.22, 150 + kind))


## A bunch of `count` crystals about `height` meters high.
static func get_crystals(kind: int, count: int, height: float) -> ArrayMesh:
	return _get_made("crystals %d %d %.1f" % [kind, count, height], func() -> ArrayMesh:
		var dice: RandomNumberGenerator = RandomNumberGenerator.new()
		dice.seed = 200 + kind
		var blocks: MeshBlocks = MeshBlocks.new()
		for n in count:
			var share: float = 1.0
			var out: Vector3 = Vector3.ZERO
			if n > 0:
				share = dice.randf_range(0.36, 0.78)
				out = Vector3.RIGHT.rotated(Vector3.UP, TAU * n / (count - 1) + dice.randf_range(-0.4, 0.4))
			var tall: float = height * share
			var wide: float = height * 0.155 * (0.55 + share * 0.5)
			var way: Vector3 = (Vector3.UP + out * dice.randf_range(0.35, 0.80) + Vector3(0.10, 0.0, 0.06) * dice.randf_range(-1.0, 1.0)).normalized()
			var foot: Vector3 = out * height * 0.09 - way * 0.3
			var neck: Vector3 = foot + way * tall * 0.76
			blocks.add_limb(foot, neck, wide * 0.82, wide, 6)
			blocks.add_limb(neck, neck + way * tall * 0.24, wide, 0.02, 6)
		return blocks.make())


## The bud that throws the player: short petals of crystal around a flat plate.
static func get_bud() -> ArrayMesh:
	return _get_made("bud", func() -> ArrayMesh:
		var blocks: MeshBlocks = MeshBlocks.new()
		blocks.add_drum(Vector3.DOWN * 0.3, 1.25, 1.05, 0.52, 8)
		for n in 8:
			var out: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * n / 8.0)
			var way: Vector3 = (Vector3.UP * (0.55 + 0.25 * (n % 2)) + out).normalized()
			blocks.add_limb(out * 0.95 - way * 0.3, out * 0.95 + way * 0.55, 0.20, 0.24, 5)
			blocks.add_limb(out * 0.95 + way * 0.55, out * 0.95 + way * (1.15 + 0.35 * (n % 2)), 0.24, 0.01, 5)
		return blocks.make())


static func get_mushroom_stem(kind: int, height: float) -> ArrayMesh:
	return _get_made("stem %d %.1f" % [kind, height], func() -> ArrayMesh:
		var wide: float = height * 0.085
		return turn([Vector2(wide * 0.8, height * 0.94), Vector2(wide * 0.72, height * 0.55), Vector2(wide, height * 0.2), Vector2(wide * 1.7, -0.6)] as Array[Vector2], 8, 0.10, 230 + kind, Vector2(height * 0.10, 0.0)))


## The cap of the same mushroom. Its underside is what shines.
static func get_mushroom_cap(kind: int, height: float) -> ArrayMesh:
	return _get_made("cap %d %.1f" % [kind, height], func() -> ArrayMesh:
		var wide: float = height * 0.46
		var top: float = height * 1.20
		var profile: Array[Vector2] = [
			Vector2(0.02, top), Vector2(wide * 0.45, top - height * 0.03), Vector2(wide * 0.80, top - height * 0.11), Vector2(wide, top - height * 0.25), Vector2(wide * 0.93, top - height * 0.29)]
		return _shift(turn(profile, 11, 0.06, 260 + kind), Vector3(height * 0.10, 0.0, 0.0)))


static func get_mushroom_gills(kind: int, height: float) -> ArrayMesh:
	return _get_made("gills %d %.1f" % [kind, height], func() -> ArrayMesh:
		var wide: float = height * 0.46
		var low: float = height * 0.91
		return _shift(turn([Vector2(wide * 0.93, low), Vector2(wide * 0.5, low + height * 0.05), Vector2(wide * 0.12, low - height * 0.02)] as Array[Vector2], 11, 0.06, 260 + kind), Vector3(height * 0.10, 0.0, 0.0)))


static func _shift(mesh: ArrayMesh, by: Vector3) -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.append_from(mesh, 0, Transform3D(Basis.IDENTITY, by))
	return tool.commit()


static func _get_made(key: String, build: Callable) -> ArrayMesh:
	if not _made.has(key):
		_made[key] = build.call()
	return _made[key]
