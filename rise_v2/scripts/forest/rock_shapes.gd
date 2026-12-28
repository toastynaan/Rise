class_name RockShapes
extends RefCounted
## The meshes of loose rock, each made once: a few clean, flat faces.

## The outline of a cliff from its top down: how far out, and how high. It
## never leans outward, so its faces catch the sun, and its top is broad
## enough for moss.
const _CLIFF: Array[Vector2] = [
	Vector2(0.0, 0.50), Vector2(0.24, 0.49), Vector2(0.40, 0.36), Vector2(0.45, 0.10), Vector2(0.49, -0.20), Vector2(0.52, -0.50)]
const _CLIFF_SIDES: int = 9

static var _made: Dictionary = {}


## A lump about one unit wide. `rough` is how far it is from a ball.
static func get_lump(rough: float = 1.0) -> ArrayMesh:
	return _get_made("lump%.2f" % rough, _make.bind(9, 6, _get_lump_point.bind(9, 6, rough)))


## A small piece with few faces, for rubble.
static func get_shard() -> ArrayMesh:
	return _get_made("shard", _make.bind(5, 3, _get_lump_point.bind(5, 3, 1.3)))


## A block with steep sides and a broad top, about one unit wide.
static func get_cliff() -> ArrayMesh:
	return _get_made("cliff", _make.bind(_CLIFF_SIDES, _CLIFF.size() - 1, _get_cliff_point))


static func _get_made(key: String, build: Callable) -> ArrayMesh:
	if not _made.has(key):
		_made[key] = build.call()
	return _made[key]


## `get_point` turns a ring, counted from the top, and a side into a place.
static func _make(sides: int, rings: int, get_point: Callable) -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	for ring in rings:
		for side in sides:
			var a: Vector3 = get_point.call(ring, side)
			var b: Vector3 = get_point.call(ring, side + 1)
			var c: Vector3 = get_point.call(ring + 1, side + 1)
			var d: Vector3 = get_point.call(ring + 1, side)
			for point: Vector3 in [a, c, b, a, d, c]:
				tool.add_vertex(point)
	tool.generate_normals()
	return tool.commit()


static func _get_lump_point(ring: int, side: int, sides: int, rings: int, rough: float) -> Vector3:
	var down: float = PI * float(ring) / rings
	var around: float = TAU * float(side % sides) / sides
	var bulge: float = 0.5 * (1.0 + rough * (-0.16 + 0.16 * sin(around * 3.0 + ring * 1.7) + 0.08 * sin(around * 5.0 - ring * 2.9)))
	return Vector3(sin(down) * cos(around), cos(down), sin(down) * sin(around)) * bulge


static func _get_cliff_point(ring: int, side: int) -> Vector3:
	var around: float = TAU * float(side % _CLIFF_SIDES) / _CLIFF_SIDES
	var bulge: float = 1.0 + 0.15 * sin(around * 2.0 + 0.6) + 0.09 * sin(around * 4.0 + 2.0) + 0.03 * sin(around * 3.0 + ring * 2.1)
	var out: Vector2 = Vector2(cos(around), sin(around)) * _CLIFF[ring].x * bulge
	# The top slants a little.
	var high: float = _CLIFF[ring].y + out.x * 0.16 * maxf(_CLIFF[ring].y, 0.0)
	return Vector3(out.x, high, out.y)
