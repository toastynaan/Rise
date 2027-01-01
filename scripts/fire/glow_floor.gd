class_name GlowFloor
extends RefCounted
## Flat squares of glowing, scorched floor in one batch. The Hellfire Fusion and
## the Fire Carpet use them. The Fire school itself burns the ground with
## BurntGround, which follows the hills.

const _SHADER: Shader = preload("res://shaders/fire_floor.gdshader")
const _STRIDE: int = 16


## A batch of flat squares in the burning floor shader.
static func make(capacity: int) -> MultiMeshInstance3D:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(2.0, 2.0)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _SHADER
	# Under everything else that is see-through, or it hides the flames.
	material.render_priority = -1
	plane.material = material
	var batch: MultiMeshInstance3D = MultiMeshInstance3D.new()
	batch.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	batch.multimesh = MultiMesh.new()
	batch.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	batch.multimesh.use_custom_data = true
	batch.multimesh.mesh = plane
	batch.multimesh.instance_count = capacity
	batch.multimesh.visible_instance_count = 0
	batch.multimesh.custom_aabb = AABB(Vector3(-500.0, -50.0, -500.0), Vector3(1000.0, 100.0, 1000.0))
	return batch


## Writes one square into the buffer of a batch from make().
static func write(buffer: PackedFloat32Array, slot: int, place: Vector3, radius: float, look_seed: float, glow: float, scorch: float, molten: float) -> void:
	var at: int = slot * _STRIDE
	buffer[at] = radius
	buffer[at + 3] = place.x
	buffer[at + 5] = 1.0
	# Each square lies a hair above the last, so overlaps do not flicker.
	buffer[at + 7] = place.y + 0.03 + fmod(slot * 0.0007, 0.05)
	buffer[at + 10] = radius
	buffer[at + 11] = place.z
	buffer[at + 12] = look_seed
	buffer[at + 13] = glow
	buffer[at + 14] = scorch
	buffer[at + 15] = molten
