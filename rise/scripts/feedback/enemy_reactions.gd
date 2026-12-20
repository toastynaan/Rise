class_name EnemyReactions
extends Node
## Stagger and death feedback for an enemy.
##
## Add as a child of the enemy root and set `ai` and `visual_root`.
##   STAGGER -> the model snaps into a backward lean, then recovers.
##   DEAD    -> the model squashes flat.
## The white flash on every hit is a separate node (HitFlash).
##
## Presentation only. It moves the model, never the enemy's collision.

@export var ai: MeleeEnemyAI
@export var visual_root: Node3D
## How far the model leans back when staggered.
@export_range(0.0, 60.0, 1.0, "degrees") var stagger_lean_degrees: float = 22.0
@export var death_squash_time: float = 0.25

var _tween: Tween


func _ready() -> void:
	ai.state_changed.connect(_on_state_changed)


func _on_state_changed(new_state: MeleeEnemyAI.State) -> void:
	if new_state == MeleeEnemyAI.State.STAGGER:
		_play_stagger()
	elif new_state == MeleeEnemyAI.State.DEAD:
		_play_death()


func _play_stagger() -> void:
	_restart_tween()
	# Forward is -Z, so a positive X rotation tips the model backward.
	visual_root.rotation.x = deg_to_rad(stagger_lean_degrees)
	_tween.tween_property(visual_root, "rotation:x", 0.0, ai.stagger_time)


func _play_death() -> void:
	_restart_tween()
	_tween.set_ease(Tween.EASE_IN)
	_tween.tween_property(visual_root, "scale", Vector3(1.3, 0.05, 1.3), death_squash_time)


func _restart_tween() -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
