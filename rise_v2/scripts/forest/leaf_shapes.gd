class_name LeafShapes
extends RefCounted
## Builds foliage out of single leaves, for shaders/leaves.gdshaderinc, which
## says what each number at a corner means.
##
##   var leaves: LeafShapes = LeafShapes.new(5.0, 13.0)
##   leaves.add_clump(Vector3(0, 7, 0), Vector3(2, 1.6, 2), 130, 0.5)
##   mesh = leaves.make()
##
## A clump is a dark ball with leaves all over it. Every corner of a clump
## has the normal of the ball, so that the clump is lit as one soft shape.
##
## The same calls always give the same leaves.

const _CORE_SIDES: int = 9
const _CORE_RINGS: int = 5
## How large the dark middle is, compared to the clump.
const _CORE: float = 0.84
const _GOLDEN_ANGLE: float = 2.399963
const _MIDDLE: float = 0.0
const _LEAF: float = 1.0
const _PETAL: float = 2.0
const _HEART: float = 3.0

var _points: PackedVector3Array = PackedVector3Array()
var _normals: PackedVector3Array = PackedVector3Array()
var _own: PackedVector2Array = PackedVector2Array()
var _place: PackedVector2Array = PackedVector2Array()
var _corners: PackedInt32Array = PackedInt32Array()
var _low: float = 0.0
var _high: float = 1.0
var _dice: RandomNumberGenerator = RandomNumberGenerator.new()


## `low` and `high` are where the foliage begins and ends. Leaves near the
## top are lighter.
func _init(low: float, high: float) -> void:
	_low = low
	_high = high
	_dice.seed = 11


## `radii` is how far the clump reaches to each side.
func add_clump(middle: Vector3, radii: Vector3, count: int, size: float) -> void:
	_add_core(middle, radii * _CORE)
	for n in count:
		var up: float = 1.0 - 2.0 * (n + 0.5) / count
		var around: float = n * _GOLDEN_ANGLE + _dice.randf() * 0.5
		var out: Vector3 = Vector3(cos(around) * sqrt(1.0 - up * up), up, sin(around) * sqrt(1.0 - up * up))
		var root: Vector3 = middle + out * radii * _dice.randf_range(0.80, 1.03)
		_add_leaf(root, out, _get_leaf_way(out), size * _dice.randf_range(0.7, 1.25), _LEAF)


## Strands of ivy that hang down from the line between two places. `out` is
## the side they are seen from.
func add_curtain(from: Vector3, to: Vector3, drop: float, out: Vector3, strands: int, size: float) -> void:
	for strand in strands:
		var top: Vector3 = from.lerp(to, (strand + _dice.randf_range(0.2, 0.8)) / strands) + out * _dice.randf_range(0.02, 0.14)
		var length: float = drop * _dice.randf_range(0.35, 1.0)
		var leaves: int = maxi(ceili(length / (size * 0.42)), 2)
		for n in leaves:
			var down: float = length * n / leaves
			var side: Vector3 = (to - from).normalized() * (0.5 - float(n % 2)) * size
			var way: Vector3 = (Vector3.DOWN + side * 1.6 + out * _dice.randf_range(0.1, 0.6)).normalized()
			_add_leaf(top + Vector3.DOWN * down, (out + Vector3.UP * 0.35).normalized(), way, size * lerpf(1.15, 0.6, float(n) / leaves), _LEAF)


## A long leaf that bends down, for ferns. It is made of `parts` pieces.
func add_frond(root: Vector3, way: Vector3, length: float, width: float, parts: int = 4) -> void:
	var place: Vector3 = root
	var turn: Vector3 = (way + Vector3.UP * 1.5).normalized()
	var step: float = length / parts
	for n in parts:
		var next: Vector3 = (turn + (way * 0.7 + Vector3.DOWN * 0.45) * 0.55).normalized()
		for side: float in [-1.0, 1.0]:
			var aside: Vector3 = turn.cross(Vector3.UP).normalized() * side
			var tip: Vector3 = (aside + turn * 0.7).normalized()
			_add_leaf(place, (Vector3.UP + way * 0.3).normalized(), tip, width * sin(PI * (n + 0.9) / (parts + 0.8)), _LEAF)
		_add_leaf(place, (Vector3.UP + way * 0.3).normalized(), turn, step * 1.4, _LEAF)
		place += turn * step
		turn = next


## An open flower that looks towards `out`.
func add_flower(at: Vector3, out: Vector3, size: float) -> void:
	var side: Vector3 = out.cross(Vector3(0.3, 0.1, 0.9)).normalized()
	for n in 6:
		var way: Vector3 = side.rotated(out, TAU * n / 6.0)
		_add_leaf(at, out, (way + out * 0.25).normalized(), size, _PETAL)
	_add_leaf(at - side * size * 0.22 + out * size * 0.12, out, side, size * 0.44, _HEART, 0.6)


func make() -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_TEX_UV] = _own
	arrays[Mesh.ARRAY_TEX_UV2] = _place
	arrays[Mesh.ARRAY_INDEX] = _corners
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Mostly along the ball, a little outward and a little down.
func _get_leaf_way(out: Vector3) -> Vector3:
	var along: Vector3 = out.cross(Vector3(_dice.randf_range(-1.0, 1.0), _dice.randf_range(-1.0, 1.0), _dice.randf_range(-1.0, 1.0)))
	return (along.normalized() * 0.9 + out * 0.6 + Vector3.DOWN * 0.3).normalized()


## A leaf is a kite: a root, two sides and a tip. `width` is its share of the
## length.
func _add_leaf(root: Vector3, normal: Vector3, way: Vector3, length: float, part: float, width: float = 0.27) -> void:
	var side: Vector3 = way.cross(normal).normalized() * length * width
	var first: int = _points.size()
	var luck: float = _dice.randf()
	_add_corner(root, normal, luck, 0.0, part)
	_add_corner(root + way * length * 0.38 - side, normal, luck, 0.5, part)
	_add_corner(root + way * length, normal, luck, 1.0, part)
	_add_corner(root + way * length * 0.38 + side, normal, luck, 0.5, part)
	_corners.append_array([first, first + 1, first + 2, first, first + 2, first + 3])


func _add_corner(at: Vector3, normal: Vector3, luck: float, along: float, part: float) -> void:
	_points.append(at)
	_normals.append(normal)
	_own.append(Vector2(luck, along))
	_place.append(Vector2(clampf(inverse_lerp(_low, _high, at.y), 0.0, 1.0), part))


func _add_core(middle: Vector3, radii: Vector3) -> void:
	var first: int = _points.size()
	for ring in _CORE_RINGS + 1:
		for side in _CORE_SIDES:
			var down: float = PI * ring / _CORE_RINGS
			var around: float = TAU * side / _CORE_SIDES
			var out: Vector3 = Vector3(sin(down) * cos(around), cos(down), sin(down) * sin(around))
			_add_corner(middle + out * radii, out, 0.5, 0.5, _MIDDLE)
	for ring in _CORE_RINGS:
		for side in _CORE_SIDES:
			var a: int = first + ring * _CORE_SIDES + side
			var b: int = first + ring * _CORE_SIDES + (side + 1) % _CORE_SIDES
			_corners.append_array([a, b, b + _CORE_SIDES, a, b + _CORE_SIDES, a + _CORE_SIDES])
