class_name MannequinMesh
extends RefCounted
## Builds one mesh out of several mannequin parts.
##
## The horde draws every enemy with a single batched mesh, so the seven
## parts are merged into one. Each vertex remembers which part it belongs
## to (stored in UV2.x). The mannequin shader uses that to swing the arms
## and legs.
##
## Used by HordeRenderer (whole body), GibSim (whole body and halves) and
## MannequinDisplay (the player's placeholder body).

## Meshes built so far. Building one takes about 11 ms, too long in a fight.
static var _built: Dictionary = {}


## Merges the given parts (MannequinSpec.Part values) into one mesh.
## `origin` is subtracted from every vertex. Pass the middle of the piece
## to get a mesh that tumbles around its own centre.
## The same mesh is handed out again, so do not change it.
static func build(parts: Array[int], origin: Vector3 = Vector3.ZERO) -> ArrayMesh:
	var key: Array = [parts.duplicate(), origin]
	if not _built.has(key):
		_built[key] = _merge(parts, origin)
	return _built[key]


static func _merge(parts: Array[int], origin: Vector3) -> ArrayMesh:
	var vertices: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var part_ids: PackedVector2Array = PackedVector2Array()
	var indices: PackedInt32Array = PackedInt32Array()

	for part in parts:
		var source: Array = MannequinSpec.make_part_mesh(part).get_mesh_arrays()
		var source_vertices: PackedVector3Array = source[Mesh.ARRAY_VERTEX]
		var source_normals: PackedVector3Array = source[Mesh.ARRAY_NORMAL]
		var source_indices: PackedInt32Array = source[Mesh.ARRAY_INDEX]
		var first_vertex: int = vertices.size()
		var offset: Vector3 = MannequinSpec.PART_CENTERS[part] - origin

		for vertex_index in source_vertices.size():
			vertices.append(source_vertices[vertex_index] + offset)
			normals.append(source_normals[vertex_index])
			part_ids.append(Vector2(float(part), 0.0))
		for index in source_indices:
			indices.append(first_vertex + index)

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV2] = part_ids
	arrays[Mesh.ARRAY_INDEX] = indices

	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
