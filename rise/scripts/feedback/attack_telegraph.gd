class_name AttackTelegraph
extends MeshInstance3D
## Shows where a melee attack will land, before it lands.
##
## Attach to a flat MeshInstance3D on the ground that covers the same area
## as the attack's MeleeHitbox. Set `attacker`.
##   windup -> the marker fades in. This is the warning.
##   active -> the marker turns bright for the hit.
##   end    -> the marker hides.
##
## Presentation only. The real hit area is the MeleeHitbox shape, so keep
## this mesh the same size when that shape changes.

@export var attacker: MeleeAttacker
@export var warning_color: Color = Color(1.0, 0.35, 0.2)
@export var strike_color: Color = Color(1.0, 0.9, 0.6)
## Marker opacity at the start and at the end of the windup.
@export var start_alpha: float = 0.15
@export var end_alpha: float = 0.7

var _material: StandardMaterial3D
var _tween: Tween


func _ready() -> void:
	_material = StandardMaterial3D.new()
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material_override = _material
	visible = false

	attacker.windup_started.connect(_on_windup_started)
	attacker.hit_window_opened.connect(_on_hit_window_opened)
	attacker.hit_window_closed.connect(_on_attack_over)
	attacker.attack_cancelled.connect(_on_attack_over)


func _on_windup_started(step: MeleeAttackStep) -> void:
	_stop_tween()
	_material.albedo_color = Color(warning_color, start_alpha)
	visible = true
	_tween = create_tween()
	_tween.tween_property(_material, "albedo_color:a", end_alpha, step.windup_time)


func _on_hit_window_opened(_step: MeleeAttackStep) -> void:
	_stop_tween()
	_material.albedo_color = Color(strike_color, 0.9)


func _on_attack_over(_step: MeleeAttackStep = null) -> void:
	_stop_tween()
	visible = false


func _stop_tween() -> void:
	if _tween != null:
		_tween.kill()
