class_name FarIsles
extends Node3D
## Islands far off in the night, above and below, that rise and sink slowly.
## They follow the camera half way, so they are always in reach of the eye.
## Only for the eye. Made by AstralSanctum.

const _COUNT: int = 30
const _FOLLOW: float = 0.5

var dice: RandomNumberGenerator
var mood: WorldMood


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var look: ShaderMaterial = ShaderMaterial.new()
	look.shader = preload("res://shaders/astral_far.gdshader")
	look.set_shader_parameter("haze_color", mood.mist_color)
	look.set_shader_parameter("shade_color", mood.high_color)
	look.set_shader_parameter("light_color", mood.rock_color)
	look.set_shader_parameter("light_way", Basis.from_euler(Vector3(-deg_to_rad(mood.sun_height), deg_to_rad(mood.sun_turn), 0.0)).z)
	for kind in 3:
		_add_kind(kind, look)


func _process(_delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null:
		global_position = Vector3(camera.global_position.x, 0.0, camera.global_position.z) * _FOLLOW


func _add_kind(kind: int, look: Material) -> void:
	var batch: MultiMesh = MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = AstralShapes.make_far_isle(kind)
	@warning_ignore("integer_division")
	batch.instance_count = _COUNT / 3
	for n in batch.instance_count:
		var angle: float = TAU * (n + kind / 3.0 + dice.randf_range(-0.14, 0.14)) / batch.instance_count
		var out: float = dice.randf_range(158.0, 222.0)
		var size: float = dice.randf_range(12.0, 40.0)
		var high: float = dice.randf_range(-52.0, 40.0)
		# Nothing large hangs in front of the way down.
		if absf(angle_difference(angle, -PI * 0.5)) < 0.30:
			high = dice.randf_range(-62.0, -24.0)
		var place: Vector3 = Vector3(cos(angle) * out, high, sin(angle) * out)
		batch.set_instance_transform(n, Transform3D(Basis(Vector3.UP, dice.randf() * TAU) * Basis.from_scale(Vector3(1.0, dice.randf_range(0.85, 1.4), 1.0) * size), place))
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = batch
	node.material_override = look
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-260.0, -140.0, -260.0), Vector3(520.0, 280.0, 520.0))
	add_child(node)
