class_name AreaLook
extends Node3D
## The circle of a Gravity Area: darker ground with a bright torn edge, and rings that
## run inward with every pull. It lies on the ground and follows hills. Visual only.

const _SHADER: Shader = preload("res://schools/gravity/gravity_area/look/area_field.gdshader")
const _ROOM: float = 1.2
## How far above and below the player it still finds the ground.
const _DEPTH: float = 2.2
const _PULL_TIME: float = 0.45

var player: PlayerController
var radius: float = 3.2

var _paint: ShaderMaterial = ShaderMaterial.new()
var _box: MeshInstance3D
var _pulled: float = 1.0


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3.ONE * 2.0
	_paint.shader = _SHADER
	_box = ForceLook.make_visual(box, _paint)
	add_child(_box)


## One more ring runs inward.
func pull() -> void:
	_pulled = 0.0


func _process(delta: float) -> void:
	global_position = player.get_global_transform_interpolated().origin
	_pulled = minf(_pulled + delta / _PULL_TIME, 1.0)
	_box.scale = Vector3(radius * _ROOM, _DEPTH, radius * _ROOM)
	_paint.set_shader_parameter(&"radius", radius)
	_paint.set_shader_parameter(&"pulled", _pulled)
