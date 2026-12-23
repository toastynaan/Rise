class_name PooledBatch
extends RefCounted
## Makes an empty MultiMesh that a script fills by hand: many copies of
## one mesh in one draw call. Each copy has a transform, a colour and four
## numbers for its shader.


## Adds the batch to `parent` and returns it. Set visible_instance_count
## to the number of copies in use.
static func add_to(parent: Node3D, mesh: Mesh, material: Material, capacity: int, shadows: bool) -> MultiMesh:
	var batch: MultiMesh = MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.use_custom_data = true
	batch.mesh = mesh
	batch.instance_count = capacity
	batch.visible_instance_count = 0
	# A fixed, generous box saves the engine from measuring the batch.
	batch.custom_aabb = AABB(Vector3(-500.0, -50.0, -500.0), Vector3(1000.0, 100.0, 1000.0))
	var instance: MultiMeshInstance3D = MultiMeshInstance3D.new()
	instance.multimesh = batch
	instance.material_override = material
	instance.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if not shadows:
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	return batch
