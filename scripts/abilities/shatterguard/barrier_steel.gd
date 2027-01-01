class_name BarrierSteel
extends RefCounted
## The look of the swords made of a broken barrier: golden light with a hot
## edge. The shape is that of SwordMesh, 1.25 m long, pointing along -Z. Aim
## one with StormSteel.aim().


static var _material: ShaderMaterial


static func make_sword() -> MeshInstance3D:
	var sword: MeshInstance3D = SwordMesh.make_steel()
	sword.material_override = _get_material()
	return sword


static func make_batch(parent: Node3D, capacity: int) -> MultiMesh:
	var sword: MeshInstance3D = SwordMesh.make_steel()
	var batch: MultiMesh = PooledBatch.add_to(parent, sword.mesh, _get_material(), capacity, false)
	sword.free()
	return batch


static func _get_material() -> ShaderMaterial:
	if _material == null:
		_material = SwordMesh.make_material(Schools.School.AEGIS, 0.85)
	return _material
