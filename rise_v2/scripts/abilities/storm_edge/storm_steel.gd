class_name StormSteel
extends RefCounted
## The look of Storm Edge's swords: pale steel with a current in it. The
## shape is that of SwordMesh, 1.25 m long, pointing along -Z.
##
##   var sword: MeshInstance3D = StormSteel.make_sword()
##   var batch: MultiMesh = StormSteel.make_batch(self, 8)

## The colour of an arc that carries a cut.
const TINT: Color = Color(0.86, 0.9, 1.0)
const _STEEL: Color = Color(0.82, 0.86, 0.95)
const _CURRENT: Color = Color(1.0, 0.84, 0.36)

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


## Points a sword of `size` along `way`, with its middle at `at`.
static func aim(way: Vector3, at: Vector3, size: float) -> Transform3D:
	var up: Vector3 = Vector3.UP
	if absf(way.y) > 0.98:
		up = Vector3.FORWARD
	return Transform3D(Basis.looking_at(way, up).scaled(Vector3.ONE * size), at)


static func _get_material() -> StandardMaterial3D:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.albedo_color = _STEEL
		_material.metallic = 0.5
		_material.roughness = 0.25
		_material.emission_enabled = true
		_material.emission = _CURRENT
		_material.emission_energy_multiplier = 0.28
	return _material
