class_name CrushLook
extends WellSwirl
## An open Force Crush: a black ball with a white ring, streaks that spiral into it
## over the ground, and rings of air that close in on it. Visual only.
##
## Made in code by ForceWell, which calls set_life() every frame.

const _BLACK: Shader = preload("res://schools/gravity/force_crush/look/black_ball.gdshader")
const _RING_GAP: float = 0.42
const _RING_TIME: float = 0.5

var _ring_wait: float = 0.0


func _ready() -> void:
	super()
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = _BLACK
	_ball.material_override = paint
	_core.hide()


func _process(delta: float) -> void:
	_ring_wait -= delta
	if _ring_wait <= 0.0:
		_ring_wait = _RING_GAP
		AirRings.open(self, global_position + Vector3.UP * 0.5, Vector3.UP, radius, radius * 0.25, _RING_TIME, 0.7)
