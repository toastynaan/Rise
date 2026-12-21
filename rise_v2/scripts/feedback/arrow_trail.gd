class_name ArrowTrail
extends MeshInstance3D
## A thin streak between an archer and its target that fades at once.
##
## Made in code with ArrowTrail.spawn(). It frees itself when done.
## Visual only. The archer's hit has already landed.

const _TIME: float = 0.14
const _COLOR: Color = Color(0.7, 0.55, 1.0)


static func spawn(level: Node, from: Vector3, to: Vector3) -> void:
	if from.distance_squared_to(to) < 0.01:
		return
	var trail: ArrowTrail = ArrowTrail.new()
	level.add_child(trail)
	trail._play(from, to)


func _play(from: Vector3, to: Vector3) -> void:
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(0.05, 0.05, from.distance_to(to))
	mesh = box
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = _COLOR
	material_override = material
	look_at_from_position((from + to) * 0.5, to, Vector3.UP)

	var tween: Tween = create_tween()
	tween.tween_property(self, "scale", Vector3(0.0, 0.0, 1.0), _TIME)
	tween.tween_callback(queue_free)
