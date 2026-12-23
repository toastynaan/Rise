class_name BarrierHeat
extends MeshInstance3D
## Shows how hot the barrier is: low flames of white and gold around its foot,
## taller with more heat. They stay below the player's knees, out of the camera's
## way. Made by DivineFlameRule. Visual only.

const _RADIUS: float = 0.98
const _LOW: float = 0.12
const _HIGH: float = 0.62
const _SPEED: float = 2.5

var rule: DivineFlameRule

var _shown: float = 0.0
var _look: ShaderMaterial = FireLook.wall(16.0, 0.8)


func _ready() -> void:
	name = "BarrierHeat"
	mesh = FireLook.tube()
	FireLook.make_holy(_look)
	material_override = _look
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(delta: float) -> void:
	_shown = move_toward(_shown, rule.get_heat_share() if is_instance_valid(rule) else 0.0, _SPEED * delta)
	visible = _shown > 0.02
	if not visible:
		return
	var tall: float = lerpf(_LOW, _HIGH, _shown)
	scale = Vector3(_RADIUS, tall, _RADIUS)
	position = Vector3.UP * tall * 0.5
	_look.set_shader_parameter("opacity", smoothstep(0.0, 0.25, _shown))
