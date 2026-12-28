class_name SoulThread
extends MultiMeshInstance3D
## Green threads from a soul lantern to the dead it is waking. One node for
## each lantern draws all of its threads.
##
##   threads.set_thread(0, flame, body, 1.0)
##   threads.hide_from(1)

const _MATERIAL: Shader = preload("res://shaders/soul_thread.gdshader")
const _HALF_WIDTH: float = 0.16


static func make(most: int) -> SoulThread:
	var threads: SoulThread = SoulThread.new()
	var strip: PlaneMesh = PlaneMesh.new()
	strip.size = Vector2.ONE
	strip.subdivide_depth = 10
	strip.orientation = PlaneMesh.FACE_Z
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _MATERIAL
	material.set_shader_parameter("deep", CryptLook.SOUL)
	material.set_shader_parameter("pale", CryptLook.SOUL.lightened(0.6))
	var batch: MultiMesh = MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	batch.mesh = strip
	batch.instance_count = most
	batch.visible_instance_count = 0
	threads.multimesh = batch
	threads.material_override = material
	threads.top_level = true
	threads.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	threads.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	threads.custom_aabb = AABB(Vector3.ONE * -130.0, Vector3.ONE * 260.0)
	return threads


func set_thread(index: int, from: Vector3, to: Vector3, strength: float) -> void:
	var along: Vector3 = to - from
	var side: Vector3 = along.cross(Vector3.RIGHT).normalized()
	multimesh.set_instance_transform(index, Transform3D(Basis(side, along, side.cross(along).normalized()), from))
	multimesh.set_instance_custom_data(index, Color(float(index) * 0.17, strength, _HALF_WIDTH, 0.0))


func show_count(count: int) -> void:
	multimesh.visible_instance_count = count
