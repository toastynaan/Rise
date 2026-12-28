class_name JumpArc
extends RefCounted
## The gravity of one jump, with a soft peak.
##
## Used by PlayerJump. While the jump key stays down, gravity is weaker near
## the top of the jump, so there is time to aim the landing. That makes the
## jump longer. The levels are built from how far a jump goes, so the fall
## after the peak is faster: just enough that the player is back at the height
## they jumped from at the same moment as without the soft peak. Below that
## height gravity rests until a normal fall is just as fast. So a jump down
## from a ledge covers the same distance too.
##
## Letting go of the key ends the soft part. A jump that is only tapped never
## has one.

enum Part {
	## Normal gravity: no jump, or one without a soft peak.
	PLAIN,
	RISE,
	PEAK,
	## Making up for the time the peak took.
	FALL,
}

## The fall is never pulled harder than this many times normal gravity. With
## a peak so long that this is not enough, held jumps do go farther.
const _MOST_PULL: float = 2.0
## If the speed is off by more than this, in m/s, something else has moved
## the player: a ceiling, a skill, a push. It is not this jump any more.
const _SLACK: float = 0.05

var _part: Part = Part.PLAIN
## The vertical speed the player jumped with, and the one they have now.
var _start_speed: float = 0.0
var _speed: float = 0.0
## Meters above the place the player jumped from.
var _height: float = 0.0
## Seconds until a jump without a soft peak is back at that place.
var _time_left: float = 0.0
var _fall_gravity: float = 0.0
var _feel: MovementFeel = MovementFeel.get_feel()


## Call in the tick of the jump, with the speed the player really leaves with.
func start(speed: float, delta: float) -> void:
	_part = Part.RISE
	_start_speed = speed
	_speed = speed
	_height = speed * delta
	_time_left = 2.0 * speed / _feel.gravity


func end() -> void:
	_part = Part.PLAIN


## The gravity for this tick. `speed` is the player's vertical speed now.
func get_gravity(speed: float, is_held: bool, delta: float) -> float:
	if _part == Part.PLAIN:
		return _feel.gravity
	if absf(speed - _speed) > _SLACK:
		end()
		return _feel.gravity
	_choose_part(speed, is_held, delta)
	var gravity: float = _get_pull()
	_speed = speed - gravity * delta
	_height += _speed * delta
	_time_left -= delta
	return gravity


func _choose_part(speed: float, is_held: bool, delta: float) -> void:
	var is_soft: bool = is_held and absf(speed) < _feel.peak_speed
	if _part == Part.RISE:
		if is_soft:
			_part = Part.PEAK
		elif not is_held:
			end()
	elif _part == Part.PEAK and not is_soft:
		_part = Part.FALL
		_fall_gravity = _get_fall_gravity(speed, delta)


func _get_pull() -> float:
	if _part == Part.PEAK:
		return _feel.gravity * _feel.peak_gravity
	if _part == Part.FALL and _height > 0.0:
		return _fall_gravity
	if _part == Part.FALL and -_speed > _get_normal_fall():
		return 0.0
	return _feel.gravity


## How fast a jump without a soft peak falls at this height.
func _get_normal_fall() -> float:
	return sqrt(_start_speed * _start_speed - 2.0 * _feel.gravity * _height)


## Falling from `height` in the time `t` that is left, with the speed `v` at
## the start, takes a gravity of 2 * (height + v * t) / t². Speed changes in
## steps of one tick here, which makes the t² a t * (t + tick).
func _get_fall_gravity(speed: float, delta: float) -> float:
	var most: float = _feel.gravity * _MOST_PULL
	if _time_left < delta:
		return most
	var needed: float = 2.0 * (_height + speed * _time_left) / (_time_left * (_time_left + delta))
	return clampf(needed, _feel.gravity, most)
