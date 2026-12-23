class_name FieldLook
extends MeshInstance3D
## The glowing floor of the Electric Field: a circle, or a wedge ahead of a
## running player. Visual only.

const _SHADER: Shader = preload("res://shaders/electric_field.gdshader")
const _LIFT: float = 0.11
## The square reaches as far as the wedge can, in times the radius.
const _ROOM: float = 2.8

var _material: ShaderMaterial = ShaderMaterial.new()


func _ready() -> void:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(2.0, 2.0)
	mesh = plane
	_material.shader = _SHADER
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	position.y = _LIFT


func show_shape(radius: float, stretch: float, heading: Vector3) -> void:
	var size: float = radius * _ROOM
	scale = Vector3(size, 1.0, size)
	rotation.y = atan2(-heading.x, -heading.z)
	_material.set_shader_parameter("size", size)
	_material.set_shader_parameter("radius", radius)
	_material.set_shader_parameter("stretch", stretch)
