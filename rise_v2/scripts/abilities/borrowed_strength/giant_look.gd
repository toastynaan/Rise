class_name GiantLook
extends Node3D
## The spirit that stands around the player, three stories tall. It is thin
## near the camera, so that it never hides the player. Visual only.

const _SIZE: float = 5.0
const _RISE_TIME: float = 0.35
const _FADE_TIME: float = 0.4
const _BODY: float = 0.07

var player: PlayerController
var seconds: float = 4.0

var _body: MeshInstance3D
var _look: ShaderMaterial
var _age: float = 0.0
var _walk: float = 0.0


func swing() -> void:
	_walk += PI


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_body = KiLook.body(_BODY)
	_look = _body.material_override
	_look.set_shader_parameter("outline", 0.42)
	_look.set_shader_parameter("pale", Color(0.62, 1.0, 0.9))
	_look.set_shader_parameter("fray", Vector2(-0.2, 0.5))
	_look.set_shader_parameter("near_fade", Vector2(4.5, 9.0))
	_look.set_shader_parameter("arm_swing", 1.2)
	add_child(_body)


func _process(delta: float) -> void:
	_age += delta
	if _age >= seconds or not is_instance_valid(player):
		queue_free()
		return
	var visual: Transform3D = (player.get_node("VisualRoot") as Node3D).get_global_transform_interpolated()
	var rise: float = smoothstep(0.0, _RISE_TIME, _age)
	global_transform = visual.scaled_local(Vector3(_SIZE, _SIZE * lerpf(0.25, 1.0, rise), _SIZE))
	_look.set_shader_parameter("single_walk", lerpf(float(_look.get_shader_parameter("single_walk")), _walk + 1.3, 1.0 - exp(-16.0 * delta)))
	_look.set_shader_parameter("single_strength", rise * clampf((seconds - _age) / _FADE_TIME, 0.0, 1.0))
