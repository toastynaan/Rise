class_name BallLook
extends Node3D
## The glowing ball of a LightningBall, with currents that reach for the
## floor. Visual only.

const _SHADER: Shader = preload("res://shaders/ball_lightning.gdshader")
const _GAP: float = 0.1
## It looks larger than what it touches, or it is lost in a crowd.
const _SHOWN: float = 1.3

var _ball: MeshInstance3D
var _material: ShaderMaterial = ShaderMaterial.new()
var _light: OmniLight3D
var _wait: float = 0.0


func _ready() -> void:
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 24
	sphere.rings = 12
	_material.shader = _SHADER
	_ball = MeshInstance3D.new()
	_ball.mesh = sphere
	_ball.material_override = _material
	_ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ball)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.86, 0.5)
	_light.light_energy = 0.7
	add_child(_light)


func show_ball(radius: float, charge: float, delta: float) -> void:
	var pulse: float = 1.0 + 0.05 * sin(Time.get_ticks_msec() * 0.012)
	_ball.scale = Vector3.ONE * radius * _SHOWN * pulse
	_light.omni_range = 2.5 + radius * 4.0
	_material.set_shader_parameter("charge", charge)
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = _GAP
	var out: Vector3 = Vector3(randf_range(-1.0, 1.0), randf_range(-0.5, 0.8), randf_range(-1.0, 1.0)).normalized()
	var foot: Vector3 = global_position + out * radius * 2.7
	LightningBolts.draw(self, global_position + out * radius * 0.9, foot, 0.22, 0.13, 0.4)
