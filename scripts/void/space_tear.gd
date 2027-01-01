class_name SpaceTear
extends MeshInstance3D
## A small upright tear in the air, for something that comes out of it. It is
## no portal: nothing else can use it. Visual only.
##
##   SpaceTear.open(self, place, facing, 1.4, 0.5)

const _OPEN_TIME: float = 0.09
const _SHUT_TIME: float = 0.14


## `size` is its height. It stays open for `seconds`.
static func open(source: Node, place: Vector3, facing: Vector3, size: float, seconds: float) -> SpaceTear:
	var mouth: MeshInstance3D = VoidLook.make_mouth(true)
	var tear: SpaceTear = SpaceTear.new()
	tear.mesh = mouth.mesh
	tear.material_override = mouth.material_override
	mouth.free()
	tear.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tear.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	Level.of(source).add_child(tear)
	tear.global_transform = Transform3D(Basis.looking_at(facing, Vector3.UP).scaled_local(Vector3(size * 0.32, size * 0.5, 1.0)), place)
	VoidLook.set_value(tear, &"darkness", 0.95)
	# A value can only be tweened once it has been set.
	VoidLook.set_value(tear, &"open", 0.0)
	var material: ShaderMaterial = tear.material_override
	var tween: Tween = tear.create_tween()
	tween.tween_property(material, "shader_parameter/open", 1.0, _OPEN_TIME)
	tween.tween_interval(seconds)
	tween.tween_property(material, "shader_parameter/open", 0.0, _SHUT_TIME)
	tween.tween_callback(tear.queue_free)
	return tear
