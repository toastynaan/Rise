class_name ShotTrail
extends RefCounted
## The painted stroke behind something that flies, in the paints of a school.
##
##   add_child(ShotTrail.make(Schools.School.FORCE, 0.3, 2.0))
##   var trails: MultiMesh = ShotTrail.make_batch(self, Schools.School.FROST, 64)
##   ShotTrail.write(trails, slot, place, direction, 0.2, 1.8)
##
## A single one points its head along -Z, as everything that flies does.
## Visual only.

const _SHADER: Shader = preload("res://shaders/shot_trail.gdshader")

static var _strip: QuadMesh


## `width` is half the width of its head, in meters.
static func make(school: int, width: float, length: float) -> MeshInstance3D:
	var material: ShaderMaterial = _make_material(school)
	material.set_shader_parameter("is_single", true)
	var trail: MeshInstance3D = ForceLook.make_visual(_get_strip(), material)
	trail.scale = Vector3(width, 1.0, length)
	trail.custom_aabb = AABB(Vector3(-1.0, -1.0, -0.2), Vector3(2.0, 2.0, 1.4))
	return trail


static func make_batch(parent: Node3D, school: int, capacity: int) -> MultiMesh:
	return PooledBatch.add_to(parent, _get_strip(), _make_material(school), capacity, false)


static func write(batch: MultiMesh, slot: int, place: Vector3, direction: Vector3, width: float, length: float, strength: float = 1.0) -> void:
	batch.set_instance_transform(slot, SoulLook.aim(place, direction, Vector3(width, 1.0, length)))
	batch.set_instance_custom_data(slot, Color(fmod(slot * 0.37, 1.0), strength, 0.0, 0.0))


static func _make_material(school: int) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _SHADER
	SchoolPaint.fill(material, school)
	return material


## A strip cut into pieces, or the stroke would bend where it is long.
static func _get_strip() -> QuadMesh:
	if _strip == null:
		_strip = QuadMesh.new()
		_strip.size = Vector2(2.0, 1.0)
		_strip.subdivide_depth = 6
	return _strip
