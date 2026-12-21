class_name PlayerFacing
extends Node3D
## Turns the player to face a direction.
##
## Attach to VisualRoot. Everything that must follow the player's facing is
## a child of this node. For now that is the placeholder body.
##
## The Player root itself never rotates. PlayerController decides which way
## to face and calls this script to do the turning. Forward is -Z, which is
## Godot's convention.

## How quickly the model turns. Higher is snappier.
@export var turn_speed: float = 14.0


## The direction the model is facing, flat on the ground.
func get_direction() -> Vector3:
	var forward: Vector3 = -global_basis.z
	forward.y = 0.0
	return forward.normalized()


## Turns smoothly toward a flat direction. Call once per physics tick.
func turn_toward(direction: Vector3, delta: float) -> void:
	var weight: float = 1.0 - exp(-turn_speed * delta)
	rotation.y = lerp_angle(rotation.y, _get_yaw_for(direction), weight)


## Snaps to a flat direction with no smoothing.
func face_instantly(direction: Vector3) -> void:
	rotation.y = _get_yaw_for(direction)


func _get_yaw_for(direction: Vector3) -> float:
	return atan2(-direction.x, -direction.z)
