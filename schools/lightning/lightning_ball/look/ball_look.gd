class_name BallLook
extends Node3D
## The ball of a LightningBall: dark blue glass with a bright rim, white arcs that
## crawl over it and leave it, and now and then one that reaches for the floor.
## Visual only.

const _SHADER: Shader = preload("res://schools/lightning/lightning_ball/look/ball.gdshader")
const _GAP: float = 0.45
## It looks larger than what it touches, or it is lost in a crowd.
const _SHOWN: float = 1.25
const _HALO: float = 2.2

var _ball: MeshInstance3D
var _paint: ShaderMaterial = ShaderMaterial.new()
var _arcs: LiveArcs
var _light: OmniLight3D
var _wait: float = 0.0
var _age: float = 0.0


func _ready() -> void:
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 32
	sphere.rings = 16
	_paint.shader = _SHADER
	_ball = MeshInstance3D.new()
	_ball.mesh = sphere
	_ball.material_override = _paint
	_ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ball)
	_arcs = LiveArcs.make(ArcShapes.Kind.BALL, 3, 0.06, 0.24)
	add_child(_arcs)
	_light = OmniLight3D.new()
	_light.light_color = Color(0.4, 0.66, 1.0)
	_light.light_energy = 0.9
	add_child(_light)


func show_ball(radius: float, charge: float, delta: float) -> void:
	_age += delta
	var grown: float = smoothstep(0.0, 0.25, _age)
	var size: float = radius * _SHOWN * grown * (1.0 + 0.04 * sin(_age * 11.0))
	_ball.scale = Vector3.ONE * maxf(size, 0.01)
	_arcs.scale = _ball.scale
	_arcs.strength = charge
	_light.omni_range = 2.5 + radius * 4.0
	_paint.set_shader_parameter(&"charge", charge)
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = _GAP * randf_range(0.6, 1.4)
	var out: Vector3 = Vector3(randf_range(-1.0, 1.0), randf_range(-1.4, -0.4), randf_range(-1.0, 1.0)).normalized()
	LightningBolts.draw(self, global_position + out * size * 0.9, global_position + out * size * _HALO, 0.14, 0.16, 0.5)
