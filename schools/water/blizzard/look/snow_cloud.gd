class_name SnowCloud
extends Node3D
## The body of a storm: a low cloud of driven snow, and the snow that runs over the
## ground under it. Visual only.
##
##   SnowCloud
##   ├── the cloud     snow_cloud.gdshader
##   └── the ground    ground_snow.gdshader

const _CLOUD: Shader = preload("res://schools/water/blizzard/look/snow_cloud.gdshader")
const _GROUND: Shader = preload("res://schools/water/blizzard/look/ground_snow.gdshader")
## As in the shaders: how tall the cloud is, how much longer than wide, and how deep the
## ground may lie.
const _TALL: float = 2.4
const _LONG: float = 1.3
const _DEEP: float = 1.4

static var _looks: Dictionary = {}

var _cloud: MeshInstance3D
var _ground: MeshInstance3D


func _init(is_red: bool = false) -> void:
	_cloud = _add_box(_CLOUD, 1, is_red)
	_ground = _add_box(_GROUND, -1, is_red)


func blow(radius: float, strength: float, is_closed: bool) -> void:
	(_cloud.mesh as BoxMesh).size = Vector3(radius, _TALL, radius * _LONG) * 2.0
	(_ground.mesh as BoxMesh).size = Vector3(radius, _DEEP, radius) * 2.0
	for box: MeshInstance3D in [_cloud, _ground]:
		box.set_instance_shader_parameter(&"radius", radius)
		box.set_instance_shader_parameter(&"is_closed", float(is_closed))
		box.set_instance_shader_parameter(&"strength", strength)


func _add_box(shader: Shader, order: int, is_red: bool) -> MeshInstance3D:
	if not _looks.has(shader):
		var look: ShaderMaterial = ShaderMaterial.new()
		look.shader = shader
		look.render_priority = order
		_looks[shader] = look
	var box: MeshInstance3D = MeshInstance3D.new()
	box.mesh = BoxMesh.new()
	box.material_override = _looks[shader]
	box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	box.set_instance_shader_parameter(&"is_red", float(is_red))
	box.set_instance_shader_parameter(&"own", randf())
	box.set_instance_shader_parameter(&"strength", 0.0)
	add_child(box)
	return box
