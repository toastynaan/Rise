class_name PlayerWalk
extends Node
## Running for the player: speed and acceleration.
##
## Add as a child of Player, named "Walk".
##
## This node only works out the player's horizontal running velocity.
## PlayerController asks for it once per physics tick and applies it. The
## numbers are in MovementFeel.

## In m/s. It starts at the normal speed. PlayerStats raises it.
var run_speed: float = MovementFeel.get_feel().run_speed
## True while the player stands fast. They can still jump. See Martyr's Ring.
var is_rooted: bool = false

var _feel: MovementFeel = MovementFeel.get_feel()


## Returns the player's horizontal velocity for this physics tick.
## `direction` is where the player is steering. Its length is 0 to 1.
func get_next_velocity(current: Vector3, direction: Vector3, on_floor: bool, delta: float) -> Vector3:
	if is_rooted:
		return Vector3.ZERO
	var rate: float = _feel.ground_acceleration
	if not on_floor:
		rate = _feel.air_acceleration
	elif direction.is_zero_approx():
		rate = _feel.ground_deceleration
	# A faster player starts, turns and stops in the same time as a slow one.
	rate *= maxf(run_speed / _feel.run_speed, 1.0)
	return current.move_toward(direction * run_speed, rate * delta)
