class_name RockShapes
extends RefCounted
## The meshes of loose rock, each made once: a few clean, flat faces.

static var _made: Dictionary = {}


## A lump about one unit wide. `rough` is how far it is from a ball.
static func get_lump(rough: float = 1.0) -> ArrayMesh:
	return _get_made("lump%.2f" % rough, 9, 6, rough)


## A small piece with few faces, for rubble.
static func get_shard() -> ArrayMesh:
	return _get_made("shard", 5, 3, 1.3)


static func _get_made(key: String, sides: int, rings: int, rough: float) -> ArrayMesh:
	if not _made.has(key):
		_made[key] = _make(sides, rings, rough)
	return _made[key]


static func _make(sides: int, rings: int, rough: float) -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	for ring in rings:
		for side in sides:
			var a: Vector3 = _get_point(ring, side, sides, rings, rough)
			var b: Vector3 = _get_point(ring, side + 1, sides, rings, rough)
			var c: Vector3 = _get_point(ring + 1, side + 1, sides, rings, rough)
			var d: Vector3 = _get_point(ring + 1, side, sides, rings, rough)
			for point: Vector3 in [a, b, c, a, c, d]:
				tool.add_vertex(point)
	tool.generate_normals()
	return tool.commit()


static func _get_point(ring: int, side: int, sides: int, rings: int, rough: float) -> Vector3:
	var down: float = PI * float(ring) / rings
	var around: float = TAU * float(side % sides) / sides
	var bulge: float = 0.5 * (1.0 + rough * (-0.16 + 0.16 * sin(around * 3.0 + ring * 1.7) + 0.08 * sin(around * 5.0 - ring * 2.9)))
	return Vector3(sin(down) * cos(around), cos(down), sin(down) * sin(around)) * bulge
