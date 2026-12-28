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
## PlayerSlide asks instead. The numbers are in MovementFeel. This node knows
## jumps off the ground. When the player can jump in the air is decided by
## AirMoves, which calls spring().
##
## The helpers:
## - Coyote time: the player can still jump for a moment after running off
##   an edge.
## - Jump buffer: a jump pressed just before landing still happens.
## - A soft peak while the jump key is held. See JumpArc.

## Every jump, also those in the air.
signal jumped

const _NO_SPRING: float = -1.0

## How high a jump goes, in meters. It starts at the normal height.
var jump_height: float = MovementFeel.get_feel().jump_height
## Jumps the player can make in the air before they touch the ground again.
var extra_jumps: int = 0
## True in the tick in which the player jumps off the ground.
var has_just_jumped: bool = false

var _coyote_left: float = 0.0
var _buffer_left: float = 0.0
## How high the jump in the air goes that this tick will make, in meters.
var _spring_height: float = _NO_SPRING
var _arc: JumpArc = JumpArc.new()
var _feel: MovementFeel = MovementFeel.get_feel()

@onready var _input: PlayerInput = $"../Input"


## Call when the jump button is pressed.
func request() -> void:
	_buffer_left = _feel.buffer_time


## Call while a skill carries the player. A press in that time is not lost, it
## counts when the skill is over.
func keep_waiting() -> void:
	if _buffer_left > 0.0:
		_buffer_left = _feel.buffer_time


## True while a press waits that is not a jump off the ground any more.
func is_waiting() -> bool:
	return _buffer_left > 0.0 and _coyote_left <= 0.0


## How long the press still waits, in seconds.
func get_wait_left() -> float:
	return _buffer_left


## Jumps in the air in this tick, this many meters high. It uses up the press.
func spring(height: float) -> void:
	_spring_height = height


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

	if _spring_height != _NO_SPRING:
		return _spring(current_speed, delta)
	if can_jump and _buffer_left > 0.0 and _coyote_left > 0.0:
		has_just_jumped = true
		return _take_off(_get_jump_speed(jump_height) + lift, delta)
	if on_floor:
		_arc.end()
		return current_speed
	var gravity: float = _arc.get_gravity(current_speed, _input.is_jump_held(), delta)
	return maxf(current_speed - gravity * delta, -_feel.max_fall_speed)


## A jump in the air never slows down a player who rises faster already.
func _spring(current_speed: float, delta: float) -> float:
	var speed: float = maxf(_get_jump_speed(_spring_height), current_speed)
	_spring_height = _NO_SPRING
	return _take_off(speed, delta)


func _take_off(speed: float, delta: float) -> float:
	_buffer_left = 0.0
	_coyote_left = 0.0
	_arc.start(speed, delta)
	jumped.emit()
	return speed


## The upward speed needed to rise this high under this gravity.
func _get_jump_speed(height: float) -> float:
	return sqrt(2.0 * _feel.gravity * height)
