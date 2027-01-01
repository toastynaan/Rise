class_name FlameMeshes
extends RefCounted
## The cards that fires are painted on: a single one, or many in one mesh. The
## shaders turn each card to the camera and put it in its place. The fire itself
## is in flame.gdshaderinc.
##
## Each card carries
##   UV     the place on the card, as on any picture
##   UV2    in a ring: x its number in its row, y its row from -1 to 1
##          in an arm: x the angle of the arm, y its place along it, 0 to 1
##          in a field: its place, from -1 to 1 both ways

const _NOISE: Texture2D = preload("res://schools/fire/shared/flame_noise.png")
const _CORNERS: Array[Vector2] = [Vector2(0.0, 1.0), Vector2(1.0, 1.0), Vector2(1.0, 0.0), Vector2(0.0, 0.0)]

const _GOLDEN_ANGLE: float = 2.39996
## The ways a camera can look at a field, each with a mesh of its own.
const _SECTORS: int = 12

static var _kept: Dictionary = {}


## A material for a shader that uses flame.gdshaderinc.
static func make_paint(shader: Shader) -> ShaderMaterial:
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = shader
	paint.set_shader_parameter("flame_noise", _NOISE)
	return paint


static func single() -> ArrayMesh:
	if not _kept.has("single"):
		_kept["single"] = _build(PackedVector2Array([Vector2.ZERO]))
	return _kept["single"]


## Rows of flames around a circle. The shader gives each its place, so that the
## far side is painted first.
static func ring(rows: int, in_a_row: int) -> ArrayMesh:
	var key: String = "ring %d %d" % [rows, in_a_row]
	if not _kept.has(key):
		var flames: PackedVector2Array = PackedVector2Array()
		for n in in_a_row:
			for row in rows:
				flames.append(Vector2(n, 0.0 if rows == 1 else lerpf(-1.0, 1.0, float(row) / (rows - 1))))
		_kept[key] = _build(flames)
	return _kept[key]


## Arms that reach out from a circle.
static func arms(count: int, in_an_arm: int) -> ArrayMesh:
	var key: String = "arms %d %d" % [count, in_an_arm]
	if not _kept.has(key):
		var flames: PackedVector2Array = PackedVector2Array()
		for arm in count:
			for n in in_an_arm:
				flames.append(Vector2(TAU * arm / count, float(n) / (in_an_arm - 1)))
		_kept[key] = _build(flames)
	return _kept[key]


## Flames all over a round patch, sorted for a camera that stands in `sector`.
## The far ones are painted first.
static func field(count: int, sector: int) -> ArrayMesh:
	var key: String = "field %d %d" % [count, sector]
	if not _kept.has(key):
		var toward: Vector2 = Vector2.RIGHT.rotated(TAU * sector / _SECTORS)
		var places: Array[Vector2] = []
		for n in count:
			places.append(Vector2.RIGHT.rotated(n * _GOLDEN_ANGLE) * sqrt((n + 0.4) / count))
		places.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.dot(toward) < b.dot(toward))
		_kept[key] = _build(PackedVector2Array(places))
	return _kept[key]


## Where the camera stands, seen from what it looks at.
static func get_sector(camera: Camera3D) -> int:
	if camera == null:
		return 0
	var back: Vector3 = camera.global_basis.z
	return posmod(roundi(atan2(back.z, back.x) / TAU * _SECTORS), _SECTORS)


static func _build(flames: PackedVector2Array) -> ArrayMesh:
	var points: PackedVector3Array = PackedVector3Array()
	var spots: PackedVector2Array = PackedVector2Array()
	var places: PackedVector2Array = PackedVector2Array()
	var corners: PackedInt32Array = PackedInt32Array()
	for flame in flames:
		var first: int = points.size()
		for corner in _CORNERS:
			points.append(Vector3(corner.x * 2.0 - 1.0, 1.0 - corner.y, 0.0))
			spots.append(corner)
			places.append(flame)
		corners.append_array([first, first + 2, first + 1, first, first + 3, first + 2])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = spots
	arrays[Mesh.ARRAY_TEX_UV2] = places
	arrays[Mesh.ARRAY_INDEX] = corners
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
