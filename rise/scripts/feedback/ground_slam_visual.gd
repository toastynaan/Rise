class_name GroundSlamVisual
extends Node3D
## Placeholder ground slam effect, until real animation and VFX exist.
##
## Add under the player with a flat ring mesh child named "Shockwave". Set
## `attacker` (the slam's MeleeAttacker), `visual_root` (the player model)
## and `radius` (match the SlamHitbox radius).
##   windup -> the model rises.
##   impact -> the model drops, and the ring grows out to the slam's radius.
##
## Presentation only. The real hit area is the SlamHitbox.

@export var attacker: MeleeAttacker
@export var visual_root: Node3D
## How far the ring spreads, in meters. Keep equal to the SlamHitbox radius.
@export var radius: float = 3.5
## How high the model rises during the windup, in meters.
@export var rise_height: float = 0.7
@export var shockwave_time: float = 0.3
@export var shockwave_color: Color = Color(1.0, 0.85, 0.5)

var _material: StandardMaterial3D
var _model_tween: Tween
var _ring_tween: Tween

@onready var _shockwave: MeshInstance3D = $Shockwave


func _ready() -> void:
	_material = StandardMaterial3D.new()
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shockwave.material_override = _material
	_shockwave.visible = false

	attacker.windup_started.connect(_on_windup_started)
	attacker.hit_window_opened.connect(_on_impact)
	attacker.attack_cancelled.connect(_on_cancelled)


func _on_windup_started(step: MeleeAttackStep) -> void:
	_move_model_to(rise_height, step.windup_time, Tween.EASE_OUT)


func _on_impact(_step: MeleeAttackStep) -> void:
	_move_model_to(0.0, 0.05, Tween.EASE_IN)

	# The ring mesh is 1 m in radius, so its scale equals its radius.
	_shockwave.visible = true
	_shockwave.scale = Vector3(0.3, 1.0, 0.3)
	_material.albedo_color = Color(shockwave_color, 0.9)
	if _ring_tween != null:
		_ring_tween.kill()
	_ring_tween = create_tween().set_parallel()
	_ring_tween.tween_property(_shockwave, "scale", Vector3(radius, 1.0, radius), shockwave_time)
	_ring_tween.tween_property(_material, "albedo_color:a", 0.0, shockwave_time)
	_ring_tween.chain().tween_callback(_shockwave.hide)


func _on_cancelled() -> void:
	_move_model_to(0.0, 0.1, Tween.EASE_IN)


func _move_model_to(height: float, duration: float, ease_type: Tween.EaseType) -> void:
	if _model_tween != null:
		_model_tween.kill()
	_model_tween = create_tween().set_ease(ease_type)
	_model_tween.tween_property(visual_root, "position:y", height, duration)
