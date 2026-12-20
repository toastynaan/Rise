class_name PlayerJump
extends Node
## Jumping and falling for the player: jump height, gravity, and two small
## helpers that make jumps feel reliable.
##
## Add as a child of Player, named "Jump".
##
## This node only works out the player's vertical speed. PlayerController
## asks for it once per physics tick and applies it.
##
## The helpers:
## - Coyote time: the player can still jump for a moment after walking off
##   an edge.
## - Jump buffer: a jump pressed just before landing still happens.

signal jumped

## How high a jump goes, in meters.
@export var jump_height: float = 1.3
@export var gravity: float = 24.0
@export var max_fall_speed: float = 40.0
@export var coyote_time: float = 0.1
@export var buffer_time: float = 0.12

var _coyote_left: float = 0.0
var _buffer_left: float = 0.0


## Call when the jump button is pressed.
func request() -> void:
	_buffer_left = buffer_time


## Returns the player's vertical speed for this physics tick.
## `can_jump` lets the caller block jumps, for example during an attack.
func get_next_vertical_speed(current_speed: float, on_floor: bool, can_jump: bool, delta: float) -> float:
	_buffer_left = maxf(_buffer_left - delta, 0.0)
	if on_floor:
		_coyote_left = coyote_time
	else:
		_coyote_left = maxf(_coyote_left - delta, 0.0)

	if can_jump and _buffer_left > 0.0 and _coyote_left > 0.0:
		_buffer_left = 0.0
		_coyote_left = 0.0
		jumped.emit()
		return _get_jump_speed()

	if on_floor:
		return current_speed
	return maxf(current_speed - gravity * delta, -max_fall_speed)


## The upward speed needed to reach jump_height under this gravity.
func _get_jump_speed() -> float:
	return sqrt(2.0 * gravity * jump_height)
