class_name PlayerWalk
extends Node
## Running for the player: speed and acceleration.
##
## Add as a child of Player, named "Walk".
##
## This node only works out the player's horizontal running velocity.
## PlayerController asks for it once per physics tick and applies it.

@export var run_speed: float = 7.5
## How quickly the player reaches full speed on the ground, in m/s per second.
@export var ground_acceleration: float = 70.0
## How quickly the player stops when there is no input, in m/s per second.
@export var ground_deceleration: float = 55.0
## Steering while in the air. High values give strong air control.
@export var air_acceleration: float = 35.0

## True while the player stands fast. They can still jump. See Martyr's Ring.
var is_rooted: bool = false


## Returns the player's horizontal velocity for this physics tick.
## `direction` is where the player is steering. Its length is 0 to 1.
func get_next_velocity(current: Vector3, direction: Vector3, on_floor: bool, delta: float) -> Vector3:
	if is_rooted:
		return Vector3.ZERO
	var rate: float = ground_acceleration
	if not on_floor:
		rate = air_acceleration
	elif direction.is_zero_approx():
		rate = ground_deceleration
	return current.move_toward(direction * run_speed, rate * delta)
