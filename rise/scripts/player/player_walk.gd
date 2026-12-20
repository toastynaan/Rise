class_name PlayerWalk
extends Node
## Walking and sprinting for the player: speeds and acceleration.
##
## Add as a child of Player, named "Walk".
##
## This node only works out the player's horizontal walking velocity.
## PlayerController asks for it once per physics tick and applies it.

@export var walk_speed: float = 5.5
@export var sprint_speed: float = 8.5
## How quickly the player reaches full speed on the ground, in m/s per second.
@export var ground_acceleration: float = 60.0
## How quickly the player stops when there is no input, in m/s per second.
@export var ground_deceleration: float = 45.0
## Steering while in the air. Low values mean little air control.
@export var air_acceleration: float = 20.0


## Returns the player's horizontal velocity for this physics tick.
## `direction` is where the player is steering. Its length is 0 to 1.
func get_next_velocity(current: Vector3, direction: Vector3, sprinting: bool, on_floor: bool, delta: float) -> Vector3:
	var target_speed: float = walk_speed
	if sprinting:
		target_speed = sprint_speed

	var rate: float = ground_acceleration
	if not on_floor:
		rate = air_acceleration
	elif direction.is_zero_approx():
		rate = ground_deceleration

	return current.move_toward(direction * target_speed, rate * delta)
