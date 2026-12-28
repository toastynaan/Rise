class_name PlayerSlide
extends Node
## Sliding, and the speed it leaves behind.
##
## Add as a child of Player, named "Slide". It expects the siblings "Walk"
## and "Jump", and from Tech the Bash and the SchoolSlides. The numbers are
## in MovementFeel, and what changes the speed is in SlideVelocity.
##
## Hold the slide key to drop into a slide. It has no speed of its own, only
## what the ground gives: downhill it speeds up, uphill and on the flat it
## slows down. Going fast over the top of a hill throws the player into the
## air, and landing on another slope with the key held turns the fall into
## speed again. That is how slides are chained. Small edges do not count as a
## hill: see GroundGrip.
##
## A slide that has run out is over, also with the key still held. The player
## runs on, and slides again where the ground falls away or after a new press.
##
## After a slide the player coasts. In the air the speed stays. On their feet
## it is gone after a moment, back to running speed.
##
## A skill that moves the player, such as the dash, goes first. The slide
## waits until it is over. Held on the ground, the slide then takes over the
## speed, up to a limit. Speed the player had before the skill is never lost.
##
## PlayerController asks is_active() every physics tick. While it is true,
## get_next_velocity() decides the whole movement.

## The slide key went down. Keeping it down does not count again.
signal pressed

## A slide gives its first push once in this many seconds.
const _PUSH_PAUSE: float = 1.6
## Ground that falls away by this much along the way starts a held slide
## again, in meters for each meter. It is steep enough to gain speed.
const _DOWNHILL: float = 0.12
## A start this much faster than running comes out of a dash, in m/s.
const _DASH_MARGIN: float = 2.0

## True while the slide key is held.
var is_held: bool = false
var is_sliding: bool = false
## True once the player has slid. See SlideTip.
var has_slid: bool = false
## Times the speed a slide loses to the ground and the air. Growth makes it
## lower. What the player's schools do comes on top. See SchoolSlides.
var loss_share: float = 1.0

var _velocity: SlideVelocity = SlideVelocity.new()
var _coasts: bool = false
## True after a slide has run out, until the key is let go.
var _is_spent: bool = false
var _was_on_floor: bool = false
var _holds_ground: bool = false
var _push_wait: float = 0.0
var _pause: SlidePause = SlidePause.new()
## What happened in this tick. It is told after the body has moved, because a
## skill can still take the tick over.
var _has_dashed_in: bool = false
var _has_hopped: bool = false
var _has_jumped_out: bool = false
var _feel: MovementFeel = MovementFeel.get_feel()

@onready var _player: PlayerController = get_parent() as PlayerController
@onready var _grip: GroundGrip = GroundGrip.new(_player)
@onready var _walk: PlayerWalk = $"../Walk"
@onready var _jump: PlayerJump = $"../Jump"
@onready var _bash: SlideBash = $"../Tech/Bash"
@onready var _steps: PlayerSteps = $"../Tech/Steps"
@onready var _schools: SchoolSlides = $"../Tech/SchoolSlides"


func press() -> void:
	if is_held:
		return
	is_held = true
	_is_spent = false
	pressed.emit()


func release() -> void:
	is_held = false


## True while this node moves the player. `current` is the player's velocity.
func is_active(current: Vector3, on_floor: bool, delta: float) -> bool:
	_push_wait = maxf(_push_wait - delta, 0.0)
	_has_dashed_in = false
	_has_hopped = false
	_has_jumped_out = false
	var is_carried: bool = _player.skills.is_skill_moving()
	if _pause.is_on and not is_carried:
		_come_back(current, on_floor, delta)
	var speed: float = current.slide(Vector3.UP).length()
	if _coasts:
		speed = get_speed()
	if is_sliding and (not is_held or speed < _get_end_speed()):
		is_sliding = false
		_is_spent = is_held
	elif not is_sliding and is_held and on_floor and not is_carried and speed >= _feel.least_speed and _can_start(current):
		_start(current)
	if not is_sliding and speed <= _walk.run_speed:
		_coasts = false
	_bash.slip_through_crowd(is_sliding and speed > _feel.bash_speed)
	return _coasts


