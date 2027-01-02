class_name ArcShapes
extends RefCounted
## The jagged lines that LiveArcs shows. A few shapes of each kind are made once
## and then used by everybody.
##
##   ArcShapes.pick(ArcShapes.Kind.BALL)
##
## All of them are made for a size of 1 meter.

enum Kind {
	## All over a ball. Some leave it and curl back.
	BALL,
	## Long ones over the upper half of a ball.
	DOME,
	## Around a standing body, from its feet at 0 to its head at 1.
	BODY,
	## Around a line along Z, from -1 to 1.
	SHAFT,
}

const _OF_EACH: int = 14

static var _kept: Dictionary = {}


static func pick(kind: Kind) -> ArrayMesh:
	if not _kept.has(kind):
		var shapes: Array[ArrayMesh] = []
		for n in _OF_EACH:
			shapes.append(_make(kind))
		_kept[kind] = shapes
	return (_kept[kind] as Array[ArrayMesh]).pick_random()


## One line through `points`. `widths` has one number for each point.
static func make_line(points: PackedVector3Array, widths: PackedFloat32Array) -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_line(tool, points, widths, false)
	return tool.commit()


## A bolt like the shaft of Lightning Spear, along Z from 0 to 1, with `steps` sharp
## bends. Each one leans out to one side and snaps back to the other. Sideways its
## size is 1 meter, so scale only its length.
static func pick_bolt(steps: int) -> ArrayMesh:
	var key: String = "bolt%d" % steps
	if not _kept.has(key):
		var shapes: Array[ArrayMesh] = []
		for n in _OF_EACH / 2:
			shapes.append(_make_bolt(steps))
		_kept[key] = shapes
	return (_kept[key] as Array[ArrayMesh]).pick_random()


static func _make_bolt(steps: int) -> ArrayMesh:
	var points: PackedVector3Array = PackedVector3Array([Vector3.ZERO])
	var widths: PackedFloat32Array = PackedFloat32Array([0.15])
	for n in steps:
		var at: float = (n + 1.0 + randf_range(-0.22, 0.22)) / (steps + 1.0)
		var back: float = 0.035 / steps
		var out: float = randf_range(0.075, 0.13)
		var lean: float = randf_range(-0.05, 0.05)
		points.append(Vector3(out, lean, at + back))
		points.append(Vector3(-out * 0.7, -lean, at - back))
		widths.append(0.8)
		widths.append(1.0)
	points.append(Vector3.BACK)
	widths.append(0.15)
	return make_line(points, widths)


static func _make(kind: Kind) -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	match kind:
		Kind.BALL:
			for n in 7:
				var stray: float = randf_range(0.15, 0.5) if n < 2 else 0.05
				_add_shard(tool, _crawl(_random_way(), randi_range(4, 9), 0.24, stray))
		Kind.DOME:
			for n in 3:
				var start: Vector3 = _random_way()
				start.y = randf_range(0.25, 0.95)
				_add_shard(tool, _crawl(start.normalized(), randi_range(10, 17), 0.13, 0.02))
		Kind.BODY:
			for n in 2:
				_add_shard(tool, _wind(randf_range(0.05, 0.5), randf_range(0.3, 0.55)))
		Kind.SHAFT:
			for n in 3:
				_add_shard(tool, _twist())
	return tool.commit()


static func _random_way() -> Vector3:
	var height: float = randf_range(-1.0, 1.0)
	var out: float = sqrt(1.0 - height * height)
	var angle: float = randf() * TAU
	return Vector3(cos(angle) * out, height, sin(angle) * out)


## A walk over a ball of size 1. `stray` is how far its middle leaves the ball.
static func _crawl(start: Vector3, steps: int, stride: float, stray: float) -> PackedVector3Array:
	var points: PackedVector3Array = PackedVector3Array()
	var at: Vector3 = start
	var heading: Vector3 = at.cross(_random_way()).normalized()
	for n in steps + 1:
		var lift: float = sin(PI * n / steps) * stray + randf_range(0.0, 0.03)
		points.append(at * (1.02 + lift))
		heading = heading.rotated(at, randf_range(-0.75, 0.75))
		at = (at + heading * stride * randf_range(0.5, 1.5)).normalized()
		heading = heading.slide(at).normalized()
	return points


