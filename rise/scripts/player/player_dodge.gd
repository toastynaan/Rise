class_name PlayerDodge
extends Node
## Dodge timing for the player: duration, cooldown and input buffering.
##
## Add this as a child of Player, named "Dodge".
##
## This node only decides WHEN a dodge runs, in which direction, and how fast.
## PlayerController reads that and applies the velocity. Nothing here moves
## the player directly.
##
## Whether a dodge grants invulnerability is still undecided in the GDD.
## Combat code can listen to `started` and `ended` when that is decided.

signal started(direction: Vector3)
signal ended

@export var distance: float = 4.5
@export var duration: float = 0.22
## Wait time after a dodge ends before the next one can start.
@export var cooldown: float = 0.5
## A dodge pressed this long before it becomes available still triggers.
@export var buffer_time: float = 0.12

var _is_active: bool = false
var _direction: Vector3 = Vector3.FORWARD
var _time_left: float = 0.0
var _cooldown_left: float = 0.0
var _buffer_left: float = 0.0


func is_active() -> bool:
	return _is_active


## The world direction of the current (or most recent) dodge.
func get_direction() -> Vector3:
	return _direction


## Movement speed during a dodge, in m/s.
func get_speed() -> float:
	return distance / duration


## Seconds until the dodge is available again. 0 means ready.
func get_cooldown_left() -> float:
	return _cooldown_left


## Call when the dodge button is pressed. The request stays alive for
## buffer_time, so a slightly early press is not lost.
func request() -> void:
	_buffer_left = buffer_time


## True when a dodge was requested and nothing here prevents it.
## The caller may add its own conditions, such as being on the floor.
func wants_to_start() -> bool:
	return _buffer_left > 0.0 and not _is_active and _cooldown_left <= 0.0


func start(direction: Vector3) -> void:
	_buffer_left = 0.0
	_direction = direction.normalized()
	_time_left = duration
	_is_active = true
	started.emit(_direction)


## Advances the timers. Call once per physics tick.
func tick(delta: float) -> void:
	_cooldown_left = maxf(_cooldown_left - delta, 0.0)
	_buffer_left = maxf(_buffer_left - delta, 0.0)

	if not _is_active:
		return

	_time_left -= delta
	if _time_left <= 0.0:
		_finish()


func _finish() -> void:
	_is_active = false
	_cooldown_left = cooldown
	ended.emit()