## The whole velocity for this tick, the fall included.
func get_next_velocity(steering: Vector3, on_floor: bool, can_jump: bool, delta: float) -> Vector3:
	var normal: Vector3 = Vector3.UP
	if on_floor:
		normal = _steps.get_ground_normal()
		_velocity.lie_on(normal, _was_on_floor)
	_was_on_floor = on_floor
	if on_floor and not is_sliding:
		_velocity.run_on(steering, _walk.run_speed, delta)
	else:
		if on_floor:
			_velocity.slide_on(normal, loss_share * _schools.get_loss_share(), delta)
		else:
			_velocity.fly(delta)
		_velocity.steer(steering, _walk.run_speed, delta)

	# Jumping off a rising slope goes higher.
	_holds_ground = false
	var rise: float = _velocity.value.y
	_velocity.value.y = _jump.get_next_vertical_speed(rise, on_floor, can_jump, delta, maxf(rise, 0.0))
	if _jump.has_just_jumped:
		_has_hopped = get_speed() > _walk.run_speed
		_has_jumped_out = is_sliding
		return _velocity.value
	if not on_floor:
		return _velocity.value
	_holds_ground = _grip.holds(_velocity.value)
	return _velocity.value - normal * _feel.gravity * normal.y * delta


## How far below the feet the ground may be after this tick's move for the
## player to stay on it, in meters. 0 lets them fly.
func get_snap() -> float:
	if _holds_ground:
		return GroundGrip.SNAP
	return 0.0


## Call after the body has moved. `flat` is the speed over the ground that a
## wall has left. `is_square` is true after running straight into one.
func after_move(flat: Vector3, is_square: bool) -> void:
	if _player.is_on_wall() and not (is_square and is_sliding and _bash.break_through()):
		_velocity.set_flat(flat)
	if _player.is_on_ceiling():
		_velocity.value.y = minf(_velocity.value.y, 0.0)
	if is_sliding and _player.is_on_floor():
		_bash.hit_crowd()
		_schools.slide(get_physics_process_delta_time())
	if _has_jumped_out:
		_schools.jump_out()
	if _has_dashed_in:
		_report(PlayerTech.Move.DASH_SLIDE)
	elif _has_hopped:
		_report(PlayerTech.Move.SLIDE_HOP)


## Something else has moved the player in this tick, such as a dash.
func step_aside() -> void:
	var speed: float = 0.0
	if _coasts:
		speed = get_speed()
	_pause.start(speed)
	cancel()


## The slide is over, and its speed is gone.
func cancel() -> void:
	is_sliding = false
	_coasts = false
	_bash.slip_through_crowd(false)


## Gives the player this speed over the ground. They coast with it, and it
## fades like the speed of a slide. The fall goes on as it was.
func carry(flat_velocity: Vector3) -> void:
	_velocity.value = Vector3(flat_velocity.x, _player.velocity.y, flat_velocity.z)
	_coasts = true


## Adds speed the way the player slides, in m/s.
func push(amount: float) -> void:
	_velocity.push(amount)


## Leaves the slide with this share of its speed.
func keep(share: float) -> void:
	_velocity.value *= share


## True while the player has speed from a slide, on the ground or in the air.
func is_coasting() -> bool:
	return _coasts


func get_flat_velocity() -> Vector3:
	return _velocity.get_flat()


## The speed over the ground.
func get_speed() -> float:
	return _velocity.get_speed()


func _get_end_speed() -> float:
	return maxf(_walk.run_speed * _feel.end_share, _feel.least_speed)


## A held key alone does not start a spent slide again on level ground.
func _can_start(current: Vector3) -> bool:
	if not _is_spent:
		return true
	return _player.get_floor_normal().dot(current.slide(Vector3.UP).normalized()) > _DOWNHILL


func _start(current: Vector3) -> void:
	is_sliding = true
	_is_spent = false
	has_slid = true
	if not _coasts:
		_drop_in(current)
	_coasts = true


## Into a slide from a run or a dash. Someone who still coasts gets no push,
## or letting go and pressing again would beat every loss.
func _drop_in(current: Vector3) -> void:
	_velocity.value = current
	if get_speed() > _walk.run_speed + _DASH_MARGIN:
		_has_dashed_in = true
		_velocity.limit_flat(maxf(_feel.dash_slide_speed, _pause.speed_before))
	elif _push_wait <= 0.0:
		_push_wait = _PUSH_PAUSE
		push(_feel.first_push)


## The skill is over. On the ground with the key held, _start() takes its speed.
func _come_back(current: Vector3, on_floor: bool, delta: float) -> void:
	var kept: Vector3 = _pause.end(current.slide(Vector3.UP), is_held and on_floor, _walk.run_speed, delta)
	if kept != Vector3.ZERO:
		carry(kept)


func _report(move: PlayerTech.Move) -> void:
	_player.tech.report(move, _player.global_position, get_flat_velocity().normalized())