## Around a body, from `low` upward.
static func _wind(low: float, tall: float) -> PackedVector3Array:
	var points: PackedVector3Array = PackedVector3Array()
	var angle: float = randf() * TAU
	var turn: float = randf_range(1.6, 3.4) * (1.0 if randf() < 0.5 else -1.0)
	for n in 10:
		var share: float = n / 9.0
		var out: float = randf_range(0.2, 0.34)
		var around: float = angle + turn * share
		points.append(Vector3(cos(around) * out, low + tall * share + randf_range(-0.05, 0.05), sin(around) * out))
	return points


## Around a shaft along Z.
static func _twist() -> PackedVector3Array:
	var points: PackedVector3Array = PackedVector3Array()
	var angle: float = randf() * TAU
	var from: float = randf_range(-0.9, 0.1)
	for n in 9:
		var out: float = randf_range(0.05, 0.2)
		angle += randf_range(-0.9, 1.3)
		points.append(Vector3(cos(angle) * out, sin(angle) * out, from + 0.11 * n))
	return points


## A thin line with fine kinks that swells in places and is pointed at both ends, and
## often a twig that leaves it.
static func _add_shard(tool: SurfaceTool, points: PackedVector3Array) -> void:
	points = _fray(points, 0.15, 2)
	var boldness: float = randf_range(0.5, 1.2)
	_add_line(tool, points, _swell(points.size(), boldness), true)
	if randf() < 0.65:
		var root: int = randi_range(points.size() / 4, points.size() * 2 / 3)
		var way: Vector3 = (points[root + 1] - points[root - 1]).normalized() + _random_way() * 0.8
		var long: float = points[0].distance_to(points[points.size() - 1]) * randf_range(0.2, 0.4)
		var twig: PackedVector3Array = _fray(PackedVector3Array([points[root], points[root] + way.normalized() * long]), 0.17, 3)
		var widths: PackedFloat32Array = PackedFloat32Array()
		for n in twig.size():
			widths.append(boldness * 0.5 * (1.0 - float(n) / (twig.size() - 1)))
		_add_line(tool, twig, widths, true)


## Every piece becomes two, with its middle pushed aside. `rough` is how far, as a
## share of its length.
static func _fray(points: PackedVector3Array, rough: float, times: int) -> PackedVector3Array:
	for round in times:
		var finer: PackedVector3Array = PackedVector3Array()
		for n in points.size() - 1:
			finer.append(points[n])
			finer.append((points[n] + points[n + 1]) * 0.5 + _random_way() * points[n].distance_to(points[n + 1]) * rough)
		finer.append(points[points.size() - 1])
		points = finer
	return points


static func _swell(count: int, boldness: float) -> PackedFloat32Array:
	var widths: PackedFloat32Array = PackedFloat32Array()
	var shift: float = randf() * TAU
	for n in count:
		var share: float = float(n) / (count - 1)
		widths.append(sin(PI * share) * boldness * (0.75 + 0.45 * sin(share * 9.0 + shift)))
	return widths


## With `is_soft` two pieces meet without a gap. Without, each corner stays hard.
static func _add_line(tool: SurfaceTool, points: PackedVector3Array, widths: PackedFloat32Array, is_soft: bool) -> void:
	for n in points.size() - 1:
		var way: Vector3 = (points[n + 1] - points[n]).normalized()
		var ways: Array[Vector3] = [way, way]
		if is_soft:
			ways[0] = (points[n + 1] - points[maxi(n - 1, 0)]).normalized()
			ways[1] = (points[mini(n + 2, points.size() - 1)] - points[n]).normalized()
		for corner: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(-1, 0), Vector2i(1, 1), Vector2i(-1, 1)]:
			tool.set_normal(ways[corner.y])
			tool.set_uv(Vector2(corner.x, widths[n + corner.y]))
			tool.add_vertex(points[n + corner.y])
