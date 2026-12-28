class_name AstralShapes
extends RefCounted
## The meshes that only the Astral Sanctum has, each made once.

static var _made: Dictionary = {}


## A standing ring of stones around the z axis, with its middle at the origin.
## `thick` is its size from the middle outward, `deep` along z. Stones in
## `missing` are gone, and the ones beside a hole have drifted out.
static func make_ring(radius: float, thick: float, deep: float, stones: int, missing: Array[int] = []) -> ArrayMesh:
	var blocks: MeshBlocks = MeshBlocks.new()
	var length: float = TAU * radius / stones * 1.03
	for n in stones:
		if n in missing:
			continue
		var angle: float = TAU * n / stones
		var out: float = 0.0
		var twist: float = 0.0
		if posmod(n + 1, stones) in missing or posmod(n - 1, stones) in missing:
			out = thick * (0.25 + 0.2 * sin(n * 5.1))
			twist = 0.16 * sin(n * 3.7)
		var place: Vector3 = Vector3(cos(angle), sin(angle), 0.0) * (radius + out)
		blocks.add_box(place, Vector3(thick, length * (1.0 - absf(twist)), deep), Basis(Vector3.BACK, angle + twist))
		if n % 4 == 0:
			blocks.add_box(place, Vector3(thick * 1.28, length * 0.42, deep * 1.22), Basis(Vector3.BACK, angle + twist))
	return blocks.make()


## A thin round band around the z axis.
static func make_band(radius: float, thick: float, deep: float, sides: int, missing: Array[int] = []) -> ArrayMesh:
	var blocks: MeshBlocks = MeshBlocks.new()
	for n in sides:
		if n in missing:
			continue
		var angle: float = TAU * n / sides
		blocks.add_box(Vector3(cos(angle), sin(angle), 0.0) * radius, Vector3(thick, TAU * radius / sides * 1.04, deep), Basis(Vector3.BACK, angle))
	return blocks.make()


## A star with four long points and two short ones, one unit wide.
static func get_star() -> ArrayMesh:
	return _get_made("star", func() -> ArrayMesh:
		var tool: SurfaceTool = SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_smooth_group(-1)
		var points: Array[Vector2] = []
		for n in 8:
			points.append(Vector2.from_angle(TAU * n / 8.0) * [0.5, 0.15][n % 2])
		for n in 8:
			var a: Vector2 = points[n]
			var b: Vector2 = points[(n + 1) % 8]
			for side: float in [-1.0, 1.0]:
				var corners: Array[Vector3] = [Vector3(0.0, 0.0, 0.14 * side), Vector3(a.x, a.y, 0.0), Vector3(b.x, b.y, 0.0)]
				if side > 0.0:
					corners = [corners[0], corners[2], corners[1]]
				for corner in corners:
					tool.add_vertex(corner)
		tool.generate_normals()
		return tool.commit())


## A few long crystals that grow out of one foot, one meter high.
static func get_crystals() -> ArrayMesh:
	return _get_made("crystals", func() -> ArrayMesh:
		var blocks: MeshBlocks = MeshBlocks.new()
		for row: Array in [[0.0, 0.0, 1.0, 0.17], [0.24, 1.1, 0.68, 0.13], [0.26, 3.2, 0.55, 0.12], [0.22, 4.9, 0.80, 0.11]]:
			var out: Vector3 = Vector3(cos(row[1]), 0.0, sin(row[1])) * row[0]
			var tip: Vector3 = out * 2.1 + Vector3.UP * row[2]
			var neck: Vector3 = (out - Vector3.DOWN * 0.1).lerp(tip, 0.72)
			blocks.add_limb(out + Vector3.DOWN * 0.1, neck, row[3] * 0.8, row[3], 5)
			blocks.add_limb(neck, tip, row[3], 0.01, 5)
		return blocks.make())


## A floating stone about one unit wide: broad and flat above, a tooth below.
static func get_floater() -> ArrayMesh:
	return _get_made("floater", func() -> ArrayMesh:
		var blocks: MeshBlocks = MeshBlocks.new()
		blocks.add_drum(Vector3(0.0, -0.12, 0.0), 0.47, 0.42, 0.14, 7)
		blocks.add_drum(Vector3(0.02, -0.42, 0.01), 0.24, 0.47, 0.30, 7)
		blocks.add_drum(Vector3(0.05, -0.85, 0.03), 0.03, 0.24, 0.43, 7, Vector3(-0.03, 0.0, -0.02))
		return blocks.make())


## An island far away, about one unit wide, with a ruin on it.
static func make_far_isle(kind: int) -> ArrayMesh:
	return _get_made("far%d" % kind, func() -> ArrayMesh:
		var blocks: MeshBlocks = MeshBlocks.new()
		blocks.add_drum(Vector3(0.0, -0.07, 0.0), 0.49, 0.44, 0.07, 9)
		blocks.add_drum(Vector3(0.03, -0.26, 0.0), 0.30, 0.49, 0.19, 9)
		blocks.add_drum(Vector3(0.0, -0.52, 0.03), 0.10, 0.30, 0.26, 9, Vector3(0.03, 0.0, -0.03))
		blocks.add_drum(Vector3(-0.03, -0.80, 0.02), 0.01, 0.10, 0.28, 9, Vector3(0.03, 0.0, 0.01))
		if kind == 0:
			for n in 5:
				var height: float = [0.30, 0.42, 0.22, 0.36, 0.14][n]
				blocks.add_drum(Vector3(-0.26 + n * 0.13, 0.0, 0.05 * sin(n * 2.0)), 0.030, 0.026, height, 6)
			blocks.add_box(Vector3(-0.17, 0.385, 0.02), Vector3(0.26, 0.05, 0.09), Basis(Vector3.BACK, 0.38))
		elif kind == 1:
			blocks.add_drum(Vector3(0.05, 0.0, 0.0), 0.13, 0.10, 0.34, 8)
			blocks.add_drum(Vector3(0.07, 0.40, 0.0), 0.105, 0.09, 0.20, 8)
			blocks.add_drum(Vector3(0.02, 0.68, 0.01), 0.10, 0.01, 0.20, 8, Vector3(0.05, 0.0, 0.0))
		else:
			for n in 11:
				if n == 6 or n == 7:
					continue
				var angle: float = PI * (n + 0.5) / 11.0
				blocks.add_box(Vector3(cos(angle) * 0.27, sin(angle) * 0.42, 0.0), Vector3(0.075, 0.12, 0.09), Basis(Vector3.BACK, angle))
		return blocks.make())


static func _get_made(key: String, build: Callable) -> ArrayMesh:
	if not _made.has(key):
		_made[key] = build.call()
	return _made[key]
