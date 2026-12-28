class_name PlayerJump
extends Node
## Jumping and falling for the player: jump height, gravity, and small
## helpers that make jumps feel reliable.
##
## Add as a child of Player, named "Jump". It expects a sibling named
## "Input".
##
## This node only works out the player's vertical speed. PlayerController
## asks for it once per physics tick and applies it. During a slide
## PlayerSlide asks instead. The numbers are in MovementFeel.
##
## The helpers:
## - Coyote time: the player can still jump for a moment after running off
##   an edge.
## - Jump buffer: a jump pressed just before landing still happens.
## - A soft peak while the jump key is held. See JumpArc.

signal jumped

## How high a jump goes, in meters. It starts at the normal height.
var jump_height: float = MovementFeel.get_feel().jump_height
## True in the tick in which the player jumps.
var has_just_jumped: bool = false

var _coyote_left: float = 0.0
var _buffer_left: float = 0.0
var _arc: JumpArc = JumpArc.new()
var _feel: MovementFeel = MovementFeel.get_feel()

@onready var _input: PlayerInput = $"../Input"


## Call when the jump button is pressed.
func request() -> void:
	_buffer_left = _feel.buffer_time


## Returns the player's vertical speed for this physics tick.
## `can_jump` lets the caller block jumps, for example during a slam. `lift`
## is upward speed that a jump adds to its own, from a rising slope.
func get_next_vertical_speed(current_speed: float, on_floor: bool, can_jump: bool, delta: float, lift: float = 0.0) -> float:
	has_just_jumped = false
	_buffer_left = maxf(_buffer_left - delta, 0.0)
	if on_floor:
		_coyote_left = _feel.coyote_time
	else:
		_coyote_left = maxf(_coyote_left - delta, 0.0)

	if can_jump and _buffer_left > 0.0 and _coyote_left > 0.0:
		return _jump(lift, delta)
	if on_floor:
		_arc.end()
		return current_speed
	var gravity: float = _arc.get_gravity(current_speed, _input.is_jump_held(), delta)
	return maxf(current_speed - gravity * delta, -_feel.max_fall_speed)


func _jump(lift: float, delta: float) -> float:
	_buffer_left = 0.0
	_coyote_left = 0.0
	has_just_jumped = true
	var speed: float = _get_jump_speed() + lift
	_arc.start(speed, delta)
	jumped.emit()
	return speed


## The upward speed needed to reach jump_height under this gravity.
func _get_jump_speed() -> float:
	return sqrt(2.0 * _feel.gravity * jump_height)
