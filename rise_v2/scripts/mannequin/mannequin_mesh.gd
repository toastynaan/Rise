class_name MannequinMesh
extends RefCounted
## Builds one mesh out of several parts of a body.
##
## The horde draws every enemy of a kind with a single batched mesh, so the
## seven parts are merged into one. Each vertex remembers which part it
## belongs to (stored in UV2.x), how loosely it hangs and how much it glows
## (both in UV2.y). The body shader uses that to swing the arms, the legs and
## the ears, and to light the eyes.
##
## Used by HordeRenderer (whole body), GibSim (whole body and pieces),
## Ragdoll (single parts) and MannequinDisplay (bosses).

## What a held thing and a shield are called in UV2.x. See body.gdshaderinc.
const _HELD: int = 7
const _SHIELD: int = 8
const _GLOW_STEPS: float = 15.0

## Meshes built so far. Building one takes about 11 ms, too long in a fight.
static var _built: Dictionary = {}


## Merges the given parts (MannequinSpec.Part values) into one mesh.
## `origin` is subtracted from every vertex. Pass the middle of the piece
## to get a mesh that tumbles around its own centre.
## `kind` is whose parts they are. Null is the plain mannequin.
## `with_carried` adds what the body carries, for one that is alive.
## The same mesh is handed out again, so do not change it.
static func build(parts: Array[int], origin: Vector3 = Vector3.ZERO, kind: BodyKind = null, with_carried: bool = false) -> ArrayMesh:
	if kind == null:
		kind = BodyKind.plain()
	var key: Array = [kind, parts.duplicate(), origin, with_carried]
	if not _built.has(key):
		var merger: Merger = Merger.new()
		for part in parts:
			merger.add(kind.get_surface(part), part, kind.get_center(part) - origin)
		if with_carried and kind.has_carried():
			var holder: int = kind.carried_by
			if holder == MannequinSpec.Part.ARM_RIGHT:
				holder = _HELD
			merger.add(kind.get_carried_surface(), holder, kind.get_carried_center() - origin)
		if with_carried and kind.has_shield():
			merger.add(kind.get_shield_surface(), _SHIELD, kind.get_shield_center() - origin)
		_built[key] = merger.finish()
	return _built[key]


## What a body carries, alone and around its own middle.
static func build_carried(kind: BodyKind) -> ArrayMesh:
	var key: Array = [kind, "carried"]
	if not _built.has(key):
		var merger: Merger = Merger.new()
		merger.add(kind.get_carried_surface(), MannequinSpec.Part.PELVIS, Vector3.ZERO)
		_built[key] = merger.finish()
	return _built[key]


## Collects the surfaces of several parts into one.
class Merger:
	var _vertices: PackedVector3Array = PackedVector3Array()
	var _normals: PackedVector3Array = PackedVector3Array()
	var _colors: PackedColorArray = PackedColorArray()
	var _part_ids: PackedVector2Array = PackedVector2Array()
	var _indices: PackedInt32Array = PackedInt32Array()

	func add(source: Array, part: int, offset: Vector3) -> void:
		var first_vertex: int = _vertices.size()
		var vertices: PackedVector3Array = source[Mesh.ARRAY_VERTEX]
		var looseness: PackedVector2Array = PackedVector2Array()
		# Only a painted body has colours. Its first UV says how loosely a
		# point hangs and how much it glows. On the mannequin it means nothing.
		if source[Mesh.ARRAY_COLOR] != null:
			_colors.append_array(source[Mesh.ARRAY_COLOR])
			looseness = source[Mesh.ARRAY_TEX_UV]
		for index in vertices.size():
			_vertices.append(vertices[index] + offset)
			var loose: float = 0.0
			if not looseness.is_empty():
				# Blender counts the second number from below, Godot from above.
				var glow: float = clampf(1.0 - looseness[index].y, 0.0, 1.0)
				loose = clampf(looseness[index].x, 0.0, 0.98) + roundf(glow * _GLOW_STEPS)
			_part_ids.append(Vector2(float(part), loose))
		_normals.append_array(source[Mesh.ARRAY_NORMAL])
		for index: int in source[Mesh.ARRAY_INDEX]:
			_indices.append(first_vertex + index)

	func finish() -> ArrayMesh:
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _vertices
		arrays[Mesh.ARRAY_NORMAL] = _normals
		arrays[Mesh.ARRAY_TEX_UV2] = _part_ids
		arrays[Mesh.ARRAY_INDEX] = _indices
		if not _colors.is_empty():
			arrays[Mesh.ARRAY_COLOR] = _colors
		var mesh: ArrayMesh = ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return mesh
