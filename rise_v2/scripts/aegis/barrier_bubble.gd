class_name BarrierBubble
extends MeshInstance3D
## The player's barrier as it is seen: a thin outline around them. It cracks as
## it wears down, lights up where it is struck, and is gone while Broken. Made
## by AegisRules. Visual only.

const _SIZE: Vector3 = Vector3(0.95, 1.2, 0.95)
const _HIT_FADE: float = 4.5
const _SHOW_SPEED: float = 5.0

var barrier: AegisBarrier

var _hit: float = 0.0
var _shown: float = 0.0
var _look: ShaderMaterial = ShaderMaterial.new()


func _ready() -> void:
	name = "BarrierBubble"
	var ball: SphereMesh = SphereMesh.new()
	ball.radial_segments = 32
	ball.rings = 16
	ball.radius = 1.0
	ball.height = 2.0
	mesh = ball
	scale = _SIZE
	position = Vector3.UP * 1.0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_look.shader = preload("res://shaders/aegis_bubble.gdshader")
	material_override = _look
	barrier.struck.connect(_on_struck)


func _process(delta: float) -> void:
	_hit = move_toward(_hit, 0.0, _HIT_FADE * delta)
	_shown = move_toward(_shown, 1.0 if barrier.is_up() else 0.0, _SHOW_SPEED * delta)
	visible = barrier.is_up()
	_look.set_shader_parameter("share", barrier.get_share())
	_look.set_shader_parameter("hit_light", _hit)
	_look.set_shader_parameter("strength", _shown)


func _on_struck(blow: AegisBlow) -> void:
	if blow.landing != AegisBlow.Landing.BARRIER:
		return
	_hit = 1.0
	_look.set_shader_parameter("hit_way", blow.way + Vector3.UP * 0.1)
	Sfx.play(&"arrow", -12.0)
