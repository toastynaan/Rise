class_name DriftBatch
extends RefCounted
## Batches of things that hang in the air and move by themselves: open books,
## pieces of columns, splinters. One draw call each, only for the eye.


## Splinters of marble. `wide` is how far they stray, in meters, and `spin` how
## fast they turn.
static func add_marble(world: WorldFloor, mesh: Mesh, places: Array[Transform3D], wide: float = 0.25, spin: float = 0.16) -> MultiMeshInstance3D:
	return _add(world, mesh, places, {"rock_color": Color(0.66, 0.61, 0.66), "dark_color": Color(0.27, 0.23, 0.45), "circle": wide, "bob": minf(0.35, wide * 2.0), "spin": spin})


static func add_books(world: WorldFloor, places: Array[Transform3D]) -> MultiMeshInstance3D:
	var book: MeshBlocks = MeshBlocks.new()
	for side: float in [-1.0, 1.0]:
		book.add_box(Vector3(side * 0.24, 0.0, 0.0), Vector3(0.48, 0.07, 0.62))
	return _add(world, book.make(), places, {"rock_color": Color(0.84, 0.78, 0.74), "dark_color": Color(0.42, 0.24, 0.40), "circle": 1.1, "bob": 0.5, "spin": 0.3, "flap": 0.55})


static func _add(world: WorldFloor, mesh: Mesh, places: Array[Transform3D], values: Dictionary) -> MultiMeshInstance3D:
	var look: ShaderMaterial = ShaderMaterial.new()
	look.shader = preload("res://shaders/astral_drift.gdshader")
	for parameter: String in values:
		look.set_shader_parameter(parameter, values[parameter])
	var batch: MultiMeshInstance3D = world.add_batch(mesh, look, places)
	batch.extra_cull_margin = 3.0
	return batch
