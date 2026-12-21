class_name SlashFlash
extends MeshInstance3D
## A bright line that appears where a cut lands and thins out to nothing.
##
## Made in code with SlashFlash.spawn(). It frees itself when done.
## Visual only. Removing it changes nothing about gameplay.

const _TIME: float = 0.2
const _COLOR: Color = Color(0.86, 0.88, 1.0)


## Shows a cut line through `position`. `length` is in meters.
static func spawn(level: Node, position: Vector3, length: float) -> void:
	var flash: SlashFlash = SlashFlash.new()
	level.add_child(flash)
	flash.global_position = position
	flash._play(length)


func _play(length: float) -> void:
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(0.14, 0.14, length)
	mesh = box
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = _COLOR
	material_override = material
	# Any diagonal, so repeated cuts do not look identical.
	rotation = Vector3(randf_range(-0.9, 0.9), randf() * TAU, 0.0)

	var tween: Tween = create_tween()
	tween.tween_property(self, "scale", Vector3(0.0, 0.0, 1.3), _TIME).set_ease(Tween.EASE_IN)
	tween.tween_callback(queue_free)
