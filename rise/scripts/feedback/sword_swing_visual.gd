class_name SwordSwingVisual
extends Node3D
## Placeholder sword swing, until real attack animations exist.
##
## Attach to a Node3D named "SwordPivot" under the player's VisualRoot, with
## the blade mesh as a child pointing along -Z. Set `combat` and `attacker`.
## The pivot rotates so the blade sweeps through the attack:
##   windup   -> moves to the start of the sweep.
##   active   -> sweeps to the end.
##   recovery -> returns to the resting pose.
##
## Each combo step has its own sweep in `sweeps`. Angles are in degrees:
## X tilts the blade up (+) or down (-), Y turns it left (+) or right (-).
##
## Presentation only. The real hit area is the MeleeHitbox.

@export var combat: PlayerCombat
@export var attacker: MeleeAttacker
@export var rest_degrees: Vector3 = Vector3(-55.0, -70.0, 0.0)
## Start and end angles for each combo step, in order: [start, end, start, end, ...].
@export var sweeps: Array[Vector3] = [
	Vector3(-5.0, -110.0, 0.0), Vector3(-5.0, 110.0, 0.0),
	Vector3(-5.0, 110.0, 0.0), Vector3(-5.0, -110.0, 0.0),
	Vector3(115.0, 0.0, 0.0), Vector3(-35.0, 0.0, 0.0),
]
@export var return_time: float = 0.15

var _step_index: int = 0
var _tween: Tween


func _ready() -> void:
	rotation_degrees = rest_degrees
	combat.attack_started.connect(_on_attack_started)
	attacker.windup_started.connect(_on_windup_started)
	attacker.hit_window_opened.connect(_on_hit_window_opened)
	attacker.hit_window_closed.connect(_on_hit_window_closed)
	attacker.attack_cancelled.connect(_return_to_rest)


func _on_attack_started(_step: MeleeAttackStep, step_index: int) -> void:
	_step_index = step_index


func _on_windup_started(step: MeleeAttackStep) -> void:
	_rotate_to(sweeps[_step_index * 2], step.windup_time)


func _on_hit_window_opened(step: MeleeAttackStep) -> void:
	_rotate_to(sweeps[_step_index * 2 + 1], step.active_time)


func _on_hit_window_closed(_step: MeleeAttackStep) -> void:
	_return_to_rest()


func _return_to_rest() -> void:
	_rotate_to(rest_degrees, return_time)


func _rotate_to(target_degrees: Vector3, duration: float) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "rotation_degrees", target_degrees, duration)
