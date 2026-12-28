class_name TreeShapes
extends RefCounted
## Builds the tree meshes of the forest in code: a trunk, a crown of
## hanging branches and a stump. All of them stand on their origin and are
## one unit tall trees of HEIGHT meters, so a transform sizes them.

## How tall a tree of scale 1 is, and how thick at its foot, in meters.
const HEIGHT: float = 13.0
const FOOT_RADIUS: float = 0.42
const _SIDES: int = 7
const _TOP_RADIUS: float = 0.08
const _STUMP_HEIGHT: float = 0.45
## The crown starts this far up and is made of this many skirts.
const _CROWN_FROM: float = 0.40
const _SKIRTS: int = 6
const _SKIRT_POINTS: int = 14
const _WIDEST: float = 2.35


static func make_trunk() -> ArrayMesh:
	return _make_column(FOOT_RADIUS, _TOP_RADIUS, HEIGHT)


static func make_stump() -> ArrayMesh:
	return _make_column(FOOT_RADIUS * 1.15, FOOT_RADIUS * 0.95, _STUMP_HEIGHT)


## Ragged cones, one above the other, each smaller than the one below.
static func make_crown() -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	for skirt in _SKIRTS:
		var share: float = float(skirt) / _SKIRTS
		var low: float = HEIGHT * lerpf(_CROWN_FROM, 0.94, share)
		# Not every row of branches is narrower than the one below.
		var width: float = _WIDEST * lerpf(1.0, 0.2, share) * (0.88 + 0.16 * sin(skirt * 2.6))
		_add_skirt(tool, low, low + HEIGHT * 0.2, width, skirt)
	tool.generate_normals()
	return tool.commit()


static func _add_skirt(tool: SurfaceTool, low: float, high: float, width: float, turn: int) -> void:
	var tip: Vector3 = Vector3(0.0, minf(high, HEIGHT * 1.04), 0.0)
	for n in _SKIRT_POINTS:
		var first: Vector3 = _get_skirt_point(n, low, width, turn)
		var second: Vector3 = _get_skirt_point(n + 1, low, width, turn)
		_add_triangle(tool, tip, second, first)
		_add_triangle(tool, Vector3(0.0, low + 0.5, 0.0), first, second)


## Every second point hangs lower and further out, like a branch. Some
## branches are long and some have broken off, so that the outline is ragged.
static func _get_skirt_point(n: int, low: float, width: float, turn: int) -> Vector3:
	var angle: float = TAU * float(n % _SKIRT_POINTS) / _SKIRT_POINTS + turn * 0.7
	var reach: float = width * 0.5
	var height: float = low + 0.5
	if n % 2 == 0:
		var length: float = 0.5 + 0.5 * sin((n % _SKIRT_POINTS) * 2.3 + turn * 1.9)
		reach = width * lerpf(0.72, 1.12, length)
		height = low - lerpf(0.25, 0.8, length)
	return Vector3(cos(angle) * reach, height, sin(angle) * reach)


static func _make_column(foot: float, top: float, height: float) -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in _SIDES:
		var from: Vector3 = _get_side(side)
		var to: Vector3 = _get_side(side + 1)
		_add_triangle(tool, from * foot, from * top + Vector3.UP * height, to * foot)
		_add_triangle(tool, to * foot, from * top + Vector3.UP * height, to * top + Vector3.UP * height)
		_add_triangle(tool, Vector3.UP * height, to * top + Vector3.UP * height, from * top + Vector3.UP * height)
	tool.generate_normals()
	return tool.commit()


static func _get_side(side: int) -> Vector3:
	var angle: float = TAU * float(side % _SIDES) / _SIDES
	return Vector3(cos(angle), 0.0, sin(angle))


static func _add_triangle(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	tool.add_vertex(a)
	tool.add_vertex(b)
	tool.add_vertex(c)
