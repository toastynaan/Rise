class_name BarrierSteel
extends RefCounted
## The look of the swords made of a broken barrier: golden light with a hot
## edge. The shape is that of SwordMesh, 1.25 m long, pointing along -Z. Aim
## one with StormSteel.aim().

const _GOLD: Color = Color(1.0, 0.7, 0.24)

static var _material: StandardMaterial3D


static func make_sword() -> MeshInstance3D:
	var sword: MeshInstance3D = SwordMesh.make_steel()
	sword.material_override = _get_material()
	return sword


static func make_batch(parent: Node3D, capacity: int) -> MultiMesh:
	var sword: MeshInstance3D = SwordMesh.make_steel()
	var batch: MultiMesh = PooledBatch.add_to(parent, sword.mesh, _get_material(), capacity, false)
	sword.free()
	return batch


static func _get_material() -> StandardMaterial3D:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.albedo_color = _GOLD
		_material.metallic = 0.3
		_material.roughness = 0.3
		_material.emission_enabled = true
		_material.emission = _GOLD
		_material.emission_energy_multiplier = 0.75
		_material.rim_enabled = true
		_material.rim = 1.0
	return _material
